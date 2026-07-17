import XCTest
import simd
@testable import DicyaninMapNavigation

final class PolylineTests: XCTestCase {
    let square: [SIMD3<Float>] = [
        SIMD3(0, 0, 0), SIMD3(10, 0, 0), SIMD3(10, 0, -10), SIMD3(0, 0, -10)
    ]

    func testLength() {
        XCTAssertEqual(Polyline.length(of: square), 30, accuracy: 0.001)
        XCTAssertEqual(Polyline.length(of: []), 0)
        XCTAssertEqual(Polyline.length(of: [SIMD3(1, 2, 3)]), 0)
    }

    func testCumulativeLengths() {
        let c = Polyline.cumulativeLengths(of: square)
        XCTAssertEqual(c, [0, 10, 20, 30])
        XCTAssertEqual(Polyline.cumulativeLengths(of: []), [])
    }

    func testPointAlongPath() {
        XCTAssertEqual(Polyline.point(alongPath: square, atDistance: 0), SIMD3(0, 0, 0))
        XCTAssertEqual(Polyline.point(alongPath: square, atDistance: 5), SIMD3(5, 0, 0))
        XCTAssertEqual(Polyline.point(alongPath: square, atDistance: 15), SIMD3(10, 0, -5))
        XCTAssertEqual(Polyline.point(alongPath: square, atDistance: 30), SIMD3(0, 0, -10))
        // Clamped past both ends.
        XCTAssertEqual(Polyline.point(alongPath: square, atDistance: -5), SIMD3(0, 0, 0))
        XCTAssertEqual(Polyline.point(alongPath: square, atDistance: 99), SIMD3(0, 0, -10))
        XCTAssertNil(Polyline.point(alongPath: [], atDistance: 0))
    }

    func testResampleUniformSpacing() {
        let line: [SIMD3<Float>] = [SIMD3(0, 0, 0), SIMD3(10, 0, 0)]
        let sampled = Polyline.resample(line, spacing: 2.5)
        XCTAssertEqual(sampled.count, 5)
        XCTAssertEqual(sampled.first, SIMD3(0, 0, 0))
        XCTAssertEqual(sampled.last, SIMD3(10, 0, 0))
        for i in 1..<sampled.count {
            XCTAssertEqual(simd_distance(sampled[i - 1], sampled[i]), 2.5, accuracy: 0.001)
        }
    }

    func testResamplePreservesTotalLength() {
        let sampled = Polyline.resample(square, spacing: 0.7)
        XCTAssertEqual(Polyline.length(of: sampled), 30, accuracy: 0.05)
        XCTAssertEqual(sampled.first, square.first)
        XCTAssertEqual(sampled.last, square.last)
    }

    func testSimplifyRemovesCollinearPoints() {
        let redundant: [SIMD3<Float>] = [
            SIMD3(0, 0, 0), SIMD3(1, 0, 0), SIMD3(2, 0, 0), SIMD3(3, 0, 0),
            SIMD3(3, 0, -1), SIMD3(3, 0, -2)
        ]
        let simplified = Polyline.simplify(redundant, tolerance: 0.01)
        XCTAssertEqual(simplified, [SIMD3(0, 0, 0), SIMD3(3, 0, 0), SIMD3(3, 0, -2)])
    }

    func testSimplifyKeepsSignificantDeviation() {
        let path: [SIMD3<Float>] = [
            SIMD3(0, 0, 0), SIMD3(5, 0, -2), SIMD3(10, 0, 0)
        ]
        XCTAssertEqual(Polyline.simplify(path, tolerance: 0.5).count, 3)
        XCTAssertEqual(Polyline.simplify(path, tolerance: 3.0).count, 2)
    }

    func testSimplifyPreservesEndpoints() {
        let simplified = Polyline.simplify(square, tolerance: 100)
        XCTAssertEqual(simplified.first, square.first)
        XCTAssertEqual(simplified.last, square.last)
    }

    func testClosestPointOnSegment() {
        let (p1, t1) = Polyline.closestPointOnSegment(SIMD3(5, 0, -3), a: SIMD3(0, 0, 0), b: SIMD3(10, 0, 0))
        XCTAssertEqual(p1, SIMD3(5, 0, 0))
        XCTAssertEqual(t1, 0.5, accuracy: 0.001)
        // Clamping to endpoints.
        let (p2, t2) = Polyline.closestPointOnSegment(SIMD3(-5, 0, 0), a: SIMD3(0, 0, 0), b: SIMD3(10, 0, 0))
        XCTAssertEqual(p2, SIMD3(0, 0, 0))
        XCTAssertEqual(t2, 0)
        // Degenerate zero-length segment.
        let (p3, t3) = Polyline.closestPointOnSegment(SIMD3(1, 1, 1), a: SIMD3(2, 0, 0), b: SIMD3(2, 0, 0))
        XCTAssertEqual(p3, SIMD3(2, 0, 0))
        XCTAssertEqual(t3, 0)
    }

    func testClosestPointOnPath() {
        let result = Polyline.closestPointOnPath(square, to: SIMD3(12, 0, -5))
        XCTAssertNotNil(result)
        XCTAssertEqual(result!.point, SIMD3(10, 0, -5))
        XCTAssertEqual(result!.segmentIndex, 1)
        XCTAssertEqual(result!.distanceAlongPath, 15, accuracy: 0.001)
        XCTAssertEqual(result!.distanceToPath, 2, accuracy: 0.001)
    }

    func testClosestPointOnPathEmptyAndSingle() {
        XCTAssertNil(Polyline.closestPointOnPath([], to: .zero))
        let single = Polyline.closestPointOnPath([SIMD3(3, 0, 4)], to: .zero)
        XCTAssertEqual(single?.distanceToPath ?? -1, 5, accuracy: 0.001)
    }
}
