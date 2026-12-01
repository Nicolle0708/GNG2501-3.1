import SwiftUI
import Combine


struct ContentView: View {


    @EnvironmentObject var appState: AppState
    @Environment(\.scenePhase) private var scenePhase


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


        .onChange(of: scenePhase) { _, phase in


            if phase == .active {


                Task {
                    await appState.syncCalendar()
                }
            }
        }


        .onReceive(
            Timer.publish(
                every: 60,
                on: .main,
                in: .common
            ).autoconnect()
        ) { _ in


            appState.removeOldEvents()
        }


        .sheet(isPresented: $showSettings) {


            SettingsView()
                .environmentObject(appState)
        }
    }


    // MARK: - Home screen


    private var homeScreen: some View {


        GeometryReader { geo in


            VStack(spacing: 4) {


                Spacer(minLength: 0)


                // Official ClearCue logo


                Image("ClearCueLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(
                        height: geo.size.height * 0.27
                    )
                    .accessibilityLabel("ClearCue")


                Text("ClearCue")
                    .font(.system(
                        size: 24,
                        weight: .bold,
                        design: .rounded
                    ))
                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )
                    .lineLimit(1)


                // Today's events


                Button {


                    if let event = appState.latestPastEvent {


                        appState.open(event.id)
                    }


                } label: {


                    VStack(spacing: 4) {


                        Image(systemName: "calendar")
                            .font(.system(size: 28))
                            .foregroundStyle(.cyan)


                        Text("Today's events")
                            .font(.system(
                                size: 17,
                                weight: .bold
                            ))
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                }
                .disabled(
                    appState.latestPastEvent == nil
                )


                // Upcoming event


                if let next = appState.nextEvent {


                    Text("Next: \(short(next.title))")
                        .font(.caption2)
                        .foregroundStyle(.white)
                        .lineLimit(1)


                    Text(next.start, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.white)


                } else if appState.latestPastEvent == nil {


                    Text("No events yet")
                        .font(.caption)
                        .foregroundStyle(.white)
                }


                Spacer(minLength: 0)


                // Secondary controls


                HStack {


                    Button {


                        Task {


                            await appState.syncCalendar(
                                requestAccess: true
                            )
                        }


                    } label: {


                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 20))
                            .foregroundStyle(.cyan)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Sync Calendar")
                    .disabled(appState.busy)


                    Spacer()


                    if appState.busy {


                        ProgressView()
                            .scaleEffect(0.8)


                    } else if appState.status.contains("denied") ||
                                appState.status == "Connect Calendar" {


                        Image(systemName: "exclamationmark.circle")
                            .foregroundStyle(.yellow)
                            .accessibilityLabel(appState.status)
                    }


                    Spacer()


                    Button {


                        showSettings = true


                    } label: {


                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Settings")
                }
            }
            .padding(.horizontal, 5)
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
                        weight: .bold
                    ))
                    .foregroundStyle(.white)


                // Personalized event icon


                Image(
                    systemName: appState.icon(for: event)
                )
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


        .accessibilityLabel(
            "\(event.title), \(event.start.formatted(date: .omitted, time: .shortened))"
        )


        .accessibilityAction(
            named: Text("Next instruction")
        ) {
            appState.swipeLeft()
        }


        .accessibilityAction(
            named: Text("Previous event")
        ) {
            appState.swipeRight()
        }


        .accessibilityAction(
            named: Text("Read instructions")
        ) {
            appState.speakCurrentPage()
        }


        .accessibilityAction(
            named: Text("Home")
        ) {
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


            VStack(spacing: 3) {


                Text("PAST EVENT")
                    .font(.system(
                        size: 12,
                        weight: .bold
                    ))
                    .foregroundStyle(.white)


                Text(event.start, style: .time)
                    .font(.system(
                        size: 18,
                        weight: .bold
                    ))
                    .foregroundStyle(.white)


                Image(
                    systemName: appState.icon(for: event)
                )
                .resizable()
                .scaledToFit()
                .frame(
                    width: geo.size.width * 0.65,
                    height: geo.size.height * 0.30
                )
                .foregroundStyle(.cyan)


                Text(short(event.title).uppercased())
                    .font(.system(
                        size: 26,
                        weight: .bold
                    ))
                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)


                // Confirm past event


                Button {


                    appState.confirmPastEvent()


                } label: {


                    HStack(spacing: 8) {


                        Image(
                            systemName: "checkmark.circle.fill"
                        )
                        .font(.system(size: 28))


                        Text("YES")
                            .font(.system(
                                size: 20,
                                weight: .bold
                            ))
                    }
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity)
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


        .accessibilityAction(
            named: Text("Older event")
        ) {
            appState.swipeRight()
        }


        .accessibilityAction(
            named: Text("Newer event")
        ) {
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


        .accessibilityAction(
            named: Text("Next")
        ) {
            appState.tapScreen()
        }


        .accessibilityAction(
            named: Text("Previous")
        ) {
            appState.swipeRight()
        }


        .accessibilityAction(
            named: Text("Read instruction")
        ) {
            appState.speakCurrentPage()
        }
    }
}


// MARK: - Navigation gestures


struct ClearCueGestures: ViewModifier {


    @EnvironmentObject var appState: AppState


    let allowTap: Bool
    let allowSpeech: Bool


    func body(content: Content) -> some View {


        if allowTap || allowSpeech {


            content
                .simultaneousGesture(swipeGesture)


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


        } else {


            content
                .simultaneousGesture(swipeGesture)
        }
    }


    private var swipeGesture: some Gesture {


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
    }
}


// MARK: - Preview


#Preview {


    ContentView()
        .environmentObject(AppState.shared)
}
