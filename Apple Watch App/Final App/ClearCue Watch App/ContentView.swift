import SwiftUI
import Combine


// MARK: - Main application view


struct ContentView: View {
    
    
    @EnvironmentObject var appState: AppState
    
    
    @Environment(\.scenePhase)
    private var scenePhase
    
    
    @State private var showSettings = false
    
    
    @State private var currentTime = Date()
    
    
    var body: some View {
        
        
        Group {
            
            
            if !appState.setupComplete {
                
                
                SetupView()
                
                
                    .environmentObject(appState)
                
                
            } else {
                
                
                normalInterface
                
                
                    .task {
                        
                        
                        await appState.syncCalendar()
                    }
                
                
                    .onChange(
                        of: scenePhase
                    ) { _, phase in
                        
                        
                        if phase == .active {
                            
                            
                            currentTime = Date()
                            
                            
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
                        
                        
                    ) { date in
                        
                        
                        currentTime = date
                        
                        
                        appState.removeOldEvents()
                    }
                
                
                    .sheet(
                        
                        
                        isPresented: $showSettings
                        
                        
                    ) {
                        
                        
                        SettingsView()
                        
                        
                            .environmentObject(appState)
                    }
            }
        }
        
        
        .frame(
            
            
            maxWidth: .infinity,
            
            
            maxHeight: .infinity
        )
        
        
        .background(Color.black)
    }
    
    
    // MARK: - Normal ClearCue interface
    
    
    private var normalInterface: some View {
        
        
        Group {
            
            
            if let preview = appState.previewEvent {
                
                
                PastEventView(
                    event: preview
                )
                
                
            } else if let event = appState.active {
                
                
                if appState.pageIndex == 0 {
                    
                    
                    EventMainView(
                        event: event
                    )
                    
                    
                } else {
                    
                    
                    let index =
                    appState.pageIndex - 1
                    
                    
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
    }
    
    
    // MARK: - Relevant event
    
    
    private var homeEvent: SavedEvent? {
        
        
        appState.todayEvents.last {
            
            
            $0.start <= currentTime
            
            
        } ?? appState.todayEvents.first {
            
            
            $0.start > currentTime
        }
    }
    
    
    private var upcomingEvent: SavedEvent? {
        
        
        appState.todayEvents.first {
            
            
            $0.start > currentTime
        }
    }
    
    // MARK: - Simplified home screen


    private var homeScreen: some View {


        GeometryReader { geo in


            VStack(spacing: 6) {


                // MARK: - Large calendar button


                Button {


                    if let event = homeEvent {


                        appState.open(event.id)
                    }


                } label: {


                    Image(systemName: "calendar")
                        .resizable()
                        .scaledToFit()
                        .frame(
                            width: geo.size.width * 0.75,
                            height: geo.size.height * 0.58
                        )
                        .foregroundStyle(
                            homeEvent == nil
                                ? Color.gray
                                : Color.cyan
                        )
                        .frame(
                            maxWidth: .infinity,
                            maxHeight: .infinity
                        )
                        .background(


                            RoundedRectangle(
                                cornerRadius: 28
                            )
                            .fill(
                                homeEvent == nil
                                    ? Color.white.opacity(0.10)
                                    : Color.white.opacity(0.18)
                            )
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(homeEvent == nil)
                .accessibilityLabel("Today's events")
                .accessibilityHint(
                    homeEvent == nil
                        ? "No events available today"
                        : "Open today's calendar event"
                )


                // MARK: - Bottom controls


                HStack(spacing: 0) {


                    // Calendar synchronization


                    Button {


                        Task {


                            await appState.syncCalendar(
                                requestAccess: true
                            )


                            currentTime = Date()
                        }


                    } label: {


                        if appState.busy {


                            ProgressView()
                                .scaleEffect(0.7)
                                .frame(
                                    width: 44,
                                    height: 44
                                )


                        } else {


                            Image(
                                systemName: "arrow.clockwise"
                            )
                            .font(
                                .system(
                                    size: 21,
                                    weight: .medium
                                )
                            )
                            .foregroundStyle(.cyan)
                            .frame(
                                width: 44,
                                height: 44
                            )
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(appState.busy)
                    .accessibilityLabel("Sync Calendar")


                    Spacer()


                    // Settings button


                    Button {


                        showSettings = true


                    } label: {


                        Image(
                            systemName: "gearshape.fill"
                        )
                        .font(
                            .system(
                                size: 21,
                                weight: .medium
                            )
                        )
                        .foregroundStyle(.white)
                        .frame(
                            width: 44,
                            height: 44
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Settings")
                }
                .frame(
                    width: geo.size.width * 0.89
                )
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
            .offset(y: 15)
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
                    
                    
                        .font(
                            
                            
                            .system(
                                
                                
                                size: 20,
                                
                                
                                weight: .bold
                            )
                        )
                    
                    
                        .foregroundStyle(.white)
                    
                    
                    // Personalized event icon
                    
                    
                    Image(
                        
                        
                        systemName:
                            appState.icon(for: event)
                    )
                    
                    
                    .resizable()
                    
                    
                    .scaledToFit()
                    
                    
                    .frame(
                        
                        
                        width: geo.size.width * 0.75,
                        
                        
                        height: geo.size.height * 0.48
                    )
                    
                    
                    .foregroundStyle(.cyan)
                    
                    
                    Text(
                        
                        
                        short(event.title).uppercased()
                    )
                    
                    
                    .font(
                        
                        
                        .system(
                            
                            
                            size: 30,
                            
                            
                            weight: .bold,
                            
                            
                            design: .rounded
                        )
                    )
                    
                    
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
            
            
            .accessibilityValue(
                
                
                event.start.formatted(
                    
                    
                    date: .omitted,
                    
                    
                    time: .shortened
                )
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
                    
                    
                        .font(
                            
                            
                            .system(
                                
                                
                                size: 12,
                                
                                
                                weight: .bold
                            )
                        )
                    
                    
                        .foregroundStyle(.white)
                    
                    
                    Text(event.start, style: .time)
                    
                    
                        .font(
                            
                            
                            .system(
                                
                                
                                size: 18,
                                
                                
                                weight: .bold
                            )
                        )
                    
                    
                        .foregroundStyle(.white)
                    
                    
                    Image(
                        
                        
                        systemName:
                            appState.icon(for: event)
                    )
                    
                    
                    .resizable()
                    
                    
                    .scaledToFit()
                    
                    
                    .frame(
                        
                        
                        width: geo.size.width * 0.65,
                        
                        
                        height: geo.size.height * 0.30
                    )
                    
                    
                    .foregroundStyle(.cyan)
                    
                    
                    Text(
                        
                        
                        short(event.title).uppercased()
                    )
                    
                    
                    .font(
                        
                        
                        .system(
                            
                            
                            size: 26,
                            
                            
                            weight: .bold
                        )
                    )
                    
                    
                    .foregroundStyle(
                        
                        
                        Color(hex: 0xEBF74A)
                    )
                    
                    
                    .multilineTextAlignment(.center)
                    
                    
                    .lineLimit(2)
                    
                    
                    .minimumScaleFactor(0.5)
                    
                    
                    // Confirm the selected event
                    
                    
                    Button {
                        
                        
                        appState.confirmPastEvent()
                        
                        
                    } label: {
                        
                        
                        HStack(spacing: 8) {
                            
                            
                            Image(
                                
                                
                                systemName:
                                    "checkmark.circle.fill"
                            )
                            
                            
                            .font(.system(size: 28))
                            
                            
                            Text("YES")
                            
                            
                                .font(
                                    
                                    
                                    .system(
                                        
                                        
                                        size: 20,
                                        
                                        
                                        weight: .bold
                                    )
                                )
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
            
            
            page.systemIcon ==
            "checkmark.circle.fill"
        }
        
        
        var body: some View {
            
            
            GeometryReader { geo in
                
                
                VStack(spacing: 6) {
                    
                    
                    Image(
                        
                        
                        systemName: page.systemIcon
                    )
                    
                    
                    .resizable()
                    
                    
                    .scaledToFit()
                    
                    
                    .frame(
                        
                        
                        width: geo.size.width * 0.75,
                        
                        
                        height: geo.size.height * 0.58
                    )
                    
                    
                    .foregroundStyle(
                        
                        
                        isDone
                        
                        
                        ? Color.green
                        
                        
                        : Color.cyan
                    )
                    
                    
                    Text(
                        
                        
                        page.displayedText.uppercased()
                    )
                    
                    
                    .font(
                        
                        
                        .system(
                            
                            
                            size: 30,
                            
                            
                            weight: .bold,
                            
                            
                            design: .rounded
                        )
                    )
                    
                    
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
                
                
                named: Text(
                    
                    
                    isDone
                    
                    
                    ? "Finish event"
                    
                    
                    : "Next instruction"
                )
                
                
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
    
    
    // MARK: - Gesture navigation
    
    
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
        
        
        // MARK: - Swipe detection
        
        
        private var swipeGesture: some Gesture {
            
            
            DragGesture(minimumDistance: 25)
            
            
                .onEnded { value in
                    
                    
                    let horizontal =
                    value.translation.width
                    
                    
                    let vertical =
                    value.translation.height
                    
                    
                    guard abs(horizontal) >
                            
                            
                            abs(vertical) * 1.3
                            
                            
                            else {
                        
                        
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
}

// MARK: - Xcode preview


#Preview {
    ContentView()
        .environmentObject(AppState.shared)
}
