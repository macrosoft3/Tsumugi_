import SwiftUI

struct ProfileView: View {
    @State private var profile = TsumugiFixtures.profile
    @State private var notificationsEnabled = true

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 16) {
                        AvatarView(title: profile.displayName, systemName: "person.fill", size: 68)

                        VStack(alignment: .leading, spacing: 5) {
                            Text(profile.displayName)
                                .font(.title2.weight(.semibold))
                            Text("@\(profile.tsumugiID)")
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text(profile.bio)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
            }

            Section("公開範囲") {
                Picker("プロフィール", selection: $profile.visibility) {
                    ForEach(ProfileVisibility.allCases) { visibility in
                        Text(visibility.label)
                            .tag(visibility)
                    }
                }
            }

            Section("通知") {
                Toggle("新着メッセージ", isOn: $notificationsEnabled)
                Label("会話ごとのミュート設定に対応予定", systemImage: "bell.badge")
                    .foregroundStyle(.secondary)
            }

            Section("アカウント") {
                Button("メールアドレス変更") {
                }
                Button("パスワード変更") {
                }
                Button("ブロック一覧") {
                }
                Button("アカウント削除", role: .destructive) {
                }
            }
        }
        .navigationTitle("プロフィール")
    }
}

#Preview("Profile") {
    NavigationStack {
        ProfileView()
    }
}
