import Foundation

struct UserProfile: Identifiable, Hashable {
    let id: String
    var displayName: String
    var tsumugiID: String
    var bio: String
    var visibility: ProfileVisibility
}

enum ProfileVisibility: String, CaseIterable, Identifiable {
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

struct Friend: Identifiable, Hashable {
    enum Status: String {
        case connected
        case pending
        case requested
    }

    let id: String
    var name: String
    var tsumugiID: String
    var status: Status
    var note: String
}

struct Conversation: Identifiable, Hashable {
    enum Kind {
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

struct Message: Identifiable, Hashable {
    enum Sender: Hashable {
        case me
        case other(String)
    }

    let id: String
    var sender: Sender
    var body: String
    var sentAt: Date
    var isRead: Bool
}
