#if canImport(RealityKit)
import Foundation
import RealityKit
import simd

/// Marks the entity carrying the route ribbon mesh and stores the data the
/// systems need to update it without recomputing route geometry.
public struct RouteLineComponent: Component {
    public var routeID: UUID
    public var totalDistance: Float
    /// Distance already traveled, used to reveal/consume the line behind the user.
    public var traveledDistance: Float
    public var lineWidth: Float

    public init(routeID: UUID, totalDistance: Float, traveledDistance: Float = 0, lineWidth: Float = 0.3) {
        self.routeID = routeID
        self.totalDistance = totalDistance
        self.traveledDistance = traveledDistance
        self.lineWidth = lineWidth
    }
}

/// Chevron/dash flow animation state for direction indication along the line.
public struct ChevronFlowComponent: Component {
    /// Scroll speed in meters per second along the route.
    public var speed: Float
    /// Current scroll phase in meters.
    public var phase: Float
    /// Spacing between chevrons in meters.
    public var spacing: Float

    public init(speed: Float = 1.5, phase: Float = 0, spacing: Float = 1.0) {
        self.speed = speed
        self.phase = phase
        self.spacing = spacing
    }
}

/// A marker anchored at a maneuver point (turn arrow, destination pin).
public struct ManeuverMarkerComponent: Component {
    public var stepID: Int
    public var maneuver: RouteStep.Maneuver
    /// Bobbing animation amplitude in meters, 0 disables.
    public var bobAmplitude: Float
    public var bobFrequency: Float
    public var basePosition: SIMD3<Float>

    public init(
        stepID: Int,
        maneuver: RouteStep.Maneuver,
        basePosition: SIMD3<Float>,
        bobAmplitude: Float = 0.05,
        bobFrequency: Float = 1.0
    ) {
        self.stepID = stepID
        self.maneuver = maneuver
        self.basePosition = basePosition
        self.bobAmplitude = bobAmplitude
        self.bobFrequency = bobFrequency
    }
}

/// Attached to the entity representing the user; systems read its position to
/// drive route progress.
public struct UserTrackingComponent: Component {
    public var lastProgress: RouteProgress?
    public init(lastProgress: RouteProgress? = nil) {
        self.lastProgress = lastProgress
    }
}

/// Registers all package components. Safe to call multiple times.
@MainActor
public enum MapNavigationComponentRegistration {
    private static var registered = false
    public static func registerAll() {
        guard !registered else { return }
        registered = true
        RouteLineComponent.registerComponent()
        ChevronFlowComponent.registerComponent()
        ManeuverMarkerComponent.registerComponent()
        UserTrackingComponent.registerComponent()
    }
}
#endif
