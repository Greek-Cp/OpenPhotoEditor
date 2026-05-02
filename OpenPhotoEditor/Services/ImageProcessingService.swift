import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// Applies blur + masking effects to an image using Core Image.
///
/// Approach:
///   1. Build a CIImage from the source NSImage.
///   2. Rasterise the selection path into a **mask** image
///      (white = affected, black = kept as-is). Optionally Gaussian-blur the
///      mask for a feathered edge.
///   3. Gaussian-blur the source.
///   4. Use `CIBlendWithMask` to merge original + blurred through the mask.
final class ImageProcessingService {

    private let context = CIContext(options: [.useSoftwareRenderer: false])

    /// Produce an `NSImage` with the effect committed.
    func apply(image: NSImage, selection: SelectionShape, settings: EffectSettings) -> NSImage {
        guard let ci = image.ciImage() else { return image }
        let extent = ci.extent
        let pixelSize = extent.size

        // 1. Render mask (white in selection, black outside) in pixel space.
        //    Selection is stored in "image pixel coordinates" with top-left
        //    origin, but CoreImage uses bottom-left origin. We flip Y here.
        guard let maskImage = renderMaskImage(
            selection: selection,
            imagePixelSize: pixelSize,
            feather: CGFloat(settings.feather)
        ) else {
            return image
        }

        // When mode == blurOutside we invert the mask so "white" = the area
        // that gets blurred (= the outside of the selection).
        let finalMask: CIImage = {
            switch settings.mode {
            case .blurSelected: return maskImage
            case .blurOutside:
                let inv = CIFilter.colorInvert()
                inv.inputImage = maskImage
                return inv.outputImage ?? maskImage
            }
        }()

        // 2. Blur the full source image.
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = ci.clampedToExtent()
        blur.radius = Float(settings.blurAmount)
        guard let blurredFull = blur.outputImage?.cropped(to: extent) else { return image }

        // 3. Blend original + blurred through mask.
        let blend = CIFilter.blendWithMask()
        blend.inputImage = blurredFull
        blend.backgroundImage = ci
        blend.maskImage = finalMask
        guard let out = blend.outputImage else { return image }

        // 4. Render to NSImage.
        return renderToNSImage(out, extent: extent) ?? image
    }

    // MARK: - Mask

    private func renderMaskImage(
        selection: SelectionShape,
        imagePixelSize size: CGSize,
        feather: CGFloat
    ) -> CIImage? {
        let w = Int(size.width.rounded())
        let h = Int(size.height.rounded())
        guard w > 0, h > 0 else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: nil,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return nil }

        // Fill black background.
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))

        // The selection path is in top-left pixel coordinates; CGContext uses
        // bottom-left, so flip vertically before filling.
        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(h))
        ctx.scaleBy(x: 1, y: -1)

        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.addPath(selection.cgPath())
        ctx.fillPath()
        ctx.restoreGState()

        guard let cg = ctx.makeImage() else { return nil }
        let ci = CIImage(cgImage: cg)

        guard feather > 0.01 else { return ci }

        // Feather the mask edges with a gaussian blur.
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = ci.clampedToExtent()
        blur.radius = Float(feather)
        return blur.outputImage?.cropped(to: ci.extent)
    }

    // MARK: - Rendering

    private func renderToNSImage(_ image: CIImage, extent: CGRect) -> NSImage? {
        guard let cg = context.createCGImage(image, from: extent) else { return nil }
        return NSImage(cgImage: cg, size: extent.size)
    }
}

// MARK: - NSImage bridging helpers

extension NSImage {
    /// Convert this `NSImage` into a `CIImage` using its best bitmap representation.
    func ciImage() -> CIImage? {
        if let tiff = self.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiff),
           let cg = bitmap.cgImage {
            return CIImage(cgImage: cg)
        }
        return nil
    }

    /// Pixel (not point) size of the underlying bitmap representation.
    var pixelSize: CGSize {
        if let rep = representations.first as? NSBitmapImageRep {
            return CGSize(width: rep.pixelsWide, height: rep.pixelsHigh)
        }
        return size
    }
}
