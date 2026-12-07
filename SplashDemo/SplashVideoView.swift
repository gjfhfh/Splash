import AVFoundation
import SwiftUI

struct SplashVideoView: UIViewRepresentable {
    let url: URL
    let onReady: () -> Void
    let onFinish: () -> Void
    let onFailure: () -> Void

    func makeUIView(context: Context) -> PlayerUIView {
        PlayerUIView(url: url, onReady: onReady, onFinish: onFinish, onFailure: onFailure)
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {}
}

final class PlayerUIView: UIView {
    /// Сколько ждать первый кадр, прежде чем считать файл битым.
    private static let readyTimeout: TimeInterval = 3

    override class var layerClass: AnyClass { AVPlayerLayer.self }

    private let player: AVPlayer
    private var observations: [NSKeyValueObservation] = []
    private var tokens: [NSObjectProtocol] = []

    init(
        url: URL,
        onReady: @escaping () -> Void,
        onFinish: @escaping () -> Void,
        onFailure: @escaping () -> Void
    ) {
        // Беззвучный сплеш не должен останавливать чужую музыку.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)

        let item = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: item)
        player.isMuted = true
        super.init(frame: .zero)

        let playerLayer = layer as! AVPlayerLayer
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill

        observations = [
            playerLayer.observe(\.isReadyForDisplay, options: [.initial, .new]) { layer, _ in
                if layer.isReadyForDisplay { DispatchQueue.main.async(execute: onReady) }
            },
            item.observe(\.status, options: [.new]) { item, _ in
                if item.status == .failed { DispatchQueue.main.async(execute: onFailure) }
            },
        ]

        observe(.AVPlayerItemDidPlayToEndTime, object: item) { onFinish() }
        observe(.AVPlayerItemFailedToPlayToEndTime, object: item) { onFailure() }
        // После сворачивания во время ролика плеер стоит на паузе.
        observe(UIApplication.didBecomeActiveNotification, object: nil) { [weak self] in
            self?.player.play()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + Self.readyTimeout) { [weak self] in
            if let self, !(self.layer as! AVPlayerLayer).isReadyForDisplay { onFailure() }
        }

        player.play()
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        tokens.forEach(NotificationCenter.default.removeObserver)
    }

    private func observe(_ name: Notification.Name, object: Any?, handler: @escaping () -> Void) {
        tokens.append(NotificationCenter.default.addObserver(
            forName: name, object: object, queue: .main
        ) { _ in handler() })
    }
}
