//
//  CalendarSelectionView.swift
//  ClearCue Watch App

import SwiftUI
import Foundation


//MARK: - Calendar model

struct CalendarChoice: Identifiable, Hashable {
    let id: String
    let title: String
    let account: String
}

// MARK: - Reusable calendar selection list


struct CalendarChoicesView: View {


    @EnvironmentObject var appState: AppState


    @Binding var selection: Set<String>


    var body: some View {


        VStack(spacing: 8) {


            if appState.availableCalendars.isEmpty {


                Text("No calendars available.")


                    .font(.caption)


                    .foregroundStyle(.white)


            } else {


                ForEach(appState.availableCalendars) { calendar in


                    Button {


                        if selection.contains(calendar.id) {


                            selection.remove(calendar.id)


                        } else {


                            selection.insert(calendar.id)
                        }


                    } label: {


                        HStack(spacing: 8) {


                            Image(


                                systemName:
                                    selection.contains(calendar.id)


                                    ? "checkmark.circle.fill"


                                    : "circle"
                            )


                            .font(.system(size: 22))


                            .foregroundStyle(


                                selection.contains(calendar.id)


                                ? Color.green


                                : Color.white
                            )


                            VStack(alignment: .leading) {


                                Text(calendar.title)


                                    .font(.headline)


                                Text(calendar.account)


                                    .font(.caption2)


                                    .foregroundStyle(.secondary)
                            }


                            Spacer()
                        }


                        .frame(maxWidth: .infinity)
                    }


                    .accessibilityLabel(
                        "\(calendar.title), \(calendar.account)"
                    )


                    .accessibilityAddTraits(


                        selection.contains(calendar.id)


                        ? .isSelected


                        : []
                    )
                }
            }


            Text("\(selection.count) selected")


                .font(.caption2)


                .foregroundStyle(.secondary)
        }
    }
}


// MARK: - Calendar settings


struct CalendarSelectionView: View {


    @EnvironmentObject var appState: AppState


    @Environment(\.dismiss)
    private var dismiss


    @State private var selection: Set<String> = []


    @State private var loading = false


    @State private var connected = false


    var body: some View {


        ScrollView {


            VStack(spacing: 12) {


                Text("Select calendars")


                    .font(.title3)


                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )


                Text(
                    "Choose the calendars ClearCue should use."
                )


                .font(.caption)


                .multilineTextAlignment(.center)


                CalendarChoicesView(
                    selection: $selection
                )


                Button("Refresh calendars") {


                    Task {


                        await refreshCalendars()
                    }
                }


                Button {


                    Task {


                        loading = true


                        appState.setCalendarSelection(
                            selection
                        )


                        await appState.syncCalendar()


                        loading = false


                        dismiss()
                    }


                } label: {


                    Label(


                        "Save selection",


                        systemImage:
                            "checkmark.circle.fill"
                    )


                    .foregroundStyle(.green)
                }


                .disabled(
                    !connected ||
                    loading ||
                    appState.busy
                )


                if loading || appState.busy {


                    ProgressView()
                }


                Text(appState.status)


                    .font(.caption2)


                    .multilineTextAlignment(.center)
            }


            .padding(.horizontal, 5)


            .disabled(loading || appState.busy)
        }


        .background(Color.black)


        .task {


            selection =
                appState.selectedCalendarIDs


            await refreshCalendars()
        }
    }


    private func refreshCalendars() async {


        loading = true


        connected = await appState.loadCalendars(
            requestAccess: true
        )


        if connected {


            selection.formIntersection(


                Set(
                    appState.availableCalendars.map(\.id)
                )
            )
        }


        loading = false
    }
}
