#include "CameraRemote_SDK.h"
#include "IDeviceCallback.h"

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <csignal>
#include <cstdlib>
#include <dlfcn.h>
#include <filesystem>
#include <iostream>
#include <mach-o/dyld.h>
#include <mutex>
#include <stdexcept>
#include <string>
#include <unistd.h>
#include <vector>

#ifndef SDK_PROBE_REVISION
#define SDK_PROBE_REVISION "local"
#endif

volatile std::sig_atomic_t interrupted = 0;

void stopRequested(int) { interrupted = 1; }

void deadlineReached(int) {
    constexpr char message[] = "FAIL SDK call exceeded the 45-second process deadline; probe stopped\n";
    write(STDERR_FILENO, message, sizeof(message) - 1);
    _exit(124);
}

class Callbacks final : public SCRSDK::IDeviceCallback {
public:
    void OnConnected(SCRSDK::DeviceConnectionVersioin) override {
        std::lock_guard<std::mutex> lock(mutex);
        connected = true;
        changed.notify_all();
    }

    void OnDisconnected(CrInt32u code) override {
        std::lock_guard<std::mutex> lock(mutex);
        connected = false;
        disconnected = true;
        if (code != 0) error = code;
        changed.notify_all();
    }

    void OnError(CrInt32u code) override {
        std::lock_guard<std::mutex> lock(mutex);
        error = code;
        changed.notify_all();
    }

    bool waitConnected(std::chrono::milliseconds timeout) {
        std::unique_lock<std::mutex> lock(mutex);
        changed.wait_for(lock, timeout, [&] { return connected || disconnected || error != 0 || interrupted; });
        return connected && !disconnected && error == 0 && !interrupted;
    }

    bool waitDisconnected(std::chrono::milliseconds timeout) {
        std::unique_lock<std::mutex> lock(mutex);
        changed.wait_for(lock, timeout, [&] { return disconnected || interrupted; });
        return disconnected;
    }

    CrInt32u errorCode() {
        std::lock_guard<std::mutex> lock(mutex);
        return error;
    }

private:
    std::mutex mutex;
    std::condition_variable changed;
    bool connected = false;
    bool disconnected = false;
    CrInt32u error = 0;
};

bool matchesTarget(const std::string& target, const std::string& model, const std::string& transport) {
    return !target.empty() && model == target && transport == "USB";
}

bool validModel(const std::string& model) {
    return !model.empty() && model.size() <= 64 && model.front() != '-' &&
        std::all_of(model.begin(), model.end(), [](unsigned char character) {
            return (character >= 'A' && character <= 'Z') || (character >= 'a' && character <= 'z') ||
                (character >= '0' && character <= '9') || character == '-';
        });
}

class SDK final {
public:
    decltype(&SCRSDK::Init) initialize;
    decltype(&SCRSDK::Release) release;
    decltype(&SCRSDK::GetSDKVersion) version;
    decltype(&SCRSDK::EnumCameraObjects) enumerate;
    decltype(&SCRSDK::CreateCameraObjectInfo) copyInfo;
    decltype(&SCRSDK::Connect) connect;
    decltype(&SCRSDK::Disconnect) disconnect;
    decltype(&SCRSDK::ReleaseDevice) releaseDevice;

    SDK() {
        uint32_t size = 0;
        _NSGetExecutablePath(nullptr, &size);
        std::vector<char> path(size);
        if (_NSGetExecutablePath(path.data(), &size) != 0) throw std::runtime_error("Cannot locate probe executable");
        const auto frameworks = std::filesystem::canonical(path.data()).parent_path().parent_path() / "Frameworks";
        const std::vector<std::string> names = {
            "libmonitor_protocol.dylib", "libmonitor_protocol_pf.dylib", "libCr_Core.dylib",
            "CrAdapter/libusb-1.0.0.dylib", "CrAdapter/libCr_PTP_USB.dylib"
        };
        for (const auto& name : names) {
            if (!std::filesystem::is_regular_file(frameworks / name)) throw std::runtime_error("Missing SDK library: " + name);
        }
        for (const auto& name : names) {
            auto* handle = dlopen((frameworks / name).c_str(), RTLD_NOW | RTLD_LOCAL);
            if (!handle) throw std::runtime_error("Cannot load SDK library: " + name);
            handles.push_back(handle);
        }
        initialize = symbol<decltype(initialize)>("Init");
        release = symbol<decltype(release)>("Release");
        version = symbol<decltype(version)>("GetSDKVersion");
        enumerate = symbol<decltype(enumerate)>("EnumCameraObjects");
        copyInfo = symbol<decltype(copyInfo)>("CreateCameraObjectInfo");
        connect = symbol<decltype(connect)>("Connect");
        disconnect = symbol<decltype(disconnect)>("Disconnect");
        releaseDevice = symbol<decltype(releaseDevice)>("ReleaseDevice");
    }

