import Foundation


struct WatchPage: Codable, Hashable {
    let displayedText: String
    let systemIcon: String
    let spokenText: String
}


struct EventPayload: Codable {
    let title: String
    let location: String
    let start_time_iso: String
    let notes: String
}


struct SavedEvent: Codable, Identifiable {
    let id: String
    let title: String
    let start: Date
    let pages: [WatchPage]


    var mainIcon: String {


        let name = title.lowercased()


        if name.contains("math") ||
            name.contains("calculus") {
            return "function"
        }


        if name.contains("physics") ||
            name.contains("science") {
            return "atom"
        }


        if name.contains("english") ||
            name.contains("study") {
            return "book.fill"
        }


        if name.contains("lab") {
            return "flask.fill"
        }


        if name.contains("sport") ||
            name.contains("gym") {
            return "figure.run"
        }


        if name.contains("bus") {
            return "bus.fill"
        }


        if name.contains("doctor") {
            return "cross.case.fill"
        }


        return "calendar"
    }
}
