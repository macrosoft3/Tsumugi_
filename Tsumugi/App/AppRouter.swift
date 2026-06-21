import Foundation

@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .chats
    var focusedConversationID: Conversation.ID?

    func handle(url: URL) {
        guard url.scheme == "tsumugi" else { return }

        switch url.host {
        case "friends":
            selectedTab = .friends
        case "profile":
            selectedTab = .profile
        case "chats":
            selectedTab = .chats
            focusedConversationID = url.pathComponents.dropFirst().first
        default:
            selectedTab = .chats
        }
    }
}
