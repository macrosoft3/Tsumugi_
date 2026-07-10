import SwiftUI

struct OpenFeedView: View {
    @Environment(TsumugiSession.self) private var session
    @State private var postBody = ""
    @State private var reportedPostID: OpenPost.ID?

    private var visiblePosts: [OpenPost] {
        session.openPosts.filter { !$0.isHidden }
    }

    private var remainingCount: Int {
        280 - postBody.count
    }

    private var canPost: Bool {
        let trimmed = postBody.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= 280
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text("公開のひとこと")
                        .font(.headline)
                    TextField("近況や発見を短く共有", text: $postBody, axis: .vertical)
                        .lineLimit(3...5)
                    HStack {
                        Text("\(remainingCount)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(remainingCount < 0 ? .red : .secondary)
                        Spacer()
                        Button {
                            publish()
                        } label: {
                            Label("投稿", systemImage: "paperplane.fill")
                        }
                        .disabled(!canPost)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("フィード") {
                if visiblePosts.isEmpty {
                    ContentUnavailableView("公開投稿はありません", systemImage: "sparkles")
                } else {
                    ForEach(visiblePosts) { post in
                        OpenPostRow(post: post) {
                            Task {
                                await session.reportOpenPostRemote(post.id, reason: .other, detail: "")
                                if session.userFacingError == nil {
                                    reportedPostID = post.id
                                }
                            }
                        } block: {
                            Task { await session.blockOpenAuthorRemote(post.authorID) }
                        }
                    }
                }
            }
        }
        .navigationTitle("オープン")
        .alert("通報を受け付けました", isPresented: Binding(
            get: { reportedPostID != nil },
            set: { if !$0 { reportedPostID = nil } }
        )) {
            Button("OK", role: .cancel) {
                reportedPostID = nil
            }
        } message: {
            Text("必要に応じてこの投稿を非表示にしました。")
        }
    }

    private func publish() {
        guard canPost else { return }
        let body = postBody
        Task {
            if await session.publishOpenPostRemote(body: body) {
                postBody = ""
            }
        }
    }
}

private struct OpenPostRow: View {
    let post: OpenPost
    let report: () -> Void
    let block: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                AvatarView(title: post.authorName, systemName: "person.fill", size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.authorName)
                        .font(.headline)
                    Text("@\(post.authorTsumugiID)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Button(role: .destructive, action: report) {
                        Label("通報", systemImage: "exclamationmark.bubble")
                    }
                    Button(role: .destructive, action: block) {
                        Label("ブロック", systemImage: "hand.raised")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .imageScale(.large)
                }
                .accessibilityLabel("投稿操作")
            }

            Text(post.body)
                .font(.body)
                .textSelection(.enabled)

            Text(post.createdAt, style: .relative)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}

#Preview("Open") {
    NavigationStack {
        OpenFeedView()
            .environment(TsumugiSession.signedInDemo())
    }
}
