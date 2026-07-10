import SwiftUI

struct OnboardingLoginView: View {
    private enum Mode: String, CaseIterable, Identifiable {
        case login
        case register

        var id: String { rawValue }
        var title: String { self == .login ? "ログイン" : "新規登録" }
    }

    private enum FocusField {
        case email
        case password
        case displayName
        case tsumugiID
    }

    @Environment(TsumugiSession.self) private var session
    @State private var mode: Mode = .login
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var tsumugiID = ""
    @State private var hasAgreed = false
    @State private var presentedDocument: LegalDocument?
    @FocusState private var focusedField: FocusField?

    private var canBegin: Bool {
        guard TsumugiSession.isValidEmail(email), password.count >= 12 else { return false }
        if mode == .login { return true }
        return !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            TsumugiSession.isValidTsumugiID(tsumugiID) && hasAgreed
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Tsumugi")
                            .font(.largeTitle.weight(.semibold))
                        Text("大切な人と、静かにつながる。")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }

                Section {
                    Picker("方法", selection: $mode) {
                        ForEach(Mode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField("メールアドレス", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .password
                        }

                    SecureField("パスワード", text: $password)
                        .textContentType(mode == .login ? .password : .newPassword)
                        .focused($focusedField, equals: .password)
                        .submitLabel(mode == .login ? .done : .next)
                        .onSubmit {
                            if mode == .register {
                                focusedField = .displayName
                            }
                        }

                    if mode == .register {
                        TextField("表示名", text: $displayName)
                            .textContentType(.name)
                            .focused($focusedField, equals: .displayName)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .tsumugiID
                            }

                        TextField("Tsumugi ID", text: $tsumugiID)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .tsumugiID)
                            .submitLabel(.done)
                    }
                } header: {
                    Text(mode.title)
                } footer: {
                    Text(mode == .login
                         ? "登録済みのメールアドレスとパスワードを入力します。"
                         : "パスワードは12文字以上、Tsumugi IDは英数字と . _ - で3文字以上にします。")
                }

                if mode == .register {
                    Section("確認") {
                        Toggle("利用規約とプライバシーポリシーに同意", isOn: $hasAgreed)
                        ForEach(LegalDocument.allCases) { document in
                            Button {
                                presentedDocument = document
                            } label: {
                                Label(document.title, systemImage: document.symbolName)
                            }
                        }
                        Label("必要な情報だけで始めます", systemImage: "leaf")
                        Label("通知本文はあとから控えめにできます", systemImage: "bell.slash")
                    }
                } else {
                    Section("文書") {
                    ForEach(LegalDocument.allCases) { document in
                        Button {
                            presentedDocument = document
                        } label: {
                            Label(document.title, systemImage: document.symbolName)
                        }
                    }
                    }
                }

                if let error = session.userFacingError {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Button {
                        begin()
                    } label: {
                        if session.isWorking {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Label(mode == .login ? "ログイン" : "Tsumugiをはじめる", systemImage: "arrow.right.circle.fill")
                        }
                    }
                    .disabled(!canBegin || session.isWorking)
                }
            }
            .navigationTitle("ようこそ")
            .scrollDismissesKeyboard(.immediately)
            .sheet(item: $presentedDocument) { document in
                NavigationStack {
                    LegalDocumentView(document: document, showsCloseButton: true)
                }
            }
        }
        .tint(.tsumugiIndigo)
    }

    private func begin() {
        guard canBegin else { return }
        Task {
            switch mode {
            case .login:
                _ = await session.loginRemote(email: email, password: password)
            case .register:
                _ = await session.registerRemote(
                    email: email,
                    password: password,
                    displayName: displayName,
                    tsumugiID: tsumugiID
                )
            }
        }
    }
}

#Preview("Onboarding") {
    OnboardingLoginView()
        .environment(TsumugiSession.demo())
}
