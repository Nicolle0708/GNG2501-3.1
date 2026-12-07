import Foundation


// MARK: - Instruction icon rules


private let instructionRules: [([String], String)] = [


    (
        ["quiz", "exam", "test", "examen"],
        "checklist"
    ),


    (
        ["submit", "assignment", "homework",
         "devoir", "remettre"],
        "pencil.and.list.clipboard"
    ),


    (
        ["zoom", "teams", "videoconference"],
        "video.fill"
    ),


    (
        ["brightspace", "moodle", "canvas"],
        "arrow.up.forward.app.fill"
    ),


    (
        ["room", "classroom", "local", "salle"],
        "mappin"
    ),


    (
        ["bus", "autobus"],
        "bus.fill"
    ),


    (
        ["calculator", "calculatrice", "ti-84"],
        "function"
    ),


    (
        ["laptop", "computer", "ordinateur"],
        "laptopcomputer"
    ),


    (
        ["tablet", "ipad", "tablette"],
        "ipad"
    ),


    (
        ["textbook", "book", "manuel", "livre"],
        "book.closed.fill"
    ),


    (
        ["notebook", "binder", "folder",
         "cahier", "cartable"],
        "folder.fill"
    ),


    (
        ["lab coat", "gloves", "safety goggles",
         "sarrau", "gants", "lunettes"],
        "flask.fill"
    ),


    (
        ["teacher", "professor", "professeur"],
        "person.fill"
    ),


    (
        ["exercise", "exercises",
         "exercice", "exercices"],
        "pencil"
    ),


    (
        ["bring", "pack", "apporter"],
        "backpack.fill"
    )
]


// MARK: - Removable words


private let stopWords: Set<String> = [


    "your", "the", "a", "an", "my",


    "please", "bring", "pack",


    "le", "la", "les", "un", "une",


    "mon", "ma", "mes", "apporter"
]


// MARK: - Short event titles


func short(_ text: String) -> String {


    let words = text.split(
        whereSeparator: \.isWhitespace
    ).map(String.init)


    let filtered = words.filter {


        !stopWords.contains(
            $0.lowercased()
        )
    }


    return (
        filtered.isEmpty
        ? words
        : filtered
    )


    .prefix(3)


    .joined(separator: " ")
}


// MARK: - Regular expression helper


private func captures(
    _ pattern: String,
    in text: String
) -> [String]? {


    guard let regex = try? NSRegularExpression(


        pattern: pattern,


        options: [.caseInsensitive]


    ) else {


        return nil
    }


    let range = NSRange(
        text.startIndex..<text.endIndex,
        in: text
    )


    guard let result = regex.firstMatch(


        in: text,


        options: [],


        range: range


    ) else {


        return nil
    }


    return (0..<result.numberOfRanges).map { index in


        guard let range = Range(


            result.range(at: index),


            in: text


        ) else {


            return ""
        }


        return String(text[range])
    }
}


// MARK: - Keyword matching


private func containsKeyword(
    _ keyword: String,
    in text: String
) -> Bool {


    let escaped =
        NSRegularExpression.escapedPattern(
            for: keyword
        )


    return captures(


        "\\b" + escaped + "\\b",


        in: text


    ) != nil
}


// MARK: - Identify instruction icon


private func instructionIcon(
    _ text: String
) -> String {


    for rule in instructionRules {


        for keyword in rule.0 {


            if containsKeyword(
                keyword,
                in: text
            ) {


                return rule.1
            }
        }
    }


    return "checklist"
}


// MARK: - Build an instruction page


private func makePage(
    _ text: String,
    icon: String,
    original: String
) -> WatchPage {


    WatchPage(


        displayedText: text,


        systemIcon: icon,


        spokenText: original
    )
}


// MARK: - Complex instruction fallback


private func detailsPage(
    _ original: String
) -> WatchPage {


    makePage(


        "Read details",


        icon: "speaker.wave.2.fill",


        original: original
    )
}


// MARK: - Process individual instructions


