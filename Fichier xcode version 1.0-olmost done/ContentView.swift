//User interface

import SwiftUI


struct ContentView: View {


    @EnvironmentObject var appState: AppState


    @Environment(\.scenePhase)
    private var scenePhase


    @State private var showSettings = false


    var body: some View {


        Group {


            if let preview = appState.previewEvent {


                PastEventView(event: preview)


            } else if let event = appState.active {


                if appState.pageIndex == 0 {


                    EventMainView(event: event)


                } else {


                    let index = appState.pageIndex - 1


                    if event.pages.indices.contains(index) {


                        InstructionPageView(
                            page: event.pages[index]
                        )
                    }
                }


            } else {


                homeScreen
            }
        }


        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )


        .background(Color.black)


        .task {


            await appState.syncCalendar()
        }


        .onChange(of: scenePhase) { _, newPhase in


            if newPhase == .active {


                Task {


                    await appState.syncCalendar()
                }
            }
        }


        .sheet(isPresented: $showSettings) {


            SettingsView()
                .environmentObject(appState)
        }
    }


    // MARK: - Home screen


    private var homeScreen: some View {


        ScrollView {


            VStack(spacing: 12) {


                Text("ClearCue")


                    .font(.system(
                        size: 32,
                        weight: .bold,
                        design: .rounded
                    ))


                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )


                Rectangle()


                    .fill(Color.cyan)


                    .frame(height: 2)


                    .padding(.horizontal, 20)


                if let latest = appState.latestPastEvent {


                    Button {


                        appState.open(latest.id)


                    } label: {


                        VStack(spacing: 5) {


                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 30))


                            Text("Today's events")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }


                if let next = appState.nextEvent {


                    VStack(spacing: 4) {


                        Text("Next event")
                            .font(.caption)


                        Text(next.title)
                            .font(.headline)


                        Text(next.start, style: .time)
                            .font(.footnote)
                    }


                    .foregroundStyle(.white)
                }


                Button {


                    Task {


                        await appState.syncCalendar(
                            requestAccess: true
                        )
                    }


                } label: {


                    Label(
                        "Sync Calendar",
                        systemImage: "calendar"
                    )
                }


                Button {


                    showSettings = true


                } label: {


                    Label(
                        "Settings",
                        systemImage: "gearshape"
                    )
                }


                if appState.busy {


                    ProgressView()
                }


                Text(appState.status)


                    .font(.caption2)


                    .foregroundStyle(.secondary)


                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 4)
        }
    }
}


// MARK: - Main event screen


struct EventMainView: View {


    @EnvironmentObject var appState: AppState


    let event: SavedEvent


    var body: some View {


        GeometryReader { geo in


            VStack(spacing: 5) {


                Text(event.start, style: .time)


                    .font(.system(
                        size: 20,
                        weight: .semibold
                    ))


                    .foregroundStyle(.white)


                Image(systemName: event.mainIcon)


                    .resizable()


                    .scaledToFit()


                    .frame(
                        width: geo.size.width * 0.75,
                        height: geo.size.height * 0.48
                    )


                    .foregroundStyle(.cyan)


                Text(short(event.title).uppercased())


                    .font(.system(
                        size: 30,
                        weight: .bold,
                        design: .rounded
                    ))


                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )


                    .multilineTextAlignment(.center)


                    .lineLimit(2)


                    .minimumScaleFactor(0.5)
            }


            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }


        .contentShape(Rectangle())


        .modifier(
            ClearCueGestures(
                allowTap: true,
                allowSpeech: true
            )
        )


        .accessibilityElement(children: .ignore)


        .accessibilityLabel(event.title)


        .accessibilityAction(named: Text("Next instruction")) {
            appState.swipeLeft()
        }


        .accessibilityAction(named: Text("Previous event")) {
            appState.swipeRight()
        }


        .accessibilityAction(named: Text("Read instructions")) {
            appState.speakCurrentPage()
        }


        .accessibilityAction(named: Text("Home")) {
            appState.close()
        }
    }
}


// MARK: - Previous event preview


struct PastEventView: View {


    @EnvironmentObject var appState: AppState


    let event: SavedEvent


