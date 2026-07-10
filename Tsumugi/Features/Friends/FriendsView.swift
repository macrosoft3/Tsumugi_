import SwiftUI

struct FriendsView: View {
    @Environment(AppRouter.self) private var router
    @Environment(TsumugiSession.self) private var session
    @State private var searchText = ""
    @State private var reportedFriend: Friend?

    private var visibleFriends: [Friend] {
        session.friends.filter { $0.status != .blocked }
    }

    private var filteredFriends: [Friend] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return visibleFriends }
        return visibleFriends.filter {
            $0.name.localizedStandardContains(searchText) ||
            $0.tsumugiID.localizedStandardContains(searchText)
        }
    }

    private var normalizedSearchID: String {
        TsumugiSession.normalizedTsumugiID(searchText)
    }

    private var canSendSearchRequest: Bool {
        session.canSendFriendRequest(to: searchText) &&
        filteredFriends.isEmpty
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Tsumugi IDで検索", text: $searchText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .accessibilityIdentifier("friend-search")
            }

            if canSendSearchRequest {
                Section("ID検索") {
                    Button {
                        let requestedID = searchText
                        Task {
                            if await session.sendFriendRequestRemote(to: requestedID) {
                                searchText = ""
                            }
                        }
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("@\(normalizedSearchID)")
                                Text("友だち申請を送る")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "person.crop.circle.badge.plus")
                        }
                    }
                }
            }

            Section("友だち") {
                ForEach(filteredFriends) { friend in
                    FriendRow(friend: friend) {
                        Task { await session.respondToFriendRequestRemote(friend.id, accept: true) }
                    } reject: {
                        Task { await session.respondToFriendRequestRemote(friend.id, accept: false) }
                    } cancel: {
                        Task { await session.cancelFriendRequestRemote(friend.id) }
                    } startChat: {
                        Task {
                            if let conversationID = await session.createConversationRemote(
                                kind: .direct,
                                title: nil,
                                memberIDs: [friend.id]
                            ) {
                                router.openConversation(conversationID)
                            }
                        }
                    } block: {
                        Task { await session.blockFriendRemote(friend.id) }
                    } report: {
                        reportedFriend = friend
                    }
                }
            }
        }
        .navigationTitle("友だち")
        .sheet(item: $reportedFriend) { friend in
            SafetyReportSheet(
                title: friend.name,
                caption: "@\(friend.tsumugiID)"
            ) { reason, detail in
                Task { await session.reportFriendRemote(friend.id, reason: reason, detail: detail) }
            }
        }
    }
}

private struct FriendRow: View {
    let friend: Friend
    let accept: () -> Void
    let reject: () -> Void
    let cancel: () -> Void
    let startChat: () -> Void
    let block: () -> Void
    let report: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(title: friend.name, systemName: "person.fill")

            VStack(alignment: .leading, spacing: 4) {
                Text(friend.name)
                    .font(.headline)
                Text("@\(friend.tsumugiID) ・ \(friend.note)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            statusLabel
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var statusLabel: some View {
        switch friend.status {
        case .connected:
            Menu {
                Button {
                    startChat()
                } label: {
                    Label("チャットを開く", systemImage: "bubble.left")
                }

                Button(role: .destructive) {
                    block()
                } label: {
                    Label("ブロック", systemImage: "hand.raised")
                }

                Button(role: .destructive) {
                    report()
                } label: {
                    Label("通報", systemImage: "exclamationmark.bubble")
                }
            } label: {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.tsumugiMint)
            }
            .accessibilityLabel("友だち操作")
        case .pending:
            Menu {
                Button {
                    accept()
                } label: {
                    Label("承認", systemImage: "checkmark")
                }

                Button(role: .destructive) {
                    reject()
                } label: {
                    Label("拒否", systemImage: "xmark")
                }

                Button(role: .destructive) {
                    report()
                } label: {
                    Label("通報", systemImage: "exclamationmark.bubble")
                }
            } label: {
                Text("申請")
                    .font(.caption)
            }
        case .requested:
            Menu {
                Button(role: .destructive) {
                    cancel()
                } label: {
                    Label("申請を取り消す", systemImage: "xmark")
                }

                Button(role: .destructive) {
                    report()
                } label: {
                    Label("通報", systemImage: "exclamationmark.bubble")
                }
            } label: {
                Text("承認待ち")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .blocked:
            Label("ブロック中", systemImage: "hand.raised")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview("Friends") {
    NavigationStack {
        FriendsView()
            .environment(AppRouter())
            .environment(TsumugiSession.signedInDemo())
    }
}
