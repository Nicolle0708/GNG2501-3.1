//
//  ClearCueApp.swift
//  ClearCue Watch App
//  Start

import SwiftUI
import UserNotifications


@main
@MainActor
struct ClearCueApp: App {


    @StateObject private var appState =
        AppState.shared


    private let notificationDelegate =
        NotificationDelegate()


    init() {


        UNUserNotificationCenter.current().delegate =
            notificationDelegate
    }


    var body: some Scene {


        WindowGroup {


            ContentView()
                .environmentObject(appState)
        }
    }
}
