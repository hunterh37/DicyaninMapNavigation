import Foundation
import simd

/// A single navigation maneuver at a point along the route.
public struct RouteStep: Hashable, Sendable, Codable, Identifiable {
    public enum Maneuver: String, Hashable, Sendable, Codable {
        case depart
        case straight
        case slightLeft
        case left
        case sharpLeft
        case slightRight
        case right
        case sharpRight
        case uTurn
        case arrive
    }

    public var id: Int
    public var maneuver: Maneuver
    /// Index into the route's coordinate array where the maneuver occurs.
    public var coordinateIndex: Int
    /// Arc-length distance from route start to this maneuver, meters.
    public var distanceFromStart: Float
    public var instruction: String

    public init(
        id: Int,
        maneuver: Maneuver,
        coordinateIndex: Int,
        distanceFromStart: Float,
        instruction: String
    ) {
        self.id = id
        self.maneuver = maneuver
        self.coordinateIndex = coordinateIndex
        self.distanceFromStart = distanceFromStart
        self.instruction = instruction
    }
}

/// An immutable walking route: geographic polyline plus derived local-space
/// geometry and maneuver steps.
public struct Route: Sendable {
    public let coordinates: [GeoCoordinate]
    public let projection: MapProjection
    /// Route polyline projected into local ENU space, meters.
    public let localPoints: [SIMD3<Float>]
    /// Cumulative arc length at each local point.
    public let cumulativeDistances: [Float]
    public let steps: [RouteStep]

    public var totalDistance: Float { cumulativeDistances.last ?? 0 }
    public var start: GeoCoordinate? { coordinates.first }
    public var destination: GeoCoordinate? { coordinates.last }

    public enum RouteError: Error, Equatable {
        case insufficientCoordinates
        case invalidCoordinate(index: Int)
    }

    /// Builds a route from raw geo coordinates. Steps are derived automatically
    /// from the path geometry via `ManeuverDetector`.
    public init(coordinates: [GeoCoordinate], origin: GeoCoordinate? = nil) throws {
        guard coordinates.count >= 2 else { throw RouteError.insufficientCoordinates }
        for (index, coordinate) in coordinates.enumerated() where !coordinate.isValid {
            throw RouteError.invalidCoordinate(index: index)
        }
        self.coordinates = coordinates
        self.projection = MapProjection(origin: origin ?? coordinates[0])
        self.localPoints = projection.localPath(of: coordinates)
        self.cumulativeDistances = Polyline.cumulativeLengths(of: localPoints)
        self.steps = ManeuverDetector.steps(
            for: localPoints,
            cumulativeDistances: cumulativeDistances
        )
    }
}
