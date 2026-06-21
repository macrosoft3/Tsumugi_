import AppIntents
import Foundation

enum TsumugiTabIntentValue: String, AppEnum {
    case chats
    case friends
    case profile

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Tsumugiのタブ")

    static var caseDisplayRepresentations: [TsumugiTabIntentValue: DisplayRepresentation] = [
        .chats: "チャット",
        .friends: "友だち",
        .profile: "プロフィール"
    ]

    var url: URL {
        URL(string: "tsumugi://\(rawValue)")!
    }
}

struct OpenTsumugiTabIntent: AppIntent {
    static var title: LocalizedStringResource = "Tsumugiを開く"
    static var description = IntentDescription("Tsumugiの主要タブを開きます。")
    static var openAppWhenRun = true

    @Parameter(title: "タブ")
    var tab: TsumugiTabIntentValue

    init() {
        tab = .chats
    }

    init(tab: TsumugiTabIntentValue) {
        self.tab = tab
    }

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct TsumugiShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenTsumugiTabIntent(tab: .chats),
            phrases: [
                "\(.applicationName)でチャットを開く",
                "\(.applicationName)の会話を開く"
            ],
            shortTitle: "チャット",
            systemImageName: "bubble.left.and.bubble.right"
        )

        AppShortcut(
            intent: OpenTsumugiTabIntent(tab: .friends),
            phrases: [
                "\(.applicationName)で友だちを開く",
                "\(.applicationName)の友だちを表示"
            ],
            shortTitle: "友だち",
            systemImageName: "person.2"
        )
    }
}
