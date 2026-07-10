import SwiftUI

enum LegalDocument: String, CaseIterable, Identifiable {
    case terms
    case privacy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .terms:
            "利用規約"
        case .privacy:
            "プライバシーポリシー"
        }
    }

    var subtitle: String {
        switch self {
        case .terms:
            "Tsumugi を静かな連絡手段として使うための約束"
        case .privacy:
            "必要最小限の情報と国内運用を前提にした説明"
        }
    }

    var symbolName: String {
        switch self {
        case .terms:
            "doc.text"
        case .privacy:
            "hand.raised"
        }
    }

    var sections: [LegalDocumentSection] {
        switch self {
        case .terms:
            [
                LegalDocumentSection(
                    title: "目的",
                    body: "Tsumugi は、大切な人と確実につながるためのクローズドなコミュニケーションツールです。広告、ショッピング、過剰な発見導線を主目的にしません。"
                ),
                LegalDocumentSection(
                    title: "アカウント",
                    body: "メールアドレス、表示名、Tsumugi ID を使って、本人の連絡先とプロフィールを分けて扱います。なりすまし、迷惑行為、第三者の権利侵害につながる使い方は禁止します。"
                ),
                LegalDocumentSection(
                    title: "会話と安全",
                    body: "友だち、1対1チャット、グループチャットでは、相手を尊重し、必要に応じてブロックや通報を使える設計にします。"
                ),
                LegalDocumentSection(
                    title: "問い合わせと改定",
                    body: "問い合わせ先、発効日、改定履歴は、アプリ内または公式に案内する窓口で確認できるようにします。重要な変更がある場合は、利用者にわかる形で知らせます。"
                )
            ]
        case .privacy:
            [
                LegalDocumentSection(
                    title: "収集する情報",
                    body: "メールアドレス、表示名、Tsumugi ID、プロフィール、友だち関係、会話、通知設定、端末通知トークン、通報、公開投稿を扱います。電話帳、位置情報、写真、カメラは現在のアプリでは使いません。"
                ),
                LegalDocumentSection(
                    title: "利用目的",
                    body: "登録、ログイン、友だち管理、会話の表示、通知設定、通報・ブロックなど、コミュニケーションを成立させる目的に限定します。"
                ),
                LegalDocumentSection(
                    title: "通信の秘密と国内運用",
                    body: "通信内容や通信に近い情報を慎重に扱い、国内運用、外部委託、法的照会対応を透明に説明できる状態を目指します。"
                ),
                LegalDocumentSection(
                    title: "削除と外部送信",
                    body: "アプリ機能の提供に必要な範囲でTsumugi APIとAPNsへ送信します。アカウント削除では、本人確認後に削除または匿名化し、バックアップや監査ログの扱いを運用文書に従って管理します。"
                )
            ]
        }
    }
}

struct LegalDocumentSection: Identifiable {
    let id = UUID()
    let title: String
    let body: String
}

struct LegalDocumentView: View {
    @Environment(\.dismiss) private var dismiss
    let document: LegalDocument
    var showsCloseButton = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label(document.title, systemImage: document.symbolName)
                        .font(.title3.weight(.semibold))
                    Text(document.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            } footer: {
                Text("内容に重要な変更がある場合は、アプリ内または公式に案内する窓口で知らせます。")
            }

            ForEach(document.sections) { section in
                Section(section.title) {
                    Text(section.body)
                        .font(.body)
                        .foregroundStyle(.primary)
                }
            }
        }
        .navigationTitle(document.title)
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

#Preview("Legal Document") {
    NavigationStack {
        LegalDocumentView(document: .privacy)
    }
}
