import SwiftUI

@main
@MainActor
final class MapMakerApp: NSObject, NSApplicationDelegate {
    private lazy var aboutWindow: NSWindow = {
        let window = NSWindow(contentViewController: NSHostingController(rootView: AboutView()))
        window.title = "About MapMaker"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }()

    @objc private func showAbout(_ sender: Any?) {
        aboutWindow.makeKeyAndOrderFront(sender)
    }

    static func main() {
        let app = NSApplication.shared
        let delegate = MapMakerApp()
        app.delegate = delegate
        _ = NSDocumentController.shared
        app.mainMenu = delegate.makeMenu()
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        openWorld(nil)
        return true
    }

    @objc private func openWorld(_ sender: Any?) {
        do {
            let controller = NSDocumentController.shared
            let document = try controller.makeUntitledDocument(ofType: "com.bradhead.mapmaker.map") as! MapDocument
            try document.loadSample()
            controller.addDocument(document)
            document.makeWindowControllers()
            document.showWindows()
        } catch {
            NSApp.presentError(error)
        }
    }

    private func makeMenu() -> NSMenu {
        let bar = NSMenu()
        func menu(_ name: String) -> NSMenu {
            let item = NSMenuItem()
            bar.addItem(item)
            let menu = NSMenu(title: name)
            item.submenu = menu
            return menu
        }
        let app = menu("MapMaker")
        app.addItem(withTitle: "About MapMaker", action: #selector(showAbout(_:)), keyEquivalent: "").target = self
        app.addItem(.separator())
        app.addItem(withTitle: "Hide MapMaker", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quit MapMaker", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let file = menu("File")
        file.addItem(withTitle: "New", action: #selector(NSDocumentController.newDocument(_:)), keyEquivalent: "n")
        file.addItem(withTitle: "Open…", action: #selector(NSDocumentController.openDocument(_:)), keyEquivalent: "o")
        let sample = file.addItem(withTitle: "Open World Sample", action: #selector(openWorld(_:)), keyEquivalent: "")
        sample.target = self
        sample.image = Artwork.mapdoc.image.copy() as? NSImage
        sample.image?.size = NSSize(width: 16, height: 16)
        file.addItem(.separator())
        file.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        file.addItem(withTitle: "Save…", action: #selector(NSDocument.save(_:)), keyEquivalent: "s")
        file.addItem(withTitle: "Save As…", action: #selector(NSDocument.saveAs(_:)), keyEquivalent: "S")
        file.addItem(.separator())
        file.addItem(withTitle: "Print Projection…", action: #selector(NSDocument.printDocument(_:)), keyEquivalent: "p")

        let edit = menu("Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        let window = menu("Window")
        window.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        window.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        NSApp.windowsMenu = window
        return bar
    }
}

private struct AboutView: View {
    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                Image(nsImage: Artwork.mapmaker.image).interpolation(.none).accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text("MapMaker").font(.custom("Times-BoldItalic", size: 32))
                    Text("A Map Viewer").foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 32) {
                author(.brad, name: "Bradley Head")
                author(.tom, name: "Thomas Burkholder")
            }
            Text("Copyright 1990 B&H, Inc.  All Rights Ridiculed.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .fixedSize()
    }

    private func author(_ portrait: Artwork, name: String) -> some View {
        VStack {
            Image(nsImage: portrait.image).interpolation(.none).accessibilityHidden(true)
            Text(name)
        }
        .frame(width: 128)
    }
}

/// Load the original PNGs once, including during animation and pointer tracking.
enum Artwork: String, CaseIterable {
    case afbplay, abplay, astop, aplay, afplay
    case brad, tom, mapmaker, mapdoc

    private static let images = Dictionary(uniqueKeysWithValues: allCases.map { item in
        let url = Bundle.main.url(forResource: item.rawValue, withExtension: "png")
        return (item, url.flatMap(NSImage.init(contentsOf:)) ?? NSImage())
    })

    var image: NSImage { Self.images[self]! }
}
