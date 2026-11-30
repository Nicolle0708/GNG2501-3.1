//
//  NotificationDelegate.swift
//  ClearCue Watch App
//  Select notification

import Foundation
import UserNotifications


final class NotificationDelegate:
    NSObject, UNUserNotificationCenterDelegate {


    // Display notifications while the app is open


    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {


        return [.banner, .sound]
    }


    // Open the correct event when selected


    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {


        let id = response.notification.request.identifier


        await MainActor.run {
            AppState.shared.open(id)
        }
    }
}
