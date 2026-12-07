import SwiftUI


struct SettingsView: View {


    @EnvironmentObject var appState: AppState


    @Environment(\.dismiss)
    private var dismiss


    @State private var showDeveloper = false
    @State private var confirmSetupRestart = false


    var body: some View {


        NavigationStack {


            List {


                // MARK: - Personalization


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


                // MARK: - Voice settings


                Section("Voice") {


                    VoiceSettingsControls()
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
                    .disabled(appState.busy)


                    Toggle(
                        "Navigation haptics",
                        isOn: $appState.hapticsEnabled
                    )


                    Button {


                        Task {


                            await appState.testSetupNotification()
                        }


                    } label: {


                        Label(
                            "Test notification",
                            systemImage: "bell"
                        )
                    }
                }


                // MARK: - Calendar


                Section("Calendar") {


                    NavigationLink {


                        CalendarSelectionView()


                    } label: {


                        Label(
                            "Select calendars",
                            systemImage: "calendar"
                        )
                    }


                    Text(
                        "\(appState.selectedCalendarIDs.count) selected"
                    )
                    .font(.caption2)
                    .foregroundStyle(.secondary)


                    Button {


                        Task {


                            await appState.syncCalendar(
                                requestAccess: true
                            )
                        }


                    } label: {


                        Label(
                            "Sync Calendar",
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .disabled(appState.busy)


                    if appState.busy {


                        ProgressView()
                    }


                    Text(appState.status)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }


                // MARK: - About


                Section("About") {


                    Button("Run setup again") {


                        confirmSetupRestart = true
                    }


                    Text("ClearCue 1.0")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .onLongPressGesture(
                            minimumDuration: 3
                        ) {


                            showDeveloper = true
                        }


                    Button {


                        dismiss()


                    } label: {


                        Label(
                            "Done",
                            systemImage: "checkmark.circle.fill"
                        )
                        .foregroundStyle(.green)
                    }
                }
            }


            .navigationTitle("Settings")


            // MARK: - Restart setup


            .confirmationDialog(
                "Run setup again?",
                isPresented: $confirmSetupRestart,
                titleVisibility: .visible
            ) {


                Button("Continue") {


                    dismiss()


                    appState.restartSetup()
                }


                Button(
                    "Cancel",
                    role: .cancel
                ) {}


            } message: {


                Text(
                    "Your saved icon and voice preferences will be kept."
                )
            }


            // MARK: - Developer menu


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


            // Existing activities


            Section("Activities") {


                if appState.activityTitles.isEmpty {


                    Text(
                        "Sync Calendar or add an activity."
                    )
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


                        HStack(spacing: 8) {


                            Image(
                                systemName:
                                    appState.iconForTitle(title)
                            )
                            .font(.system(size: 26))
                            .foregroundStyle(.cyan)
                            .frame(width: 35)


                            Text(title)
                                .font(.headline)
                                .lineLimit(2)
                        }
                    }
                }
            }


            // Add an activity manually


            Section("New activity") {


                TextField(
                    "Activity name",
                    text: $newTitle
                )


                Button {


                    appState.addActivity(newTitle)


                    newTitle = ""


                } label: {


                    Label(
                        "Add activity",
                        systemImage: "plus.circle"
                    )
                }
                .disabled(
                    newTitle.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty
                )


                Text(
                    "Use the same activity name as in Apple Calendar."
                )
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Event icons")
    }
}
