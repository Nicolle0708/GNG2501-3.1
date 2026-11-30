//  AppState.swift
//  ClearCue Watch App
//  Calendar, notifications, voice history and navigation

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
           let events = try? JSONDecoder().decode(
                [SavedEvent].self,
                from: data
           ) {


            history = events
        }


        removeOldEvents()
    }


    // MARK: - Today's events


    var todayEvents: [SavedEvent] {


        history.filter {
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


    // MARK: - Storage


    private func saveEvents() {


        if let data = try? JSONEncoder().encode(history) {


            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )
        }
    }


    func removeOldEvents() {


        let oldIDs = history.filter {
            !Calendar.current.isDateInToday($0.start)
        }
        .map(\.id)


        history.removeAll {
            !Calendar.current.isDateInToday($0.start)
        }


        let center = UNUserNotificationCenter.current()


        center.removePendingNotificationRequests(
            withIdentifiers: oldIDs
        )


        center.removeDeliveredNotifications(
            withIdentifiers: oldIDs
        )


        if let current = active,
           !Calendar.current.isDateInToday(current.start) {


            close()
        }


        if let preview = previewEvent,
           !Calendar.current.isDateInToday(preview.start) {


            previewEvent = nil
        }


        saveEvents()
    }


    private func save(_ event: SavedEvent) {


        history.removeAll {
            $0.id == event.id
        }


        history.append(event)


        saveEvents()
    }


    // MARK: - Open event


    func open(_ id: String) {


        removeOldEvents()


        guard let event = todayEvents.first(
            where: { $0.id == id }
        ) else {
            return
        }


        stopSpeaking()


        active = event
        previewEvent = nil
        pageIndex = 0


        playHaptic()
    }


    func close() {


        stopSpeaking()


        active = nil
        previewEvent = nil
        pageIndex = 0
    }


    // MARK: - Swipe right


    func swipeRight() {


        stopSpeaking()
        removeOldEvents()


        // When browsing past events


        if let preview = previewEvent {


            let candidates = pastEvents.filter {
                $0.start < preview.start ||
                ($0.start == preview.start &&
                 $0.id < preview.id)
            }


            if let previous = candidates.last {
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


        // Previous event


        let candidates = pastEvents.filter {
            $0.id != current.id &&
            (
                $0.start < current.start ||
                ($0.start == current.start &&
                 $0.id < current.id)
            )
        }


        if let previous = candidates.last {


            previewEvent = previous
            playHaptic()
        }
    }


    // MARK: - Swipe left


    func swipeLeft() {


        stopSpeaking()
        removeOldEvents()


        // Browse toward newer events


        if let preview = previewEvent {


            guard let current = active else {


                previewEvent = nil
                return
            }


            let candidates = pastEvents.filter {
                (
                    $0.start > preview.start ||
                    ($0.start == preview.start &&
                     $0.id > preview.id)
                ) &&
                (
                    $0.start < current.start ||
                    ($0.start == current.start &&
                     $0.id < current.id)
                )
            }


            if let newer = candidates.first {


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


        // Next instruction


        if pageIndex < event.pages.count {


            pageIndex += 1
            playHaptic()
        }
    }


    // MARK: - Confirm past event


    func confirmPastEvent() {


        guard let previous = previewEvent else {
            return
        }


        open(previous.id)
    }


    // MARK: - Tap


    func tapScreen() {


        // Past events require explicit confirmation


        guard previewEvent == nil else {
            return
        }


        guard let event = active else {
            return
        }


        if pageIndex == event.pages.count {


            close()


        } else {


            swipeLeft()
        }
    }


    // MARK: - Haptics


    func playHaptic() {


        if hapticsEnabled {


            WKInterfaceDevice.current().play(.click)
        }
    }


    // MARK: - Speech


    func stopSpeaking() {


        synthesizer.stopSpeaking(at: .immediate)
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


    func speakCurrentPage() {


        guard previewEvent == nil,
              let event = active else {
            return
        }


        if pageIndex == 0 {


            // Read the entire event


            let instructions = event.pages
                .filter {
                    $0.systemIcon != "checkmark.circle.fill"
                }
                .map(\.spokenText)
                .joined(separator: " ")


            speak(event.title + ". " + instructions)


        } else {


            let index = pageIndex - 1


            guard event.pages.indices.contains(index) else {
                return
            }


            speak(event.pages[index].spokenText)
        }
    }


    // MARK: - Convert event to pages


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


        // Keep all instructions.
        // Remove the parser's announcement page.


        var pages = Array(
            parsed.dropFirst().filter {
                $0.systemIcon != "checkmark.circle.fill"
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


    // MARK: - Notification permission


    func notificationPermission() async throws -> Bool {


        try await UNUserNotificationCenter.current()
            .requestAuthorization(
                options: [.alert, .sound, .badge]
            )
    }


    // MARK: - Schedule notification


    private func scheduleNotification(
        _ event: SavedEvent,
        delay: TimeInterval
    ) async throws {


        let content = UNMutableNotificationContent()


        content.title = event.title


        content.body = event.pages.first(
            where: {
                $0.systemIcon != "checkmark.circle.fill"
            }
        )?.displayedText.uppercased() ?? "Open ClearCue"


        content.sound = .default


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


    // MARK: - Calendar synchronization


    func syncCalendar(
        requestAccess: Bool = false
    ) async {


        guard !busy else { return }


        busy = true
        defer { busy = false }


        removeOldEvents()


        do {


            if requestAccess {


                let granted =
                    try await store.requestFullAccessToEvents()


                guard granted else {


                    status = "Calendar access denied"
                    return
                }


            } else {


                guard EKEventStore.authorizationStatus(
                    for: .event
                ) == .fullAccess else {


                    status = "Connect Calendar"
                    return
                }
            }


            status = "Syncing Calendar..."


            let now = Date()


            let today = Calendar.current.startOfDay(
                for: now
            )


            guard let tomorrow = Calendar.current.date(
                byAdding: .day,
                value: 1,
                to: today
            ) else {
                return
            }


            let predicate = store.predicateForEvents(
                withStart: today,
                end: tomorrow,
                calendars: nil
            )


            let events = store.events(
                matching: predicate
            )
            .filter {
                !$0.isAllDay &&
                Calendar.current.isDateInToday(
                    $0.startDate
                )
            }
            .sorted {
                $0.startDate < $1.startDate
            }


            let notificationGranted =
                try await notificationPermission()


            let center =
                UNUserNotificationCenter.current()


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


            // Replace today's Calendar data


            let previousIDs = history.filter {
                $0.id.hasPrefix(calendarPrefix)
            }
            .map(\.id)


            let importedIDs = Set(
                imported.map(\.id)
            )


            let deletedIDs = previousIDs.filter {
                !importedIDs.contains($0)
            }


            center.removePendingNotificationRequests(
                withIdentifiers: previousIDs
            )


            center.removeDeliveredNotifications(
                withIdentifiers: deletedIDs
            )


            history.removeAll {
                $0.id.hasPrefix(calendarPrefix)
            }


            history.append(contentsOf: imported)


            saveEvents()


            // Schedule future reminders


            if notificationGranted {


                for event in imported {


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
            }


            // Refresh currently opened event


            if let current = active,
               current.id.hasPrefix(calendarPrefix) {


                if let updated = imported.first(
                    where: { $0.id == current.id }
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


            if let preview = previewEvent,
               preview.id.hasPrefix(calendarPrefix) {


                previewEvent = imported.first {
                    $0.id == preview.id
                }
            }


            status = notificationGranted
                ? "\(imported.count) events synced"
                : "Synced — alerts disabled"


        } catch {


            status = error.localizedDescription
        }
    }


    // MARK: - Notification test


    func test(useAPI: Bool = false) async {


        guard !busy else { return }


        busy = true
        defer { busy = false }


        do {


            guard try await notificationPermission()
            else {
                status = "Notifications denied"
                return
            }


            let start = Date().addingTimeInterval(5)


            let payload = EventPayload(
                title: "Math class",
                location: "Room A204",
                start_time_iso: ISO8601DateFormatter()
                    .string(from: start),
                notes: "Bring math textbook\nBring calculator"
            )


            let event = try await makeEvent(
                payload: payload,
                id: "demo-" + UUID().uuidString,
                start: start,
                useAPI: useAPI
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


    // MARK: - Clear demo data


    func clearDemoEvents() {


        let ids = history.filter {
            $0.id.hasPrefix("demo-")
        }
        .map(\.id)


        history.removeAll {
            $0.id.hasPrefix("demo-")
        }


        let center = UNUserNotificationCenter.current()


        center.removePendingNotificationRequests(
            withIdentifiers: ids
        )


        center.removeDeliveredNotifications(
            withIdentifiers: ids
        )


        saveEvents()
        close()


        status = "Demo data cleared"
    }


    // MARK: - Generate demo history


    func createDemoHistory() async {


        guard !busy else { return }


        clearDemoEvents()


        let calendar = Calendar.current
        let now = Date()


        let demoData = [
            (
                "Physics",
                "Room B204",
                "Bring lab coat\nBring calculator"
            ),
            (
                "English",
                "Room A102",
                "Bring blue binder\nOpen textbook"
            ),
            (
                "Math class",
                "Room A204",
                "Bring math textbook\nBring calculator"
            )
        ]


        let midnight = calendar.startOfDay(for: now)


        let secondsToday = now.timeIntervalSince(midnight)


        guard secondsToday > 3 else {
            status = "Try again after midnight"
            return
        }


        let spacing = min(3600, secondsToday / 4)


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
