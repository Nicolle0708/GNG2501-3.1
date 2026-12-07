import SwiftUI


struct SetupView: View {


    @EnvironmentObject var appState: AppState


    @State private var step = 0
    @State private var selection: Set<String> = []


    @State private var calendarConnected = false
    @State private var notificationsEnabled = false


    @State private var working = false
    @State private var message = ""


    private let totalSteps = 3


    var body: some View {


        NavigationStack {


            ScrollView {


                VStack(spacing: 12) {


                    // Progress indicator


                    Text("Setup \(step + 1)/\(totalSteps)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)


                    ProgressView(
                        value: Double(step + 1),
                        total: Double(totalSteps)
                    )
                    .tint(.cyan)


                    // Current setup step


                    switch step {


                    case 0:
                        calendarStep


                    case 1:
                        notificationStep


                    default:
                        voiceStep
                    }


                    // Loading indicator


                    if working || appState.busy {


                        ProgressView()
                    }


                    // Status message


                    if !message.isEmpty {


                        Text(message)
                            .font(.caption2)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                    }


                    // Return to previous step


                    if step > 0 {


                        Button("Back") {


                            appState.stopSpeaking()


                            message = ""


                            step -= 1
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 5)
                .padding(.bottom, 8)
                .disabled(working || appState.busy)
            }


            // Reset scroll position when changing steps


            .id(step)


            .background(Color.black)
        }


        .task {


            selection = appState.selectedCalendarIDs


            calendarConnected =
                await appState.loadCalendars()


            notificationsEnabled =
                await appState.notificationsAreEnabled()


            if calendarConnected {


                selection.formIntersection(
                    Set(
                        appState.availableCalendars.map(\.id)
                    )
                )
            }
        }


        .onDisappear {


            appState.stopSpeaking()
        }
    }


    // MARK: - Step 1: Calendar


    private var calendarStep: some View {


        VStack(spacing: 10) {


            Image("ClearCueLogo")
                .resizable()
                .scaledToFit()
                .frame(height: 48)
                .accessibilityLabel("ClearCue")


            Text("Welcome to ClearCue")
                .font(.headline)
                .foregroundStyle(
                    Color(hex: 0xEBF74A)
                )
                .multilineTextAlignment(.center)


            Text("Choose your calendars.")
                .font(.caption)
                .multilineTextAlignment(.center)


            if !calendarConnected {


                Button("Connect Calendar") {


                    Task {


                        working = true


                        calendarConnected =
                            await appState.loadCalendars(
                                requestAccess: true
                            )


                        if calendarConnected {


                            selection.formIntersection(
                                Set(
                                    appState.availableCalendars
                                        .map(\.id)
                                )
                            )
                        }


                        message = appState.status


                        working = false
                    }
                }
            }


            if calendarConnected {


                CalendarChoicesView(
                    selection: $selection
                )


                Button {


                    appState.setCalendarSelection(
                        selection
                    )


                    nextStep()


                } label: {


                    Label(
                        "Continue",
                        systemImage: "arrow.right"
                    )
                    .foregroundStyle(.green)
                }
                .disabled(selection.isEmpty)


                if appState.availableCalendars.isEmpty {


                    Button("Refresh calendars") {


                        Task {


                            working = true


                            calendarConnected =
                                await appState.loadCalendars(
                                    requestAccess: true
                                )


                            if calendarConnected {


                                selection.formIntersection(
                                    Set(
                                        appState.availableCalendars
                                            .map(\.id)
                                    )
                                )
                            }


                            message = appState.status


                            working = false
                        }
                    }
                }
            }


            // Developer bypass for simulator testing


            #if DEBUG


            Button("Skip setup - Developer") {


                appState.completeSetup()
            }
            .font(.caption2)
            .foregroundStyle(.secondary)


            #endif
        }
    }


    // MARK: - Step 2: Notifications


    private var notificationStep: some View {


        VStack(spacing: 10) {


            setupHeading(
                icon: "bell.fill",
                title: "Notifications"
            )


            Text("Receive reminders for your events.")
                .font(.caption)
                .multilineTextAlignment(.center)


            if notificationsEnabled {


                Label(
                    "Alerts enabled",
                    systemImage: "checkmark.circle.fill"
                )
                .font(.caption)
                .foregroundStyle(.green)


                Button("Test alert") {


                    Task {


                        working = true


                        await appState
                            .testSetupNotification()


                        message = appState.status


                        working = false
                    }
                }


            } else {


                Button("Enable alerts") {


                    Task {


                        working = true


                        do {


                            notificationsEnabled =
                                try await appState
                                    .notificationPermission()


                            message = notificationsEnabled


                                ? "Alerts enabled"


                                : "Alerts are disabled"


                        } catch {


                            message =
                                error.localizedDescription
                        }


                        working = false
                    }
                }
            }


            Button {


                nextStep()


            } label: {


                Label(


                    notificationsEnabled


                        ? "Continue"


                        : "Skip alerts",


                    systemImage: "arrow.right"
                )
                .foregroundStyle(.green)
            }


            if !notificationsEnabled {


                Text(
                    "Without alerts, reminders will not appear."
                )
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
        }
    }


    // MARK: - Step 3: Voice


    private var voiceStep: some View {


        VStack(spacing: 10) {


            setupHeading(
                icon: "speaker.wave.2.fill",
                title: "Choose your voice"
            )


            VoiceSettingsControls()


            Button {


                Task {


                    working = true


                    appState.stopSpeaking()


                    appState.clearDemoEvents()


                    await appState.syncCalendar()


                    appState.completeSetup()


                    working = false
                }


            } label: {


                Label(
                    "Finish setup",
                    systemImage: "checkmark.circle.fill"
                )
                .foregroundStyle(.green)
            }


            Text(
                "You can change these preferences later in Settings."
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }


    // MARK: - Next step


    private func nextStep() {


        appState.stopSpeaking()


        message = ""


        if step < totalSteps - 1 {


            step += 1
        }
    }


    // MARK: - Shared heading


    private func setupHeading(
        icon: String,
        title: String
    ) -> some View {


        VStack(spacing: 7) {


            Image(systemName: icon)
                .resizable()
                .scaledToFit()
                .frame(
                    width: 46,
                    height: 46
                )
                .foregroundStyle(.cyan)


            Text(title)
                .font(.headline)
                .foregroundStyle(
                    Color(hex: 0xEBF74A)
                )
                .multilineTextAlignment(.center)
        }
    }
}
