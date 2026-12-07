import Foundation
import Combine
import EventKit
import UserNotifications
import AVFoundation
import WatchKit


@MainActor
final class AppState: ObservableObject {


    static let shared = AppState()


    // MARK: - Application state


    @Published var active: SavedEvent?
    @Published var previewEvent: SavedEvent?
    @Published var pageIndex = 0


    @Published var history: [SavedEvent] = []
    @Published var status = "Ready"
    @Published var busy = false


    private var returnEventIDs: [String] = []


    // MARK: - Calendar selection


    @Published var availableCalendars: [CalendarChoice] = []


    @Published private(set) var selectedCalendarIDs:
        Set<String> = []


    @Published private(set) var setupComplete = false


    // MARK: - Icon preferences


    @Published var customIcons: [String: String] = [:] {
        didSet {
            UserDefaults.standard.set(
                customIcons,
                forKey: "ClearCue.customIcons"
            )
        }
    }


    @Published var customActivityTitles: [String] = [] {
        didSet {
            UserDefaults.standard.set(
                customActivityTitles,
                forKey: "ClearCue.customActivityTitles"
            )
        }
    }


    // MARK: - Voice and notification preferences


    @Published var speechRate: Double = 0.42 {
        didSet {
            UserDefaults.standard.set(
                speechRate,
                forKey: "speechRate"
            )
        }
    }


    @Published var voiceLanguage = "en-CA" {
        didSet {
            UserDefaults.standard.set(
                voiceLanguage,
                forKey: "voiceLanguage"
            )
        }
    }


    @Published var reminderMinutes = 5 {
        didSet {
            UserDefaults.standard.set(
                reminderMinutes,
                forKey: "reminderMinutes"
            )
        }
    }


    @Published var hapticsEnabled = true {
        didSet {
            UserDefaults.standard.set(
                hapticsEnabled,
                forKey: "hapticsEnabled"
            )
        }
    }


    // MARK: - Services


    private let store = EKEventStore()


    private let synthesizer = AVSpeechSynthesizer()


    private let storageKey = "ClearCue.final.events"


    private let calendarPrefix = "calendar-"


    // MARK: - Initialization


    init() {


        let defaults = UserDefaults.standard


        defaults.register(defaults: [
            "speechRate": 0.42,
            "voiceLanguage": "en-CA",
            "reminderMinutes": 5,
            "hapticsEnabled": true
        ])


        customIcons = defaults.dictionary(
            forKey: "ClearCue.customIcons"
        ) as? [String: String] ?? [:]


        customActivityTitles = defaults.stringArray(
            forKey: "ClearCue.customActivityTitles"
        ) ?? []


        selectedCalendarIDs = Set(
            defaults.stringArray(
                forKey: "ClearCue.selectedCalendars"
            ) ?? []
        )


        setupComplete = defaults.bool(
            forKey: "ClearCue.setupComplete"
        )


        speechRate = defaults.double(
            forKey: "speechRate"
        )


        voiceLanguage = defaults.string(
            forKey: "voiceLanguage"
        ) ?? "en-CA"


        reminderMinutes = defaults.integer(
            forKey: "reminderMinutes"
        )


        hapticsEnabled = defaults.bool(
            forKey: "hapticsEnabled"
        )


        if let data = defaults.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(
                [SavedEvent].self,
                from: data
           ) {


            history = saved
        }


        removeOldEvents()
    }


    // MARK: - Events for today


    var todayEvents: [SavedEvent] {


        history
            .filter {
                Calendar.current.isDateInToday($0.start)
            }
            .sorted {
                if $0.start == $1.start {
                    return $0.id < $1.id
                }


                return $0.start < $1.start
            }
    }


    var pastEvents: [SavedEvent] {


        todayEvents.filter {
            $0.start <= Date()
        }
    }


    var latestPastEvent: SavedEvent? {


        pastEvents.last
    }


    var nextEvent: SavedEvent? {


        todayEvents.first {
            $0.start > Date()
        }
    }


    // MARK: - Local storage


