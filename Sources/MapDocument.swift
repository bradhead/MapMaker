import SwiftUI

@objc(MapDocument)
final class MapDocument: NSDocument, ObservableObject {
    @Published private(set) var points: [MapPoint] = [] { didSet { prepare() } }
    @Published var settings = Segmentation() { didSet { prepare() } }
    @Published var view = Viewpoint()
    private let engine = MapEngine()

    override func makeWindowControllers() {
        let controller = NSHostingController(rootView: Workspace(document: self))
        let window = NSWindow(contentViewController: controller)
        window.setContentSize(NSSize(width: 1060, height: 780))
        window.setFrameAutosaveName("MapMaker")
        window.minSize = NSSize(width: 820, height: 610)
        window.center()
        addWindowController(NSWindowController(window: window))
    }

    override func read(from url: URL, ofType typeName: String) throws {
        points = try Points.read(url)
    }

    override func write(to url: URL, ofType typeName: String) throws {
        try Points(points).write(url)
    }

    func loadSample() throws {
        guard let url = Bundle.main.url(forResource: "world", withExtension: "map") else {
            throw CocoaError(.fileNoSuchFile)
        }
        points = try Points.read(url)
        displayName = "World"
    }

    func edit(_ replacement: [MapPoint], action: String) {
        let previous = points
        undoManager?.registerUndo(withTarget: self) { $0.edit(previous, action: action) }
        undoManager?.setActionName(action)
        points = replacement
    }

    private func prepare() {
        engine.prepare(points, settings: settings)
    }

    func projectedPoints() -> [MapPoint] {
        engine.project(view)
    }

    override func printOperation(withSettings settings: [NSPrintInfo.AttributeKey: Any]) throws -> NSPrintOperation {
        let info = printInfo.copy() as! NSPrintInfo
        info.orientation = .landscape
        info.horizontalPagination = .fit
        info.verticalPagination = .fit
        info.dictionary().addEntries(from: settings)
        let output = MapCanvas(frame: NSRect(x: 0, y: 0, width: 900, height: 400))
        output.appearance = NSAppearance(named: .aqua)
        output.points = projectedPoints()
        return NSPrintOperation(view: output, printInfo: info)
    }
}