    ~SDK() {
        for (auto iterator = handles.rbegin(); iterator != handles.rend(); ++iterator) dlclose(*iterator);
    }

private:
    std::vector<void*> handles;

    template<typename Function> Function symbol(const char* name) {
        auto* address = dlsym(handles[2], name);
        if (!address) throw std::runtime_error(std::string("Missing SDK export: ") + name);
        return reinterpret_cast<Function>(address);
    }
};

void sdkFailure(const char* operation, SCRSDK::CrError code) {
    std::cout << "FAIL " << operation << " 0x" << std::hex << static_cast<CrInt32u>(code) << std::dec << '\n';
}

int runProbe(const std::string& target) {
    std::signal(SIGALRM, deadlineReached);
    std::signal(SIGINT, stopRequested);
    std::signal(SIGTERM, stopRequested);
    alarm(45);
    SDK sdk;
    std::cout << "Runtime SDK version: 0x" << std::hex << sdk.version() << std::dec << '\n';
    if (!sdk.initialize(0)) {
        std::cout << "FAIL SDK initialization\n";
        return 1;
    }
    std::cout << "PASS SDK initialization\n";

    SCRSDK::ICrEnumCameraObjectInfo* cameras = nullptr;
    SCRSDK::ICrCameraObjectInfo* selected = nullptr;
    SCRSDK::CrDeviceHandle handle = 0;
    Callbacks callbacks;
    int result = 0;
    const auto enumeration = sdk.enumerate(&cameras, 3);
    if (enumeration != SCRSDK::CrError_None) {
        sdkFailure("SDK enumeration", enumeration);
        result = 1;
    } else {
        std::cout << "PASS SDK enumeration\n";
        const SCRSDK::ICrCameraObjectInfo* match = nullptr;
        unsigned matches = 0;
        unsigned usbCount = 0;
        const CrInt32u count = cameras ? cameras->GetCount() : 0;
        std::cout << "SDK camera objects returned: " << count << '\n';
        for (CrInt32u index = 0; index < count; ++index) {
            const auto* camera = cameras->GetCameraObjectInfo(index);
            if (!camera) continue;
            const std::string model = camera->GetModel() ? camera->GetModel() : "unknown";
            const std::string transport = camera->GetConnectionTypeName() ? camera->GetConnectionTypeName() : "unknown";
            std::cout << "SDK device model: " << model << "; transport: " << transport << '\n';
            if (transport != "USB") continue;
            ++usbCount;
            std::cout << "SDK USB model: " << model << '\n';
            if (matchesTarget(target, model, transport)) { match = camera; ++matches; }
        }
        std::cout << "SDK USB cameras enumerated: " << usbCount << '\n';
        if (!target.empty() && matches != 1) {
            std::cout << (matches == 0 ? "NOT FOUND " : "AMBIGUOUS ") << target
                      << "; no connection attempted. Check the raw SDK device count/model/transport above.\n";
            result = 2;
        } else if (match && !interrupted) {
            selected = sdk.copyInfo(match->GetName(), match->GetModel(), match->GetUsbPid(), match->GetIdType(),
                match->GetIdSize(), match->GetId(), match->GetConnectionTypeName(), match->GetAdaptorName(),
                match->GetPairingNecessity(), match->GetSSHsupport());
            if (!selected) {
                std::cout << "FAIL copying SDK camera information\n";
                result = 1;
            } else {
                const auto connection = sdk.connect(selected, &callbacks, &handle,
                    SCRSDK::CrSdkControlMode_Remote, SCRSDK::CrReconnecting_OFF, nullptr, nullptr, nullptr, 0, nullptr);
                if (connection != SCRSDK::CrError_None) {
                    sdkFailure("SDK connection", connection);
                    result = 1;
                } else if (!callbacks.waitConnected(std::chrono::seconds(8))) {
                    std::cout << "FAIL connection callback timeout/error 0x" << std::hex << callbacks.errorCode() << std::dec << '\n';
                    result = 1;
                } else {
                    std::cout << "PASS SDK connection callback for " << target << '\n';
                }
            }
        }
    }

    bool deviceReleased = true;
    if (handle != 0) {
        const auto disconnected = sdk.disconnect(handle);
        if (disconnected != SCRSDK::CrError_None) { sdkFailure("SDK disconnect", disconnected); result = 1; }
        else if (!callbacks.waitDisconnected(std::chrono::seconds(8))) {
            std::cout << "FAIL disconnect callback timeout\n";
            result = 1;
        } else std::cout << "PASS SDK disconnect callback\n";
        const auto released = sdk.releaseDevice(handle);
        deviceReleased = released == SCRSDK::CrError_None;
        if (!deviceReleased) { sdkFailure("SDK device release", released); result = 1; }
    }
    if (deviceReleased) {
        if (selected) selected->Release();
        if (cameras) cameras->Release();
    }
    const bool sdkReleased = sdk.release();
    if (!sdkReleased) { std::cout << "FAIL SDK release\n"; result = 1; }
    if (!deviceReleased || !sdkReleased) {
        std::cout << "Probe exiting without unloading an unreleased SDK session\n" << std::flush;
        _exit(1);
    }
    std::cout << "PASS SDK release\n";
    if (callbacks.errorCode() != 0) { sdkFailure("SDK callback", callbacks.errorCode()); result = 1; }
    if (interrupted) result = 130;
    return result;
}

