import Foundation
import Observation

@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home
    var chatPath: [Conversation.ID] = []
    var focusedConversationID: Conversation.ID?

    func openConversation(_ id: Conversation.ID) {
        selectedTab = .chats
        chatPath = [id]
        focusedConversationID = nil
    }

    func handle(url: URL) {
        guard url.scheme == "tsumugi" else { return }

        switch url.host {
        case "home":
            selectedTab = .home
        case "friends":
            selectedTab = .friends
        case "open":
            selectedTab = .open
        case "profile":
            selectedTab = .profile
        case "chats":
            if let conversationID = url.pathComponents.dropFirst().first {
                openConversation(conversationID)
            } else {
                selectedTab = .chats
            }
        default:
            selectedTab = .home
        }
    }
}
