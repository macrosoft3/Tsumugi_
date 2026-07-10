import Foundation

nonisolated struct TsumugiAPIConfiguration: Sendable {
    var baseURL: URL
    var websocketURL: URL
    var deviceEnvironment: String

    static func current(bundle: Bundle = .main) -> TsumugiAPIConfiguration {
        let baseRaw = bundle.object(forInfoDictionaryKey: "TSUMUGI_API_BASE_URL") as? String
        #if DEBUG
        let fallbackURL = "http://127.0.0.1:8787"
        let deviceEnvironment = "sandbox"
        #else
        // Release builds must receive an HTTPS endpoint through the build configuration.
        let fallbackURL = "https://api-not-configured.invalid"
        let deviceEnvironment = "production"
        #endif
        let baseURL = URL(string: baseRaw?.isEmpty == false ? baseRaw! : fallbackURL)!
        return TsumugiAPIConfiguration(
            baseURL: baseURL,
            websocketURL: websocketURL(from: baseURL),
            deviceEnvironment: deviceEnvironment
        )
    }

    private static func websocketURL(from baseURL: URL) -> URL {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.scheme = baseURL.scheme == "https" ? "wss" : "ws"
        components.path = "/v1/realtime"
        return components.url!
    }
}
