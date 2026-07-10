import SwiftUI

struct ConversationComposerView: View {
    private enum Mode: String, CaseIterable, Identifiable {
        case direct
        case group

        var id: String { rawValue }

        var label: String {
            switch self {
            case .direct:
                "1対1"
            case .group:
                "グループ"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @Environment(TsumugiSession.self) private var session

    @State private var mode: Mode = .direct
    @State private var selectedFriendIDs: Set<Friend.ID> = []
    @State private var groupTitle = ""
    @State private var isCreating = false

    private var canCreate: Bool {
        switch mode {
        case .direct:
            selectedFriendIDs.count == 1
        case .group:
            selectedFriendIDs.count >= 2 &&
            !groupTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("種類", selection: $mode) {
                        ForEach(Mode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if mode == .group {
                    Section("グループ") {
                        TextField("グループ名", text: $groupTitle)
                            .textInputAutocapitalization(.words)
                    }
                }

                Section {
                    ForEach(session.connectedFriends) { friend in
                        Toggle(isOn: selectionBinding(for: friend)) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(friend.name)
                                Text("@\(friend.tsumugiID)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("相手")
                } footer: {
                    Text("連絡先同期は使わず、承認済みの友だちだけを選びます。")
                }
            }
            .navigationTitle("会話を作成")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("作成") {
                        Task { await createConversation() }
                    }
                    .disabled(!canCreate || isCreating)
                }
            }
            .onChange(of: mode) { _, newMode in
                if newMode == .direct, selectedFriendIDs.count > 1 {
                    selectedFriendIDs = Set(selectedFriendIDs.prefix(1))
                }
            }
        }
    }

    private func selectionBinding(for friend: Friend) -> Binding<Bool> {
        Binding {
            selectedFriendIDs.contains(friend.id)
        } set: { isSelected in
            if isSelected {
                if mode == .direct {
                    selectedFriendIDs = [friend.id]
                } else {
                    selectedFriendIDs.insert(friend.id)
                }
            } else {
                selectedFriendIDs.remove(friend.id)
            }
        }
    }

    private func createConversation() async {
        isCreating = true
        defer { isCreating = false }
        let kind: Conversation.Kind = mode == .direct ? .direct : .group
        let conversationID = await session.createConversationRemote(
            kind: kind,
            title: mode == .group ? groupTitle : nil,
            memberIDs: Array(selectedFriendIDs)
        )

        if let conversationID {
            dismiss()
            router.openConversation(conversationID)
        }
    }
}

#Preview("Conversation Composer") {
    ConversationComposerView()
        .environment(AppRouter())
        .environment(TsumugiSession.signedInDemo())
}
