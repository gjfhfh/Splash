import SwiftUI
import UserNotifications

struct RootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ZStack {
            MainView(deepLink: model.deepLink)
            if model.showSplash {
                SplashView(
                    content: model.splash,
                    onFinish: model.finishSplash,
                    onFailure: model.splashFailed
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .onOpenURL(perform: model.open)
        .task { await model.service.refresh() }
    }
}

struct MainView: View {
    let deepLink: URL?

    var body: some View {
        VStack(spacing: 16) {
            Text("Главный экран")
                .font(.largeTitle.bold())
            if let deepLink {
                Text("Открыто по ссылке:")
                    .foregroundStyle(.secondary)
                Text(deepLink.absoluteString)
                    .font(.title3.monospaced())
            }
            // Нужно только для проверки пушей: само по себе разрешение не запрашивается.
            Button("Разрешить уведомления") {
                UNUserNotificationCenter.current()
                    .requestAuthorization(options: [.alert, .sound]) { _, _ in }
            }
            .padding(.top, 24)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
