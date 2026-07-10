import SwiftUI

struct ExternalTransmissionView: View {
    private let rows = ExternalTransmissionRow.defaults

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("外部送信について", systemImage: "arrow.up.right.square")
                        .font(.title3.weight(.semibold))
                    Text("Tsumugiの機能提供に必要な送信先と送信項目を確認できます。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("メッセージ本文を通知へ含めない設計です")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.tsumugiMint)
                }
                .padding(.vertical, 6)
            } footer: {
                Text("分析、クラッシュ収集、外部フォント、CDNなどを追加する場合は、送信先、送信項目、目的、停止可否をこの画面に追加します。")
            }

            Section("現在のアプリ") {
                Label("機能利用時に、Tsumugi APIへアカウント、プロフィール、友だち、会話、通報、公開投稿を送信します。", systemImage: "server.rack")
                Label("通知を許可した場合、APNsへ端末通知のための情報を送ります。通知本文にメッセージ本文は含めません。", systemImage: "bell.badge")
                Label("分析、広告、クラッシュ収集、外部フォント、CDNは使っていません。", systemImage: "checkmark.shield")
            }

            Section("送信先と扱い") {
                ForEach(rows) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(row.name)
                                .font(.headline)
                            Spacer()
                            Text(row.status)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(row.isActive ? .tsumugiMint : .secondary)
                        }

                        Text(row.trigger)
                            .font(.subheadline)

                        Text(row.review)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("外部送信")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ExternalTransmissionRow: Identifiable {
    let id = UUID()
    let name: String
    let trigger: String
    let review: String
    let status: String
    let isActive: Bool

    static let defaults: [ExternalTransmissionRow] = [
        ExternalTransmissionRow(
            name: "Tsumugi API",
            trigger: "アカウント、プロフィール、友だち、会話、既読、通報、公開投稿を保存・同期するために送信します。",
            review: "国内リージョン運用、削除/匿名化、バックアップ、監査ログ、通信の秘密の扱いを運用文書で管理します。",
            status: "接続設定待ち",
            isActive: false
        ),
        ExternalTransmissionRow(
            name: "APNs Push通知",
            trigger: "端末通知のため、端末トークン、通知種別、送信時刻を扱います。",
            review: "通知本文にはメッセージ本文を入れず、APNs秘密鍵はGitへ入れずにSecretsで管理します。",
            status: "利用者が許可",
            isActive: true
        ),
        ExternalTransmissionRow(
            name: "分析",
            trigger: "利用状況分析やイベント計測は現在使っていません。",
            review: "追加する場合は、広告目的に使わない前提、停止方法、匿名化、外部送信の有無を案内します。",
            status: "未使用",
            isActive: false
        ),
        ExternalTransmissionRow(
            name: "クラッシュ収集",
            trigger: "クラッシュ解析SDKは現在使っていません。",
            review: "追加する場合は、メッセージ本文や認証情報を含めないこと、保存地域、委託先、保持期間を確認します。",
            status: "未使用",
            isActive: false
        ),
        ExternalTransmissionRow(
            name: "CDN/外部フォント",
            trigger: "画像CDN、Webフォント、Web版は現在使っていません。",
            review: "追加する場合は、外部送信先、Cookie有無、国内外リージョン、代替手段、利用者向け説明を確認します。",
            status: "未使用",
            isActive: false
        ),
        ExternalTransmissionRow(
            name: "問い合わせ/サポート",
            trigger: "サポートフォーム、メール配信、本人確認サービスは現在使っていません。",
            review: "追加する場合は、送信先、権限、保持期間、削除依頼、法的照会対応との分離を確認します。",
            status: "未使用",
            isActive: false
        )
    ]
}

#Preview("External Transmission") {
    NavigationStack {
        ExternalTransmissionView()
    }
}
