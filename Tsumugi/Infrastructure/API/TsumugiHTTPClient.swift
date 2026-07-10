import Foundation

nonisolated enum TsumugiAPIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse(Int)
    case missingAuthToken

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "接続先の設定が正しくありません。"
        case .invalidResponse(401):
            "セッションの有効期限が切れました。もう一度ログインしてください。"
        case .invalidResponse(409):
            "同じ情報がすでに登録されています。"
        case .invalidResponse(422):
            "入力内容を確認してください。"
        case .invalidResponse:
            "サーバーとの通信に失敗しました。"
        case .missingAuthToken:
            "ログインが必要です。"
        }
    }
}

nonisolated struct EmptyResponse: Decodable, Sendable {
    let ok: Bool?
}

actor TsumugiHTTPClient {
    private let configuration: TsumugiAPIConfiguration
    private let tokenStore: AuthTokenStore
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(
        configuration: TsumugiAPIConfiguration,
        tokenStore: AuthTokenStore,
        session: URLSession
    ) {
        self.configuration = configuration
        self.tokenStore = tokenStore
        self.session = session
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601
    }

    func send<Response: Decodable>(
        _ path: String,
        method: String = "GET",
        responseType: Response.Type = Response.self,
        requiresAuth: Bool = true
    ) async throws -> Response {
        try await send(path, method: method, bodyData: nil, responseType: responseType, requiresAuth: requiresAuth)
    }

    func send<RequestBody: Encodable, Response: Decodable>(
        _ path: String,
        method: String = "POST",
        body: RequestBody,
        responseType: Response.Type = Response.self,
        requiresAuth: Bool = true
    ) async throws -> Response {
        let bodyData = try encoder.encode(body)
        return try await send(path, method: method, bodyData: bodyData, responseType: responseType, requiresAuth: requiresAuth)
    }

    private func send<Response: Decodable>(
        _ path: String,
        method: String,
        bodyData: Data?,
        responseType: Response.Type,
        requiresAuth: Bool
    ) async throws -> Response {
        guard let url = URL(string: path, relativeTo: configuration.baseURL) else {
            throw TsumugiAPIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "accept")
        if let bodyData {
            request.httpBody = bodyData
            request.setValue("application/json", forHTTPHeaderField: "content-type")
        }
        if requiresAuth {
            guard let token = try await tokenStore.token() else {
                throw TsumugiAPIError.missingAuthToken
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "authorization")
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw TsumugiAPIError.invalidResponse(-1)
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw TsumugiAPIError.invalidResponse(httpResponse.statusCode)
        }
        if Response.self == EmptyResponse.self, data.isEmpty {
            return EmptyResponse(ok: true) as! Response
        }
        return try decoder.decode(Response.self, from: data)
    }
}
