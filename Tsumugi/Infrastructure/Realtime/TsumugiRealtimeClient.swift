import Foundation

nonisolated struct RealtimeMessageCreated: Decodable, Hashable {
    let conversationId: String
    let message: RealtimeMessage
}

nonisolated struct RealtimeMessage: Decodable, Hashable {
    let id: String
    let senderId: String
    let senderName: String?
    let body: String
    let createdAt: Date
}

nonisolated enum TsumugiRealtimeEvent: Hashable {
    case messageCreated(RealtimeMessageCreated)
}

actor TsumugiRealtimeClient {
    private let configuration: TsumugiAPIConfiguration
    private let decoder: JSONDecoder
    private var task: URLSessionWebSocketTask?

    init(configuration: TsumugiAPIConfiguration) {
        self.configuration = configuration
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func connect(token: String) -> AsyncStream<TsumugiRealtimeEvent> {
        var request = URLRequest(url: configuration.websocketURL)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let webSocketTask = URLSession.shared.webSocketTask(with: request)
        self.task = webSocketTask
        webSocketTask.resume()

        return AsyncStream { continuation in
            continuation.onTermination = { _ in
                webSocketTask.cancel(with: .goingAway, reason: nil)
            }
            Task {
                await self.receiveLoop(task: webSocketTask, continuation: continuation)
            }
        }
    }

    func disconnect() {
        task?.cancel(with: .normalClosure, reason: nil)
        task = nil
    }

    private func receiveLoop(
        task: URLSessionWebSocketTask,
        continuation: AsyncStream<TsumugiRealtimeEvent>.Continuation
    ) async {
        while !Task.isCancelled {
            do {
                let message = try await task.receive()
                switch message {
                case .string(let text):
                    if let event = decodeEvent(Data(text.utf8)) {
                        continuation.yield(event)
                    }
                case .data(let data):
                    if let event = decodeEvent(data) {
                        continuation.yield(event)
                    }
                @unknown default:
                    break
                }
            } catch {
                continuation.finish()
                return
            }
        }
    }

    private func decodeEvent(_ data: Data) -> TsumugiRealtimeEvent? {
        guard let envelope = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = envelope["type"] as? String,
              let payload = envelope["payload"] else {
            return nil
        }
        switch type {
        case "message.created":
            guard JSONSerialization.isValidJSONObject(payload),
                  let payloadData = try? JSONSerialization.data(withJSONObject: payload),
                  let decoded = try? decoder.decode(RealtimeMessageCreated.self, from: payloadData) else {
                return nil
            }
            return .messageCreated(decoded)
        default:
            return nil
        }
    }
}
