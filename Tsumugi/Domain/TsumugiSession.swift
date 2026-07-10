import Foundation
import Observation

@MainActor
@Observable
final class TsumugiSession {
    var isAuthenticated: Bool
    var isRestoring = false
    var isWorking = false
    var userFacingError: String?
    var accountEmail: String
    var profile: UserProfile
    var friends: [Friend]
    var conversations: [Conversation]
    var notificationSettings: NotificationSettings
    var safetyReports: [SafetyReport]
    var openPosts: [OpenPost]

    @ObservationIgnored private let repository: TsumugiRepository?
    @ObservationIgnored private var realtimeTask: Task<Void, Never>?

    init(
        isAuthenticated: Bool = false,
        accountEmail: String = "",
        profile: UserProfile,
        friends: [Friend],
        conversations: [Conversation],
        notificationSettings: NotificationSettings,
        safetyReports: [SafetyReport] = [],
        openPosts: [OpenPost] = [],
        repository: TsumugiRepository? = nil
    ) {
        self.isAuthenticated = isAuthenticated
        self.accountEmail = accountEmail
        self.profile = profile
        self.friends = friends
        self.conversations = conversations
        self.notificationSettings = notificationSettings
        self.safetyReports = safetyReports
        self.openPosts = openPosts
        self.repository = repository
    }

    static func live() -> TsumugiSession {
        TsumugiSession(
            profile: UserProfile(id: "", displayName: "", tsumugiID: "", bio: "", visibility: .friendsOnly),
            friends: [],
            conversations: [],
            notificationSettings: NotificationSettings(
                messagesEnabled: true,
                friendRequestsEnabled: true,
                groupInvitesEnabled: true,
                showMessagePreview: false
            ),
            repository: TsumugiRepository()
        )
    }

    static func demo() -> TsumugiSession {
        TsumugiSession(
            profile: TsumugiFixtures.profile,
            friends: TsumugiFixtures.friends,
            conversations: TsumugiFixtures.conversations,
            notificationSettings: TsumugiFixtures.notificationSettings,
            openPosts: TsumugiFixtures.openPosts
        )
    }

    static func signedInDemo() -> TsumugiSession {
        TsumugiSession(
            isAuthenticated: true,
            accountEmail: "masuda@example.jp",
            profile: TsumugiFixtures.profile,
            friends: TsumugiFixtures.friends,
            conversations: TsumugiFixtures.conversations,
            notificationSettings: TsumugiFixtures.notificationSettings,
            openPosts: TsumugiFixtures.openPosts
        )
    }

    var pendingFriendRequests: [Friend] {
        friends.filter { $0.status == .pending }
    }

    var connectedFriends: [Friend] {
        friends.filter { $0.status == .connected }
    }

    var blockedFriends: [Friend] {
        friends.filter { $0.status == .blocked }
    }

    var unreadConversations: [Conversation] {
        conversations.filter { $0.unreadCount > 0 }
    }

    static func normalizedTsumugiID(_ tsumugiID: String) -> String {
        let trimmed = tsumugiID.trimmingCharacters(in: .whitespacesAndNewlines)
        let withoutPrefix = trimmed.hasPrefix("@") ? trimmed.dropFirst() : trimmed[trimmed.startIndex...]
        return String(withoutPrefix).lowercased()
    }

    static func isValidTsumugiID(_ tsumugiID: String) -> Bool {
        let normalized = normalizedTsumugiID(tsumugiID)
        return normalized.range(
            of: "^[a-z0-9][a-z0-9._-]{2,31}$",
            options: .regularExpression
        ) != nil
    }

