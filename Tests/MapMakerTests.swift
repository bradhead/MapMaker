import AppKit
import XCTest
@testable import MapMaker

final class MapMakerTests: XCTestCase {
    @MainActor
    func testOriginalArtwork() throws {
        let sizes = [
            (["afbplay", "afplay"], 27, 87),
            (["abplay", "astop", "aplay"], 87, 87),
            (["brad", "tom"], 54, 79),
            (["mapmaker", "mapdoc"], 48, 48)
        ]
        for (names, width, height) in sizes {
            for name in names {
                let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "png"))
                let image = try XCTUnwrap(NSBitmapImageRep(data: Data(contentsOf: url)))
                XCTAssertEqual(image.pixelsWide, width)
                XCTAssertEqual(image.pixelsHigh, height)
                let art = try XCTUnwrap(Artwork(rawValue: name))
                XCTAssertEqual(art.image.size, NSSize(width: width, height: height))
            }
        }
    }

    @MainActor
    func testWorldDocumentRoundTrip() throws {
        let controller = NSDocumentController.shared
        let type = try XCTUnwrap(controller.defaultType)
        let document = try XCTUnwrap(try controller.makeUntitledDocument(ofType: type) as? MapDocument)
        try document.loadSample()
        XCTAssertEqual(document.points.count, 303)
        XCTAssertEqual(document.points.filter { $0.pen == UP }.count, 19)
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).map")
        defer { try? FileManager.default.removeItem(at: copy) }
        try document.write(to: copy, ofType: type)
        let sample = try XCTUnwrap(Bundle.main.url(forResource: "world", withExtension: "map"))
        XCTAssertEqual(try Data(contentsOf: copy), try Data(contentsOf: sample))
        XCTAssertEqual(try controller.typeForContents(of: copy), type)
        let reopened = try MapDocument(contentsOf: copy, ofType: type)
        XCTAssertEqual(reopened.points.count, 303)
    }

    func testInvalidInputIsRejected() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).map")
        defer { try? FileManager.default.removeItem(at: url) }
        for line in ["0 1 0", "nan 0 0 0", "0 1 2 0", "0 0 1 2", "malformed"] {
            try ("0 0 1 0\n" + line).write(to: url, atomically: true, encoding: .utf8)
            XCTAssertThrowsError(try Points.read(url))
        }
    }

    @MainActor
    func testAllProjectionsAndGrid() throws {
        let document = MapDocument()
        try document.loadSample()
        let engine = MapEngine()
        engine.prepare(document.points, settings: Segmentation())
        for projection in Projection.allCases {
            var view = Viewpoint(projection: projection)
            for _ in 0..<12 {
                view.turn(-30)
                view.grid = false
                let map = engine.project(view)
                XCTAssertTrue(map.contains { $0.pencolour == 0 && $0.pen == DOWN })
                view.grid = true
                let withGrid = engine.project(view)
                XCTAssertGreaterThan(withGrid.count, map.count)
                XCTAssertTrue(withGrid.allSatisfy { $0.x.isFinite && $0.y.isFinite })
            }
            XCTAssertEqual(view.rotation, 0)
        }
    }

    @MainActor
    func testSegmentationAndPenBreaks() {
        let engine = MapEngine()
        let line = [MapPoint(x: -1, y: 0, pen: DOWN, pencolour: 0.25),
                    MapPoint(x: 0, y: 0, pen: UP, pencolour: 0.25),
                    MapPoint(x: 1, y: 0, pen: UP, pencolour: 0)]
        for fractal in [false, true] {
            engine.prepare(line, settings: Segmentation(fractal: fractal, hurst: 0, deviation: 1))
            let view = Viewpoint(projection: .none, grid: false)
            let result = engine.project(view)
            XCTAssertGreaterThan(result.count, 3)
            XCTAssertEqual(result.filter { $0.pen == UP }.count, 2)
            XCTAssertTrue(result.dropLast().allSatisfy { $0.pencolour == 0.25 })
            XCTAssertEqual(result.dropLast().last?.x, 0)
            XCTAssertEqual(result.map(\.y), engine.project(view).map(\.y))
        }
    }

    @MainActor
    func testEditorAndPrintView() throws {
        let document = MapDocument()
        let canvas = InputCanvas(frame: NSRect(x: 0, y: 0, width: 744, height: 324))
        let window = NSWindow(contentRect: canvas.bounds, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = canvas
        canvas.document = document
        func click(_ x: CGFloat, _ flags: NSEvent.ModifierFlags = [], dragTo end: CGFloat? = nil) throws {
            canvas.points = document.points
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = try XCTUnwrap(NSEvent.mouseEvent(with: type, location: CGPoint(x: type == .leftMouseDown ? x : (end ?? x), y: 162),
                    modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                    eventNumber: 0, clickCount: 1, pressure: 1))
                if type == .leftMouseDown { canvas.mouseDown(with: event) }
                else { canvas.mouseUp(with: event) }
            }
        }
        try click(332)
        try click(412, .option)
        try click(372, .control)
        XCTAssertEqual(document.points.map(\.pen), [DOWN, DOWN, UP])
        try click(372, .command, dragTo: 392)
        XCTAssertEqual(document.points[1].x, Float.pi / 18, accuracy: 0.00001)
        try click(392, .shift)
        XCTAssertEqual(document.points.map(\.pen), [DOWN, UP])
        let printView = try XCTUnwrap(try document.printOperation(withSettings: [:]).view as? MapCanvas)
        XCTAssertFalse(printView.dataWithPDF(inside: printView.bounds).isEmpty)
    }

    @MainActor
    func testUndoRedo() throws {
        let document = MapDocument()
        let manager = try XCTUnwrap(document.undoManager)
        manager.beginUndoGrouping()
        document.edit([MapPoint()], action: "Draw Point")
        manager.endUndoGrouping()
        manager.undo()
        XCTAssertTrue(document.points.isEmpty)
        manager.redo()
        XCTAssertEqual(document.points.count, 1)
    }

    func testRemovingLastPointInBlock() {
        let list = Points(Array(repeating: MapPoint(), count: 101))
        XCTAssertEqual(removeFromPointList(&list.list, 100), 1)
        XCTAssertEqual(list.array.count, 100)
        for _ in 0..<100 { XCTAssertEqual(removeFromPointList(&list.list, 0), 1) }
        XCTAssertTrue(list.array.isEmpty)
        XCTAssertNil(list.list.head)
        XCTAssertNil(list.list.tail)
    }

    @MainActor
    func testWorkspace() throws {
        let document = MapDocument()
        try document.loadSample()
        document.makeWindowControllers()
        defer { document.close() }
        let content = try XCTUnwrap(document.windowControllers.first?.window?.contentView)
        content.layoutSubtreeIfNeeded()
        XCTAssertGreaterThan(content.bounds.width, 0)
        document.view.grid = false
        document.view.projection = .none
        let points = document.projectedPoints()
        XCTAssertGreaterThanOrEqual(points.count, document.points.count)
        document.view.turn(10)
        XCTAssertNotEqual(points.first?.x, document.projectedPoints().first?.x)
    }
}
