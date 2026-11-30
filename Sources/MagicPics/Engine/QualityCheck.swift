import CoreGraphics
import Foundation

// Calibration knobs: PSNR (dB) of the re-encode vs. the original, 8-bit RGB, drawn in the original's
// own space (sRGB for the calibration set; Display P3 would read ≈ 1 dB higher for the same encode).
// Measured: good photo re-encodes land at 41–48 dB overall and ≥ 35 dB in the worst 32×32 tile;
// chroma damage on coloured text drops the worst tile below 20 dB. Raise them to be stricter.
let minPSNR = 40.0
let minTilePSNR = 35.0

/// The original's pixels, drawn once so every candidate re-encode is compared against the same thing.
struct Reference {
    private let pixels: [UInt8]
    private let width: Int, height: Int
    private let space: CGColorSpace

    /// Draws in the image's own RGB colour space when possible: skipping the colour conversion saves
    /// ≈ 160 ms per 36 MP photo. Falls back to Display P3 (grey, CMYK, indexed, …).
    init?(_ image: CGImage) {
        let own = image.colorSpace?.model == .rgb ? image.colorSpace : nil
        for space in [own, CGColorSpace(name: CGColorSpace.displayP3)].compactMap({ $0 }) {
            guard let drawn = draw(image, in: space) else { continue }
            pixels = drawn
            self.space = space
            width = image.width
            height = image.height
            return
        }
        return nil
    }

    /// Same size and transparency, PSNR ≥ `minPSNR` overall and ≥ `minTilePSNR` in every 32×32 tile
    /// (a global average alone would hide local damage that shows when zoomed in).
    func isIndistinguishable(from image: CGImage) -> Bool {
        guard image.width == width, image.height == height, let other = draw(image, in: space) else { return false }
        return pixels.withUnsafeBufferPointer { a in
            other.withUnsafeBufferPointer { b in withinThresholds(a, b) }
        }
    }

    /// Walks rows in memory order, carrying each tile's sum down its 32 rows: a tile-by-tile walk jumps a
    /// whole row's width per pixel row and ran 2.5× slower (150 → 55 ms for 48 MP).
    private func withinThresholds(_ a: UnsafeBufferPointer<UInt8>, _ b: UnsafeBufferPointer<UInt8>) -> Bool {
        let tile = 32
        var tileErrors = [Int](repeating: 0, count: (width + tile - 1) / tile)
        var total = 0
        for y in 0..<height {
            for t in tileErrors.indices {
                // Int32 holds a full tile: 32 × 32 px × 3 × 255² < 2³¹.
                var squaredError: Int32 = 0, alphaChange: Int32 = 0
                let start = (y * width + t * tile) * 4, end = (y * width + min(t * tile + tile, width)) * 4
                for i in stride(from: start, to: end, by: 4) {
                    let r = Int32(a[i]) - Int32(b[i]), g = Int32(a[i + 1]) - Int32(b[i + 1]), bl = Int32(a[i + 2]) - Int32(b[i + 2])
                    squaredError &+= r &* r &+ g &* g &+ bl &* bl
                    alphaChange = max(alphaChange, abs(Int32(a[i + 3]) - Int32(b[i + 3])))
                }
                if alphaChange > 2 { return false } // transparency lost
                tileErrors[t] += Int(squaredError)
            }
            guard y % tile == tile - 1 || y == height - 1 else { continue }
            for t in tileErrors.indices { // a band of tiles is complete
                let pixels = (y % tile + 1) * (min(t * tile + tile, width) - t * tile)
                if psnr(tileErrors[t], samples: pixels * 3) < minTilePSNR { return false }
                total += tileErrors[t]
                tileErrors[t] = 0
            }
        }
        return psnr(total, samples: width * height * 3) >= minPSNR
    }
}

/// 8-bit premultiplied RGBA in `space`; nil if `space` cannot back such a context.
private func draw(_ image: CGImage, in space: CGColorSpace) -> [UInt8]? {
    var data = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
        guard let ctx = CGContext(
            data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: image.width * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return false }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return true
    }
    return drawn ? data : nil
}

private func psnr(_ squaredError: Int, samples: Int) -> Double {
    squaredError == 0 ? .infinity : 10 * log10(255 * 255 * Double(samples) / Double(squaredError))
}