    static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.range(
            of: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#,
            options: .regularExpression
        ) != nil
    }

    func completeOnboarding(email: String, displayName: String, tsumugiID: String) {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidEmail(trimmedEmail),
              !trimmedName.isEmpty,
              Self.isValidTsumugiID(tsumugiID) else {
            return
        }

        accountEmail = trimmedEmail
        profile.displayName = trimmedName
        profile.tsumugiID = Self.normalizedTsumugiID(tsumugiID)
        isAuthenticated = true
    }

    func updateProfile(displayName: String, tsumugiID: String, bio: String, visibility: ProfileVisibility) {
        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty,
              Self.isValidTsumugiID(tsumugiID) else {
            return
        }

        profile.displayName = trimmedName
        profile.tsumugiID = Self.normalizedTsumugiID(tsumugiID)
        profile.bio = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.visibility = visibility
    }

    func updateEmail(_ email: String) {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidEmail(trimmedEmail) else {
            return
        }

        accountEmail = trimmedEmail
    }

    func signOut() {
        isAuthenticated = false
    }

    func deleteLocalAccountData() {
        isAuthenticated = false
        accountEmail = ""
        profile = TsumugiFixtures.profile
        friends = TsumugiFixtures.friends
        conversations = TsumugiFixtures.conversations
        notificationSettings = TsumugiFixtures.notificationSettings
        safetyReports = TsumugiFixtures.safetyReports
        openPosts = TsumugiFixtures.openPosts
    }

    func conversation(id: Conversation.ID) -> Conversation? {
        conversations.first { $0.id == id }
    }

    func acceptFriendRequest(_ id: Friend.ID) {
        guard let index = friends.firstIndex(where: { $0.id == id }),
              friends[index].status == .pending else {
            return
        }

        friends[index].status = .connected
        friends[index].note = "友だち"
    }

    func rejectFriendRequest(_ id: Friend.ID) {
        guard let index = friends.firstIndex(where: { $0.id == id }),
              friends[index].status == .pending else {
            return
        }

        friends.remove(at: index)
    }

    func cancelFriendRequest(_ id: Friend.ID) {
        guard let index = friends.firstIndex(where: { $0.id == id }),
              friends[index].status == .requested else {
            return
        }

        friends.remove(at: index)
    }

    func blockFriend(_ id: Friend.ID) {
        guard let index = friends.firstIndex(where: { $0.id == id }) else {
            return
        }

        friends[index].status = .blocked
        friends[index].note = "ブロック中"
    }

    func unblockFriend(_ id: Friend.ID) {
        guard let index = friends.firstIndex(where: { $0.id == id }),
              friends[index].status == .blocked else {
            return
        }

        friends[index].status = .connected
        friends[index].note = "友だち"
    }

    func canSendFriendRequest(to tsumugiID: String) -> Bool {
        let normalized = Self.normalizedTsumugiID(tsumugiID)
        guard Self.isValidTsumugiID(normalized),
              normalized != profile.tsumugiID else {
            return false
        }

        return !friends.contains { $0.tsumugiID == normalized }
    }

    @discardableResult
    func sendFriendRequest(to tsumugiID: String) -> Friend.ID? {
        let normalized = Self.normalizedTsumugiID(tsumugiID)
        guard canSendFriendRequest(to: normalized) else {
            return nil
        }

        let friend = Friend(
            id: "requested-\(normalized)-\(UUID().uuidString)",
            name: normalized,
            tsumugiID: normalized,
            status: .requested,
            note: "承認待ち"
        )
        friends.insert(friend, at: 0)
        return friend.id
    }

    @discardableResult
    func startDirectConversation(with friendID: Friend.ID) -> Conversation.ID? {
        guard let friend = friends.first(where: { $0.id == friendID && $0.status == .connected }) else {
            return nil
        }

        if let existing = conversations.first(where: { conversation in
            conversation.kind == .direct && conversation.members.contains(friend.name)
        }) {
            return existing.id
        }

        let conversation = Conversation(
            id: "direct-\(friend.id)-\(UUID().uuidString)",
            title: friend.name,
            kind: .direct,
            unreadCount: 0,
            isMuted: false,
            members: [profile.displayName, friend.name],
            messages: []
        )
        conversations.insert(conversation, at: 0)
        return conversation.id
    }

    @discardableResult
    func createGroupConversation(title: String, memberIDs: [Friend.ID]) -> Conversation.ID? {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let selectedMembers = connectedFriends.filter { memberIDs.contains($0.id) }

        guard !trimmedTitle.isEmpty, selectedMembers.count >= 2 else {
            return nil
        }

        let conversation = Conversation(
            id: "group-\(UUID().uuidString)",
            title: trimmedTitle,
            kind: .group,
            unreadCount: 0,
            isMuted: false,
            members: [profile.displayName] + selectedMembers.map(\.name),
            messages: []
        )
        conversations.insert(conversation, at: 0)
        return conversation.id
    }

    @discardableResult
    func renameGroupConversation(_ conversationID: Conversation.ID, title: String) -> Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty,
              let index = conversations.firstIndex(where: { $0.id == conversationID }),
              conversations[index].kind == .group else {
            return false
        }

        conversations[index].title = trimmedTitle
        return true
    }

    func addMembers(_ memberIDs: Set<Friend.ID>, to conversationID: Conversation.ID) {
        guard let index = conversations.firstIndex(where: { $0.id == conversationID }),
              conversations[index].kind == .group else {
            return
        }

        let newNames = connectedFriends
            .filter { memberIDs.contains($0.id) }
            .map(\.name)
            .filter { !conversations[index].members.contains($0) }

        conversations[index].members.append(contentsOf: newNames)
    }

    func leaveGroupConversation(_ conversationID: Conversation.ID) {
        guard let index = conversations.firstIndex(where: { $0.id == conversationID }),
              conversations[index].kind == .group else {
            return
        }

        conversations.remove(at: index)
    }

    @discardableResult
    func sendMessage(in conversationID: Conversation.ID, body: String) -> Bool {
        let trimmedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedBody.isEmpty,
              let index = conversations.firstIndex(where: { $0.id == conversationID }) else {
            return false
        }

        conversations[index].messages.append(
            Message(
                id: UUID().uuidString,
                sender: .me,
                body: trimmedBody,
                sentAt: .now,
                isRead: false
            )
        )
        conversations[index].unreadCount = 0
        return true
    }

    @discardableResult
    func deleteMessage(_ messageID: Message.ID, in conversationID: Conversation.ID) -> Bool {
        guard let conversationIndex = conversations.firstIndex(where: { $0.id == conversationID }),
              let messageIndex = conversations[conversationIndex].messages.firstIndex(where: { $0.id == messageID }) else {
            return false
        }

        conversations[conversationIndex].messages.remove(at: messageIndex)
        conversations[conversationIndex].unreadCount = conversations[conversationIndex].messages.filter {
            if case .other = $0.sender {
                return !$0.isRead
            }
            return false
        }.count
        return true
    }

    func markConversationRead(_ id: Conversation.ID) {
        guard let index = conversations.firstIndex(where: { $0.id == id }) else {
            return
        }

        conversations[index].unreadCount = 0
        for messageIndex in conversations[index].messages.indices {
            if case .other = conversations[index].messages[messageIndex].sender {
                conversations[index].messages[messageIndex].isRead = true
            }
        }
    }

    func toggleMute(for conversationID: Conversation.ID) {
        guard let index = conversations.firstIndex(where: { $0.id == conversationID }) else {
            return
        }

        conversations[index].isMuted.toggle()
    }

    @discardableResult
    func reportFriend(_ id: Friend.ID, reason: SafetyReport.Reason, detail: String) -> SafetyReport.ID? {
        guard let friend = friends.first(where: { $0.id == id }) else {
            return nil
        }

        return addSafetyReport(
            target: .friend(friend.id, name: friend.name),
            reason: reason,
            detail: detail
        )
    }

    @discardableResult
    func reportConversation(_ id: Conversation.ID, reason: SafetyReport.Reason, detail: String) -> SafetyReport.ID? {
        guard let conversation = conversation(id: id) else {
            return nil
        }

        return addSafetyReport(
            target: .conversation(conversation.id, title: conversation.title),
            reason: reason,
            detail: detail
        )
    }

    @discardableResult
    func reportMessage(_ messageID: Message.ID, in conversationID: Conversation.ID, reason: SafetyReport.Reason, detail: String) -> SafetyReport.ID? {
        guard let conversation = conversation(id: conversationID),
              let message = conversation.messages.first(where: { $0.id == messageID }) else {
            return nil
        }

        return addSafetyReport(
            target: .message(message.id, conversationID: conversationID, preview: message.body),
            reason: reason,
            detail: detail
        )
    }

    @discardableResult
    private func addSafetyReport(target: SafetyReport.Target, reason: SafetyReport.Reason, detail: String) -> SafetyReport.ID {
        let report = SafetyReport(
            id: UUID().uuidString,
            target: target,
            reason: reason,
            detail: detail.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: .now
        )
        safetyReports.insert(report, at: 0)
        return report.id
    }


    @discardableResult
    func publishOpenPost(body: String) -> OpenPost.ID? {
        let trimmedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedBody.isEmpty, trimmedBody.count <= 280 else {
            return nil
        }

        let post = OpenPost(
            id: "open-\(UUID().uuidString)",
            authorID: profile.id,
            authorName: profile.displayName,
            authorTsumugiID: profile.tsumugiID,
            body: trimmedBody,
            createdAt: .now,
            isReported: false,
            isHidden: false
        )
        openPosts.insert(post, at: 0)
        return post.id
    }

    func deleteOpenPost(_ id: OpenPost.ID) {
        openPosts.removeAll { $0.id == id && $0.authorID == profile.id }
    }

    func blockOpenAuthor(_ authorID: String) {
        openPosts.removeAll { $0.authorID == authorID }
        if let index = friends.firstIndex(where: { $0.id == authorID }) {
            friends[index].status = .blocked
            friends[index].note = "ブロック中"
        }
    }

    @discardableResult
    func reportOpenPost(_ id: OpenPost.ID, reason: SafetyReport.Reason, detail: String) -> SafetyReport.ID? {
        guard let index = openPosts.firstIndex(where: { $0.id == id }) else {
            return nil
        }

        openPosts[index].isReported = true
        openPosts[index].isHidden = true
        return addSafetyReport(
            target: .publicPost(openPosts[index].id, authorName: openPosts[index].authorName, preview: openPosts[index].body),
            reason: reason,
            detail: detail
        )
    }

    func applyRealtimeMessage(_ message: RealtimeMessage, conversationID: Conversation.ID) {
        guard let index = conversations.firstIndex(where: { $0.id == conversationID }) else {
            return
        }

        let sender: Message.Sender = message.senderId == profile.id ? .me : .other(message.senderName ?? "Tsumugi")
        guard !conversations[index].messages.contains(where: { $0.id == message.id }) else {
            return
        }
        conversations[index].messages.append(
            Message(
                id: message.id,
                sender: sender,
                body: message.body,
                sentAt: message.createdAt,
                isRead: sender == .me
            )
        )
        if sender != .me {
            conversations[index].unreadCount += 1
        }
    }

    var usesRemoteData: Bool {
        repository != nil
    }

    func restoreRemoteSession() async {
        guard let repository, !isRestoring else { return }
        isRestoring = true
        defer { isRestoring = false }

        do {
            guard try await repository.hasSession() else {
                clearAuthenticatedState()
                return
            }
            apply(try await repository.restore())
            isAuthenticated = true
            userFacingError = nil
            startRealtime()
        } catch {
            await repository.logout()
            clearAuthenticatedState()
            userFacingError = "保存されたログイン情報を確認できませんでした。もう一度ログインしてください。"
        }
    }

    func registerRemote(email: String, password: String, displayName: String, tsumugiID: String) async -> Bool {
        guard let repository else {
            completeOnboarding(email: email, displayName: displayName, tsumugiID: tsumugiID)
            return isAuthenticated
        }
        return await performAuthentication {
            try await repository.register(
                email: email,
                password: password,
                displayName: displayName,
                tsumugiID: Self.normalizedTsumugiID(tsumugiID)
            )
        }
    }

    func loginRemote(email: String, password: String) async -> Bool {
        guard let repository else {
            isAuthenticated = true
            return true
        }
        return await performAuthentication {
            try await repository.login(email: email, password: password)
        }
    }

    func signOutRemote() async {
        realtimeTask?.cancel()
        realtimeTask = nil
        if let repository {
            await repository.logout()
        }
        clearAuthenticatedState()
    }

    @discardableResult
    func deleteAccountRemote() async -> Bool {
        guard let repository else {
            deleteLocalAccountData()
            return true
        }
        isWorking = true
        defer { isWorking = false }
        do {
            try await repository.deleteAccount()
            realtimeTask?.cancel()
            realtimeTask = nil
            clearAuthenticatedState()
            return true
        } catch {
            handle(error)
            return false
        }
    }

    func refreshRemoteData() async {
        guard let repository else { return }
        do {
            apply(try await repository.refresh())
            userFacingError = nil
        } catch {
            handle(error)
        }
    }

    func persistNotificationSettingsRemote() async {
        guard let repository else { return }
        do {
            try await repository.updateNotificationSettings(notificationSettings)
        } catch {
            handle(error)
        }
    }

    @discardableResult
    func sendFriendRequestRemote(to tsumugiID: String) async -> Bool {
        guard let repository else {
            return sendFriendRequest(to: tsumugiID) != nil
        }
        do {
            try await repository.sendFriendRequest(tsumugiID: Self.normalizedTsumugiID(tsumugiID))
            apply(try await repository.refresh())
            return true
        } catch {
            handle(error)
            return false
        }
    }

    func respondToFriendRequestRemote(_ id: Friend.ID, accept: Bool) async {
        guard let repository else {
            accept ? acceptFriendRequest(id) : rejectFriendRequest(id)
            return
        }
        do {
            try await repository.respondToFriendRequest(id: id, accept: accept)
            apply(try await repository.refresh())
        } catch {
            handle(error)
        }
    }

    func cancelFriendRequestRemote(_ id: Friend.ID) async {
        guard let repository else {
            cancelFriendRequest(id)
            return
        }
        do {
            try await repository.cancelFriendRequest(id: id)
            apply(try await repository.refresh())
        } catch {
            handle(error)
        }
    }

    func blockFriendRemote(_ id: Friend.ID) async {
        guard let repository else {
            blockFriend(id)
            return
        }
        do {
            try await repository.blockAuthor(id: id)
            apply(try await repository.refresh())
        } catch {
            handle(error)
        }
    }

    func unblockFriendRemote(_ id: Friend.ID) async {
        guard let repository else {
            unblockFriend(id)
            return
        }
        do {
            try await repository.unblockUser(id: id)
            apply(try await repository.refresh())
        } catch {
            handle(error)
        }
    }

    func reportFriendRemote(_ id: Friend.ID, reason: SafetyReport.Reason, detail: String) async {
        guard let repository else {
            _ = reportFriend(id, reason: reason, detail: detail)
            return
        }
        do {
            try await repository.reportUser(id: id, reason: reason, detail: detail)
        } catch {
            handle(error)
        }
    }

    func createConversationRemote(kind: Conversation.Kind, title: String?, memberIDs: [Friend.ID]) async -> Conversation.ID? {
        guard let repository else {
            switch kind {
            case .direct:
                return memberIDs.first.flatMap(startDirectConversation)
            case .group:
                return createGroupConversation(title: title ?? "", memberIDs: memberIDs)
            }
        }
        let remoteMemberIDs = connectedFriends.filter { memberIDs.contains($0.id) }.map(\.id)
        do {
            let id = try await repository.createConversation(kind: kind, title: title, memberIDs: remoteMemberIDs)
            apply(try await repository.refresh())
            return id
        } catch {
            handle(error)
            return nil
        }
    }

    @discardableResult
    func sendMessageRemote(in conversationID: Conversation.ID, body: String) async -> Bool {
        guard let repository else {
            return sendMessage(in: conversationID, body: body)
        }
        do {
            let message = try await repository.sendMessage(conversationID: conversationID, body: body)
            applyRealtimeMessage(
                RealtimeMessage(
                    id: message.id,
                    senderId: profile.id,
                    senderName: profile.displayName,
                    body: message.body,
                    createdAt: message.createdAt
                ),
                conversationID: conversationID
            )
            return true
        } catch {
            handle(error)
            return false
        }
    }

    func markConversationReadRemote(_ id: Conversation.ID) async {
        markConversationRead(id)
        guard let repository else { return }
        do {
            try await repository.markRead(conversationID: id)
        } catch {
            handle(error)
        }
    }

    func toggleMuteRemote(for conversationID: Conversation.ID) async {
        guard let index = conversations.firstIndex(where: { $0.id == conversationID }) else { return }
        let newValue = !conversations[index].isMuted
        guard let repository else {
            conversations[index].isMuted = newValue
            return
        }
        do {
            try await repository.setMuted(newValue, conversationID: conversationID)
            conversations[index].isMuted = newValue
        } catch {
            handle(error)
        }
    }

    func deleteMessageRemote(_ messageID: Message.ID, in conversationID: Conversation.ID) async {
        guard let repository else {
            _ = deleteMessage(messageID, in: conversationID)
            return
        }
        do {
            try await repository.deleteMessage(id: messageID, conversationID: conversationID)
            _ = deleteMessage(messageID, in: conversationID)
        } catch {
            handle(error)
        }
    }

    func updateGroupRemote(_ conversationID: Conversation.ID, title: String, memberIDs: Set<Friend.ID>) async -> Bool {
        guard let repository else {
            _ = renameGroupConversation(conversationID, title: title)
            addMembers(memberIDs, to: conversationID)
            return true
        }
        do {
            try await repository.updateConversation(title: title, conversationID: conversationID)
            if !memberIDs.isEmpty {
                try await repository.addMembers(Array(memberIDs), conversationID: conversationID)
            }
            apply(try await repository.refresh())
            return true
        } catch {
            handle(error)
            return false
        }
    }

    func leaveGroupRemote(_ conversationID: Conversation.ID) async -> Bool {
        guard let repository else {
            leaveGroupConversation(conversationID)
            return true
        }
        do {
            try await repository.leaveConversation(id: conversationID)
            conversations.removeAll { $0.id == conversationID }
            return true
        } catch {
            handle(error)
            return false
        }
    }

    func reportConversationRemote(_ id: Conversation.ID, reason: SafetyReport.Reason, detail: String) async {
        guard let repository else {
            _ = reportConversation(id, reason: reason, detail: detail)
            return
        }
        do {
            try await repository.reportConversation(id: id, reason: reason, detail: detail)
        } catch {
            handle(error)
        }
    }

    func reportMessageRemote(
        _ id: Message.ID,
        in conversationID: Conversation.ID,
        reason: SafetyReport.Reason,
        detail: String
    ) async {
        guard let repository else {
            _ = reportMessage(id, in: conversationID, reason: reason, detail: detail)
            return
        }
        do {
            try await repository.reportMessage(id: id, reason: reason, detail: detail)
        } catch {
            handle(error)
        }
    }

    @discardableResult
    func publishOpenPostRemote(body: String) async -> Bool {
        guard let repository else {
            return publishOpenPost(body: body) != nil
        }
        do {
            openPosts.insert(try await repository.publishPost(body: body), at: 0)
            return true
        } catch {
            handle(error)
            return false
        }
    }

    func reportOpenPostRemote(_ id: OpenPost.ID, reason: SafetyReport.Reason, detail: String) async {
        guard let repository else {
            _ = reportOpenPost(id, reason: reason, detail: detail)
            return
        }
        do {
            try await repository.reportPost(id: id, reason: reason, detail: detail)
            if let index = openPosts.firstIndex(where: { $0.id == id }) {
                openPosts[index].isReported = true
                openPosts[index].isHidden = true
            }
        } catch {
            handle(error)
        }
    }

    func blockOpenAuthorRemote(_ authorID: String) async {
        guard let repository else {
            blockOpenAuthor(authorID)
            return
        }
        do {
            try await repository.blockAuthor(id: authorID)
            openPosts.removeAll { $0.authorID == authorID }
        } catch {
            handle(error)
        }
    }

    @discardableResult
    func updateProfileRemote(displayName: String, tsumugiID: String, bio: String, visibility: ProfileVisibility) async -> Bool {
        let updated = UserProfile(
            id: profile.id,
            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
            tsumugiID: Self.normalizedTsumugiID(tsumugiID),
            bio: bio.trimmingCharacters(in: .whitespacesAndNewlines),
            visibility: visibility
        )
        guard let repository else {
            updateProfile(displayName: displayName, tsumugiID: tsumugiID, bio: bio, visibility: visibility)
            return true
        }
        do {
            profile = try await repository.updateProfile(updated)
            return true
        } catch {
            handle(error)
            return false
        }
    }

    private func performAuthentication(_ operation: () async throws -> TsumugiRemoteState) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        do {
            apply(try await operation())
            isAuthenticated = true
            userFacingError = nil
            startRealtime()
            return true
        } catch {
            handle(error)
            return false
        }
    }

    private func apply(_ state: TsumugiRemoteState) {
        accountEmail = state.email
        profile = state.profile
        friends = state.friends
        conversations = state.conversations
        notificationSettings = state.notificationSettings
        openPosts = state.openPosts
    }

    private func clearAuthenticatedState() {
        isAuthenticated = false
        accountEmail = ""
        profile = UserProfile(id: "", displayName: "", tsumugiID: "", bio: "", visibility: .friendsOnly)
        friends = []
        conversations = []
        openPosts = []
    }

    private func handle(_ error: Error) {
        userFacingError = (error as? LocalizedError)?.errorDescription ?? "通信に失敗しました。時間をおいて再度お試しください。"
    }

    private func startRealtime() {
        guard let repository else { return }
        realtimeTask?.cancel()
        realtimeTask = Task { [weak self] in
            var retryDelay: UInt64 = 1
            while !Task.isCancelled, let self, self.isAuthenticated {
                do {
                    guard let token = try await repository.currentToken() else { return }
                    let realtime = TsumugiRealtimeClient(configuration: repository.configuration)
                    let events = await realtime.connect(token: token)
                    for await event in events {
                        guard !Task.isCancelled else { return }
                        switch event {
                        case .messageCreated(let payload):
                            self.applyRealtimeMessage(payload.message, conversationID: payload.conversationId)
                        }
                    }
                    await realtime.disconnect()
                } catch {
                    self.handle(error)
                }
                try? await Task.sleep(for: .seconds(retryDelay))
                retryDelay = min(retryDelay * 2, 30)
            }
        }
    }

    private func normalizedTsumugiID(_ tsumugiID: String) -> String {
        Self.normalizedTsumugiID(tsumugiID)
    }
}
