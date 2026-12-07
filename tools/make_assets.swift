// Генерирует все демо-ассеты. Запуск из папки SplashDemo: swift tools/make_assets.swift
import AppKit
import AVFoundation

let catalog = "SplashDemo/Assets.xcassets"
let server = "server-mock/splash"
let launch = NSColor(srgbRed: 0.11, green: 0.13, blue: 0.18, alpha: 1)

func write(_ text: String, to path: String) {
    try! text.write(toFile: path, atomically: true, encoding: .utf8)
}

func folder(_ path: String) {
    try! FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
}

/// Рисует в координатах с началом слева внизу.
func draw(into context: CGContext, _ body: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    body()
    NSGraphicsContext.restoreGraphicsState()
}

func png(_ width: Int, _ height: Int, to path: String, _ body: () -> Void) {
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    draw(into: context, body)
    let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

/// Логотип: белое кольцо с точкой в квадрате size x size.
func logo(center: CGPoint, size: CGFloat) {
    NSColor.white.setStroke()
    NSColor.white.setFill()
    let ring = NSBezierPath(ovalIn: CGRect(
        x: center.x - size * 0.4, y: center.y - size * 0.4, width: size * 0.8, height: size * 0.8))
    ring.lineWidth = size * 0.1
    ring.stroke()
    NSBezierPath(ovalIn: CGRect(
        x: center.x - size * 0.14, y: center.y - size * 0.14, width: size * 0.28, height: size * 0.28)).fill()
}

func title(_ text: String, y: CGFloat, width: CGFloat, size: CGFloat) {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    (text as NSString).draw(
        in: CGRect(x: 0, y: y, width: width, height: size * 1.4),
        withAttributes: [
            .font: NSFont.boldSystemFont(ofSize: size),
            .foregroundColor: NSColor.white,
            .paragraphStyle: style,
        ])
}

// Макет 393 x 852 pt @3x
let W = 1179, H = 2556
let center = CGPoint(x: W / 2, y: H / 2)

// Каталог ассетов
let info = "\"info\" : { \"author\" : \"xcode\", \"version\" : 1 }"
folder("\(catalog)/LaunchLogo.imageset")
folder("\(catalog)/DefaultSplash.imageset")
folder("\(catalog)/LaunchBackground.colorset")
folder(server)
write("{ \(info) }\n", to: "\(catalog)/Contents.json")
write("""
{ "colors" : [ { "idiom" : "universal", "color" : { "color-space" : "srgb",
  "components" : { "red" : "0.110", "green" : "0.130", "blue" : "0.180", "alpha" : "1.000" } } } ],
  \(info) }

""", to: "\(catalog)/LaunchBackground.colorset/Contents.json")

for scale in [2, 3] {
    png(120 * scale, 120 * scale, to: "\(catalog)/LaunchLogo.imageset/logo@\(scale)x.png") {
        logo(center: CGPoint(x: 60 * scale, y: 60 * scale), size: CGFloat(120 * scale))
    }
}
write("""
{ "images" : [
  { "idiom" : "universal", "scale" : "2x", "filename" : "logo@2x.png" },
  { "idiom" : "universal", "scale" : "3x", "filename" : "logo@3x.png" } ],
  \(info) }

""", to: "\(catalog)/LaunchLogo.imageset/Contents.json")

png(W, H, to: "\(catalog)/DefaultSplash.imageset/default.png") {
    launch.setFill()
    NSRect(x: 0, y: 0, width: W, height: H).fill()
    logo(center: center, size: 360)
    title("Дефолтный сплеш", y: 360, width: CGFloat(W), size: 72)
}
write("""
{ "images" : [ { "idiom" : "universal", "filename" : "default.png" } ], \(info) }

""", to: "\(catalog)/DefaultSplash.imageset/Contents.json")

// Картинки для сервера
for (name, text, top, bottom) in [
    ("newyear.png", "С Новым годом!",
     NSColor(srgbRed: 0.05, green: 0.20, blue: 0.45, alpha: 1), NSColor(srgbRed: 0.55, green: 0.05, blue: 0.20, alpha: 1)),
    ("spring.png", "Весна пришла",
     NSColor(srgbRed: 0.10, green: 0.55, blue: 0.35, alpha: 1), NSColor(srgbRed: 0.90, green: 0.45, blue: 0.55, alpha: 1)),
] {
    png(W, H, to: "\(server)/\(name)") {
        NSGradient(starting: bottom, ending: top)!.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: 90)
        logo(center: center, size: 360)
        title(text, y: 760, width: CGFloat(W), size: 110)
    }
}

// Видео: 3 секунды, первый кадр совпадает с Launch Screen
let videoURL = URL(fileURLWithPath: "\(server)/intro.mp4")
try? FileManager.default.removeItem(at: videoURL)
let vw = 720, vh = 1560, fps = 30, frames = 90
let writer = try! AVAssetWriter(outputURL: videoURL, fileType: .mp4)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: vw, AVVideoHeightKey: vh,
])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: vw, kCVPixelBufferHeightKey as String: vh,
])
writer.add(input)
writer.startWriting()
writer.startSession(atSourceTime: .zero)

for frame in 0..<frames {
    while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.01) }
    var buffer: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
    CVPixelBufferLockBaseAddress(buffer!, [])
    let context = CGContext(
        data: CVPixelBufferGetBaseAddress(buffer!), width: vw, height: vh, bitsPerComponent: 8,
        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer!), space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    let progress = CGFloat(frame) / CGFloat(frames - 1)
    draw(into: context) {
        launch.setFill()
        NSRect(x: 0, y: 0, width: vw, height: vh).fill()
        let middle = CGPoint(x: vw / 2, y: vh / 2)
        for i in 0..<3 {
            let phase = (progress * 2 + CGFloat(i) / 3).truncatingRemainder(dividingBy: 1)
            let radius = 120 + phase * 500
            NSColor(srgbRed: 0.35, green: 0.75, blue: 1, alpha: (1 - phase) * min(progress * 5, 1)).setStroke()
            let wave = NSBezierPath(ovalIn: CGRect(
                x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2))
            wave.lineWidth = 12
            wave.stroke()
        }
        logo(center: middle, size: 220)
        title("Видео-сплеш", y: 300, width: CGFloat(vw), size: 64)
    }
    CVPixelBufferUnlockBaseAddress(buffer!, [])
    adaptor.append(buffer!, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps)))
}
input.markAsFinished()
let done = DispatchSemaphore(value: 0)
writer.finishWriting { done.signal() }
done.wait()
print("Готово: \(writer.status == .completed)")
