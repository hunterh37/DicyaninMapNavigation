import XCTest
import simd
@testable import DicyaninMapNavigation

final class RouteTrackerTests: XCTestCase {
    let start = GeoCoordinate(latitude: 37.3349, longitude: -122.0090)

    /// 40 m north, then 40 m east: an L route with the corner at index 1.
    func lRoute() throws -> Route {
        let corner = start.destination(bearingDegrees: 0, distance: 40)
        let end = corner.destination(bearingDegrees: 90, distance: 40)
        return try Route(coordinates: [start, corner, end])
    }

    func testProgressAtStart() throws {
        var tracker = RouteTracker(route: try lRoute())
        let progress = tracker.update(userPosition: .zero)
        XCTAssertEqual(progress.distanceTraveled, 0, accuracy: 0.1)
        XCTAssertEqual(progress.distanceRemaining, 80, accuracy: 0.6)
        XCTAssertEqual(progress.fractionCompleted, 0, accuracy: 0.01)
        XCTAssertFalse(progress.isOffRoute)
        XCTAssertFalse(progress.hasArrived)
    }

    func testProgressMidRoute() throws {
        var tracker = RouteTracker(route: try lRoute())
        // 20 m north of start (north is -Z).
        let progress = tracker.update(userPosition: SIMD3(0, 0, -20))
        XCTAssertEqual(progress.distanceTraveled, 20, accuracy: 0.3)
        XCTAssertEqual(progress.fractionCompleted, 0.25, accuracy: 0.01)
        XCTAssertEqual(progress.segmentIndex, 0)
    }

    func testSnappingToLine() throws {
        var tracker = RouteTracker(route: try lRoute())
        // 3 m east of the first leg.
        let progress = tracker.update(userPosition: SIMD3(3, 0, -20))
        XCTAssertEqual(progress.snappedPosition.x, 0, accuracy: 0.2)
        XCTAssertEqual(progress.snappedPosition.z, -20, accuracy: 0.3)
        XCTAssertEqual(progress.distanceFromRoute, 3, accuracy: 0.3)
        XCTAssertFalse(progress.isOffRoute)
    }

    func testOffRouteDetection() throws {
        var tracker = RouteTracker(route: try lRoute(), offRouteThreshold: 10)
        let progress = tracker.update(userPosition: SIMD3(15, 0, -20))
        XCTAssertTrue(progress.isOffRoute)
        XCTAssertEqual(progress.distanceFromRoute, 15, accuracy: 0.3)
    }

    func testUpcomingStepIsTurnThenArrive() throws {
        var tracker = RouteTracker(route: try lRoute())
        let early = tracker.update(userPosition: SIMD3(0, 0, -10))
        XCTAssertEqual(early.upcomingStep?.maneuver, .right)
        XCTAssertEqual(early.distanceToUpcomingStep, 30, accuracy: 0.6)
        // Past the corner, on the eastbound leg.
        let late = tracker.update(userPosition: SIMD3(20, 0, -40))
        XCTAssertEqual(late.upcomingStep?.maneuver, .arrive)
    }

    func testArrival() throws {
        var tracker = RouteTracker(route: try lRoute(), arrivalThreshold: 5)
        let progress = tracker.update(userPosition: SIMD3(39, 0, -40))
        XCTAssertTrue(progress.hasArrived)
        XCTAssertNil(progress.upcomingStep)
    }

    func testProgressIsMonotonic() throws {
        var tracker = RouteTracker(route: try lRoute(), backtrackAllowance: 5)
        _ = tracker.update(userPosition: SIMD3(0, 0, -30))
        // GPS glitch far behind: traveled distance must not collapse.
        let glitched = tracker.update(userPosition: SIMD3(0, 0, -2))
        XCTAssertGreaterThanOrEqual(glitched.distanceTraveled, 25)
    }

    func testMonotonicWindowPreventsSnapToLaterNearbySegment() throws {
        // Route goes 40 m north then 40 m back south 4 m to the east:
        // a hairpin where both legs are spatially close.
        let up = start.destination(bearingDegrees: 0, distance: 40)
        let overOne = up.destination(bearingDegrees: 90, distance: 4)
        let backDown = overOne.destination(bearingDegrees: 180, distance: 40)
        let route = try Route(coordinates: [start, up, overOne, backDown])
        var tracker = RouteTracker(route: route)
        // User is 10 m up the first leg, slightly toward the return leg.
        let progress = tracker.update(userPosition: SIMD3(1, 0, -10))
        // Must snap to the outbound leg (traveled ~10), not the return leg (~74).
        XCTAssertEqual(progress.distanceTraveled, 10, accuracy: 1.5)
    }

    func testResetClearsProgress() throws {
        var tracker = RouteTracker(route: try lRoute())
        _ = tracker.update(userPosition: SIMD3(0, 0, -30))
        tracker.reset()
        let progress = tracker.update(userPosition: SIMD3(0, 0, -2))
        XCTAssertEqual(progress.distanceTraveled, 2, accuracy: 0.3)
    }

    func testFractionCompletedReachesOne() throws {
        var tracker = RouteTracker(route: try lRoute())
        let progress = tracker.update(userPosition: SIMD3(40, 0, -40))
        XCTAssertEqual(progress.fractionCompleted, 1, accuracy: 0.02)
        XCTAssertEqual(progress.distanceRemaining, 0, accuracy: 1.0)
    }
}
