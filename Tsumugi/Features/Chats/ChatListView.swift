import SwiftUI

struct ChatListView: View {
    private enum ChatSheet: Identifiable {
        case newConversation

        var id: String { "new-conversation" }
    }

    @Environment(AppRouter.self) private var router
    @Environment(TsumugiSession.self) private var session
    @State private var presentedSheet: ChatSheet?

    var body: some View {
        List {
            Section {
                ForEach(session.conversations) { conversation in
                    NavigationLink(value: conversation.id) {
                        ConversationRow(conversation: conversation)
                    }
                    .accessibilityIdentifier("conversation-\(conversation.id)")
                }
            } header: {
                Text("会話")
            } footer: {
                Text("テキストメッセージ、既読、ミュート、削除状態を静かに確認できます。")
            }
        }
        .navigationTitle("チャット")
        .navigationDestination(for: Conversation.ID.self) { conversationID in
            ConversationDetailView(conversationID: conversationID)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    presentedSheet = .newConversation
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .accessibilityLabel("新規メッセージ")
            }
        }
        .sheet(item: $presentedSheet) { sheet in
            switch sheet {
            case .newConversation:
                ConversationComposerView()
                    .environment(router)
                    .environment(session)
            }
        }
        .onAppear {
            guard let focusedID = router.focusedConversationID,
                  session.conversations.contains(where: { $0.id == focusedID }) else {
                return
            }
            router.openConversation(focusedID)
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
            .environment(TsumugiSession.signedInDemo())
    }
}
