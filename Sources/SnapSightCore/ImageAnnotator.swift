import Foundation
import CoreGraphics
import CoreImage

public enum ImageAnnotator {
    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    /// Renders all normalized (top-left origin 0...1) annotations onto the base CGImage.
    public static func render(base: CGImage, shapes: [AnnotationShape]) -> CGImage {
        guard !shapes.isEmpty else { return base }

        let width = base.width
        let height = base.height
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return base
        }

        let fullRect = CGRect(x: 0, y: 0, width: width, height: height)
        ctx.draw(base, in: fullRect)

        // Apply blur/pixelate shapes first using CoreImage on the current composite.
        let blurShapes = shapes.filter { $0.tool == .blur }
        if !blurShapes.isEmpty {
            let baseCI = CIImage(cgImage: base)
            let pixelScale = max(10.0, CGFloat(min(width, height)) * 0.025)
            let pixelated = baseCI
                .clampedToExtent()
                .applyingFilter("CIPixellate", parameters: [kCIInputScaleKey: pixelScale])
                .cropped(to: baseCI.extent)

            if let pixCG = ciContext.createCGImage(pixelated, from: baseCI.extent) {
                for shape in blurShapes {
                    let rect = cgRect(fromTopLeftNormalized: shape.normalizedRect, width: width, height: height)
                    guard rect.width > 1, rect.height > 1 else { continue }
                    ctx.saveGState()
                    ctx.clip(to: rect)
                    ctx.draw(pixCG, in: fullRect)
                    ctx.restoreGState()
                }
            }
        }

        // Draw vector annotations (highlight, rectangle, arrow).
        let scaleFactor = max(1.0, CGFloat(min(width, height)) / 600.0)
        for shape in shapes where shape.tool != .blur {
            switch shape.tool {
            case .highlight:
                let rect = cgRect(fromTopLeftNormalized: shape.normalizedRect, width: width, height: height)
                ctx.saveGState()
                ctx.setFillColor(CGColor(red: shape.color.r, green: shape.color.g, blue: shape.color.b, alpha: 0.32))
                ctx.fill(rect)
                ctx.restoreGState()

            case .rectangle:
                let rect = cgRect(fromTopLeftNormalized: shape.normalizedRect, width: width, height: height)
                ctx.saveGState()
                ctx.setStrokeColor(shape.color.cgColor)
                ctx.setLineWidth(shape.lineWidth * scaleFactor)
                ctx.setLineJoin(.round)
                ctx.stroke(rect)
                ctx.restoreGState()

            case .arrow:
                let p1 = cgPoint(fromTopLeftNormalized: shape.start, width: width, height: height)
                let p2 = cgPoint(fromTopLeftNormalized: shape.end, width: width, height: height)
                drawArrow(in: ctx, from: p1, to: p2, color: shape.color.cgColor, lineWidth: shape.lineWidth * scaleFactor)

            case .blur:
                break
            }
        }

        return ctx.makeImage() ?? base
    }

    private static func cgPoint(fromTopLeftNormalized p: CGPoint, width: Int, height: Int) -> CGPoint {
        CGPoint(
            x: p.x * CGFloat(width),
            y: (1.0 - p.y) * CGFloat(height)
        )
    }

    private static func cgRect(fromTopLeftNormalized r: CGRect, width: Int, height: Int) -> CGRect {
        let w = r.width * CGFloat(width)
        let h = r.height * CGFloat(height)
        let x = r.minX * CGFloat(width)
        let y = (1.0 - r.maxY) * CGFloat(height)
        return CGRect(x: x, y: y, width: w, height: h)
    }

    private static func drawArrow(
        in ctx: CGContext,
        from start: CGPoint,
        to end: CGPoint,
        color: CGColor,
        lineWidth: CGFloat
    ) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 2 else { return }

        let angle = atan2(dy, dx)
        let headLength = max(14.0, lineWidth * 4.2)
        let headAngle: CGFloat = .pi / 6.5

        let wing1 = CGPoint(
            x: end.x - headLength * cos(angle - headAngle),
            y: end.y - headLength * sin(angle - headAngle)
        )
        let wing2 = CGPoint(
            x: end.x - headLength * cos(angle + headAngle),
            y: end.y - headLength * sin(angle + headAngle)
        )

        ctx.saveGState()
        ctx.setStrokeColor(color)
        ctx.setFillColor(color)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Shaft stops slightly before tip so arrowhead stays crisp
        let shaftEnd = CGPoint(
            x: end.x - (headLength * 0.65) * cos(angle),
            y: end.y - (headLength * 0.65) * sin(angle)
        )
        ctx.move(to: start)
        ctx.addLine(to: shaftEnd)
        ctx.strokePath()

        ctx.move(to: end)
        ctx.addLine(to: wing1)
        ctx.addLine(to: wing2)
        ctx.closePath()
        ctx.fillPath()
        ctx.restoreGState()
    }
}
