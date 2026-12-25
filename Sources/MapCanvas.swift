import SwiftUI

/// Both views use geographic coordinates with north up. Fit uniformly so
/// changing the window shape never stretches a projection.
class MapCanvas: NSView {
    var points: [MapPoint] = [] { didSet { needsDisplay = true } }
    var latitudeLimit: CGFloat { OUTPUT_LATITUDE_LIMIT }
    var mapRect: CGRect {
        let available = bounds.insetBy(dx: 12, dy: 12)
        let scale = max(0, min(available.width / 360, available.height / (latitudeLimit * 2)))
        return CGRect(x: bounds.midX - 180 * scale, y: bounds.midY - latitudeLimit * scale,
                      width: 360 * scale, height: latitudeLimit * 2 * scale)
    }

    func position(_ point: MapPoint) -> CGPoint {
        let scale = mapRect.width / (2 * .pi)
        return CGPoint(x: bounds.midX + CGFloat(point.x) * scale,
                       y: bounds.midY + CGFloat(point.y) * scale)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext, mapRect.width > 0 else { return }
        NSColor.textBackgroundColor.setFill()
        bounds.fill()
        context.saveGState()
        context.clip(to: mapRect.insetBy(dx: -1, dy: -1))
        context.setLineJoin(.round)
        context.setLineCap(.round)
        drawMap(in: context)
        context.restoreGState()
    }

    func drawMap(in context: CGContext) {
        stroke(points, in: context)
    }

    func stroke(_ line: [MapPoint], in context: CGContext) {
        let scale = mapRect.width / (2 * .pi)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        var last: CGPoint?
        var previousInk: Float?
        var ink: Float?
        for point in line {
            let location = CGPoint(x: center.x + CGFloat(point.x) * scale,
                                   y: center.y + CGFloat(point.y) * scale)
            // A point's pen controls the segment leaving it, including its color.
            if let last, let previousInk {
                if ink != previousInk {
                    context.strokePath()
                    ink = previousInk
                    let color = NSColor.labelColor.withAlphaComponent(1 - CGFloat(previousInk))
                    context.setStrokeColor(color.cgColor)
                    context.setLineWidth(previousInk == NX_LTGRAY ? 0.55 : 1.35)
                    context.move(to: last)
                }
                context.addLine(to: location)
            } else {
                context.move(to: location)
            }
            last = location
            previousInk = point.pen == DOWN ? point.pencolour : nil
        }
        context.strokePath()
    }
}

struct OutputView: NSViewRepresentable {
    let points: [MapPoint]

    func makeNSView(context: Context) -> MapCanvas { MapCanvas() }
    func updateNSView(_ canvas: MapCanvas, context: Context) {
        canvas.points = points
    }
}
