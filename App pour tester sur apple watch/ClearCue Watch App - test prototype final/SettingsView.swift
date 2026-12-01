//
//  SettingsView.swift
//  ClearCue Watch App
//
import SwiftUI


struct SettingsView: View {


    @EnvironmentObject var appState: AppState


    @Environment(\.dismiss)
    private var dismiss


    @State private var showDeveloper = false


    var body: some View {


        NavigationStack {


            List {


                // MARK: - Event icons


                Section("Personalization") {


                    NavigationLink {


                        ActivitySettingsView()


                    } label: {


                        Label(
                            "Event icons",
                            systemImage: "square.grid.2x2"
                        )
                    }
                }


                // MARK: - Voice


                Section("Voice") {


                    Text("Reading speed")


                    Slider(
                        value: $appState.speechRate,
                        in: 0.30...0.55,
                        step: 0.05
                    )


                    HStack {


                        Text("Slow")


                        Spacer()


                        Text("Fast")
                    }


                    .font(.caption2)


                    .foregroundStyle(.secondary)


                    Picker(
                        "Language",
                        selection: $appState.voiceLanguage
                    ) {


                        Text("English")
                            .tag("en-CA")


                        Text("French")
                            .tag("fr-CA")
                    }


                    Button("Test voice") {


                        appState.speak(


                            appState.voiceLanguage == "fr-CA"


                            ? "Bienvenue dans ClearCue."


                            : "Welcome to ClearCue."
                        )
                    }
                }


                // MARK: - Reminders


                Section("Reminders") {


                    Picker(
                        "Before event",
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


                    Toggle(
                        "Navigation haptics",
                        isOn: $appState.hapticsEnabled
                    )
                }


                // MARK: - Connection


                Section("Calendar") {


                    Button("Sync Calendar") {


                        Task {


                            await appState.syncCalendar(
                                requestAccess: true
                            )
                        }
                    }


                    Text(appState.status)


                        .font(.caption2)


                        .foregroundStyle(.secondary)
                }


                // MARK: - About


                Section {


                    Text("ClearCue 1.0")


                        .font(.caption)


                        .foregroundStyle(.secondary)


                        .onLongPressGesture(
                            minimumDuration: 3
                        ) {


                            showDeveloper = true
                        }


                    Button("Done") {


                        dismiss()
                    }
                }
            }


            .navigationTitle("Settings")


            .sheet(
                isPresented: $showDeveloper
            ) {


                DeveloperView(
                    onFinish: {


                        showDeveloper = false


                        dismiss()
                    }
                )


                .environmentObject(appState)
            }


            .onDisappear {


                appState.stopSpeaking()
            }
        }
    }
}


// MARK: - Activity settings


struct ActivitySettingsView: View {


    @EnvironmentObject var appState: AppState


    @State private var newTitle = ""


    var body: some View {


        List {


            Section("Activities") {


                if appState.activityTitles.isEmpty {


                    Text("Sync your calendar or add an activity.")


                        .font(.caption)
                }


                ForEach(
                    appState.activityTitles,
                    id: \.self
                ) { title in


                    NavigationLink {


                        IconPickerView(
                            eventTitle: title
                        )


                    } label: {


                        HStack {


                            Image(
                                systemName:
                                    appState.iconForTitle(title)
                            )


                            .foregroundStyle(.cyan)


                            .font(.system(size: 26))


                            .frame(width: 35)


                            Text(title)


                                .font(.headline)


                                .lineLimit(2)
                        }
                    }
                }
            }


            Section("New activity") {


                TextField(
                    "Activity name",
                    text: $newTitle
                )


                Button("Add activity") {


                    appState.addActivity(newTitle)


                    newTitle = ""
                }


                .disabled(


                    newTitle.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty
                )
            }
        }


        .navigationTitle("Event icons")
    }
}
