import Foundation

/// Owns the linked blocks allocated by pointdata.c, including temporary projections.
final class Points {
    var list = PointList()

    init(_ points: [MapPoint] = []) {
        newPointList(&list)
        for var point in points {
            addToPointList(&list, &point)
        }
    }

    deinit { freePointList(&list) }

    var array: [MapPoint] {
        var result: [MapPoint] = []
        result.reserveCapacity(Int(list.quantity))
        var point: UnsafeMutablePointer<MapPoint>?
        var more = gotoPointInList(&list, 0, &point)
        while more != 0, let current = point {
            result.append(current.pointee)
            more = gotoNextPointInList(&list, &point)
        }
        return result
    }

    static func read(_ url: URL) throws -> [MapPoint] {
        let points = Points()
        guard loadPointList(&points.list, url.path) != 0 else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url])
        }
        return points.array
    }

    func write(_ url: URL) throws {
        guard savePointList(&list, url.path) != 0 else {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSURLErrorKey: url])
        }
    }
}

enum Projection: String, CaseIterable {
    case orthographic = "Orthographic"
    case eckert = "Eckert IV"
    case sinusoidal = "Sinusoidal"
    case mercator = "Mercator"
    case stereographic = "Stereographic"
    case mollweide = "Mollweide"
    case cylindrical = "Cylindrical"
    case none = "None"

    var type: Projtype {
        switch self {
        case .orthographic: ORTHO
        case .eckert: ECKERT
        case .sinusoidal: SINUSOIDAL
        case .mercator: MERCATOR
        case .stereographic: STEREO
        case .mollweide: MOLLWEIDE
        case .cylindrical: CYLINDER
        case .none: NONE
        }
    }
}

struct Segmentation: Equatable {
    var scale = 1.0
    var fractal = false
    var hurst = 0.5
    var deviation = 0.5
}

struct Viewpoint: Equatable {
    var projection = Projection.orthographic
    var rotation = 0.0
    var elevation = 0.0
    var grid = true

    mutating func turn(_ degrees: Double) {
        rotation = (rotation + degrees).remainder(dividingBy: 360)
    }
}

/// Segmentation uses shared C state. Keep it on the UI thread and reuse the
/// resulting geometry across rotations so fractal coastlines stay still.
@MainActor
final class MapEngine {
    private var segments = Points()
    private var settings = Segmentation()

    func prepare(_ input: [MapPoint], settings: Segmentation) {
        self.settings = settings
        let source = Points(input)
        segments = Points()
        var parameters = ProjParam()
        parameters.radius = Float(settings.scale)
        setFValues(settings.fractal ? 1 : 0, Float(settings.hurst), Float(settings.deviation))
        insertFSegments(&source.list, &segments.list, &parameters)
    }

    func project(_ view: Viewpoint) -> [MapPoint] {
        let result = Points()
        var parameters = ProjParam(
            radius: Float(settings.scale),
            lon0: Float(view.rotation * .pi / 180),
            phi1: Float(view.elevation * .pi / 180),
            phi2: 0, proj: view.projection.type
        )
        convertPoints(&segments.list, &result.list, view.grid ? 1 : 0, &parameters)
        return result.array
    }
}
