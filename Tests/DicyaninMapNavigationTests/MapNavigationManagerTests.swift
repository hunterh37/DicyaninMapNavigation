#if canImport(RealityKit)
import XCTest
import simd
import RealityKit
@testable import DicyaninMapNavigation

@MainActor
final class MapNavigationManagerTests: XCTestCase {
    let start = GeoCoordinate(latitude: 37.3349, longitude: -122.0090)

    func coordinates() -> [GeoCoordinate] {
        let corner = start.destination(bearingDegrees: 0, distance: 40)
        let end = corner.destination(bearingDegrees: 90, distance: 40)
        return [start, corner, end]
    }

    func testStartNavigationBuildsEntities() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        XCTAssertTrue(manager.isNavigating)
        XCTAssertNotNil(manager.route)
        XCTAssertEqual(manager.rootEntity.children.count, 1)
        let routeRoot = manager.rootEntity.children[0]
        XCTAssertNotNil(routeRoot.findEntity(named: "MapNavigation.RouteLine"))
        XCTAssertNotNil(routeRoot.findEntity(named: "MapNavigation.Destination"))
    }

    func testRouteLineComponentPopulated() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        let line = manager.rootEntity.findEntity(named: "MapNavigation.RouteLine")
        let component = line?.components[RouteLineComponent.self]
        XCTAssertNotNil(component)
        XCTAssertEqual(component?.totalDistance ?? 0, 80, accuracy: 0.6)
    }

    func testManeuverMarkerCreatedForTurn() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        let routeRoot = manager.rootEntity.children[0]
        let markers = routeRoot.children.filter { $0.name.hasPrefix("MapNavigation.Marker.") }
        XCTAssertEqual(markers.count, 1)
        XCTAssertEqual(markers.first?.components[ManeuverMarkerComponent.self]?.maneuver, .right)
    }

    func testUpdateUserPositionProducesProgress() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        let progress = manager.updateUserPosition(SIMD3(0, 0, -20))
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.distanceTraveled ?? 0, 20, accuracy: 0.3)
        XCTAssertEqual(manager.progress, progress)
    }

    func testUpdateUserLocationProjectsGeo() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        let midpoint = start.destination(bearingDegrees: 0, distance: 20)
        let progress = manager.updateUserLocation(midpoint)
        XCTAssertEqual(progress?.distanceTraveled ?? 0, 20, accuracy: 0.3)
    }

    func testArrivalStopsNavigation() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        let progress = manager.updateUserPosition(SIMD3(40, 0, -40))
        XCTAssertEqual(progress?.hasArrived, true)
        XCTAssertFalse(manager.isNavigating)
    }

    func testStopNavigationTearsDown() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        manager.stopNavigation()
        XCTAssertFalse(manager.isNavigating)
        XCTAssertNil(manager.route)
        XCTAssertNil(manager.progress)
        XCTAssertTrue(manager.rootEntity.children.isEmpty)
        XCTAssertNil(manager.updateUserPosition(.zero))
    }

    func testRestartReplacesRoute() throws {
        let manager = MapNavigationManager()
        try manager.startNavigation(coordinates: coordinates())
        try manager.startNavigation(coordinates: coordinates().reversed())
        XCTAssertEqual(manager.rootEntity.children.count, 1)
        XCTAssertTrue(manager.isNavigating)
    }

    func testDisabledMarkersOption() throws {
        var options = RouteRenderOptions()
        options.showManeuverMarkers = false
        options.showDestinationPin = false
        let manager = MapNavigationManager(renderOptions: options)
        try manager.startNavigation(coordinates: coordinates())
        let routeRoot = manager.rootEntity.children[0]
        XCTAssertNil(routeRoot.findEntity(named: "MapNavigation.Destination"))
        XCTAssertTrue(routeRoot.children.allSatisfy { !$0.name.hasPrefix("MapNavigation.Marker.") })
    }
}
#endif
