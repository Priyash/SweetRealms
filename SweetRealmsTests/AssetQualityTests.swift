import UIKit
import XCTest
@testable import SweetRealms

/// Compression must save space and not beauty: every compressed picture is compared with its painting.
final class AssetQualityTests: XCTestCase {
    func testCompressedPicturesStayTrueToThePaintings() throws {
        let catalog = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("SweetRealms/Assets.xcassets")
        let files = try XCTUnwrap(FileManager.default.enumerator(at: catalog, includingPropertiesForKeys: nil)?.allObjects as? [URL])
        var checked = 0, worst = (name: "", value: Double.infinity)
        for contents in files where contents.lastPathComponent == "Contents.json" && contents.path.contains(".imageset/") {
            guard try String(contentsOf: contents, encoding: .utf8).contains("lossy") else { continue }
            let folder = contents.deletingLastPathComponent(), name = folder.deletingPathExtension().lastPathComponent
            let painting = try XCTUnwrap(files.first { $0.deletingLastPathComponent() == folder && $0.pathExtension == "png" })
            let quality = try autoreleasepool { () -> Double in
                let original = try XCTUnwrap(UIImage(contentsOfFile: painting.path)?.cgImage), shipped = try XCTUnwrap(UIImage(named: name)?.cgImage, name)
                XCTAssertEqual(original.width, shipped.width, "\(name) lost resolution")
                return try signal(original, shipped)
            }
            print("QUALITY \(name) \(Int(quality.rounded())) dB")
            if quality < worst.value { worst = (name, quality) }
            checked += 1
        }
        print("QUALITY checked \(checked), worst \(worst)")
        XCTAssertGreaterThan(checked, 20)
        XCTAssertGreaterThan(worst.value, 42, "\(worst.name) has lost visible detail")
    }

    /// Peak signal-to-noise ratio of two pictures as they appear on screen.
    private func signal(_ first: CGImage, _ second: CGImage) throws -> Double {
        let a = try bytes(first), b = try bytes(second)
        var sum = 0.0
        for index in stride(from: 0, to: a.count, by: 1) { let gap = Double(a[index]) - Double(b[index]); sum += gap * gap }
        let mean = sum / Double(a.count)
        return mean == 0 ? 99 : 10 * log10(255 * 255 / mean)
    }

    private func bytes(_ image: CGImage) throws -> [UInt8] {
        let width = min(image.width, 1_400), height = image.height * width / image.width
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        try data.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.interpolationQuality = .none
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return data
    }
}
