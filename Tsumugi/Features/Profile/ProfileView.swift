import SwiftUI

struct ProfileView: View {
    private enum ProfileSheet: Identifiable {
        case editProfile
        case blockedFriends
        case trustCenter
        case retentionMatrix

        var id: String {
            switch self {
            case .editProfile:
                "edit-profile"
            case .blockedFriends:
                "blocked-friends"
            case .trustCenter:
                "trust-center"
            case .retentionMatrix:
                "retention-matrix"
            }
        }
    }

    @Environment(AppRouter.self) private var router
    @Environment(TsumugiSession.self) private var session
    @State private var presentedSheet: ProfileSheet?
    @State private var isShowingDeleteConfirmation = false

    var body: some View {
        @Bindable var session = session

        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 16) {
                        AvatarView(title: session.profile.displayName, systemName: "person.fill", size: 68)

                        VStack(alignment: .leading, spacing: 5) {
                            Text(session.profile.displayName)
                                .font(.title2.weight(.semibold))
                            Text("@\(session.profile.tsumugiID)")
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text(session.profile.bio)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)

                Button {
                    presentedSheet = .editProfile
                } label: {
                    Label("プロフィールを編集", systemImage: "pencil")
                }
            }

            Section("公開範囲") {
                LabeledContent("プロフィール", value: session.profile.visibility.label)
            }

            Section("通知") {
                Toggle("新着メッセージ", isOn: $session.notificationSettings.messagesEnabled)
                Toggle("友だち申請", isOn: $session.notificationSettings.friendRequestsEnabled)
                Toggle("グループ招待", isOn: $session.notificationSettings.groupInvitesEnabled)
                Toggle("通知に本文を表示", isOn: $session.notificationSettings.showMessagePreview)
                    .disabled(!session.notificationSettings.messagesEnabled)
                Button {
                    Task {
                        _ = await PushRegistrationService.shared.requestAuthorizationAndRegister()
                    }
                } label: {
                    Label("端末通知を登録", systemImage: "bell.badge")
                }
                .disabled(!session.notificationSettings.messagesEnabled)
            }

            Section("信頼") {
                Label("国内運用を前提に設計", systemImage: "checkmark.shield")
                Label("通知本文は控えめにできます", systemImage: "bell.slash")
                Label("通信内容を運用ログへ残さない方針", systemImage: "lock.doc")
                Button {
                    presentedSheet = .trustCenter
                } label: {
                    Label("信頼と安全を確認", systemImage: "shield.lefthalf.filled")
                }
            }

            Section("アカウント") {
                if !session.accountEmail.isEmpty {
                    LabeledContent("メール", value: session.accountEmail)
                }
                Label("メールアドレス変更は現在利用できません", systemImage: "envelope")
                    .foregroundStyle(.secondary)
                Label("パスワード変更は現在利用できません", systemImage: "key")
                    .foregroundStyle(.secondary)
                Button("ブロック一覧") {
                    presentedSheet = .blockedFriends
                }
                Button {
                    presentedSheet = .retentionMatrix
                } label: {
                    Label("データ保持と削除", systemImage: "tray.and.arrow.down")
                }
                Button("ログアウト") {
                    router.selectedTab = .home
                    Task { await session.signOutRemote() }
                }
                Button("アカウント削除", role: .destructive) {
                    isShowingDeleteConfirmation = true
                }
            }
        }
        .navigationTitle("プロフィール")
        .onChange(of: session.notificationSettings) { _, _ in
            Task { await session.persistNotificationSettingsRemote() }
        }
        .sheet(item: $presentedSheet) { sheet in
            switch sheet {
            case .editProfile:
                ProfileEditorView()
                    .environment(session)
            case .blockedFriends:
                BlockedFriendsView()
                    .environment(session)
            case .trustCenter:
                NavigationStack {
                    TrustCenterView()
                        .environment(session)
                }
            case .retentionMatrix:
                NavigationStack {
                    RetentionMatrixView(showsCloseButton: true)
                }
            }
        }
        .alert("アカウントを削除しますか？", isPresented: $isShowingDeleteConfirmation) {
            Button("削除", role: .destructive) {
                router.selectedTab = .home
                Task { _ = await session.deleteAccountRemote() }
            }
            Button("キャンセル", role: .cancel) {
            }
        } message: {
            Text("アカウント情報を削除・匿名化し、ログインできない状態にします。この操作は取り消せません。")
        }
    }
}

private struct ProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TsumugiSession.self) private var session

    @State private var displayName: String
    @State private var tsumugiID: String
    @State private var bio: String
    @State private var visibility: ProfileVisibility

    init() {
        _displayName = State(initialValue: "")
        _tsumugiID = State(initialValue: "")
        _bio = State(initialValue: "")
        _visibility = State(initialValue: .friendsOnly)
    }

    private var canSave: Bool {
        !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        TsumugiSession.isValidTsumugiID(tsumugiID)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("プロフィール") {
                    TextField("表示名", text: $displayName)
                        .textContentType(.name)

                    TextField("Tsumugi ID", text: $tsumugiID)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    TextField("自己紹介", text: $bio, axis: .vertical)
                        .lineLimit(3...5)
                }

                Section("公開範囲") {
                    Picker("プロフィール", selection: $visibility) {
                        ForEach(ProfileVisibility.allCases) { visibility in
                            Text(visibility.label)
                                .tag(visibility)
                        }
                    }
                }
            }
            .navigationTitle("プロフィール編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }

                    ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        Task {
                            if await session.updateProfileRemote(
                                displayName: displayName,
                                tsumugiID: tsumugiID,
                                bio: bio,
                                visibility: visibility
                            ) {
                                dismiss()
                            }
                        }
                    }
                    .disabled(!canSave)
                }
            }
            .onAppear {
                displayName = session.profile.displayName
                tsumugiID = session.profile.tsumugiID
                bio = session.profile.bio
                visibility = session.profile.visibility
            }
        }
    }
}

private struct BlockedFriendsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TsumugiSession.self) private var session

    private var blockedFriends: [Friend] {
        session.blockedFriends
    }

    var body: some View {
        NavigationStack {
            List {
                if blockedFriends.isEmpty {
                    ContentUnavailableView("ブロック中の相手はいません", systemImage: "hand.raised")
                } else {
                    Section("ブロック中") {
                        ForEach(blockedFriends) { friend in
                            HStack(spacing: 12) {
                                AvatarView(title: friend.name, systemName: "person.fill")
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(friend.name)
                                    Text("@\(friend.tsumugiID)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Button("解除") {
                                    Task { await session.unblockFriendRemote(friend.id) }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                }
            }
            .navigationTitle("ブロック一覧")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview("Profile") {
    NavigationStack {
        ProfileView()
            .environment(AppRouter())
            .environment(TsumugiSession.signedInDemo())
    }
}
