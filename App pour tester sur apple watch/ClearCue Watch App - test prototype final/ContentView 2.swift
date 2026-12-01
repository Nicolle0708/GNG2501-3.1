//
//  ContentView 2.swift
//  ClearCue
//
//  Created by Eduardo Hernandez Aguirre on 2026-11-30.
//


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


        VStack(spacing: 5) {


            Spacer(minLength: 0)


            Image("ClearCueLogo")
                .resizable()
                .scaledToFit()
                .frame(height: 65)
                .accessibilityLabel("ClearCue")


            Text("ClearCue")
                .font(.system(
                    size: 25,
                    weight: .bold,
                    design: .rounded
                ))
                .foregroundStyle(Color(hex: 0xEBF74A))


            Button {
                if let event = appState.latestPastEvent {
                    appState.open(event.id)
                }
            } label: {


                VStack(spacing: 4) {


                    Image(systemName: "calendar")
                        .font(.system(size: 30))
                        .foregroundStyle(.cyan)


                    Text("Today's events")
                        .font(.system(
                            size: 17,
                            weight: .bold
                        ))
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
            }
            .disabled(appState.latestPastEvent == nil)


            if let next = appState.nextEvent {


                Text("Next: \(short(next.title))")
                    .font(.caption)
                    .lineLimit(1)


                Text(next.start, style: .time)
                    .font(.caption2)


            } else if appState.latestPastEvent == nil {


                Text("No events yet")
                    .font(.caption)
            }


            Spacer(minLength: 0)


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


                Image(systemName: appState.icon(for: event))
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
                    .foregroundStyle(Color(hex: 0xEBF74A))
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


            VStack(spacing: 4) {


                Text("PAST EVENT")
                    .font(.system(
                        size: 12,
                        weight: .semibold
                    ))


                Text(event.start, style: .time)
                    .font(.system(
                        size: 18,
                        weight: .bold
                    ))


                Image(systemName: appState.icon(for: event))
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
                        weight: .bold
                    ))
                    .foregroundStyle(Color(hex: 0xEBF74A))
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                    .multilineTextAlignment(.center)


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
                }
                .accessibilityLabel("Open \(event.title)")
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


// MARK: - Navigation gestures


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


#Preview {
    ContentView()
        .environmentObject(AppState.shared)
}