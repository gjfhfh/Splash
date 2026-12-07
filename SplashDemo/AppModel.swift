import SwiftUI

/// Живет столько же, сколько процесс, поэтому сплеш бывает только при холодном старте.
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var showSplash = true
    @Published private(set) var splash: SplashContent
    @Published private(set) var deepLink: URL?

    let service = SplashService()
    private var pendingLink: URL?

    init() {
        splash = service.cachedContent()
    }

    /// Общая точка входа для диплинков и пушей.
    func open(_ url: URL) {
        if showSplash {
            pendingLink = url
        } else {
            deepLink = url
        }
    }

    func finishSplash() {
        guard showSplash else { return }
        withAnimation(.easeOut(duration: 0.25)) {
            showSplash = false
        }
        if let pendingLink {
            deepLink = pendingLink
            self.pendingLink = nil
        }
    }

    /// Сохраненное видео не проигралось: тихо откатываемся на дефолт.
    func splashFailed() {
        service.removeCached()
        splash = .defaultImage
    }
}
