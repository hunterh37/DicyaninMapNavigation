import Foundation
import simd

/// Derives turn maneuvers from local-space route geometry by measuring signed
/// heading change at each vertex on the ground (XZ) plane.
public enum ManeuverDetector {
    /// Heading changes below this are treated as continuing straight.
    public static let straightThreshold: Float = 20
    public static let slightThreshold: Float = 45
    public static let normalThreshold: Float = 120
    public static let uTurnThreshold: Float = 160
    /// Vertices closer together than this are too noisy to classify.
    public static let minimumLegLength: Float = 0.5

    /// Signed heading change in degrees at vertex `b` when traveling a -> b -> c.
    /// Positive is a right turn, negative is a left turn (RealityKit space, +Y up).
    public static func headingChange(
        a: SIMD3<Float>, b: SIMD3<Float>, c: SIMD3<Float>
    ) -> Float {
        let inbound = SIMD2<Float>(b.x - a.x, b.z - a.z)
        let outbound = SIMD2<Float>(c.x - b.x, c.z - b.z)
        guard simd_length(inbound) > .ulpOfOne, simd_length(outbound) > .ulpOfOne else { return 0 }
        let angleIn = atan2(inbound.x, -inbound.y)
        let angleOut = atan2(outbound.x, -outbound.y)
        var delta = (angleOut - angleIn).radiansToDegreesF
        if delta > 180 { delta -= 360 }
        if delta < -180 { delta += 360 }
        return delta
    }

    /// Classifies a signed heading change into a maneuver. Returns nil for straight.
    public static func classify(headingChange delta: Float) -> RouteStep.Maneuver? {
        let magnitude = abs(delta)
        guard magnitude >= straightThreshold else { return nil }
        if magnitude >= uTurnThreshold { return .uTurn }
        if delta > 0 {
            if magnitude < slightThreshold { return .slightRight }
            if magnitude < normalThreshold { return .right }
            return .sharpRight
        } else {
            if magnitude < slightThreshold { return .slightLeft }
            if magnitude < normalThreshold { return .left }
            return .sharpLeft
        }
    }

    /// Full step list for a route polyline: depart, detected turns, arrive.
    public static func steps(
        for localPoints: [SIMD3<Float>],
        cumulativeDistances: [Float]
    ) -> [RouteStep] {
        guard localPoints.count >= 2,
              cumulativeDistances.count == localPoints.count else { return [] }
        var steps: [RouteStep] = []
        steps.append(RouteStep(
            id: 0,
            maneuver: .depart,
            coordinateIndex: 0,
            distanceFromStart: 0,
            instruction: "Start walking"
        ))
        if localPoints.count > 2 {
            for i in 1..<(localPoints.count - 1) {
                let legIn = simd_distance(localPoints[i - 1], localPoints[i])
                let legOut = simd_distance(localPoints[i], localPoints[i + 1])
                guard legIn >= minimumLegLength, legOut >= minimumLegLength else { continue }
                let delta = headingChange(a: localPoints[i - 1], b: localPoints[i], c: localPoints[i + 1])
                guard let maneuver = classify(headingChange: delta) else { continue }
                steps.append(RouteStep(
                    id: steps.count,
                    maneuver: maneuver,
                    coordinateIndex: i,
                    distanceFromStart: cumulativeDistances[i],
                    instruction: instruction(for: maneuver)
                ))
            }
        }
        steps.append(RouteStep(
            id: steps.count,
            maneuver: .arrive,
            coordinateIndex: localPoints.count - 1,
            distanceFromStart: cumulativeDistances[cumulativeDistances.count - 1],
            instruction: "Arrive at destination"
        ))
        return steps
    }

    public static func instruction(for maneuver: RouteStep.Maneuver) -> String {
        switch maneuver {
        case .depart: return "Start walking"
        case .straight: return "Continue straight"
        case .slightLeft: return "Bear left"
        case .left: return "Turn left"
        case .sharpLeft: return "Turn sharply left"
        case .slightRight: return "Bear right"
        case .right: return "Turn right"
        case .sharpRight: return "Turn sharply right"
        case .uTurn: return "Make a U-turn"
        case .arrive: return "Arrive at destination"
        }
    }
}

extension Float {
    @usableFromInline var radiansToDegreesF: Float { self * 180 / .pi }
    @usableFromInline var degreesToRadiansF: Float { self * .pi / 180 }
}
