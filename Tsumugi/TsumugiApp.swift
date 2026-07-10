import Foundation
import SwiftUI

@main
struct TsumugiApp: App {
    @UIApplicationDelegateAdaptor(TsumugiPushDelegate.self) private var pushDelegate
    @State private var router = AppRouter()
    @State private var session = Self.makeInitialSession()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .environment(session)
                .onOpenURL { url in
                    router.handle(url: url)
                }
        }
    }

    private static func makeInitialSession() -> TsumugiSession {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--tsumugi-signed-in-demo") {
            return TsumugiSession.signedInDemo()
        }
        #endif

        return TsumugiSession.live()
    }
}
