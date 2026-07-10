import Foundation

nonisolated struct UserProfile: Identifiable, Hashable, Codable {
    let id: String
    var displayName: String
    var tsumugiID: String
    var bio: String
    var visibility: ProfileVisibility
}

nonisolated enum ProfileVisibility: String, CaseIterable, Identifiable, Codable {
    case everyone
    case friendsOnly
    case privateProfile

    var id: String { rawValue }

    var label: String {
        switch self {
        case .everyone:
            "全員に公開"
        case .friendsOnly:
            "友だちのみ"
        case .privateProfile:
            "非公開"
        }
    }
}

nonisolated struct Friend: Identifiable, Hashable, Codable {
    enum Status: String, Codable {
        case connected
        case pending
        case requested
        case blocked
    }

    let id: String
    var name: String
    var tsumugiID: String
    var status: Status
    var note: String
}

nonisolated struct Conversation: Identifiable, Hashable, Codable {
    enum Kind: String, Codable {
        case direct
        case group
    }

    let id: String
    var title: String
    var kind: Kind
    var unreadCount: Int
    var isMuted: Bool
    var members: [String]
    var messages: [Message]
}

nonisolated struct Message: Identifiable, Hashable, Codable {
    enum Sender: Hashable, Codable {
        case me
        case other(String)
    }

    let id: String
    var sender: Sender
    var body: String
    var sentAt: Date
    var isRead: Bool

    var isMine: Bool {
        if case .me = sender { true } else { false }
    }
}

nonisolated struct OpenPost: Identifiable, Hashable, Codable {
    let id: String
    var authorID: String
    var authorName: String
    var authorTsumugiID: String
    var body: String
    var createdAt: Date
    var isReported: Bool
    var isHidden: Bool
}

nonisolated struct NotificationSettings: Hashable, Codable {
    var messagesEnabled: Bool
    var friendRequestsEnabled: Bool
    var groupInvitesEnabled: Bool
    var showMessagePreview: Bool
}

nonisolated struct SafetyReport: Identifiable, Hashable, Codable {
    enum Target: Hashable, Codable {
        case friend(Friend.ID, name: String)
        case conversation(Conversation.ID, title: String)
        case message(Message.ID, conversationID: Conversation.ID, preview: String)
        case publicPost(OpenPost.ID, authorName: String, preview: String)

        var label: String {
            switch self {
            case .friend(_, let name):
                "友だち: \(name)"
            case .conversation(_, let title):
                "会話: \(title)"
            case .message(_, _, let preview):
                "メッセージ: \(preview)"
            case .publicPost(_, let authorName, let preview):
                "公開投稿: \(authorName) / \(preview)"
            }
        }
    }

    enum Reason: String, CaseIterable, Identifiable, Codable {
        case spam
        case harassment
        case impersonation
        case illegalOrUnsafe
        case other

        var id: String { rawValue }

        var label: String {
            switch self {
            case .spam:
                "迷惑行為"
            case .harassment:
                "嫌がらせ"
            case .impersonation:
                "なりすまし"
            case .illegalOrUnsafe:
                "違法・危険な内容"
            case .other:
                "その他"
            }
        }
    }

    let id: String
    var target: Target
    var reason: Reason
    var detail: String
    var createdAt: Date
}
