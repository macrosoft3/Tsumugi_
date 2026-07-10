import Foundation

nonisolated struct TsumugiRemoteState: Sendable {
    let email: String
    let profile: UserProfile
    let friends: [Friend]
    let conversations: [Conversation]
    let notificationSettings: NotificationSettings
    let openPosts: [OpenPost]
}

nonisolated struct TsumugiAuthResponse: Decodable, Sendable {
    let token: String
    let profile: ProfileDTO
}

nonisolated struct ProfileEnvelope: Decodable, Sendable {
    let profile: ProfileDTO
}

nonisolated struct ProfileDTO: Decodable, Sendable {
    let id: String
    let email: String?
    let displayName: String
    let tsumugiId: String
    let bio: String
    let visibility: String

    private var visibilityModel: ProfileVisibility {
        switch visibility {
        case "public", "everyone":
            .everyone
        case "private", "privateProfile":
            .privateProfile
        default:
            .friendsOnly
        }
    }

    var model: UserProfile {
        UserProfile(
            id: id,
            displayName: displayName,
            tsumugiID: tsumugiId,
            bio: bio,
            visibility: visibilityModel
        )
    }
}

nonisolated struct FriendsEnvelope: Decodable, Sendable {
    let friends: [ProfileDTO]
}

nonisolated struct BlocksEnvelope: Decodable, Sendable {
    let blocked: [ProfileDTO]
}

nonisolated struct NotificationSettingsEnvelope: Decodable, Sendable {
    let settings: NotificationSettings
}

nonisolated struct FriendRequestDTO: Decodable, Sendable {
    let id: String
    let profile: ProfileDTO
}

nonisolated struct FriendRequestsEnvelope: Decodable, Sendable {
    let received: [FriendRequestDTO]
    let sent: [FriendRequestDTO]
}

nonisolated struct ConversationsEnvelope: Decodable, Sendable {
    let conversations: [ConversationDTO]
}

nonisolated struct ConversationDTO: Decodable, Sendable {
    let id: String
    let kind: String
    let title: String
    let members: [String]
    let unreadCount: Int
    let isMuted: Bool
}

nonisolated struct MessagesEnvelope: Decodable, Sendable {
    let messages: [MessageDTO]
}

nonisolated struct MessageEnvelope: Decodable, Sendable {
    let message: MessageDTO
}

nonisolated struct MessageDTO: Decodable, Sendable {
    let id: String
    let senderId: String
    let senderName: String
    let body: String
    let createdAt: Date
}

nonisolated struct OpenPostsEnvelope: Decodable, Sendable {
    let posts: [OpenPostDTO]
}

nonisolated struct OpenPostEnvelope: Decodable, Sendable {
    let post: OpenPostDTO
}

nonisolated struct OpenPostDTO: Decodable, Sendable {
    let id: String
    let authorId: String
    let authorName: String
    let authorTsumugiId: String
    let body: String
    let createdAt: Date

    var model: OpenPost {
        OpenPost(
            id: id,
            authorID: authorId,
            authorName: authorName,
            authorTsumugiID: authorTsumugiId,
            body: body,
            createdAt: createdAt,
            isReported: false,
            isHidden: false
        )
    }
}

nonisolated struct IdentifierResponse: Decodable, Sendable {
    let id: String
}

nonisolated struct RegisterRequest: Encodable, Sendable {
    let email: String
    let password: String
    let displayName: String
    let tsumugiId: String
}

nonisolated struct LoginRequest: Encodable, Sendable {
    let email: String
    let password: String
}

nonisolated struct FriendRequestBody: Encodable, Sendable {
    let tsumugiId: String
}

nonisolated struct ConversationRequest: Encodable, Sendable {
    let kind: String
    let title: String?
    let memberIds: [String]
}

nonisolated struct TextBody: Encodable, Sendable {
    let body: String
}

nonisolated struct ConversationSettingsBody: Encodable, Sendable {
    let muted: Bool
}

nonisolated struct ConversationTitleBody: Encodable, Sendable {
    let title: String
}

nonisolated struct ConversationMembersBody: Encodable, Sendable {
    let memberIds: [String]
}

nonisolated struct ReportBody: Encodable, Sendable {
    let reason: String
    let detail: String
}

nonisolated struct ProfileUpdateBody: Encodable, Sendable {
    let displayName: String
    let tsumugiId: String
    let bio: String
    let visibility: String
}

