import Foundation

nonisolated enum TsumugiFixtures {
    static let profile = UserProfile(
        id: "me",
        displayName: "Masuda",
        tsumugiID: "masuda",
        bio: "家族、友人、仕事仲間との連絡を安心して続けるための場所。",
        visibility: .friendsOnly
    )

    static let friends: [Friend] = [
        Friend(id: "f1", name: "佐藤 花", tsumugiID: "hana_sato", status: .connected, note: "家族グループ"),
        Friend(id: "f2", name: "田中 翔", tsumugiID: "sho_tanaka", status: .connected, note: "プロジェクト"),
        Friend(id: "f3", name: "高橋 直", tsumugiID: "nao_t", status: .pending, note: "申請受信"),
        Friend(id: "f4", name: "地域連絡会", tsumugiID: "machi_info", status: .requested, note: "承認待ち")
    ]

    static let conversations: [Conversation] = [
        Conversation(
            id: "family",
            title: "家族",
            kind: .group,
            unreadCount: 2,
            isMuted: false,
            members: ["Masuda", "佐藤 花", "佐藤 蓮"],
            messages: [
                Message(id: "m1", sender: .other("佐藤 花"), body: "週末の予定をここで確認しましょう。", sentAt: .now.addingTimeInterval(-3600), isRead: true),
                Message(id: "m2", sender: .me, body: "了解です。買い物リストも共有します。", sentAt: .now.addingTimeInterval(-2800), isRead: true),
                Message(id: "m3", sender: .other("佐藤 蓮"), body: "帰りは18時ごろです。", sentAt: .now.addingTimeInterval(-900), isRead: false)
            ]
        ),
        Conversation(
            id: "project",
            title: "Tsumugi準備室",
            kind: .group,
            unreadCount: 0,
            isMuted: true,
            members: ["Masuda", "田中 翔", "高橋 直"],
            messages: [
                Message(id: "m4", sender: .other("田中 翔"), body: "プロフィールと友だち申請の動線を先に固めたいです。", sentAt: .now.addingTimeInterval(-7200), isRead: true),
                Message(id: "m5", sender: .me, body: "まずはテキスト中心で、通知も控えめに整えます。", sentAt: .now.addingTimeInterval(-6800), isRead: true)
            ]
        ),
        Conversation(
            id: "nao",
            title: "高橋 直",
            kind: .direct,
            unreadCount: 1,
            isMuted: false,
            members: ["Masuda", "高橋 直"],
            messages: [
                Message(id: "m6", sender: .other("高橋 直"), body: "Tsumugi IDで検索できました。", sentAt: .now.addingTimeInterval(-1800), isRead: false)
            ]
        )
    ]

    static let openPosts: [OpenPost] = [
        OpenPost(
            id: "open-1",
            authorID: "f2",
            authorName: "田中 翔",
            authorTsumugiID: "sho_tanaka",
            body: "公開の場では短く、落ち着いた近況だけを共有します。",
            createdAt: .now.addingTimeInterval(-2400),
            isReported: false,
            isHidden: false
        ),
        OpenPost(
            id: "open-2",
            authorID: "me",
            authorName: "Masuda",
            authorTsumugiID: "masuda",
            body: "Tsumugiの公開投稿は、親しい会話を邪魔しない控えめな発見面として育てます。",
            createdAt: .now.addingTimeInterval(-7200),
            isReported: false,
            isHidden: false
        )
    ]

    static let notificationSettings = NotificationSettings(
        messagesEnabled: true,
        friendRequestsEnabled: true,
        groupInvitesEnabled: true,
        showMessagePreview: false
    )

    static let safetyReports: [SafetyReport] = []
}
