import SwiftUI

struct FriendsView: View {
    @State private var searchText = ""
    private let friends = TsumugiFixtures.friends

    private var filteredFriends: [Friend] {
        guard !searchText.isEmpty else { return friends }
        return friends.filter {
            $0.name.localizedStandardContains(searchText) ||
            $0.tsumugiID.localizedStandardContains(searchText)
        }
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

            Section("友だち") {
                ForEach(filteredFriends) { friend in
                    FriendRow(friend: friend)
                }
            }
        }
        .navigationTitle("友だち")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                } label: {
                    Image(systemName: "qrcode.viewfinder")
                }
                .accessibilityLabel("QRコードで追加")
            }
        }
    }
}

private struct FriendRow: View {
    let friend: Friend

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
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .accessibilityLabel("友だち")
        case .pending:
            Button("承認") {
            }
            .buttonStyle(.borderedProminent)
        case .requested:
            Text("承認待ち")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview("Friends") {
    NavigationStack {
        FriendsView()
    }
}
