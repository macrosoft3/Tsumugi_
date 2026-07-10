import SwiftUI

struct ConversationDetailView: View {
    private enum PresentedSheet: Identifiable {
        case conversationInfo
        case reportMessage(Message.ID)

        var id: String {
            switch self {
            case .conversationInfo:
                "conversation-info"
            case .reportMessage(let id):
                "report-message-\(id)"
            }
        }
    }

    @Environment(TsumugiSession.self) private var session
    let conversationID: Conversation.ID
    @State private var draft = ""
    @State private var presentedSheet: PresentedSheet?
    @FocusState private var isComposerFocused: Bool

    var body: some View {
        if let conversation = session.conversation(id: conversationID) {
            ScrollView {
                LazyVStack(spacing: 12) {
                    if conversation.kind == .group {
                        GroupSummaryView(conversation: conversation)
                    }

                    ForEach(conversation.messages) { message in
                        MessageBubble(message: message)
                            .contextMenu {
                                if message.isMine {
                                    Button(role: .destructive) {
                                        Task { await session.deleteMessageRemote(message.id, in: conversation.id) }
                                    } label: {
                                        Label("削除", systemImage: "trash")
                                    }
                                } else {
                                    Button(role: .destructive) {
                                        presentedSheet = .reportMessage(message.id)
                                    } label: {
                                        Label("通報", systemImage: "exclamationmark.bubble")
                                    }
                                }
                            }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                composer
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(conversation.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        presentedSheet = .conversationInfo
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("会話詳細")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await session.toggleMuteRemote(for: conversation.id) }
                    } label: {
                        Image(systemName: conversation.isMuted ? "bell.slash" : "bell")
                    }
                    .accessibilityLabel(conversation.isMuted ? "ミュート中" : "通知オン")
                }
            }
            .onAppear {
                Task { await session.markConversationReadRemote(conversation.id) }
            }
            .sheet(item: $presentedSheet) { sheet in
                switch sheet {
                case .conversationInfo:
                    ConversationInfoView(conversationID: conversation.id)
                        .environment(session)
                case .reportMessage(let messageID):
                    SafetyReportSheet(
                        title: "メッセージ",
                        caption: conversation.title
                    ) { reason, detail in
                        Task {
                            await session.reportMessageRemote(
                                messageID,
                                in: conversation.id,
                                reason: reason,
                                detail: detail
                            )
                        }
                    }
                }
            }
        } else {
            ContentUnavailableView("会話が見つかりません", systemImage: "bubble.left.and.bubble.right")
        }
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSendDraft: Bool {
        !trimmedDraft.isEmpty
    }

    private var composer: some View {
        VStack(spacing: 0) {
            Divider()
                .overlay(Color.primary.opacity(0.06))

            HStack(alignment: .bottom, spacing: 10) {
                TextField("メッセージ", text: $draft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...4)
                    .focused($isComposerFocused)
                    .submitLabel(.send)
                    .onSubmit(sendDraft)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(minHeight: 46)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(
                                isComposerFocused ? Color.tsumugiMint.opacity(0.75) : Color.primary.opacity(0.08),
                                lineWidth: isComposerFocused ? 1.2 : 1
                            )
                    }
                    .accessibilityIdentifier("message-composer")

                Button(action: sendDraft) {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 46, height: 46)
                        .foregroundStyle(canSendDraft ? .white : .secondary)
                        .background(canSendDraft ? Color.tsumugiIndigo : Color(.tertiarySystemFill), in: Circle())
                }
                .buttonStyle(.plain)
                .contentShape(Circle())
                .disabled(!canSendDraft)
                .accessibilityLabel("送信")
                .accessibilityHint(canSendDraft ? "メッセージを送信します" : "メッセージを入力すると送信できます")
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 10)
        }
        .background(.regularMaterial)
        .animation(.snappy(duration: 0.18), value: isComposerFocused)
        .animation(.snappy(duration: 0.18), value: canSendDraft)
    }

    private func sendDraft() {
        guard canSendDraft else { return }
        let body = draft
        Task {
            if await session.sendMessageRemote(in: conversationID, body: body) {
                draft = ""
            }
        }
    }
}

