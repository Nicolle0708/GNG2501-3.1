//
//  APIService.swift
//  ClearCue Watch App
//  Python server

import Foundation


struct APIService {


    static func parseEvent(
        _ payload: EventPayload
    ) async throws -> [WatchPage] {


        let url = URL(
            string: "https://apple-calendar-event-parser.onrender.com/parse-event"
        )!


        var request = URLRequest(url: url)


        request.httpMethod = "POST"
        request.timeoutInterval = 120


        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )


        request.httpBody = try JSONEncoder().encode(payload)


        let (data, response) =
            try await URLSession.shared.data(for: request)


        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }


        return try JSONDecoder().decode(
            [WatchPage].self,
            from: data
        )
    }
}