    private func saveEvents() {


        if let data = try? JSONEncoder().encode(history) {


            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )
        }
    }


    private func save(_ event: SavedEvent) {


        history.removeAll {
            $0.id == event.id
        }


        history.append(event)


        saveEvents()
    }


    // MARK: - Daily cleanup


    func removeOldEvents() {


        let midnight = Calendar.current.startOfDay(
            for: Date()
        )


        let oldIDs = history
            .filter {
                $0.start < midnight
            }
            .map(\.id)


        if !oldIDs.isEmpty {


            history.removeAll {
                $0.start < midnight
            }


            let center =
                UNUserNotificationCenter.current()


            center.removePendingNotificationRequests(
                withIdentifiers: oldIDs
            )


            center.removeDeliveredNotifications(
                withIdentifiers: oldIDs
            )


            saveEvents()
        }


        let validIDs = Set(history.map(\.id))


        returnEventIDs.removeAll {
            !validIDs.contains($0)
        }


        if let current = active,
           current.start < midnight {


            close()
        }


        if let preview = previewEvent,
           preview.start < midnight {


            previewEvent = nil
        }
    }


    // MARK: - Icon customization


    private func activityKey(
        _ title: String
    ) -> String {


        title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        .lowercased()
    }


    func icon(for event: SavedEvent) -> String {


        customIcons[activityKey(event.title)]
            ?? event.mainIcon
    }


    func setIcon(
        _ symbol: String,
        for title: String
    ) {


        guard !activityKey(title).isEmpty else {
            return
        }


        customIcons[activityKey(title)] = symbol


        addActivity(title)
    }


    func resetIcon(for title: String) {


        customIcons.removeValue(
            forKey: activityKey(title)
        )
    }


    func deleteActivity(_ title: String) {


        let key = activityKey(title)


        customIcons.removeValue(forKey: key)


        customActivityTitles.removeAll {


            activityKey($0) == key
        }


        status = "Customization removed"
    }


    func addActivity(_ title: String) {


        let cleaned = title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )


        guard !cleaned.isEmpty else {
            return
        }


        let key = activityKey(cleaned)


        guard !customActivityTitles.contains(
            where: {
                activityKey($0) == key
            }
        ) else {
            return
        }


        customActivityTitles.append(cleaned)
    }


    var activityTitles: [String] {


        let titles = customActivityTitles +
            history
                .filter {
                    !$0.id.hasPrefix("demo-")
                }
                .map(\.title)


        var seen = Set<String>()


        return titles


            .filter {
                seen.insert(
                    activityKey($0)
                ).inserted
            }


            .sorted {
                $0.localizedCaseInsensitiveCompare($1)
                    == .orderedAscending
            }
    }


    func iconForTitle(_ title: String) -> String {


        if let custom = customIcons[
            activityKey(title)
        ] {


            return custom
        }


        let example = SavedEvent(
            id: "preview",
            title: title,
            start: Date(),
            pages: []
        )


        return example.mainIcon
    }


    // MARK: - Open an event


    func open(_ id: String) {


        removeOldEvents()


        guard let event = history.first(
            where: {
                $0.id == id
            }
        ) else {


            status = "Event unavailable"


            return
        }


        stopSpeaking()


        returnEventIDs.removeAll()


        active = event
        previewEvent = nil
        pageIndex = 0


        playHaptic()
    }


    // MARK: - Close event


    func close() {


        stopSpeaking()


        returnEventIDs.removeAll()


        active = nil
        previewEvent = nil
        pageIndex = 0
    }


    // MARK: - Compare event order


    private func isOlder(
        _ first: SavedEvent,
        than second: SavedEvent
    ) -> Bool {


        if first.start == second.start {


            return first.id < second.id
        }


        return first.start < second.start
    }


    // MARK: - Swipe right


    func swipeRight() {


        stopSpeaking()


        removeOldEvents()


        // Browse older event previews


        if let preview = previewEvent {


            if let previous = pastEvents.last(
                where: {
                    isOlder($0, than: preview)
                }
            ) {


                previewEvent = previous


                playHaptic()
            }


            return
        }


        guard let current = active else {
            return
        }


        // Previous instruction


        if pageIndex > 0 {


            pageIndex -= 1


            playHaptic()


            return
        }


        // Previous calendar event


        if let previous = pastEvents.last(
            where: {
                isOlder($0, than: current)
            }
        ) {


            previewEvent = previous


            playHaptic()
        }
    }


    // MARK: - Swipe left


    func swipeLeft() {


        stopSpeaking()


        removeOldEvents()


        // Browse newer previews


        if let preview = previewEvent {


            guard let current = active else {


                previewEvent = nil


                return
            }


            if let newer = pastEvents.first(
                where: {
                    isOlder(preview, than: $0) &&
                    isOlder($0, than: current)
                }
            ) {


                previewEvent = newer


            } else {


                previewEvent = nil
                pageIndex = 0
            }


            playHaptic()


            return
        }


        guard let event = active else {
            return
        }


        // Finish the event from DONE


        if pageIndex == event.pages.count {


            finishEvent()


            return
        }


        // Next instruction


        if pageIndex < event.pages.count {


            pageIndex += 1


            playHaptic()
        }
    }


    // MARK: - Confirm previous event


    func confirmPastEvent() {


        guard let previous = previewEvent,
              let current = active else {


            return
        }


        stopSpeaking()


        returnEventIDs.append(current.id)


        active = previous
        previewEvent = nil
        pageIndex = 0


        playHaptic()
    }


    // MARK: - Finish and return


    func finishEvent() {


        stopSpeaking()


        removeOldEvents()


        while let previousID =
            returnEventIDs.popLast() {


            if let previous = history.first(
                where: {
                    $0.id == previousID
                }
            ) {


                active = previous
                previewEvent = nil
                pageIndex = 0


                playHaptic()


                return
            }
        }


        close()
    }


    // MARK: - Tap navigation


    func tapScreen() {


        guard previewEvent == nil,
              active != nil else {


            return
        }


        swipeLeft()
    }


    // MARK: - Haptic feedback


    func playHaptic() {


        if hapticsEnabled {


            WKInterfaceDevice.current()
                .play(.click)
        }
    }


    // MARK: - Voice synthesis


    func stopSpeaking() {


        synthesizer.stopSpeaking(
            at: .immediate
        )
    }


    func speak(_ text: String) {


        stopSpeaking()


        let utterance = AVSpeechUtterance(
            string: text
        )


        utterance.voice = AVSpeechSynthesisVoice(
            language: voiceLanguage
        )


        utterance.rate = Float(speechRate)


        synthesizer.speak(utterance)
    }


    // MARK: - Read current page


    func speakCurrentPage() {


        guard previewEvent == nil,
              let event = active else {


            return
        }


        if pageIndex == 0 {


            let instructions = event.pages


                .filter {
                    $0.systemIcon !=
                    "checkmark.circle.fill"
                }


                .map(\.spokenText)


                .joined(separator: " ")


            speak(
                event.title + ". " + instructions
            )


        } else {


            let index = pageIndex - 1


            if event.pages.indices.contains(index) {


                speak(
                    event.pages[index].spokenText
                )
            }
        }
    }


    // MARK: - Instruction processing


    private func makeEvent(
        payload: EventPayload,
        id: String,
        start: Date,
        useAPI: Bool = false
    ) async throws -> SavedEvent {


        let parsed: [WatchPage]


        if useAPI {


            parsed = try await APIService.parseEvent(
                payload
            )


        } else {


            parsed = localPages(payload)
        }


        var pages = Array(


            parsed.dropFirst().filter {


                $0.systemIcon !=
                "checkmark.circle.fill"
            }
        )


        pages.append(


            WatchPage(


                displayedText: "Done",


                systemIcon: "checkmark.circle.fill",


                spokenText: voiceLanguage == "fr-CA"


                    ? "Toutes les instructions sont terminées."


                    : "All instructions complete."
            )
        )


        return SavedEvent(
            id: id,
            title: payload.title,
            start: start,
            pages: pages
        )
    }


    // MARK: - Notification authorization


    func notificationPermission() async throws -> Bool {


        try await UNUserNotificationCenter.current()
            .requestAuthorization(
                options: [.alert, .sound, .badge]
            )
    }


    func notificationsAreEnabled() async -> Bool {


        let settings =
            await UNUserNotificationCenter.current()
                .notificationSettings()


        return settings.authorizationStatus == .authorized ||
            settings.authorizationStatus == .provisional
    }


    // MARK: - Native notification


    private func scheduleNotification(
        _ event: SavedEvent,
        delay: TimeInterval
    ) async throws {


        let content = UNMutableNotificationContent()


        content.title = event.title


        content.body = event.pages.first(
            where: {
                $0.systemIcon !=
                "checkmark.circle.fill"
            }
        )?.displayedText.uppercased()
            ?? "Open ClearCue"


        content.sound = .default


        // The system uses the official AppIcon.
        // No image attachment is added.


        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(1, delay),
            repeats: false
        )


        let request = UNNotificationRequest(
            identifier: event.id,
            content: content,
            trigger: trigger
        )


        try await UNUserNotificationCenter.current()
            .add(request)
    }


    // MARK: - Load available calendars


    func loadCalendars(
        requestAccess: Bool = false
    ) async -> Bool {


        do {


            if requestAccess {


                let granted =
                    try await store.requestFullAccessToEvents()


                guard granted else {


                    availableCalendars = []
                    status = "Calendar access denied"


                    return false
                }


            } else {


                guard EKEventStore.authorizationStatus(
                    for: .event
                ) == .fullAccess else {


                    availableCalendars = []
                    status = "Connect Calendar"


                    return false
                }
            }


            availableCalendars = store.calendars(
                for: .event
            )


            .map {


                CalendarChoice(
                    id: $0.calendarIdentifier,
                    title: $0.title,
                    account: $0.source.title
                )
            }


            .sorted {


                $0.title.localizedCaseInsensitiveCompare(
                    $1.title
                ) == .orderedAscending
            }


            status = availableCalendars.isEmpty


                ? "No calendars available"


                : "Calendar connected"


            return true


        } catch {


            availableCalendars = []
            status = error.localizedDescription


            return false
        }
    }


    // MARK: - Save calendar selection


    func setCalendarSelection(
        _ ids: Set<String>
    ) {


        selectedCalendarIDs = ids


        UserDefaults.standard.set(
            Array(ids),
            forKey: "ClearCue.selectedCalendars"
        )
    }


    // MARK: - First-time setup


    func completeSetup() {


        setupComplete = true


        UserDefaults.standard.set(
            true,
            forKey: "ClearCue.setupComplete"
        )
    }


    func restartSetup() {


        close()


        setupComplete = false


        UserDefaults.standard.set(
            false,
            forKey: "ClearCue.setupComplete"
        )
    }


    // MARK: - Remove imported calendar data


    private func clearImportedEvents() {


        let ids = history


            .filter {
                $0.id.hasPrefix(calendarPrefix)
            }


            .map(\.id)


        let center =
            UNUserNotificationCenter.current()


        center.removePendingNotificationRequests(
            withIdentifiers: ids
        )


        center.removeDeliveredNotifications(
            withIdentifiers: ids
        )


        history.removeAll {
            $0.id.hasPrefix(calendarPrefix)
        }


        if let current = active,
           current.id.hasPrefix(calendarPrefix) {


            close()
        }


        previewEvent = nil


        saveEvents()
    }


    // MARK: - Synchronize Apple Calendar


    func syncCalendar(
        requestAccess: Bool = false
    ) async {


        guard !busy else {
            return
        }


        busy = true


        defer {
            busy = false
        }


        removeOldEvents()


        guard await loadCalendars(
            requestAccess: requestAccess
        ) else {


            if EKEventStore.authorizationStatus(
                for: .event
            ) == .denied ||


                EKEventStore.authorizationStatus(
                    for: .event
                ) == .restricted {


                clearImportedEvents()
            }


            return
        }


        status = "Syncing Calendar..."


        let calendar = Calendar.current


        let today = calendar.startOfDay(
            for: Date()
        )


        guard let end = calendar.date(
            byAdding: .day,
            value: 7,
            to: today
        ) else {


            status = "Calendar date error"


            return
        }


        // Import only selected calendars


        let selected = store.calendars(
            for: .event
        )


        .filter {


            selectedCalendarIDs.contains(
                $0.calendarIdentifier
            )
        }


        guard !selected.isEmpty else {


            clearImportedEvents()


            status = "Select calendars in Settings"


            return
        }


        let predicate = store.predicateForEvents(
            withStart: today,
            end: end,
            calendars: selected
        )


        let events = store.events(
            matching: predicate
        )


        .filter {


            !$0.isAllDay &&
            $0.startDate >= today &&
            $0.startDate < end
        }


        .sorted {


            $0.startDate < $1.startDate
        }


        do {


            let alertsEnabled =
                await notificationsAreEnabled()


            var imported: [SavedEvent] = []


            for event in events {


                guard let start = event.startDate else {


                    continue
                }


                let payload = EventPayload(


                    title: event.title ?? "Event",


                    location: event.location ?? "",


                    start_time_iso: ISO8601DateFormatter()
                        .string(from: start),


                    notes: event.notes ?? ""
                )


                let id = calendarPrefix +


                    (event.eventIdentifier ??
                     UUID().uuidString) +


                    "-" +


                    String(start.timeIntervalSince1970)


                let saved = try await makeEvent(
                    payload: payload,
                    id: id,
                    start: start
                )


                imported.append(saved)
            }


            // Remove duplicate imported events


            var seen = Set<String>()


            imported = imported.filter {


                seen.insert($0.id).inserted
            }


            let center =
                UNUserNotificationCenter.current()


            let previousIDs = history


                .filter {
                    $0.id.hasPrefix(calendarPrefix)
                }


                .map(\.id)


            let newIDs = Set(imported.map(\.id))


            // Remove reminders for deleted events


            let removedIDs = previousIDs.filter {


                !newIDs.contains($0)
            }


            center.removePendingNotificationRequests(
                withIdentifiers: removedIDs
            )


            center.removeDeliveredNotifications(
                withIdentifiers: removedIDs
            )


            // Update local events


            history.removeAll {


                $0.id.hasPrefix(calendarPrefix)
            }


            history.append(contentsOf: imported)


            saveEvents()


            // Schedule upcoming reminders


            if alertsEnabled {


                let delivered =
                    await center.deliveredNotifications()


                let deliveredIDs = Set(
                    delivered.map {
                        $0.request.identifier
                    }
                )


                let upcoming = imported.filter {


                    $0.start.addingTimeInterval(
                        -Double(reminderMinutes * 60)
                    ) > Date() &&


                    !deliveredIDs.contains($0.id)
                }


                let scheduledEvents =
                    Array(upcoming.prefix(50))


                let scheduledIDs = Set(
                    scheduledEvents.map(\.id)
                )


                let pending =
                    await center.pendingNotificationRequests()


                let obsoleteIDs = pending


                    .filter {


                        $0.identifier.hasPrefix(
                            calendarPrefix
                        ) &&


                        !scheduledIDs.contains(
                            $0.identifier
                        )
                    }


                    .map(\.identifier)


                center.removePendingNotificationRequests(
                    withIdentifiers: obsoleteIDs
                )


                for event in scheduledEvents {


                    let reminderDate =
                        event.start.addingTimeInterval(
                            -Double(reminderMinutes * 60)
                        )


                    let delay =
                        reminderDate.timeIntervalSinceNow


                    if delay > 0 {


                        try await scheduleNotification(
                            event,
                            delay: delay
                        )
                    }
                }


            } else {


                center.removePendingNotificationRequests(
                    withIdentifiers: previousIDs +
                        imported.map(\.id)
                )
            }


            // Refresh currently active event


            if let current = active,
               current.id.hasPrefix(calendarPrefix) {


                if let updated = imported.first(
                    where: {
                        $0.id == current.id
                    }
                ) {


                    active = updated


                    pageIndex = min(
                        pageIndex,
                        updated.pages.count
                    )


                } else {


                    close()
                }
            }


            // Refresh previous event preview


            if let preview = previewEvent,
               preview.id.hasPrefix(calendarPrefix) {


                previewEvent = imported.first {


                    $0.id == preview.id
                }
            }


            let validIDs = Set(history.map(\.id))


            returnEventIDs.removeAll {


                !validIDs.contains($0)
            }


            status = alertsEnabled


                ? "\(imported.count) events synced"


                : "Synced - alerts disabled"


        } catch {


            status = error.localizedDescription
        }
    }


    // MARK: - Setup notification test


    func testSetupNotification() async {


        do {


            guard try await notificationPermission()
            else {


                status = "Notifications denied"


                return
            }


            let content = UNMutableNotificationContent()


            content.title = "ClearCue"


            content.body = "Your test notification works."


            content.sound = .default


            let request = UNNotificationRequest(


                identifier: "setup-test",


                content: content,


                trigger: UNTimeIntervalNotificationTrigger(


                    timeInterval: 5,


                    repeats: false
                )
            )


            try await UNUserNotificationCenter.current()
                .add(request)


            status = "Test alert in 5 seconds"


        } catch {


            status = error.localizedDescription
        }
    }


    // MARK: - Developer notification test


    func test(useAPI: Bool = false) async {


        guard !busy else {
            return
        }


        busy = true


        defer {
            busy = false
        }


        do {


            guard try await notificationPermission()
            else {


                status = "Notifications denied"


                return
            }


            let start =
                Date().addingTimeInterval(300)


            let payload = EventPayload(


                title: "Math class",


                location: "Room A204",


                start_time_iso: ISO8601DateFormatter()
                    .string(from: start),


                notes: """
                Bring your blue binder
                Open textbook to page 144
                Complete exercises 1 to 4
                Bring calculator
                """
            )


            if useAPI {


                status = "Contacting Python API..."
            }


            let parsed = try await makeEvent(


                payload: payload,


                id: "demo-" + UUID().uuidString,


                start: start,


                useAPI: useAPI
            )


            let event = SavedEvent(


                id: parsed.id,


                title: parsed.title,


                start: Date().addingTimeInterval(5),


                pages: parsed.pages
            )


            save(event)


            try await scheduleNotification(
                event,
                delay: 5
            )


            status = "Alert in 5 seconds"


        } catch {


            status = error.localizedDescription
        }
    }


    // MARK: - Clear demonstration data


    func clearDemoEvents() {


        let ids = history


            .filter {
                $0.id.hasPrefix("demo-")
            }


            .map(\.id)


        history.removeAll {


            $0.id.hasPrefix("demo-")
        }


        let center =
            UNUserNotificationCenter.current()


        center.removePendingNotificationRequests(
            withIdentifiers: ids
        )


        center.removeDeliveredNotifications(
            withIdentifiers: ids
        )


        if let current = active,
           current.id.hasPrefix("demo-") {


            close()
        }


        if let preview = previewEvent,
           preview.id.hasPrefix("demo-") {


            previewEvent = nil
        }


        saveEvents()


        status = "Demo data cleared"
    }


    // MARK: - Create demonstration history


    func createDemoHistory() async {


        guard !busy else {
            return
        }


        busy = true


        defer {
            busy = false
        }


        clearDemoEvents()


        let now = Date()


        let midnight = Calendar.current.startOfDay(
            for: now
        )


        let secondsToday =
            now.timeIntervalSince(midnight)


        guard secondsToday > 3 else {


            status = "Try again after midnight"


            return
        }


        let spacing = min(
            3600,
            secondsToday / 4
        )


        let demoData = [


            (
                "Physics",
                "Room B204",
                "Bring lab coat\nBring calculator"
            ),


            (
                "English",
                "Room A102",
                "Bring blue binder\nOpen book to page 42"
            ),


            (
                "Math class",
                "Room A204",
                "Open textbook to page 144\nComplete exercises 1 to 4"
            )
        ]


        for (index, demo) in demoData.enumerated() {


            let start = now.addingTimeInterval(
                -Double(3 - index) * spacing
            )


            let payload = EventPayload(


                title: demo.0,


                location: demo.1,


                start_time_iso: ISO8601DateFormatter()
                    .string(from: start),


                notes: demo.2
            )


            if let event = try? await makeEvent(


                payload: payload,


                id: "demo-history-\(index)",


                start: start
            ) {


                save(event)
            }
        }


        open("demo-history-2")


        status = "Demo history ready"
    }
}
