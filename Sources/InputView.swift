import SwiftUI

enum Tool: String, CaseIterable {
    case draw = "Draw", move = "Move", insert = "Insert", delete = "Delete"

    func modified(by flags: NSEvent.ModifierFlags) -> Tool {
        if flags.contains(.command) { return .move }
        if flags.contains(.control) { return .insert }
        if flags.contains(.shift) { return .delete }
        return self
    }
}

struct InputView: NSViewRepresentable {
    let document: MapDocument
    let tool: Tool
    let grid: Bool
    @Binding var status: String

    func makeNSView(context: Context) -> InputCanvas { InputCanvas() }
    func updateNSView(_ canvas: InputCanvas, context: Context) {
        canvas.document = document
        canvas.tool = tool
        canvas.grid = grid
        if canvas.points.count != document.points.count { canvas.cancelOperation(nil) }
        canvas.points = document.points
        canvas.report = { status = $0 }
    }
}

final class InputCanvas: MapCanvas {
    weak var document: MapDocument?
    var tool = Tool.draw
    var grid = true
    var report: (String) -> Void = { _ in }
    override var latitudeLimit: CGFloat { INPUT_LATITUDE_LIMIT }
    override var acceptsFirstResponder: Bool { true }

    private let graticule: [MapPoint] = {
        let grid = Points()
        DoGrid(&grid.list)
        return grid.array
    }()
    private var tracking: NSTrackingArea?
    private var hover: Int?
    private var drag: (tool: Tool, index: Int, point: MapPoint)?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.activeInKeyWindow, .inVisibleRect,
            .mouseEnteredAndExited, .mouseMoved], owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func drawMap(in context: CGContext) {
        if grid { stroke(graticule, in: context) }
        var preview = points
        if let drag {
            switch drag.tool {
            case .move: preview[drag.index] = drag.point
            case .draw, .insert: preview.insert(drag.point, at: drag.index)
            case .delete: break
            }
        }
        stroke(preview, in: context)
        // Mark isolated vertices and the active endpoint even without a segment.
        for index in preview.indices where index == preview.count - 1 ||
                (preview[index].pen == UP && (index == 0 || preview[index - 1].pen == UP)) {
            marker(preview[index], radius: 2.5, in: context)
        }
        if let drag {
            marker(drag.point, radius: 5, in: context)
        } else if let hover, points.indices.contains(hover) {
            marker(points[hover], radius: 5, in: context)
        }
    }

    private func marker(_ point: MapPoint, radius: CGFloat, in context: CGContext) {
        let center = position(point)
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
        context.setFillColor(NSColor.controlAccentColor.cgColor)
        context.fillEllipse(in: rect)
    }

    private func location(_ event: NSEvent) -> CGPoint {
        convert(event.locationInWindow, from: nil)
    }

    private func vertex(_ event: NSEvent) -> MapPoint {
        let p = location(event)
        let rect = mapRect
        let scale = 2 * CGFloat.pi / rect.width
        let x = (min(rect.maxX, max(rect.minX, p.x)) - rect.midX) * scale
        let y = (min(rect.maxY, max(rect.minY, p.y)) - rect.midY) * scale
        let up = event.modifierFlags.contains(.option)
        return MapPoint(x: Float(x), y: Float(y), pen: up ? UP : DOWN, pencolour: 0)
    }

    private func nearest(_ location: CGPoint) -> Int? {
        var best: Int?
        var distance: CGFloat = 12
        for i in points.indices {
            let p = position(points[i])
            let d = hypot(p.x - location.x, p.y - location.y)
            if d < distance {
                distance = d
                best = i
            }
        }
        return best
    }

    /// Insert into the closest drawn segment, never across a pen-up gap.
    private func insertionIndex(_ location: CGPoint) -> Int? {
        var best: Int?
        var distance: CGFloat = 12
        for i in points.indices.dropFirst() where points[i - 1].pen == DOWN {
            let a = position(points[i - 1]), b = position(points[i])
            let dx = b.x - a.x, dy = b.y - a.y
            let lengthSquared = dx * dx + dy * dy
            guard lengthSquared > 0 else { continue }
            let t = min(1, max(0, ((location.x - a.x) * dx + (location.y - a.y) * dy) / lengthSquared))
            let d = hypot(location.x - a.x - t * dx, location.y - a.y - t * dy)
            if d < distance {
                distance = d
                best = i
            }
        }
        return best
    }

    override func mouseMoved(with event: NSEvent) {
        let mode = tool.modified(by: event.modifierFlags)
        let p = location(event)
        hover = mode == .move || mode == .delete ? nearest(p) : nil
        needsDisplay = true
        guard mapRect.contains(p) else { report(""); return }
        let point = vertex(event)
        let pen = point.pen == UP ? "Up" : "Down"
        report(String(format: "%@    Pen %@    %.1f°   %.1f°", mode.rawValue, pen,
                      point.x * 180 / .pi, point.y * 180 / .pi))
    }

    override func mouseExited(with event: NSEvent) {
        hover = nil
        report("")
        needsDisplay = true
    }

    override func flagsChanged(with event: NSEvent) { mouseMoved(with: event) }

    override func cancelOperation(_ sender: Any?) {
        drag = nil
        hover = nil
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        let p = location(event)
        guard mapRect.contains(p) else { return }
        window?.makeFirstResponder(self)
        let mode = tool.modified(by: event.modifierFlags)
        let index: Int?
        switch mode {
        case .draw: index = points.count
        case .insert: index = insertionIndex(p)
        case .move, .delete: index = nearest(p)
        }
        guard let index else { return }
        drag = (mode, index, mode == .move || mode == .delete ? points[index] : vertex(event))
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard var edit = drag else { return }
        let point = vertex(event)
        switch edit.tool {
        case .move:
            edit.point.x = point.x
            edit.point.y = point.y
        case .insert, .draw: edit.point = point
        case .delete: break
        }
        drag = edit
        mouseMoved(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        guard drag != nil else { return }
        mouseDragged(with: event)
        guard let edit = drag else { return }
        drag = nil
        hover = nil
        var result = points
        switch edit.tool {
        case .draw, .insert: result.insert(edit.point, at: edit.index)
        case .move: result[edit.index] = edit.point
        case .delete:
            guard nearest(location(event)) == edit.index else { return }
            if result[edit.index].pen == UP && edit.index > 0 {
                result[edit.index - 1].pen = UP
            }
            result.remove(at: edit.index)
        }
        document?.edit(result, action: "\(edit.tool.rawValue) Point")
    }
}
