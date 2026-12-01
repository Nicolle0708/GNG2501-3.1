//
//  LocalParser.swift
//  ClearCue Watch App
//  Traitement local

import Foundation


private let rules: [([String], String)] = [
    (["quiz", "exam", "test", "examen"],
     "exclamationmark.triangle.fill"),


    (["submit", "homework", "assignment", "devoir"],
     "pencil.and.list.clipboard"),


    (["zoom", "teams", "meet"],
     "video.fill"),


    (["moodle", "brightspace", "open", "ouvrir"],
     "arrow.up.forward.app.fill"),


    (["laptop", "computer", "ordinateur"],
     "laptopcomputer"),


    (["tablet", "ipad", "tablette"],
     "ipad"),


    (["textbook", "book", "livre", "manuel"],
     "book.closed.fill"),


    (["notebook", "binder", "folder", "cahier"],
     "folder.fill"),


    (["calculator", "ti-84", "calculatrice"],
     "function"),


    (["bring", "pack", "apporter", "prendre"],
     "backpack.fill")
]


private let stopWords: Set<String> = [
    "bring", "your", "the", "a", "an",
    "to", "for", "my", "please", "pack",
    "apporter", "prendre", "le", "la",
    "les", "un", "une", "de", "des"
]


func short(_ text: String) -> String {
    let words = text.split(separator: " ").map(String.init)


    let filtered = words.filter {
        !stopWords.contains($0.lowercased())
    }


    let meaningful = filtered.isEmpty ? words : filtered


    return meaningful
        .prefix(3)
        .joined(separator: " ")
}


func localPages(_ event: EventPayload) -> [WatchPage] {


    var pages: [WatchPage] = []


    // Event announcement
    pages.append(
        WatchPage(
            displayedText: short(event.title),
            systemIcon: "calendar",
            spokenText: event.title
        )
    )


    // Event location
    if !event.location.isEmpty {
        pages.append(
            WatchPage(
                displayedText: short(event.location),
                systemIcon: "mappin",
                spokenText: "Go to \(event.location)."
            )
        )
    }


    // Separate the notes into instructions
    let notes = event.notes.replacingOccurrences(
        of: #"(?:\r?\n|\s*[•*]\s+|(?:^|\s)-\s+|(?:^|\s)\d+[.;)]\s+)"#,
        with: "\n",
        options: .regularExpression
    )


    for line in notes.components(separatedBy: .newlines) {


        let item = line.trimmingCharacters(
            in: .whitespacesAndNewlines
        )


        guard !item.isEmpty else { continue }


        var symbol = "checklist"


        outer: for rule in rules {
            for keyword in rule.0 {


                let pattern = "\\b" +
                    NSRegularExpression.escapedPattern(for: keyword) +
                    "\\b"


                if item.range(
                    of: pattern,
                    options: [.regularExpression, .caseInsensitive]
                ) != nil {
                    symbol = rule.1
                    break outer
                }
            }
        }


        pages.append(
            WatchPage(
                displayedText: short(item),
                systemIcon: symbol,
                spokenText: item
            )
        )
    }


    // Final confirmation page
    pages.append(
        WatchPage(
            displayedText: "Done",
            systemIcon: "checkmark.circle.fill",
            spokenText: "All instructions complete."
        )
    )


    return pages
}
