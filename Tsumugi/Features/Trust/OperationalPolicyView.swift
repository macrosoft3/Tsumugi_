import SwiftUI

enum OperationalPolicy: String, CaseIterable, Identifiable {
    case communicationsSecrecy
    case domesticOperation
    case safetyOperations

    var id: String { rawValue }

    var title: String {
        switch self {
        case .communicationsSecrecy:
            "通信の秘密"
        case .domesticOperation:
            "国内運用"
        case .safetyOperations:
            "通報運用"
        }
    }

    var subtitle: String {
        switch self {
        case .communicationsSecrecy:
            "会話内容と通信に近い情報を慎重に扱うための運用方針"
        case .domesticOperation:
            "国内リージョン、委託先、責任範囲を明確にするための方針"
        case .safetyOperations:
            "通報、ブロック、例外対応を会話体験から切り分けて扱う方針"
        }
    }

    var symbolName: String {
        switch self {
        case .communicationsSecrecy:
            "lock.shield"
        case .domesticOperation:
            "building.columns"
        case .safetyOperations:
            "exclamationmark.bubble"
        }
    }

    var sections: [OperationalPolicySection] {
        switch self {
        case .communicationsSecrecy:
            [
                OperationalPolicySection(
                    title: "基本姿勢",
                    body: "メッセージ本文、送受信相手、グループ参加、既読や配信状態など、通信に近い情報を慎重に扱います。通常運用で本文を閲覧、検索、輸出しない前提で設計します。"
                ),
                OperationalPolicySection(
                    title: "例外アクセス",
                    body: "ユーザー通報、本人同意、法的要請、セキュリティ事故、復旧対応などに限定します。理由、承認者、対象範囲、保持期限、監査ログを分けて記録する方針です。"
                ),
                OperationalPolicySection(
                    title: "ログ方針",
                    body: "アプリログや運用ログに、メッセージ本文、認証情報、Pushトークンの平文、完全な認証URLを残さない設計を維持します。"
                )
            ]
        case .domesticOperation:
            [
                OperationalPolicySection(
                    title: "保存地域",
                    body: "利用者データ、バックアップ、監査ログの保存先は国内リージョンを原則にします。例外がある場合は、利用者向け説明と外部送信一覧へ明記します。"
                ),
                OperationalPolicySection(
                    title: "委託先と責任",
                    body: "ホスティング、Push通知、クラッシュ収集、サポートなどの委託先を棚卸しし、運用主体、委託範囲、再委託、障害時連絡経路を確定します。"
                ),
                OperationalPolicySection(
                    title: "透明性",
                    body: "法的照会、漏えい、障害、データ削除の対応方針を、利用者へ説明できる状態にします。"
                )
            ]
        case .safetyOperations:
            [
                OperationalPolicySection(
                    title: "通報の入口",
                    body: "友だち、会話、メッセージ単位の通報を受けられる導線を維持します。通報は会話の静けさを乱さない場所に置き、過剰な警告表示は避けます。"
                ),
                OperationalPolicySection(
                    title: "一次対応",
                    body: "迷惑行為、嫌がらせ、なりすまし、違法・危険な内容を分類し、緊急度、対象範囲、ユーザーへの通知、記録保持を分けて運用します。"
                ),
                OperationalPolicySection(
                    title: "ブロックとの分離",
                    body: "ブロックは利用者本人の安心を即時に守る操作、通報は運用側の確認が必要な記録として扱い、両者を混同しない設計にします。"
                )
            ]
        }
    }
}

struct OperationalPolicySection: Identifiable {
    let id = UUID()
    let title: String
    let body: String
}

struct OperationalPolicyView: View {
    let policy: OperationalPolicy

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label(policy.title, systemImage: policy.symbolName)
                        .font(.title3.weight(.semibold))
                    Text(policy.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            } footer: {
                Text("運用上の判断が必要な場面でも、会話体験を不用意に広げないための考え方です。")
            }

            ForEach(policy.sections) { section in
                Section(section.title) {
                    Text(section.body)
                }
            }
        }
        .navigationTitle(policy.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Operational Policy") {
    NavigationStack {
        OperationalPolicyView(policy: .communicationsSecrecy)
    }
}
