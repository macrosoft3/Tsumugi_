import SwiftUI

struct ChatListView: View {
    @Environment(AppRouter.self) private var router
    private let conversations = TsumugiFixtures.conversations

    var body: some View {
        List {
            Section {
                ForEach(conversations) { conversation in
                    NavigationLink(value: conversation) {
                        ConversationRow(conversation: conversation)
                    }
                    .accessibilityIdentifier("conversation-\(conversation.id)")
                }
            } header: {
                Text("会話")
            } footer: {
                Text("MVPではテキストメッセージ、既読、ミュート、削除状態を優先します。")
            }
        }
        .navigationTitle("チャット")
        .navigationDestination(for: Conversation.self) { conversation in
            ConversationDetailView(conversation: conversation)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .accessibilityLabel("新規メッセージ")
            }
        }
        .onAppear {
            guard let focusedID = router.focusedConversationID,
                  conversations.contains(where: { $0.id == focusedID }) else {
                return
            }
            router.focusedConversationID = nil
        }
    }
}

private struct ConversationRow: View {
    let conversation: Conversation

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(title: conversation.title, systemName: conversation.kind == .group ? "person.3.fill" : "person.fill")

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(conversation.title)
                        .font(.headline)
                    if conversation.isMuted {
                        Image(systemName: "bell.slash")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(conversation.messages.last?.body ?? "メッセージはありません")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if conversation.unreadCount > 0 {
                Text("\(conversation.unreadCount)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(minWidth: 24, minHeight: 24)
                    .background(.tsumugiCoral, in: Circle())
                    .accessibilityLabel("未読 \(conversation.unreadCount) 件")
            }
        }
        .padding(.vertical, 6)
    }
}

#Preview("Chats") {
    NavigationStack {
        ChatListView()
            .environment(AppRouter())
    }
}
