import SwiftUI

struct ConversationDetailView: View {
    let conversation: Conversation
    @State private var draft = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(conversation.messages) { message in
                        MessageBubble(message: message)
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))

            composer
        }
        .navigationTitle(conversation.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                } label: {
                    Image(systemName: conversation.isMuted ? "bell.slash" : "bell")
                }
                .accessibilityLabel(conversation.isMuted ? "ミュート中" : "通知オン")
            }
        }
    }

    private var composer: some View {
        HStack(spacing: 10) {
            TextField("メッセージ", text: $draft, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)
                .accessibilityIdentifier("message-composer")

            Button {
                draft = ""
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("送信")
        }
        .padding()
        .background(.background)
    }
}

private struct MessageBubble: View {
    let message: Message

    var isMine: Bool {
        if case .me = message.sender { true } else { false }
    }

    var body: some View {
        HStack {
            if isMine { Spacer(minLength: 48) }

            VStack(alignment: isMine ? .trailing : .leading, spacing: 4) {
                if !isMine {
                    Text(senderName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(message.body)
                    .font(.body)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .foregroundStyle(isMine ? .white : .primary)
                    .background(isMine ? .tsumugiIndigo : Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text(message.isRead ? "既読" : "未読")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if !isMine { Spacer(minLength: 48) }
        }
    }

    private var senderName: String {
        switch message.sender {
        case .me:
            "自分"
        case .other(let name):
            name
        }
    }
}

#Preview("Conversation") {
    NavigationStack {
        ConversationDetailView(conversation: TsumugiFixtures.conversations[0])
    }
}
