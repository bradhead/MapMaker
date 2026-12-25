# MapMaker

A macOS port of Brad Head and Thomas Burkholder’s NeXTSTEP map editor for CS 414. The original source, Interface Builder project, artwork, and executable are preserved on the `1993` branch.

## Build and run

Open `MapMaker.xcodeproj`, select the **MapMaker** scheme and **My Mac**, then press **⌘R**. The deployment target is macOS 14. The app uses SwiftUI, AppKit, and the original C engine with no external dependencies.

To build or run the tests from a terminal with Xcode installed, use

```sh
xcodebuild -project MapMaker.xcodeproj -scheme MapMaker -destination 'platform=macOS' -derivedDataPath build/DerivedData -configuration Release build
open build/DerivedData/Build/Products/Release/MapMaker.app
xcodebuild -project MapMaker.xcodeproj -scheme MapMaker -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```

## Edit a map

The app opens an untitled copy of the bundled world map. **File → New** creates a blank map. **File → Open World Sample** loads a fresh copy.

- Click in **Input** to draw. Hold **Option** as you release to end a line. The next point starts a new one.
- Use **Move** or Command-drag a point. Use **Insert** or Control-click a segment and drag the new point into place. Use **Delete** or Shift-click a point.
- Press **⌘Z** to undo and **⇧⌘Z** to redo. The projection updates when you finish editing.
- Choose a projection and adjust rotation, elevation, or scale. Each map has its own grid toggle. The movement controls step or play in either direction.
- Enable **Fractalization** to subdivide lines with random offsets. The H value controls how offsets change at smaller scales. Standard deviation sets their strength.
- **⌘S** saves the original points. **⌘P** prints the current projection or saves it as a PDF.

## Source and file format

The Swift files in `Sources/` replace the Objective-C controller, views, and entry point. The bridging header exposes `pointdata.c` for point lists and file I/O, `fractal.c` for subdivision, and `proj.c` for projections and grids. The projection formulas retain the original project's approximations.

The nine original NeXT TIFFs are preserved at their original pixel dimensions as PNGs in `Sources/Images/`. The movement buttons use SF Symbols. The five original playback images remain in the source archive. **About MapMaker** shows the original NeXT icon and the two portraits. The Dock and Finder use `Sources/MapMaker.icns`, generated from `Sources/Images/appicon.png`. Map documents retain their original icon.

A `.map` file contains one point per line with four whitespace-separated values in order — longitude and latitude in radians, pen state, and grayscale. A pen value of 0 draws to the next point and 1 ends the line. Grayscale runs from 0 (black) to 1 (white). View settings and generated vertices are temporary.
