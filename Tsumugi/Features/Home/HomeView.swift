import SwiftUI

struct HomeView: View {
    @Environment(AppRouter.self) private var router
    @Environment(TsumugiSession.self) private var session

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日のつながり")
                        .font(.title2.weight(.semibold))
                    Text("必要な連絡だけを、静かに確認します。")
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("確認") {
                SummaryRow(
                    title: "未読の会話",
                    value: "\(session.unreadConversations.count)",
                    systemImage: "bubble.left.and.bubble.right",
                    actionTitle: "チャットへ"
                ) {
                    router.selectedTab = .chats
                }

                SummaryRow(
                    title: "友だち申請",
                    value: "\(session.pendingFriendRequests.count)",
                    systemImage: "person.crop.circle.badge.plus",
                    actionTitle: "友だちへ"
                ) {
                    router.selectedTab = .friends
                }

                SummaryRow(
                    title: "公開投稿",
                    value: "\(session.openPosts.filter { !$0.isHidden }.count)",
                    systemImage: "sparkles",
                    actionTitle: "オープンへ"
                ) {
                    router.selectedTab = .open
                }

                SummaryRow(
                    title: "通知本文",
                    value: session.notificationSettings.showMessagePreview ? "表示" : "控えめ",
                    systemImage: "bell.slash",
                    actionTitle: "設定へ"
                ) {
                    router.selectedTab = .profile
                }
            }
        }
        .navigationTitle("ホーム")
    }
}

private struct SummaryRow: View {
    let title: String
    let value: String
    let systemImage: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(.tsumugiIndigo)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                    Text(actionTitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(value)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) \(value)")
    }
}

#Preview("Home") {
    NavigationStack {
        HomeView()
            .environment(AppRouter())
            .environment(TsumugiSession.signedInDemo())
    }
}
