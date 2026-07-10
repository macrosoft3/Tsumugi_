import Foundation
import UIKit
import UserNotifications

nonisolated struct DeviceRegistrationRequest: Encodable {
    let apnsToken: String
    let environment: String
}

@MainActor
final class PushRegistrationService {
    static let shared = PushRegistrationService()

    private let client: TsumugiHTTPClient
    private let configuration: TsumugiAPIConfiguration

    private init(
        configuration: TsumugiAPIConfiguration = .current(),
        client: TsumugiHTTPClient? = nil
    ) {
        self.configuration = configuration
        self.client = client ?? TsumugiHTTPClient(
            configuration: configuration,
            tokenStore: KeychainTokenStore(),
            session: .shared
        )
    }

    func requestAuthorizationAndRegister() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
            if granted {
                UIApplication.shared.registerForRemoteNotifications()
            }
            return granted
        } catch {
            return false
        }
    }

    func registerDeviceToken(_ deviceToken: Data) async {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        let request = DeviceRegistrationRequest(apnsToken: token, environment: configuration.deviceEnvironment)
        _ = try? await client.send("/v1/devices", body: request, responseType: EmptyResponse.self)
    }
}

final class TsumugiPushDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Task { @MainActor in
            await PushRegistrationService.shared.registerDeviceToken(deviceToken)
        }
    }
}