actor TsumugiRepository {
    let configuration: TsumugiAPIConfiguration
    let tokenStore: AuthTokenStore
    private let client: TsumugiHTTPClient

    init(
        configuration: TsumugiAPIConfiguration = .current(),
        tokenStore: AuthTokenStore = KeychainTokenStore(),
        session: URLSession = .shared
    ) {
        self.configuration = configuration
        self.tokenStore = tokenStore
        self.client = TsumugiHTTPClient(configuration: configuration, tokenStore: tokenStore, session: session)
    }

    func hasSession() async throws -> Bool {
        try await tokenStore.token() != nil
    }

    func currentToken() async throws -> String? {
        try await tokenStore.token()
    }

    func register(email: String, password: String, displayName: String, tsumugiID: String) async throws -> TsumugiRemoteState {
        let response = try await client.send(
            "/v1/auth/register",
            body: RegisterRequest(email: email, password: password, displayName: displayName, tsumugiId: tsumugiID),
            responseType: TsumugiAuthResponse.self,
            requiresAuth: false
        )
        try await tokenStore.saveToken(response.token)
        return try await fetchState(profile: response.profile)
    }

    func login(email: String, password: String) async throws -> TsumugiRemoteState {
        let response = try await client.send(
            "/v1/auth/login",
            body: LoginRequest(email: email, password: password),
            responseType: TsumugiAuthResponse.self,
            requiresAuth: false
        )
        try await tokenStore.saveToken(response.token)
        return try await fetchState(profile: response.profile)
    }

    func restore() async throws -> TsumugiRemoteState {
        let envelope = try await client.send("/v1/profile/me", responseType: ProfileEnvelope.self)
        return try await fetchState(profile: envelope.profile)
    }

    func logout() async {
        _ = try? await client.send("/v1/auth/logout", method: "POST", responseType: EmptyResponse.self)
        try? await tokenStore.clear()
    }

    func deleteAccount() async throws {
        _ = try await client.send("/v1/account", method: "DELETE", responseType: EmptyResponse.self)
        try await tokenStore.clear()
    }

    func refresh() async throws -> TsumugiRemoteState {
        let envelope = try await client.send("/v1/profile/me", responseType: ProfileEnvelope.self)
        return try await fetchState(profile: envelope.profile)
    }

    func sendFriendRequest(tsumugiID: String) async throws {
        _ = try await client.send(
            "/v1/friend-requests",
            body: FriendRequestBody(tsumugiId: tsumugiID),
            responseType: EmptyResponse.self
        )
    }

    func respondToFriendRequest(id: String, accept: Bool) async throws {
        let action = accept ? "accept" : "reject"
        _ = try await client.send("/v1/friend-requests/\(id)/\(action)", method: "POST", responseType: EmptyResponse.self)
    }

    func cancelFriendRequest(id: String) async throws {
        _ = try await client.send("/v1/friend-requests/\(id)", method: "DELETE", responseType: EmptyResponse.self)
    }

    func createConversation(kind: Conversation.Kind, title: String?, memberIDs: [String]) async throws -> String {
        let response = try await client.send(
            "/v1/conversations",
            body: ConversationRequest(kind: kind.rawValue, title: title, memberIds: memberIDs),
            responseType: IdentifierResponse.self
        )
        return response.id
    }

    func sendMessage(conversationID: String, body: String) async throws -> MessageDTO {
        let response = try await client.send(
            "/v1/conversations/\(conversationID)/messages",
            body: TextBody(body: body),
            responseType: MessageEnvelope.self
        )
        return response.message
    }

    func markRead(conversationID: String) async throws {
        _ = try await client.send("/v1/conversations/\(conversationID)/read", method: "POST", responseType: EmptyResponse.self)
    }

    func updateNotificationSettings(_ settings: NotificationSettings) async throws {
        _ = try await client.send(
            "/v1/notification-settings",
            method: "PATCH",
            body: settings,
            responseType: EmptyResponse.self
        )
    }

    func setMuted(_ muted: Bool, conversationID: String) async throws {
        _ = try await client.send(
            "/v1/conversations/\(conversationID)/settings",
            method: "PATCH",
            body: ConversationSettingsBody(muted: muted),
            responseType: EmptyResponse.self
        )
    }

    func updateConversation(title: String, conversationID: String) async throws {
        _ = try await client.send(
            "/v1/conversations/\(conversationID)",
            method: "PATCH",
            body: ConversationTitleBody(title: title),
            responseType: EmptyResponse.self
        )
    }

    func addMembers(_ memberIDs: [String], conversationID: String) async throws {
        _ = try await client.send(
            "/v1/conversations/\(conversationID)/members",
            body: ConversationMembersBody(memberIds: memberIDs),
            responseType: EmptyResponse.self
        )
    }

    func leaveConversation(id: String) async throws {
        _ = try await client.send("/v1/conversations/\(id)/members/me", method: "DELETE", responseType: EmptyResponse.self)
    }

    func deleteMessage(id: String, conversationID: String) async throws {
        _ = try await client.send(
            "/v1/conversations/\(conversationID)/messages/\(id)",
            method: "DELETE",
            responseType: EmptyResponse.self
        )
    }

    func publishPost(body: String) async throws -> OpenPost {
        let response = try await client.send(
            "/v1/open/posts",
            body: TextBody(body: body),
            responseType: OpenPostEnvelope.self
        )
        return response.post.model
    }

    func reportPost(id: String, reason: SafetyReport.Reason, detail: String) async throws {
        _ = try await client.send(
            "/v1/open/posts/\(id)/report",
            body: ReportBody(reason: reason.rawValue, detail: detail),
            responseType: EmptyResponse.self
        )
    }

    func blockAuthor(id: String) async throws {
        _ = try await client.send("/v1/users/\(id)/block", method: "POST", responseType: EmptyResponse.self)
    }

    func unblockUser(id: String) async throws {
        _ = try await client.send("/v1/users/\(id)/block", method: "DELETE", responseType: EmptyResponse.self)
    }

    func reportUser(id: String, reason: SafetyReport.Reason, detail: String) async throws {
        _ = try await client.send(
            "/v1/users/\(id)/report",
            body: ReportBody(reason: reason.rawValue, detail: detail),
            responseType: EmptyResponse.self
        )
    }

    func reportConversation(id: String, reason: SafetyReport.Reason, detail: String) async throws {
        _ = try await client.send(
            "/v1/conversations/\(id)/report",
            body: ReportBody(reason: reason.rawValue, detail: detail),
            responseType: EmptyResponse.self
        )
    }

    func reportMessage(id: String, reason: SafetyReport.Reason, detail: String) async throws {
        _ = try await client.send(
            "/v1/messages/\(id)/report",
            body: ReportBody(reason: reason.rawValue, detail: detail),
            responseType: EmptyResponse.self
        )
    }

    func updateProfile(_ profile: UserProfile) async throws -> UserProfile {
        let response = try await client.send(
            "/v1/profile/me",
            method: "PATCH",
            body: ProfileUpdateBody(
                displayName: profile.displayName,
                tsumugiId: profile.tsumugiID,
                bio: profile.bio,
                visibility: profile.visibility.rawValue
            ),
            responseType: ProfileEnvelope.self
        )
        return response.profile.model
    }

    private func fetchState(profile: ProfileDTO) async throws -> TsumugiRemoteState {
        async let friendsResponse = client.send("/v1/friends", responseType: FriendsEnvelope.self)
        async let requestsResponse = client.send("/v1/friend-requests", responseType: FriendRequestsEnvelope.self)
        async let blocksResponse = client.send("/v1/blocks", responseType: BlocksEnvelope.self)
        async let settingsResponse = client.send("/v1/notification-settings", responseType: NotificationSettingsEnvelope.self)
        async let conversationsResponse = client.send("/v1/conversations", responseType: ConversationsEnvelope.self)
        async let postsResponse = client.send("/v1/open/posts", responseType: OpenPostsEnvelope.self)

        let (friendEnvelope, requestEnvelope, blockEnvelope, settingsEnvelope, conversationEnvelope, postEnvelope) = try await (
            friendsResponse,
            requestsResponse,
            blocksResponse,
            settingsResponse,
            conversationsResponse,
            postsResponse
        )

        var conversationModels: [Conversation] = []
        for conversation in conversationEnvelope.conversations {
            let messageEnvelope = try await client.send(
                "/v1/conversations/\(conversation.id)/messages",
                responseType: MessagesEnvelope.self
            )
            conversationModels.append(
                Conversation(
                    id: conversation.id,
                    title: conversation.title,
                    kind: conversation.kind == "group" ? .group : .direct,
                    unreadCount: conversation.unreadCount,
                    isMuted: conversation.isMuted,
                    members: conversation.members,
                    messages: messageEnvelope.messages.map { message in
                        Message(
                            id: message.id,
                            sender: message.senderId == profile.id ? .me : .other(message.senderName),
                            body: message.body,
                            sentAt: message.createdAt,
                            isRead: message.senderId == profile.id || conversation.unreadCount == 0
                        )
                    }
                )
            )
        }

        let connected = friendEnvelope.friends.map { dto in
            Friend(id: dto.id, name: dto.displayName, tsumugiID: dto.tsumugiId, status: .connected, note: "友だち")
        }
        let received = requestEnvelope.received.map { request in
            Friend(id: request.id, name: request.profile.displayName, tsumugiID: request.profile.tsumugiId, status: .pending, note: "申請が届いています")
        }
        let sent = requestEnvelope.sent.map { request in
            Friend(id: request.id, name: request.profile.displayName, tsumugiID: request.profile.tsumugiId, status: .requested, note: "承認待ち")
        }
        let blocked = blockEnvelope.blocked.map { dto in
            Friend(id: dto.id, name: dto.displayName, tsumugiID: dto.tsumugiId, status: .blocked, note: "ブロック中")
        }

        return TsumugiRemoteState(
            email: profile.email ?? "",
            profile: profile.model,
            friends: connected + received + sent + blocked,
            conversations: conversationModels,
            notificationSettings: settingsEnvelope.settings,
            openPosts: postEnvelope.posts.map(\.model)
        )
    }
}
