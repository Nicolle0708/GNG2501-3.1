//
//  SettingsView.swift
//  ClearCue Watch App
//
//  Created by Eduardo Hernandez Aguirre on 2026-11-30.
//
import SwiftUI


struct SettingsView: View {


    @EnvironmentObject var appState: AppState


    @Environment(\.dismiss)
    private var dismiss


    var body: some View {


        ScrollView {


            VStack(spacing: 14) {


                Text("Settings")


                    .font(.title2)


                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )


                // MARK: - Voice speed


                Text("Voice speed")
                    .font(.headline)


                Slider(
                    value: $appState.speechRate,
                    in: 0.30...0.55,
                    step: 0.05
                )


                Button("Test voice") {


                    appState.speak(
                        appState.voiceLanguage == "fr-CA"
                            ? "Bienvenue dans ClearCue."
                            : "Welcome to ClearCue."
                    )
                }


                Divider()


                // MARK: - Voice language


                Picker(
                    "Voice",
                    selection: $appState.voiceLanguage
                ) {


                    Text("English")
                        .tag("en-CA")


                    Text("Français")
                        .tag("fr-CA")
                }


                Divider()


                // MARK: - Reminder time


                Picker(
                    "Remind me",
                    selection: $appState.reminderMinutes
                ) {


                    Text("1 minute").tag(1)


                    Text("5 minutes").tag(5)


                    Text("10 minutes").tag(10)


                    Text("15 minutes").tag(15)


                    Text("30 minutes").tag(30)
                }


                Button("Apply reminder time") {


                    Task {


                        await appState.syncCalendar()
                    }
                }


                Divider()


                // MARK: - Navigation haptics


                Toggle(
                    "Haptic feedback",
                    isOn: $appState.hapticsEnabled
                )


                Divider()


                // MARK: - Developer tests


                Text("Prototype tests")


                    .font(.headline)


                    .foregroundStyle(.secondary)


                Button("Test notification") {


                    Task {


                        await appState.test()


                        dismiss()
                    }
                }


                Button("Test Python API") {


                    Task {


                        await appState.test(
                            useAPI: true
                        )


                        dismiss()
                    }
                }


                Button("Demo history") {


                    Task {


                        await appState.createDemoHistory()


                        dismiss()
                    }
                }


                Button("Clear demo data") {


                    appState.clearDemoEvents()
                }


                .foregroundStyle(.red)


                Button("Done") {


                    dismiss()
                }
            }


            .padding(.horizontal, 5)


            .disabled(appState.busy)
        }
    }
}
