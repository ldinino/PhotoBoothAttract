//
//  SettingsView.swift
//  PhotoBoothAttract
//
//  Created by Luciano DiNino on 2/28/26.
//

import SwiftUI

struct SettingsView: View {
    @State private var printerName: String = PrintManager.shared.configuredPrinterName
    @State private var availablePrinters: [String] = []
    @State private var watermarkText: String = ""
    @State private var messageText = ""
    @State private var stripGPS = MessageManager.stripsGPS()
    @State private var saved = false
    @State private var cameraMode = CameraMode.resolve()
    @State private var savedCameraMode = CameraMode.resolve()
    @State private var showingCameraHelp = false
    @ObservedObject private var recentRecipients = MessageManager.shared.recentRecipients
    @State private var showingClearRecents = false

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Printer") {
                    Picker("Printer", selection: $printerName) {
                        ForEach(availablePrinters, id: \.self) { name in
                            Text(name).tag(name)
                        }

                        if !availablePrinters.contains(printerName) {
                            Text("\(printerName) (not found)")
                                .foregroundColor(.red)
                                .tag(printerName)
                        }
                    }

                    TextField("Manual Printer Name", text: $printerName, prompt: Text("Canon Selphy CP1500"))
                        .textFieldStyle(.roundedBorder)

                    Button("Refresh Printers") {
                        availablePrinters = PrintManager.shared.availablePrinters()
                    }
                }

                Section("Camera") {
                    HStack {
                        Picker("Camera Mode", selection: $cameraMode) {
                            ForEach(CameraMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        Button {
                            showingCameraHelp.toggle()
                        } label: {
                            Image(systemName: "questionmark.circle")
                        }
                        .buttonStyle(.borderless)
                        .help("Explain camera modes")
                        .accessibilityLabel("Camera mode help")
                        .popover(isPresented: $showingCameraHelp) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("**Cooperative:** Imaging Edge Desktop or another tethering app controls the camera. PhotoBooth Assistant only watches the selected folder.")
                                Text("**Native:** Experimental built-in camera mode. Quit Imaging Edge Desktop first. Capture and transfer are not production-ready.")
                                Text("Changes take effect after you relaunch PhotoBooth Assistant.")
                                    .foregroundStyle(.secondary)
                            }
                            .font(.callout)
                            .frame(width: 340)
                            .padding(12)
                        }
                    }
                    if savedCameraMode != CameraMode.launched {
                        Text("Relaunch required: PhotoBooth Assistant is running in \(CameraMode.launched.title) mode. \(savedCameraMode.title) mode takes effect after you relaunch PhotoBooth Assistant.")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                Section("Guest TV") {
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Watermark Text", text: $watermarkText, prompt: Text("SAMPLE"))
                            .textFieldStyle(.roundedBorder)
                        Text("Shown across photos on the Guest TV. Leave blank to use \"SAMPLE.\"")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Messages") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Default Draft Text")
                        TextEditor(text: $messageText)
                            .font(.body)
                            .frame(minHeight: 56, maxHeight: 72)
                            .padding(4)
                            .scrollContentBackground(.hidden)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color(nsColor: .textBackgroundColor))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                            )
                        Text("Leave blank to attach only the photo.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("Remove GPS location from photos", isOn: $stripGPS)
                        Text("Other photo details, such as photographer and copyright, are kept. If GPS cannot be removed, the photo is not attached.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Button("Clear Recent Numbers (\(recentRecipients.numbers.count))", role: .destructive) {
                            showingClearRecents = true
                        }
                        .disabled(recentRecipients.numbers.isEmpty)
                        Text("Stores up to 20 recent numbers on this Mac.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Spacer()
                if saved {
                    Text("Saved")
                        .foregroundColor(.green)
                        .font(.caption)
                }
                Button("Save") {
                    PrintManager.shared.configuredPrinterName = printerName
                    UserDefaults.standard.set(watermarkText, forKey: GuestGridConfig.watermarkKey)
                    UserDefaults.standard.set(messageText, forKey: MessageManager.messageTextKey)
                    UserDefaults.standard.set(stripGPS, forKey: MessageManager.stripGPSKey)
                    UserDefaults.standard.set(cameraMode.rawValue, forKey: CameraMode.key)
                    savedCameraMode = cameraMode
                    saved = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        saved = false
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(printerName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(minWidth: 500, idealWidth: 520, minHeight: 540, idealHeight: 680)
        .confirmationDialog("Clear recent phone numbers?", isPresented: $showingClearRecents) {
            Button("Clear Recent Numbers", role: .destructive) { recentRecipients.clear() }
        } message: {
            Text("Remove the local recipient history. Photos and Messages conversations are unchanged.")
        }
        .onAppear {
            availablePrinters = PrintManager.shared.availablePrinters()
            watermarkText = UserDefaults.standard.string(forKey: GuestGridConfig.watermarkKey) ?? ""
            messageText = MessageManager.draftText() ?? ""
            stripGPS = MessageManager.stripsGPS()
        }
    }
}
