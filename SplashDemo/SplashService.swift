import AVFoundation
import UIKit

struct SplashConfig: Decodable {
    let type: String?
    let url: URL?
}

enum SplashContent {
    case defaultImage
    case image(UIImage)
    case video(URL)
}

final class SplashService {
    /// Единственная зашитая в сборку ссылка.
    static let configURL = URL(string:
        "https://raw.githubusercontent.com/gjfhfh/Splash/main/server-mock/splash/config.json")!

    private enum Kind: String {
        case image, video

        var defaultExtension: String { self == .image ? "png" : "mp4" }
    }

    private let defaults = UserDefaults.standard
    private let lastURLKey = "splash.lastURL"
    private let typeKey = "splash.type"
    private let fileManager = FileManager.default

    private var directory: URL {
        fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }

    private func fileURL(for assetURL: URL, kind: Kind) -> URL {
        let ext = assetURL.pathExtension.lowercased()
        return directory.appendingPathComponent("splash.\(ext.isEmpty ? kind.defaultExtension : ext)")
    }

    /// То, что сейчас запомнено как сохраненный сплеш.
    private var stored: (url: URL, kind: Kind, file: URL)? {
        guard let url = defaults.string(forKey: lastURLKey).flatMap(URL.init(string:)),
              let kind = defaults.string(forKey: typeKey).flatMap(Kind.init(rawValue:))
        else { return nil }
        return (url, kind, fileURL(for: url, kind: kind))
    }

    // MARK: - Старт: только диск, без сети

    func cachedContent() -> SplashContent {
        guard let stored, fileManager.fileExists(atPath: stored.file.path) else {
            return .defaultImage
        }
        switch stored.kind {
        case .video:
            return .video(stored.file)
        case .image:
            guard let data = try? Data(contentsOf: stored.file), let image = UIImage(data: data) else {
                removeCached()
                return .defaultImage
            }
            return .image(image)
        }
    }

    /// Удаляет файл и запомненную ссылку, чтобы следующий `refresh()` скачал все заново.
    func removeCached() {
        if let stored {
            try? fileManager.removeItem(at: stored.file)
        }
        defaults.removeObject(forKey: lastURLKey)
        defaults.removeObject(forKey: typeKey)
    }

    // MARK: - Обновление в фоне

    func refresh() async {
        do {
            let data = try await download(Self.configURL)
            let config = try JSONDecoder().decode(SplashConfig.self, from: data)

            guard let assetURL = config.url else {
                removeCached()
                return
            }
            // Неизвестный type (например, будущий lottie) ничего не меняет.
            guard assetURL.scheme?.lowercased() == "https",
                  let kind = config.type.flatMap(Kind.init(rawValue:))
            else { return }

            let old = stored
            if let old, old.url == assetURL, old.kind == kind,
               fileManager.fileExists(atPath: old.file.path) {
                return
            }

            let assetData = try await download(assetURL)
            let file = fileURL(for: assetURL, kind: kind)
            guard try await isValid(assetData, kind: kind, fileExtension: file.pathExtension) else { return }

            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            try assetData.write(to: file, options: .atomic)
            defaults.set(assetURL.absoluteString, forKey: lastURLKey)
            defaults.set(kind.rawValue, forKey: typeKey)

            // Старый файл убираем только после того, как новый уже на месте.
            if let old, old.file != file {
                try? fileManager.removeItem(at: old.file)
            }
        } catch {
            // Остается то, что было.
        }
    }

    private func download(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    private func isValid(_ data: Data, kind: Kind, fileExtension: String) async throws -> Bool {
        switch kind {
        case .image:
            return UIImage(data: data) != nil
        case .video:
            // AVFoundation проверяет только файл, и ему нужно верное расширение.
            let temporary = fileManager.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension(fileExtension)
            try data.write(to: temporary)
            defer { try? fileManager.removeItem(at: temporary) }
            return try await AVURLAsset(url: temporary).load(.isPlayable)
        }
    }
}
