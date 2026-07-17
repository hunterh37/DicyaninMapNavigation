import XCTest
import simd
@testable import DicyaninMapNavigation

final class ManeuverDetectorTests: XCTestCase {
    // North is -Z. Walking north then turning east (+X) is a right turn.
    func testHeadingChangeRightTurn() {
        let delta = ManeuverDetector.headingChange(
            a: SIMD3(0, 0, 0), b: SIMD3(0, 0, -10), c: SIMD3(10, 0, -10)
        )
        XCTAssertEqual(delta, 90, accuracy: 0.01)
    }

    func testHeadingChangeLeftTurn() {
        let delta = ManeuverDetector.headingChange(
            a: SIMD3(0, 0, 0), b: SIMD3(0, 0, -10), c: SIMD3(-10, 0, -10)
        )
        XCTAssertEqual(delta, -90, accuracy: 0.01)
    }

    func testHeadingChangeStraight() {
        let delta = ManeuverDetector.headingChange(
            a: SIMD3(0, 0, 0), b: SIMD3(0, 0, -10), c: SIMD3(0, 0, -20)
        )
        XCTAssertEqual(delta, 0, accuracy: 0.01)
    }

    func testHeadingChangeUTurn() {
        let delta = ManeuverDetector.headingChange(
            a: SIMD3(0, 0, 0), b: SIMD3(0, 0, -10), c: SIMD3(0.01, 0, 0)
        )
        XCTAssertEqual(abs(delta), 180, accuracy: 0.5)
    }

    func testHeadingChangeDegenerateSegments() {
        let p = SIMD3<Float>(1, 0, 1)
        XCTAssertEqual(ManeuverDetector.headingChange(a: p, b: p, c: SIMD3(2, 0, 2)), 0)
    }

    func testClassification() {
        XCTAssertNil(ManeuverDetector.classify(headingChange: 0))
        XCTAssertNil(ManeuverDetector.classify(headingChange: 19))
        XCTAssertNil(ManeuverDetector.classify(headingChange: -19))
        XCTAssertEqual(ManeuverDetector.classify(headingChange: 30), .slightRight)
        XCTAssertEqual(ManeuverDetector.classify(headingChange: -30), .slightLeft)
        XCTAssertEqual(ManeuverDetector.classify(headingChange: 90), .right)
        XCTAssertEqual(ManeuverDetector.classify(headingChange: -90), .left)
        XCTAssertEqual(ManeuverDetector.classify(headingChange: 140), .sharpRight)
        XCTAssertEqual(ManeuverDetector.classify(headingChange: -140), .sharpLeft)
        XCTAssertEqual(ManeuverDetector.classify(headingChange: 175), .uTurn)
        XCTAssertEqual(ManeuverDetector.classify(headingChange: -175), .uTurn)
    }

    func testStepsIncludeDepartAndArrive() {
        let path: [SIMD3<Float>] = [SIMD3(0, 0, 0), SIMD3(0, 0, -50)]
        let steps = ManeuverDetector.steps(
            for: path, cumulativeDistances: Polyline.cumulativeLengths(of: path)
        )
        XCTAssertEqual(steps.count, 2)
        XCTAssertEqual(steps.first?.maneuver, .depart)
        XCTAssertEqual(steps.last?.maneuver, .arrive)
        XCTAssertEqual(steps.last?.distanceFromStart ?? 0, 50, accuracy: 0.001)
    }

    func testStepsDetectTurnInLShape() {
        let path: [SIMD3<Float>] = [SIMD3(0, 0, 0), SIMD3(0, 0, -20), SIMD3(15, 0, -20)]
        let steps = ManeuverDetector.steps(
            for: path, cumulativeDistances: Polyline.cumulativeLengths(of: path)
        )
        XCTAssertEqual(steps.count, 3)
        XCTAssertEqual(steps[1].maneuver, .right)
        XCTAssertEqual(steps[1].coordinateIndex, 1)
        XCTAssertEqual(steps[1].distanceFromStart, 20, accuracy: 0.001)
    }

    func testStepsSkipNoisyShortLegs() {
        // Jitter vertex 0.1 m before the corner should not produce a maneuver.
        let path: [SIMD3<Float>] = [
            SIMD3(0, 0, 0), SIMD3(0, 0, -19.9), SIMD3(0.05, 0, -20), SIMD3(15, 0, -20)
        ]
        let steps = ManeuverDetector.steps(
            for: path, cumulativeDistances: Polyline.cumulativeLengths(of: path)
        )
        // Only the clean-legged vertices may classify; noisy vertex 1 -> 2 skipped.
        XCTAssertFalse(steps.contains { $0.coordinateIndex == 1 && $0.maneuver != .depart })
    }

    func testStepIDsAreSequential() {
        let path: [SIMD3<Float>] = [
            SIMD3(0, 0, 0), SIMD3(0, 0, -20), SIMD3(15, 0, -20), SIMD3(15, 0, -40)
        ]
        let steps = ManeuverDetector.steps(
            for: path, cumulativeDistances: Polyline.cumulativeLengths(of: path)
        )
        XCTAssertEqual(steps.map(\.id), Array(0..<steps.count))
    }

    func testEmptyAndMismatchedInput() {
        XCTAssertTrue(ManeuverDetector.steps(for: [], cumulativeDistances: []).isEmpty)
        XCTAssertTrue(ManeuverDetector.steps(
            for: [SIMD3(0, 0, 0), SIMD3(1, 0, 0)], cumulativeDistances: [0]
        ).isEmpty)
    }

    func testEveryManeuverHasInstruction() {
        let all: [RouteStep.Maneuver] = [
            .depart, .straight, .slightLeft, .left, .sharpLeft,
            .slightRight, .right, .sharpRight, .uTurn, .arrive
        ]
        for maneuver in all {
            XCTAssertFalse(ManeuverDetector.instruction(for: maneuver).isEmpty)
        }
    }
}
