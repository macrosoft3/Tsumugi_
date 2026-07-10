import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(TsumugiSession.self) private var session

    var body: some View {
        @Bindable var router = router

        Group {
            if session.isRestoring {
                ProgressView("アカウントを確認中")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if session.isAuthenticated {
                TabView(selection: $router.selectedTab) {
                NavigationStack {
                    HomeView()
                }
                .tabItem {
                    Label(AppTab.home.title, systemImage: AppTab.home.symbolName)
                }
                .tag(AppTab.home)

                NavigationStack(path: $router.chatPath) {
                    ChatListView()
                }
                .tabItem {
                    Label(AppTab.chats.title, systemImage: AppTab.chats.symbolName)
                }
                .tag(AppTab.chats)

                NavigationStack {
                    OpenFeedView()
                }
                .tabItem {
                    Label(AppTab.open.title, systemImage: AppTab.open.symbolName)
                }
                .tag(AppTab.open)

                NavigationStack {
                    FriendsView()
                }
                .tabItem {
                    Label(AppTab.friends.title, systemImage: AppTab.friends.symbolName)
                }
                .tag(AppTab.friends)

                NavigationStack {
                    ProfileView()
                }
                .tabItem {
                    Label(AppTab.profile.title, systemImage: AppTab.profile.symbolName)
                }
                .tag(AppTab.profile)
                }
                .tint(.tsumugiIndigo)
            } else {
                OnboardingLoginView()
            }
        }
        .task {
            await session.restoreRemoteSession()
        }
        .alert(
            "操作を完了できませんでした",
            isPresented: Binding(
                get: { session.isAuthenticated && session.userFacingError != nil },
                set: { if !$0 { session.userFacingError = nil } }
            )
        ) {
            Button("閉じる", role: .cancel) {
                session.userFacingError = nil
            }
        } message: {
            Text(session.userFacingError ?? "時間をおいて再度お試しください。")
        }
    }
}

#Preview("Root") {
    RootView()
        .environment(AppRouter())
        .environment(TsumugiSession.demo())
}