int selfTest() {
    if (matchesTarget("", "", "USB") || matchesTarget("ILCE-6600", "DSC-RX100M7", "USB") ||
        matchesTarget("ILCE-6600", "ILCE-6600", "IP")) return 1;
    if (!matchesTarget("ILCE-6600", "ILCE-6600", "USB") ||
        !matchesTarget("DSC-RX100M7", "DSC-RX100M7", "USB")) return 1;
    if (!validModel("ILCE-6600") || validModel("") || validModel("--scan") || validModel("ILCE-6600\n")) return 1;
    Callbacks callbacks;
    if (callbacks.waitConnected(std::chrono::milliseconds(0))) return 1;
    callbacks.OnConnected(SCRSDK::DEVICE_CONNECTION_VERSION_UNKNOWN);
    if (!callbacks.waitConnected(std::chrono::milliseconds(0))) return 1;
    callbacks.OnDisconnected(0);
    if (callbacks.waitConnected(std::chrono::milliseconds(0)) || !callbacks.waitDisconnected(std::chrono::milliseconds(0))) return 1;
    Callbacks failed;
    failed.OnError(0x8000);
    if (failed.waitConnected(std::chrono::milliseconds(0)) || failed.errorCode() != 0x8000) return 1;
    std::cout << "PASS offline selection, argument and callback checks; no SDK libraries loaded\n";
    return 0;
}

int main(int argc, char** argv) {
    std::cout << "PhotoBooth SDK connection probe " << SDK_PROBE_REVISION << '\n' << std::unitbuf;
    if (argc == 2 && std::string(argv[1]) == "--self-test") return selfTest();
    std::string target;
    const bool scan = argc == 2 && std::string(argv[1]) == "--scan";
    const bool connect = argc == 4 && std::string(argv[1]) == "--connect" && std::string(argv[2]) == "--model" && validModel(argv[3]);
    if (connect) target = argv[3];
    if (!scan && !connect) {
        std::cout << "No SDK loaded. Explicit opt-in required: --scan or --connect --model ILCE-6600 / DSC-RX100M7\n";
        return 3;
    }
    try { const int result = runProbe(target); alarm(0); return result; }
    catch (const std::exception& error) { alarm(0); std::cout << "FAIL " << error.what() << '\n'; return 1; }
}