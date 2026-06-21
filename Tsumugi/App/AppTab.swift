import SwiftUI

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case chats
    case friends
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chats:
            "チャット"
        case .friends:
            "友だち"
        case .profile:
            "プロフィール"
        }
    }

    var symbolName: String {
        switch self {
        case .chats:
            "bubble.left.and.bubble.right"
        case .friends:
            "person.2"
        case .profile:
            "person.crop.circle"
        }
    }

    @ViewBuilder
    var content: some View {
        switch self {
        case .chats:
            ChatListView()
        case .friends:
            FriendsView()
        case .profile:
            ProfileView()
        }
    }

    var deepLink: URL {
        URL(string: "tsumugi://\(rawValue)")!
    }
}
