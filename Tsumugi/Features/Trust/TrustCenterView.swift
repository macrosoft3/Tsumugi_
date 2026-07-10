import SwiftUI

struct TrustCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TsumugiSession.self) private var session

    var body: some View {
        List {
            Section {
                Label("大切な人と静かにつながるため、必要な情報だけを扱います。", systemImage: "checkmark.shield")
                Label("通信内容を運用ログへ残さない方針を掲げています。", systemImage: "lock.doc")
                Label("国内運用を前提に、委託先や外部送信を分けて説明します。", systemImage: "building.columns")
            } header: {
                Text("Tsumugiの姿勢")
            }

            Section {
                ForEach(LegalDocument.allCases) { document in
                    NavigationLink {
                        LegalDocumentView(document: document)
                    } label: {
                        Label(document.title, systemImage: document.symbolName)
                    }
                }
            } header: {
                Text("利用者向け文書")
            } footer: {
                Text("利用規約とプライバシーポリシーでは、アカウント、会話、安全、データの扱いを確認できます。")
            }

            Section {
                ForEach(OperationalPolicy.allCases) { policy in
                    NavigationLink {
                        OperationalPolicyView(policy: policy)
                    } label: {
                        Label(policy.title, systemImage: policy.symbolName)
                    }
                }
            } header: {
                Text("運用方針")
            } footer: {
                Text("通信の秘密、国内運用、通報対応を、日々の会話体験と混ぜずに確認できます。")
            }

            Section {
                NavigationLink {
                    RetentionMatrixView()
                } label: {
                    Label("データ保持と削除", systemImage: "tray.and.arrow.down")
                }
            } header: {
                Text("保持・削除")
            } footer: {
                Text("アカウント削除で扱われる情報と、保持を最小限にする考え方を確認できます。")
            }

            Section {
                NavigationLink {
                    ExternalTransmissionView()
                } label: {
                    Label("外部送信一覧", systemImage: "arrow.up.right.square")
                }
            } header: {
                Text("外部送信")
            } footer: {
                Text("Tsumugi API、APNs、未使用の分析/クラッシュ収集などを分けて確認できます。")
            }

            Section("あなたの通報記録") {
                if session.safetyReports.isEmpty {
                    ContentUnavailableView("通報記録はありません", systemImage: "exclamationmark.bubble")
                } else {
                    ForEach(session.safetyReports) { report in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(report.target.label)
                                .font(.headline)
                            Text(report.reason.label)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if !report.detail.isEmpty {
                                Text(report.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("信頼と安全")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("閉じる") {
                    dismiss()
                }
            }
        }
    }
}

struct SafetyReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let caption: String
    let submit: (SafetyReport.Reason, String) -> Void

    @State private var reason: SafetyReport.Reason = .spam
    @State private var detail = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("対象") {
                    LabeledContent(title, value: caption)
                }

                Section("理由") {
                    Picker("理由", selection: $reason) {
                        ForEach(SafetyReport.Reason.allCases) { reason in
                            Text(reason.label)
                                .tag(reason)
                        }
                    }
                }

                Section {
                    TextField("補足", text: $detail, axis: .vertical)
                        .lineLimit(3...5)
                } footer: {
                    Text("この端末の通報記録に保存します。相手には通知されません。")
                }
            }
            .navigationTitle("通報")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("記録") {
                        submit(reason, detail)
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview("Trust Center") {
    NavigationStack {
        TrustCenterView()
            .environment(TsumugiSession.signedInDemo())
    }
}
