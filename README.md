# MapMaker

MapMaker is a macOS port of the interactive map editor that Brad Head and Thomas Burkholder built on NeXTSTEP in 1990. The [`1990-NEXTSTEP` branch](https://github.com/bradhead/MapMaker/tree/1990-NEXTSTEP) preserves the original source, Interface Builder project, artwork, and executable.

## Two weeks at UBC, 1990

*By Brad Head*

I hadn’t seen MapMaker run in 30 years. Seeing that globe turn again is so cool. It brings back just how proud Thomas and I were when we built it.

We built MapMaker in two weeks for CS 414, the computer graphics course at the University of British Columbia. I drew on my surveying background to write the map projections. Thomas was the NeXT representative at UBC, and he knew his way around a NeXT computer.

We wrote MapMaker in C and Objective-C. You could draw a coastline, drag individual points around, and see how the same lines looked in seven different map projections. You could use fractal geometry to give the coastline a little more detail, then set the globe spinning. To make the animation run smoothly, we calculated the frames ahead of time and played them back from memory.

We got **100% on the project, plus a 20% bonus**. I still like the sound of 120%.

## Coming home, 2026

Thirty-six years after we wrote it, MapMaker runs on Apple Silicon. SwiftUI and AppKit now do much of the interface work we did in Objective-C, but the C code Thomas and I wrote still draws the world. You can even open **About MapMaker** and see our two little black-and-white portraits, right down to the original “All Rights Ridiculed.”

There’s something poetic about where it runs today. NeXTSTEP became part of the foundation of macOS. In a way, MapMaker has come home.

And now I get to share it with my kids.

## Build and run

Open `MapMaker.xcodeproj`, select the **MapMaker** scheme and **My Mac**, then press **⌘R**. The deployment target is macOS 14. The app uses SwiftUI, AppKit, and the original C engine with no external dependencies.

To build or run the tests from a terminal with Xcode installed, use

```sh
xcodebuild -project MapMaker.xcodeproj -scheme MapMaker -destination 'platform=macOS' -derivedDataPath build/DerivedData -configuration Release build
open build/DerivedData/Build/Products/Release/MapMaker.app
xcodebuild -project MapMaker.xcodeproj -scheme MapMaker -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```

## Build the DMG

From the repository root on a Mac with Xcode installed, run

```sh
./build-dmg.sh
```

The script builds a fresh Release app for Intel and Apple silicon, verifies the app and disk image, and writes `dist/MapMaker-<version>.dmg`. The version comes from the app. Rebuilding the same version replaces its previous DMG after verification.

Open the DMG and drag MapMaker onto the Applications shortcut. The current build uses ad hoc signing and the script does not notarize it.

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
