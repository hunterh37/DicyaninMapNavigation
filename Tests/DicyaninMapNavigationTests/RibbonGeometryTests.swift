import XCTest
import simd
@testable import DicyaninMapNavigation

final class RibbonGeometryTests: XCTestCase {
    let straight: [SIMD3<Float>] = [SIMD3(0, 0, 0), SIMD3(0, 0, -10), SIMD3(0, 0, -20)]

    func testRejectsInvalidInput() {
        XCTAssertNil(RibbonGeometry.build(path: [], width: 0.3))
        XCTAssertNil(RibbonGeometry.build(path: [SIMD3(0, 0, 0)], width: 0.3))
        XCTAssertNil(RibbonGeometry.build(path: straight, width: 0))
        XCTAssertNil(RibbonGeometry.build(path: straight, width: -1))
    }

    func testVertexAndIndexCounts() throws {
        let g = try XCTUnwrap(RibbonGeometry.build(path: straight, width: 0.4))
        XCTAssertEqual(g.positions.count, straight.count * 2)
        XCTAssertEqual(g.normals.count, g.positions.count)
        XCTAssertEqual(g.uvs.count, g.positions.count)
        XCTAssertEqual(g.indices.count, (straight.count - 1) * 6)
        XCTAssertTrue(g.indices.allSatisfy { $0 < UInt32(g.positions.count) })
    }

    func testRibbonWidthOnStraightPath() throws {
        let g = try XCTUnwrap(RibbonGeometry.build(path: straight, width: 0.4))
        for i in 0..<straight.count {
            let left = g.positions[i * 2]
            let right = g.positions[i * 2 + 1]
            XCTAssertEqual(simd_distance(left, right), 0.4, accuracy: 0.001)
        }
    }

    func testElevationApplied() throws {
        let g = try XCTUnwrap(RibbonGeometry.build(path: straight, width: 0.4, elevation: 0.01))
        XCTAssertTrue(g.positions.allSatisfy { abs($0.y - 0.01) < 0.001 })
    }

    func testNormalsPointUp() throws {
        let g = try XCTUnwrap(RibbonGeometry.build(path: straight, width: 0.4))
        XCTAssertTrue(g.normals.allSatisfy { $0 == SIMD3<Float>(0, 1, 0) })
    }

    func testUVArcLengthProgression() throws {
        let g = try XCTUnwrap(RibbonGeometry.build(path: straight, width: 0.4))
        XCTAssertEqual(g.uvs[0].y, 0)
        XCTAssertEqual(g.uvs[2].y, 10, accuracy: 0.001)
        XCTAssertEqual(g.uvs[4].y, 20, accuracy: 0.001)
        XCTAssertEqual(g.uvs[0].x, 0)
        XCTAssertEqual(g.uvs[1].x, 1)
    }

    func testTrianglesFaceUp() throws {
        let g = try XCTUnwrap(RibbonGeometry.build(path: straight, width: 0.4))
        for t in stride(from: 0, to: g.indices.count, by: 3) {
            let a = g.positions[Int(g.indices[t])]
            let b = g.positions[Int(g.indices[t + 1])]
            let c = g.positions[Int(g.indices[t + 2])]
            let normal = simd_cross(b - a, c - a)
            XCTAssertGreaterThan(normal.y, 0, "triangle at \(t) winds downward")
        }
    }

    func testMiterAtRightAngleWidensJoinVertex() throws {
        // 90 degree corner: the miter offset length should be halfWidth * sqrt(2).
        let corner: [SIMD3<Float>] = [SIMD3(0, 0, 0), SIMD3(0, 0, -10), SIMD3(10, 0, -10)]
        let offset = RibbonGeometry.miterOffset(path: corner, at: 1, halfWidth: 0.2)
        XCTAssertEqual(simd_length(offset), 0.2 * sqrt(2), accuracy: 0.005)
    }

    func testMiterClampAtSharpTurn() {
        // Near U-turn: unclamped miter would explode; must clamp at 2.5x.
        let hairpin: [SIMD3<Float>] = [SIMD3(0, 0, 0), SIMD3(0, 0, -10), SIMD3(0.5, 0, -0.1)]
        let offset = RibbonGeometry.miterOffset(path: hairpin, at: 1, halfWidth: 0.2)
        XCTAssertLessThanOrEqual(simd_length(offset), 0.2 * 2.5 + 0.001)
    }

    func testEndpointOffsetsPerpendicularToPath() throws {
        let g = try XCTUnwrap(RibbonGeometry.build(path: straight, width: 0.4))
        let acrossStart = g.positions[1] - g.positions[0]
        let along = straight[1] - straight[0]
        XCTAssertEqual(simd_dot(acrossStart, along), 0, accuracy: 0.001)
    }
}