    var body: some View {


        GeometryReader { geo in


            VStack(spacing: 5) {


                Text("PAST EVENT")


                    .font(.system(
                        size: 12,
                        weight: .semibold
                    ))


                    .foregroundStyle(.white)


                Text(event.start, style: .time)


                    .font(.system(
                        size: 18,
                        weight: .bold
                    ))


                    .foregroundStyle(.white)


                Image(systemName: event.mainIcon)


                    .resizable()


                    .scaledToFit()


                    .frame(
                        width: geo.size.width * 0.65,
                        height: geo.size.height * 0.33
                    )


                    .foregroundStyle(.cyan)


                Text(short(event.title).uppercased())


                    .font(.system(
                        size: 26,
                        weight: .bold,
                        design: .rounded
                    ))


                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )


                    .multilineTextAlignment(.center)


                    .lineLimit(2)


                    .minimumScaleFactor(0.5)


                Button {


                    appState.confirmPastEvent()


                } label: {


                    HStack {


                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 28))


                        Text("YES")
                            .font(.system(
                                size: 20,
                                weight: .bold
                            ))
                    }


                    .foregroundStyle(.green)


                    .frame(maxWidth: .infinity)


                    .padding(.vertical, 4)
                }


                .accessibilityLabel(
                    "Open \(event.title)"
                )
            }


            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }


        .contentShape(Rectangle())


        .modifier(
            ClearCueGestures(
                allowTap: false,
                allowSpeech: false
            )
        )


        .accessibilityAction(named: Text("Older event")) {
            appState.swipeRight()
        }


        .accessibilityAction(named: Text("Newer event")) {
            appState.swipeLeft()
        }
    }
}


// MARK: - Instruction screen


struct InstructionPageView: View {


    @EnvironmentObject var appState: AppState


    let page: WatchPage


    var isDone: Bool {


        page.systemIcon == "checkmark.circle.fill"
    }


    var body: some View {


        GeometryReader { geo in


            VStack(spacing: 6) {


                Image(systemName: page.systemIcon)


                    .resizable()


                    .scaledToFit()


                    .frame(
                        width: geo.size.width * 0.75,
                        height: geo.size.height * 0.58
                    )


                    .foregroundStyle(
                        isDone ? Color.green : Color.cyan
                    )


                Text(page.displayedText.uppercased())


                    .font(.system(
                        size: 30,
                        weight: .bold,
                        design: .rounded
                    ))


                    .foregroundStyle(
                        isDone
                            ? Color.green
                            : Color(hex: 0xEBF74A)
                    )


                    .multilineTextAlignment(.center)


                    .lineLimit(2)


                    .minimumScaleFactor(0.5)
            }


            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }


        .contentShape(Rectangle())


        .modifier(
            ClearCueGestures(
                allowTap: true,
                allowSpeech: true
            )
        )


        .accessibilityElement(children: .ignore)


        .accessibilityLabel(page.spokenText)


        .accessibilityAction(named: Text("Next")) {
            appState.tapScreen()
        }


        .accessibilityAction(named: Text("Previous")) {
            appState.swipeRight()
        }


        .accessibilityAction(named: Text("Read instruction")) {
            appState.speakCurrentPage()
        }
    }
}


// MARK: - Gestures


struct ClearCueGestures: ViewModifier {


    @EnvironmentObject var appState: AppState


    let allowTap: Bool
    let allowSpeech: Bool


    func body(content: Content) -> some View {


        content


            .simultaneousGesture(


                DragGesture(minimumDistance: 25)


                    .onEnded { value in


                        let horizontal =
                            value.translation.width


                        let vertical =
                            value.translation.height


                        guard abs(horizontal) >
                            abs(vertical) * 1.3 else {
                            return
                        }


                        if horizontal > 35 {


                            appState.swipeRight()


                        } else if horizontal < -35 {


                            appState.swipeLeft()
                        }
                    }
            )


            .simultaneousGesture(


                LongPressGesture(
                    minimumDuration: 0.6,
                    maximumDistance: 12
                )


                .exclusively(before: TapGesture())


                .onEnded { result in


                    switch result {


                    case .first:


                        if allowSpeech {


                            appState.speakCurrentPage()
                        }


                    case .second:


                        if allowTap {


                            appState.tapScreen()
                        }
                    }
                }
            )
    }
}


// MARK: - Custom HEX color


extension Color {


    init(hex: UInt) {


        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}


#Preview {


    ContentView()
        .environmentObject(AppState.shared)
}
