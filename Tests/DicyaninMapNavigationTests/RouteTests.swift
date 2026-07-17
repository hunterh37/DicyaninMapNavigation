import XCTest
import simd
@testable import DicyaninMapNavigation

final class RouteTests: XCTestCase {
    let start = GeoCoordinate(latitude: 37.3349, longitude: -122.0090)

    func straightRouteCoordinates(legs: Int = 4, legMeters: Double = 25) -> [GeoCoordinate] {
        (0...legs).map { start.destination(bearingDegrees: 0, distance: Double($0) * legMeters) }
    }

    func testRouteRequiresTwoCoordinates() {
        XCTAssertThrowsError(try Route(coordinates: [])) {
            XCTAssertEqual($0 as? Route.RouteError, .insufficientCoordinates)
        }
        XCTAssertThrowsError(try Route(coordinates: [start])) {
            XCTAssertEqual($0 as? Route.RouteError, .insufficientCoordinates)
        }
    }

    func testRouteRejectsInvalidCoordinate() {
        let bad = GeoCoordinate(latitude: 99, longitude: 0)
        XCTAssertThrowsError(try Route(coordinates: [start, bad])) {
            XCTAssertEqual($0 as? Route.RouteError, .invalidCoordinate(index: 1))
        }
    }

    func testRouteTotalDistance() throws {
        let route = try Route(coordinates: straightRouteCoordinates())
        XCTAssertEqual(route.totalDistance, 100, accuracy: 0.5)
    }

    func testRouteOriginDefaultsToFirstCoordinate() throws {
        let route = try Route(coordinates: straightRouteCoordinates())
        XCTAssertEqual(route.localPoints.first, .zero)
        XCTAssertEqual(route.projection.origin.latitude, start.latitude)
    }

    func testRouteWithExplicitOrigin() throws {
        let origin = start.destination(bearingDegrees: 90, distance: 50)
        let route = try Route(coordinates: straightRouteCoordinates(), origin: origin)
        XCTAssertEqual(route.localPoints.first?.x ?? 0, -50, accuracy: 0.2)
    }

    func testRouteDerivesStepsWithTurn() throws {
        let corner = start.destination(bearingDegrees: 0, distance: 40)
        let end = corner.destination(bearingDegrees: 90, distance: 40)
        let route = try Route(coordinates: [start, corner, end])
        XCTAssertEqual(route.steps.count, 3)
        XCTAssertEqual(route.steps[0].maneuver, .depart)
        XCTAssertEqual(route.steps[1].maneuver, .right)
        XCTAssertEqual(route.steps[2].maneuver, .arrive)
        XCTAssertEqual(route.steps[1].distanceFromStart, 40, accuracy: 0.5)
    }

    func testStartAndDestination() throws {
        let coordinates = straightRouteCoordinates()
        let route = try Route(coordinates: coordinates)
        XCTAssertEqual(route.start, coordinates.first)
        XCTAssertEqual(route.destination, coordinates.last)
    }

    func testCumulativeDistancesMatchPointCount() throws {
        let route = try Route(coordinates: straightRouteCoordinates())
        XCTAssertEqual(route.cumulativeDistances.count, route.localPoints.count)
        XCTAssertEqual(route.cumulativeDistances.first, 0)
    }
}
