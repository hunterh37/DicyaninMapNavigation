import XCTest
import simd
@testable import DicyaninMapNavigation

final class MapProjectionTests: XCTestCase {
    let origin = GeoCoordinate(latitude: 37.3349, longitude: -122.0090, altitude: 10)

    func testOriginProjectsToZero() {
        let projection = MapProjection(origin: origin)
        let p = projection.localPosition(of: origin)
        XCTAssertEqual(p, .zero)
    }

    func testNorthMapsToNegativeZ() {
        let projection = MapProjection(origin: origin)
        let north = origin.destination(bearingDegrees: 0, distance: 100)
        let p = projection.localPosition(of: north)
        XCTAssertEqual(p.z, -100, accuracy: 0.2)
        XCTAssertEqual(p.x, 0, accuracy: 0.2)
        XCTAssertEqual(p.y, 0, accuracy: 0.001)
    }

    func testEastMapsToPositiveX() {
        let projection = MapProjection(origin: origin)
        let east = origin.destination(bearingDegrees: 90, distance: 100)
        let p = projection.localPosition(of: east)
        XCTAssertEqual(p.x, 100, accuracy: 0.2)
        XCTAssertEqual(p.z, 0, accuracy: 0.2)
    }

    func testAltitudeMapsToY() {
        let projection = MapProjection(origin: origin)
        var elevated = origin
        elevated.altitude = 25
        XCTAssertEqual(projection.localPosition(of: elevated).y, 15, accuracy: 0.001)
    }

    func testRoundTripAccuracyWithinWalkingRange() {
        let projection = MapProjection(origin: origin)
        for bearing in stride(from: 0.0, to: 360.0, by: 30.0) {
            let target = origin.destination(bearingDegrees: bearing, distance: 1500)
            let local = projection.localPosition(of: target)
            let recovered = projection.coordinate(of: local)
            XCTAssertEqual(target.distance(to: recovered), 0, accuracy: 0.5, "bearing \(bearing)")
        }
    }

    func testProjectedDistanceMatchesHaversine() {
        let projection = MapProjection(origin: origin)
        let target = origin.destination(bearingDegrees: 137, distance: 800)
        let local = projection.localPosition(of: target)
        let planar = simd_length(SIMD2<Float>(local.x, local.z))
        XCTAssertEqual(Double(planar), 800, accuracy: 1.0)
    }

    func testLocalPathCountMatches() {
        let projection = MapProjection(origin: origin)
        let path = (0..<5).map { origin.destination(bearingDegrees: 0, distance: Double($0) * 10) }
        XCTAssertEqual(projection.localPath(of: path).count, 5)
    }
}
