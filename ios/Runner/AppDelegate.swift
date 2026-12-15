import Flutter
import ImageIO
import PDFKit
import UIKit
import UserNotifications
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let scanner = FlutterMethodChannel(
      name: "app.certy/scan",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    scanner.setMethodCallHandler { call, result in
      guard call.method == "recognize" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: Any],
            let path = arguments["path"] as? String,
            let pdf = arguments["pdf"] as? Bool else {
        result(FlutterError(code: "invalid", message: nil, details: nil))
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let url = URL(fileURLWithPath: path)
        defer {
          // UIDocumentPickerViewController imports a temporary copy with asCopy.
          let temp = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
          if url.resolvingSymlinksInPath().path.hasPrefix(temp.path + "/") {
            try? FileManager.default.removeItem(at: url)
          }
        }
        do {
          let text = try readCertificate(url, pdf: pdf)
          DispatchQueue.main.async { result(text) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "unreadable", message: nil, details: nil))
          }
        }
      }
    }
  }
}

private func readCertificate(_ url: URL, pdf: Bool) throws -> String {
  let image: CGImage
  if pdf {
    guard let document = PDFDocument(url: url), !document.isLocked,
          let page = document.page(at: 0) else {
      throw CocoaError(.fileReadCorruptFile)
    }
    if let text = page.string, text.filter({ $0.isLetter }).count >= 10 {
      return text
    }
    let size = page.bounds(for: .mediaBox).size
    let scale = 2400 / max(size.width, size.height)
    guard scale.isFinite, scale > 0,
          let thumbnail = page.thumbnail(
            of: CGSize(width: size.width * scale, height: size.height * scale),
            for: .mediaBox
          ).cgImage else {
      throw CocoaError(.fileReadCorruptFile)
    }
    image = thumbnail
  } else {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: 2400,
    ]
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let thumbnail = CGImageSourceCreateThumbnailAtIndex(
            source, 0, options as CFDictionary
          ) else {
      throw CocoaError(.fileReadCorruptFile)
    }
    image = thumbnail
  }
  let request = VNRecognizeTextRequest()
  request.recognitionLevel = .accurate
  request.recognitionLanguages = ["ko-KR", "en-US"]
  request.usesLanguageCorrection = false
  let handler = VNImageRequestHandler(cgImage: image, options: [:])
  try handler.perform([request])
  return (request.results ?? []).compactMap {
    $0.topCandidates(1).first?.string
  }.joined(separator: "\n")
}
