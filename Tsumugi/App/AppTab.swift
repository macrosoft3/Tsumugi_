import SwiftUI

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case home
    case chats
    case open
    case friends
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home:
            "ホーム"
        case .chats:
            "チャット"
        case .open:
            "オープン"
        case .friends:
            "友だち"
        case .profile:
            "プロフィール"
        }
    }

    var symbolName: String {
        switch self {
        case .home:
            "house"
        case .chats:
            "bubble.left.and.bubble.right"
        case .open:
            "sparkles"
        case .friends:
            "person.2"
        case .profile:
            "person.crop.circle"
        }
    }

    @ViewBuilder
    var content: some View {
        switch self {
        case .home:
            HomeView()
        case .chats:
            ChatListView()
        case .open:
            OpenFeedView()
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