private struct GroupSummaryView: View {
    let conversation: Conversation

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("\(conversation.members.count)人のグループ", systemImage: "person.3")
                .font(.subheadline.weight(.semibold))
            Text(conversation.members.joined(separator: "、"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct MessageBubble: View {
    let message: Message

    var isMine: Bool {
        message.isMine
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

                Text(statusText)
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

    private var statusText: String {
        if isMine {
            message.isRead ? "既読" : "送信済み"
        } else {
            message.isRead ? "既読" : "未読"
        }
    }
}

private struct ConversationInfoView: View {
    private struct ReportTarget: Identifiable {
        let id: Conversation.ID
        let title: String
        let caption: String
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(TsumugiSession.self) private var session
    let conversationID: Conversation.ID

    @State private var title = ""
    @State private var selectedInvitees: Set<Friend.ID> = []
    @State private var reportTarget: ReportTarget?

    private var conversation: Conversation? {
        session.conversation(id: conversationID)
    }

    private var inviteCandidates: [Friend] {
        guard let conversation else { return [] }
        return session.connectedFriends.filter { !conversation.members.contains($0.name) }
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            if let conversation {
                Form {
                    Section("会話") {
                        if conversation.kind == .group {
                            TextField("グループ名", text: $title)
                        } else {
                            LabeledContent("名前", value: conversation.title)
                        }
                    }

                    Section("メンバー") {
                        ForEach(conversation.members, id: \.self) { member in
                            Label(member, systemImage: member == session.profile.displayName ? "person.crop.circle" : "person")
                        }
                    }

                    if conversation.kind == .group {
                        Section("招待") {
                            if inviteCandidates.isEmpty {
                                ContentUnavailableView("招待できる友だちはいません", systemImage: "person.2.slash")
                            } else {
                                ForEach(inviteCandidates) { friend in
                                    Toggle(isOn: inviteBinding(for: friend)) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(friend.name)
                                            Text("@\(friend.tsumugiID)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Section("安全") {
                        Button("この会話を通報", role: .destructive) {
                            reportTarget = ReportTarget(
                                id: conversation.id,
                                title: conversation.title,
                                caption: conversation.kind == .group ? "グループ" : "1対1"
                            )
                        }

                        if conversation.kind == .group {
                            Button("グループを退出", role: .destructive) {
                                Task {
                                    if await session.leaveGroupRemote(conversation.id) {
                                        dismiss()
                                    }
                                }
                            }
                        }
                    }
                }
                .navigationTitle("会話詳細")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("閉じる") {
                            dismiss()
                        }
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        Button("保存") {
                            if conversation.kind == .direct {
                                dismiss()
                            } else {
                                Task {
                                    if await session.updateGroupRemote(
                                        conversation.id,
                                        title: title,
                                        memberIDs: selectedInvitees
                                    ) {
                                        dismiss()
                                    }
                                }
                            }
                        }
                        .disabled(!canSave)
                    }
                }
                .onAppear {
                    title = conversation.title
                }
                .sheet(item: $reportTarget) { target in
                    SafetyReportSheet(
                        title: target.title,
                        caption: target.caption
                    ) { reason, detail in
                        Task { await session.reportConversationRemote(target.id, reason: reason, detail: detail) }
                    }
                }
            } else {
                ContentUnavailableView("会話が見つかりません", systemImage: "bubble.left.and.bubble.right")
            }
        }
    }

    private func inviteBinding(for friend: Friend) -> Binding<Bool> {
        Binding {
            selectedInvitees.contains(friend.id)
        } set: { isSelected in
            if isSelected {
                selectedInvitees.insert(friend.id)
            } else {
                selectedInvitees.remove(friend.id)
            }
        }
    }
}

#Preview("Conversation") {
    NavigationStack {
        ConversationDetailView(conversationID: TsumugiFixtures.conversations[0].id)
            .environment(TsumugiSession.demo())
    }
}
