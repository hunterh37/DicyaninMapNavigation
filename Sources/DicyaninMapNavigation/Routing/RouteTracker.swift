import Foundation
import simd

/// Live progress state along a route.
public struct RouteProgress: Sendable, Equatable {
    /// Position snapped onto the route polyline, local space.
    public var snappedPosition: SIMD3<Float>
    /// Arc-length distance traveled from route start, meters.
    public var distanceTraveled: Float
    /// Arc-length distance remaining to destination, meters.
    public var distanceRemaining: Float
    /// Perpendicular distance from the user to the route, meters.
    public var distanceFromRoute: Float
    /// Fraction of the route completed in [0, 1].
    public var fractionCompleted: Float
    /// Index of the polyline segment the user is on.
    public var segmentIndex: Int
    /// The next maneuver ahead of the user, nil once arrived.
    public var upcomingStep: RouteStep?
    /// Distance to the upcoming maneuver, meters.
    public var distanceToUpcomingStep: Float
    public var isOffRoute: Bool
    public var hasArrived: Bool
}

/// Tracks a user position against a route. Monotonic: progress never moves
/// backwards when the path loops near itself, which prevents the snapped
/// position from jumping to a later, spatially-near segment.
public struct RouteTracker: Sendable {
    public let route: Route
    /// Users farther than this from the line are flagged off route.
    public var offRouteThreshold: Float
    /// Users within this distance of the destination have arrived.
    public var arrivalThreshold: Float
    /// How far back from the last confirmed progress the search window opens.
    public var backtrackAllowance: Float

    private var lastDistanceTraveled: Float = 0

    public init(
        route: Route,
        offRouteThreshold: Float = 10,
        arrivalThreshold: Float = 5,
        backtrackAllowance: Float = 15
    ) {
        self.route = route
        self.offRouteThreshold = offRouteThreshold
        self.arrivalThreshold = arrivalThreshold
        self.backtrackAllowance = backtrackAllowance
    }

    /// Resets accumulated progress, e.g. after a reroute.
    public mutating func reset() {
        lastDistanceTraveled = 0
    }

    /// Updates progress from a user position in local map space.
    public mutating func update(userPosition: SIMD3<Float>) -> RouteProgress {
        let points = route.localPoints
        let windowStart = max(0, lastDistanceTraveled - backtrackAllowance)
        let nearest = nearestOnPath(to: userPosition, notBefore: windowStart)
            ?? Polyline.closestPointOnPath(points, to: userPosition)!
        let traveled = max(nearest.distanceAlongPath, windowStart)
        lastDistanceTraveled = max(lastDistanceTraveled, traveled)
        let total = route.totalDistance
        let remaining = max(0, total - lastDistanceTraveled)
        let upcoming = route.steps.first {
            $0.distanceFromStart > lastDistanceTraveled + 0.01 || $0.maneuver == .arrive
        }
        let destination = points[points.count - 1]
        let hasArrived = remaining <= arrivalThreshold
            || simd_distance(userPosition, destination) <= arrivalThreshold
        return RouteProgress(
            snappedPosition: nearest.point,
            distanceTraveled: lastDistanceTraveled,
            distanceRemaining: remaining,
            distanceFromRoute: nearest.distanceToPath,
            fractionCompleted: total > 0 ? min(1, lastDistanceTraveled / total) : 1,
            segmentIndex: nearest.segmentIndex,
            upcomingStep: hasArrived ? nil : upcoming,
            distanceToUpcomingStep: upcoming.map { max(0, $0.distanceFromStart - lastDistanceTraveled) } ?? 0,
            isOffRoute: nearest.distanceToPath > offRouteThreshold,
            hasArrived: hasArrived
        )
    }

    /// Nearest point on the path restricted to arc lengths >= `notBefore`.
    private func nearestOnPath(
        to p: SIMD3<Float>, notBefore minDistance: Float
    ) -> (point: SIMD3<Float>, segmentIndex: Int, distanceAlongPath: Float, distanceToPath: Float)? {
        let points = route.localPoints
        guard points.count > 1 else { return nil }
        var best: (point: SIMD3<Float>, segmentIndex: Int, distanceAlongPath: Float, distanceToPath: Float)?
        for i in 0..<(points.count - 1) {
            let segmentStart = route.cumulativeDistances[i]
            let segmentEnd = route.cumulativeDistances[i + 1]
            guard segmentEnd >= minDistance else { continue }
            let (candidate, t) = Polyline.closestPointOnSegment(p, a: points[i], b: points[i + 1])
            let along = max(minDistance, segmentStart + (segmentEnd - segmentStart) * t)
            let clamped = Polyline.point(alongPath: points, atDistance: along) ?? candidate
            let d = simd_distance(p, clamped)
            if best == nil || d < best!.distanceToPath {
                best = (clamped, i, along, d)
            }
        }
        return best
    }
}
