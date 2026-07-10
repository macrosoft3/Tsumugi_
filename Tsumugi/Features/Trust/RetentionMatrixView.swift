import SwiftUI

struct RetentionMatrixView: View {
    @Environment(\.dismiss) private var dismiss
    private let rows = RetentionMatrixRow.defaults
    var showsCloseButton = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("データ保持と削除", systemImage: "tray.and.arrow.down")
                        .font(.title3.weight(.semibold))
                    Text("Tsumugiで扱う情報と、削除時の考え方を確認できます。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            } footer: {
                Text("アカウント削除ではログインを無効化し、識別情報を匿名化します。安全対応や通信相手との整合に必要な記録は、定めた期間だけ保持します。")
            }

            Section("現在のアプリでの扱い") {
                Label("プロフィールからアカウント削除を依頼できます。削除後はログインできません。", systemImage: "person.crop.circle.badge.minus")
                Label("現在のアプリはTsumugi APIでアカウント、会話、通報、公開投稿を保存・同期します。", systemImage: "server.rack")
            }

            Section("保持と削除の考え方") {
                ForEach(rows) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(row.category)
                            .font(.headline)

                        Text(row.productionRule)
                            .font(.subheadline)

                        Text(row.deletionRule)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("保持と削除")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct RetentionMatrixRow: Identifiable {
    let id = UUID()
    let category: String
    let productionRule: String
    let deletionRule: String

    static let defaults: [RetentionMatrixRow] = [
        RetentionMatrixRow(
            category: "アカウント",
            productionRule: "メール、表示名、Tsumugi ID、プロフィールをアカウント提供に必要な期間だけ保持します。",
            deletionRule: "退会時はセッションと通知端末を無効化し、メール、表示名、Tsumugi IDを匿名化します。"
        ),
        RetentionMatrixRow(
            category: "友だち関係",
            productionRule: "友だち、申請、ブロック状態は利用者間のつながりを維持するために保持します。",
            deletionRule: "退会時に友だち関係を削除し、未処理の申請を取り消します。"
        ),
        RetentionMatrixRow(
            category: "メッセージ",
            productionRule: "1対1、グループ、添付データは通信の秘密を前提に扱い、本文ログ化を避けます。",
            deletionRule: "退会後の送信者表示を匿名化し、会話参加を終了します。本文の削除期間は運用方針で定めます。"
        ),
        RetentionMatrixRow(
            category: "通報記録",
            productionRule: "通報対象、理由、補足、対応履歴を安全対応に必要な範囲で保持します。",
            deletionRule: "虚偽通報、権利侵害、法的要請に備え、保存期間と開示範囲を分けます。"
        ),
        RetentionMatrixRow(
            category: "バックアップ",
            productionRule: "サーバー保存を導入する場合は、バックアップを国内リージョン優先で設計します。",
            deletionRule: "退会後のバックアップ残存期間と復元時の再削除手順を利用者向けに説明します。"
        ),
        RetentionMatrixRow(
            category: "セキュリティログ",
            productionRule: "不正アクセス対策に必要なIP、リクエストID、エラーコードを短期保持します。",
            deletionRule: "メッセージ本文や認証情報を含めず、短期保持と事故対応時の延長条件を分けます。"
        )
    ]
}

#Preview("Retention Matrix") {
    NavigationStack {
        RetentionMatrixView()
    }
}
