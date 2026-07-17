import XCTest
@testable import DicyaninMapNavigation

final class GeoCoordinateTests: XCTestCase {
    func testValidation() {
        XCTAssertTrue(GeoCoordinate(latitude: 0, longitude: 0).isValid)
        XCTAssertTrue(GeoCoordinate(latitude: 90, longitude: 180).isValid)
        XCTAssertTrue(GeoCoordinate(latitude: -90, longitude: -180).isValid)
        XCTAssertFalse(GeoCoordinate(latitude: 90.01, longitude: 0).isValid)
        XCTAssertFalse(GeoCoordinate(latitude: 0, longitude: 180.01).isValid)
        XCTAssertFalse(GeoCoordinate(latitude: .nan, longitude: 0).isValid)
        XCTAssertFalse(GeoCoordinate(latitude: 0, longitude: .infinity).isValid)
        XCTAssertFalse(GeoCoordinate(latitude: 0, longitude: 0, altitude: .nan).isValid)
    }

    func testDistanceZeroForSamePoint() {
        let p = GeoCoordinate(latitude: 37.3349, longitude: -122.0090)
        XCTAssertEqual(p.distance(to: p), 0, accuracy: 0.001)
    }

    func testDistanceKnownValue() {
        // One degree of latitude at the equator is ~111.2 km.
        let a = GeoCoordinate(latitude: 0, longitude: 0)
        let b = GeoCoordinate(latitude: 1, longitude: 0)
        XCTAssertEqual(a.distance(to: b), 111_195, accuracy: 200)
    }

    func testDistanceIsSymmetric() {
        let a = GeoCoordinate(latitude: 37.3349, longitude: -122.0090)
        let b = GeoCoordinate(latitude: 37.3318, longitude: -122.0312)
        XCTAssertEqual(a.distance(to: b), b.distance(to: a), accuracy: 0.001)
    }

    func testBearingCardinalDirections() {
        let origin = GeoCoordinate(latitude: 37, longitude: -122)
        XCTAssertEqual(origin.bearing(to: GeoCoordinate(latitude: 38, longitude: -122)), 0, accuracy: 0.5)
        XCTAssertEqual(origin.bearing(to: GeoCoordinate(latitude: 37, longitude: -121)), 90, accuracy: 0.5)
        XCTAssertEqual(origin.bearing(to: GeoCoordinate(latitude: 36, longitude: -122)), 180, accuracy: 0.5)
        XCTAssertEqual(origin.bearing(to: GeoCoordinate(latitude: 37, longitude: -123)), 270, accuracy: 0.5)
    }

    func testDestinationRoundTrip() {
        let origin = GeoCoordinate(latitude: 37.3349, longitude: -122.0090)
        let moved = origin.destination(bearingDegrees: 45, distance: 500)
        XCTAssertEqual(origin.distance(to: moved), 500, accuracy: 0.5)
        XCTAssertEqual(origin.bearing(to: moved), 45, accuracy: 0.5)
    }

    func testDestinationWrapsAntimeridian() {
        let nearDateLine = GeoCoordinate(latitude: 0, longitude: 179.999)
        let moved = nearDateLine.destination(bearingDegrees: 90, distance: 1000)
        XCTAssertTrue(moved.longitude <= 180 && moved.longitude >= -180)
        XCTAssertLessThan(moved.longitude, 0)
    }

    func testCodableRoundTrip() throws {
        let p = GeoCoordinate(latitude: 37.3349, longitude: -122.0090, altitude: 12.5)
        let data = try JSONEncoder().encode(p)
        let decoded = try JSONDecoder().decode(GeoCoordinate.self, from: data)
        XCTAssertEqual(p, decoded)
    }
}
