import SwiftUI

struct Workspace: View {
    @ObservedObject var document: MapDocument
    @State private var tool = Tool.draw
    @State private var inputGrid = true
    @State private var status = ""
    @State private var step = 10
    @State private var interval = 0.1
    @State private var direction = 0

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 12) {
                HStack {
                    Text("Projection").font(.headline)
                    Picker("Projection", selection: $document.view.projection) {
                        ForEach(Projection.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .labelsHidden().fixedSize()
                    Spacer()
                    gridButton($document.view.grid)
                }
                OutputView(points: document.projectedPoints())
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                HStack {
                    Text("Input").font(.headline)
                    Picker("Tool", selection: $tool) {
                        ForEach(Tool.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented).labelsHidden().fixedSize()
                    Spacer()
                    gridButton($inputGrid)
                }
                InputView(document: document, tool: tool, grid: inputGrid, status: $status)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                HStack {
                    Text(status.isEmpty ? "Option-click to end a line" : status)
                    Spacer()
                    Text("\(document.points.count) points")
                }
                .font(.callout.monospacedDigit()).foregroundStyle(.secondary)
            }
            .padding(18)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("View").font(.headline)
                    parameter("Rotation", $document.view.rotation, -180...180, 1, "°")
                    parameter("Elevation", $document.view.elevation, -90...90, 1, "°")
                    parameter("Scale", $document.settings.scale, 0.25...3, 0.05, "×")
                    Button("Reset View") {
                        direction = 0
                        document.view = Viewpoint(projection: document.view.projection, grid: document.view.grid)
                        document.settings.scale = 1
                    }
                    Divider()
                    Text("Movement").font(.headline)
                    HStack(spacing: 5) {
                        playback(.afbplay, "Step backward", width: 30) { turn(1) }
                        playback(.abplay, "Play backward") { direction = 1 }
                        playback(.astop, "Stop") { direction = 0 }
                            .disabled(direction == 0)
                        playback(.aplay, "Play forward") { direction = -1 }
                        playback(.afplay, "Step forward", width: 30) { turn(-1) }
                    }
                    Picker("Step size", selection: $step) {
                        ForEach((Int(MINROT)...Int(MAXROT)).filter { 360 % $0 == 0 }, id: \.self) { Text("\($0)°") }
                    }
                    parameter("Frame interval", $interval, 0.02...0.5, 0.01, " s")
                    Divider()
                    Toggle("Fractalization", isOn: $document.settings.fractal).font(.headline)
                    Group {
                        parameter("H value", $document.settings.hurst, 0...1, 0.01)
                        parameter("Standard deviation", $document.settings.deviation, 0...1, 0.01)
                    }
                    .disabled(!document.settings.fractal)
                }
                .padding(18)
            }
            .frame(width: 270)
            .background(.bar)
        }
        .frame(minWidth: 820, minHeight: 580)
        .task(id: direction) {
            guard direction != 0 else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(interval)) } catch { return }
                document.view.turn(Double(direction * step))
            }
        }
    }

    private func turn(_ sign: Int) {
        direction = 0
        document.view.turn(Double(sign * step))
    }

    private func playback(_ image: Artwork, _ label: String, width: CGFloat = 50,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(nsImage: image.image)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: width, height: 50)
                .background(Color(white: 2.0 / 3.0))
                .border(.white.opacity(0.6))
                .compositingGroup()
                .shadow(color: .black.opacity(0.45), radius: 0, x: 1, y: 1)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label).accessibilityLabel(label)
    }

    private func gridButton(_ binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) { Label("Grid", systemImage: "grid") }.toggleStyle(.button)
    }

    private func parameter(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                           _ step: Double, _ unit: String = "") -> some View {
        let bounded = Binding(get: { value.wrappedValue }, set: { newValue in
            if newValue.isFinite {
                value.wrappedValue = min(range.upperBound, max(range.lowerBound, newValue))
            }
        })
        return VStack(spacing: 4) {
            HStack(spacing: 3) {
                Text(title)
                Spacer()
                TextField(title, value: bounded, format: .number.precision(.fractionLength(0...2)))
                    .labelsHidden().multilineTextAlignment(.trailing).monospacedDigit().frame(width: 55)
                Text(unit).foregroundStyle(.secondary)
            }
            let slider = Binding(get: { bounded.wrappedValue }, set: { newValue in
                bounded.wrappedValue = (newValue / step).rounded() * step
            })
            Slider(value: slider, in: range).accessibilityLabel(title)
        }
    }
}
