import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// A scannable code type the watermark can display.
enum CodeKind: String, CaseIterable, Identifiable {
    case qr, barcode
    var id: String { rawValue }
    var label: String {
        switch self {
        case .qr:      return "QR Code"
        case .barcode: return "Barcode (Code 128)"
        }
    }
}

enum CodeImage {
    private static let context = CIContext()

    /// Renders `content` as a crisp black-on-white code image.
    /// `pointSize` is the desired on-screen width/height in points (the image is
    /// generated at native module resolution, then scaled up without blurring).
    static func make(_ content: String, kind: CodeKind, pointSize: CGFloat) -> NSImage? {
        guard !content.isEmpty else { return nil }

        let output: CIImage?
        switch kind {
        case .qr:
            let f = CIFilter.qrCodeGenerator()
            f.message = Data(content.utf8)
            f.correctionLevel = "M"
            output = f.outputImage
        case .barcode:
            let f = CIFilter.code128BarcodeGenerator()
            f.message = Data(content.utf8)
            f.quietSpace = 2
            output = f.outputImage
        }

        guard let base = output else { return nil }

        // Scale the tiny generator output up to the requested point size.
        let scale = max(1, pointSize / base.extent.width)
        let scaled = base.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: scaled.extent.width,
                                                 height: scaled.extent.height))
    }
}
