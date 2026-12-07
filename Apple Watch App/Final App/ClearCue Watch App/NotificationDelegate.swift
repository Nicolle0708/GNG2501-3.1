import Foundation
import UserNotifications


final class NotificationDelegate:
    NSObject, UNUserNotificationCenterDelegate {


    // MARK: - Notification while app is open


    func userNotificationCenter(


        _ center: UNUserNotificationCenter,


        willPresent notification: UNNotification


    ) async -> UNNotificationPresentationOptions {


        return [
            .banner,
            .sound
        ]
    }


    // MARK: - Notification selected


    func userNotificationCenter(


        _ center: UNUserNotificationCenter,


        didReceive response: UNNotificationResponse


    ) async {


        let id =
            response.notification.request.identifier


        guard response.actionIdentifier ==
            UNNotificationDefaultActionIdentifier
        else {


            return
        }


        await MainActor.run {


            // Setup test is not a calendar event


            if id == "setup-test" {


                AppState.shared.status =
                    "Test notification received"


                return
            }


            // Open the real or demo event


            AppState.shared.open(id)
        }
    }
}