func parseInstruction(
    _ original: String
) -> WatchPage {


    let text = original.trimmingCharacters(
        in: .whitespacesAndNewlines
    )


    let icon = instructionIcon(text)


    let words = text.split(
        whereSeparator: \.isWhitespace
    ).map(String.init)


    // Remove terminal punctuation for matching only.
    // Keep the complete original for voice playback.


    let cleaned = text.replacingOccurrences(
        of: #"[.!?]+$"#,
        with: "",
        options: .regularExpression
    )


    // 1. Negation, alternatives and conditions


    if captures(


        #"\b(?:not|never|don['’]t|without|except|or|unless|if|pas|jamais|sans|sauf|ou|si)\b"#,


        in: cleaned


    ) != nil {


        if words.count <= 3 {


            return makePage(


                text,


                icon: icon,


                original: text
            )
        }


        return detailsPage(text)
    }


    // 2. Multiple actions or additional conditions


    if captures(


        #"\b(?:and|then|before|after|et|puis|avant|après)\b|[;]"#,


        in: cleaned


    ) != nil && words.count > 3 {


        return detailsPage(text)
    }


    // 3. Book page or page range


    if let match = captures(


        #"^(?:(?:open|read|ouvrir|lire)\s+)?(?:(?:your|the|le|la|ton|votre)\s+)?(?:(?:math\s+)?(?:textbook|book|manuel|livre)\s+(?:(?:to|at|on|à|a)\s+)?)?(?:pages?|p\.?)\s*(\d+)(?:\s*(?:to|à|[-–])\s*(\d+))?$"#,


        in: cleaned
    ) {


        let range = match[2].isEmpty


            ? match[1]


            : match[1] + "–" + match[2]


        let label = match[2].isEmpty


            ? "Book P.\(range)"


            : "Book PP.\(range)"


        return makePage(


            label,


            icon: "book.closed.fill",


            original: text
        )
    }


    // 4. Exercise numbers and ranges


    if let match = captures(


        #"^(?:(complete|do|solve|submit|faire|compléter|remettre)\s+)?(?:(?:the|les)\s+)?(?:exercises?|exercices?|questions?|problems?)\s*(\d+)(?:\s*(?:to|à|[-–])\s*(\d+))?$"#,


        in: cleaned
    ) {


        let action = match[1].lowercased()


        let range = match[3].isEmpty


            ? match[2]


            : match[2] + "–" + match[3]


        let label =


            action == "submit" ||
            action == "remettre"


            ? "Submit exercises \(range)"


            : "Exercises \(range)"


        return makePage(


            label,


            icon: "pencil",


            original: text
        )
    }


    // 5. Classroom numbers


    if let match = captures(


        #"^(?:(?:go to|aller au|aller à la)\s+)?(?:room|classroom|local|salle)\s*(?:number\s*|no\.?\s*|#\s*)?([A-Z]{0,4}[- ]?\d+[A-Z]?)$"#,


        in: cleaned
    ) {


        return makePage(


            "Room \(match[1].uppercased())",


            icon: "mappin",


            original: text
        )
    }


    // 6. Bus numbers


    if let match = captures(


        #"^(?:(?:take|prendre)\s+)?(?:(?:the|le)\s+)?(?:bus|autobus)\s*(?:number\s*|no\.?\s*|#\s*)?(\d+[A-Z]?)$"#,


        in: cleaned
    ) {


        return makePage(


            "Bus \(match[1])",


            icon: "bus.fill",


            original: text
        )
    }


    // 7. Online learning platforms


    if let match = captures(


        #"^(?:submit|remettre)\s+(?:(?:your|the|le|votre)\s+)?(?:assignment|homework|devoir)\s+(?:on|in|sur)\s+(Brightspace|Moodle|Canvas)$"#,


        in: cleaned
    ) {


        return makePage(


            "Submit \(match[1])",


            icon: "pencil.and.list.clipboard",


            original: text
        )
    }


    if let match = captures(


        #"^(?:open|ouvrir)\s+(Brightspace|Moodle|Canvas|Zoom|Teams)$"#,


        in: cleaned
    ) {


        return makePage(


            "Open \(match[1])",


            icon: "arrow.up.forward.app.fill",


            original: text
        )
    }


    // 8. Teacher meetings with time


    if let match = captures(


        #"^(?:meet|voir|rencontrer)\s+(?:(?:your|the|ton|le)\s+)?(?:teacher|professor|professeur)\s+(?:at|à)\s+(\d{1,2}(?::\d{2})?\s*(?:AM|PM)|\d{1,2}:\d{2}|\d{1,2}\sh\s\d{0,2})$"#,


        in: cleaned
    ) {


        return makePage(


            "Teacher \(match[1].uppercased())",


            icon: "person.fill",


            original: text
        )
    }


    // 9. Simple instructions containing materials


    let filtered = words.filter {


        !stopWords.contains(
            $0.lowercased()
        )
    }


    if !filtered.isEmpty &&
        filtered.count <= 3 {


        return makePage(


            filtered.joined(separator: " "),


            icon: icon,


            original: text
        )
    }


    // 10. Short original instructions


    if words.count <= 3 {


        return makePage(


            text,


            icon: icon,


            original: text
        )
    }


    // 11. Preserve complex instructions in speech


    return detailsPage(text)
}


// MARK: - Process event location


private func locationPage(
    _ location: String
) -> WatchPage {


    if let match = captures(


        #"^(?:room|classroom|local|salle)\s*([A-Z]{0,4}[- ]?\d+[A-Z]?)$"#,


        in: location
    ) {


        return makePage(


            "Room \(match[1].uppercased())",


            icon: "mappin",


            original: "Go to \(location)."
        )
    }


    let words = location.split(
        whereSeparator: \.isWhitespace
    )


    return makePage(


        words.count <= 3


            ? location


            : "Location details",


        icon: "mappin",


        original: "Go to \(location)."
    )
}


// MARK: - Full event parser


func localPages(
    _ event: EventPayload
) -> [WatchPage] {


    var pages: [WatchPage] = []


    // First screen: event announcement


    pages.append(


        WatchPage(


            displayedText: short(event.title),


            systemIcon: "calendar",


            spokenText: event.title
        )
    )


    // Event location


    let location = event.location.trimmingCharacters(
        in: .whitespacesAndNewlines
    )


    if !location.isEmpty {


        pages.append(
            locationPage(location)
        )
    }


    // One instruction per line.
    // Remove leading bullets and list numbering.


    for line in event.notes.components(
        separatedBy: .newlines
    ) {


        let instruction = line


            .replacingOccurrences(


                of: #"^\s*(?:[•*–-]\s+|\d+[.)]\s+)"#,


                with: "",


                options: .regularExpression
            )


            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )


        guard !instruction.isEmpty else {


            continue
        }


        pages.append(
            parseInstruction(instruction)
        )
    }


    // Final confirmation


    pages.append(


        WatchPage(


            displayedText: "Done",


            systemIcon: "checkmark.circle.fill",


            spokenText: "All instructions complete."
        )
    )


    return pages
}
