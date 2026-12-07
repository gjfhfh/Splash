import SwiftUI

struct SplashView: View {
    private static let imageDuration: UInt64 = 2_000_000_000

    let content: SplashContent
    let onFinish: () -> Void
    let onFailure: () -> Void

    @State private var revealed = false

    var body: some View {
        ZStack {
            // Копия системного Launch Screen: с нее начинаем, чтобы не было скачка.
            Color("LaunchBackground")
            Image("LaunchLogo")

            media.opacity(revealed ? 1 : 0)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var media: some View {
        switch content {
        case .defaultImage:
            still(Image("DefaultSplash"))
        case .image(let image):
            still(Image(uiImage: image))
        case .video(let url):
            SplashVideoView(url: url, onReady: reveal, onFinish: onFinish, onFailure: onFailure)
        }
    }

    private func still(_ image: Image) -> some View {
        Color.clear
            .overlay(image.resizable().scaledToFill())
            .clipped()
            .onAppear(perform: reveal)
            .task {
                do {
                    try await Task.sleep(nanoseconds: Self.imageDuration)
                    onFinish()
                } catch {}
            }
    }

    private func reveal() {
        withAnimation(.easeIn(duration: 0.25)) {
            revealed = true
        }
    }
}
