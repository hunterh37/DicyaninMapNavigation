#if canImport(RealityKit)
import Foundation
import RealityKit
import simd

/// Bobs maneuver markers and keeps the destination pin slowly spinning.
/// One query, no allocations per frame.
public struct ManeuverMarkerSystem: System {
    static let query = EntityQuery(where: .has(ManeuverMarkerComponent.self))
    private var elapsed: Double = 0

    public init(scene: RealityKit.Scene) {}

    public mutating func update(context: SceneUpdateContext) {
        elapsed += context.deltaTime
        let time = Float(elapsed)
        for entity in context.entities(matching: Self.query, updatingSystemWhen: .rendering) {
            guard let marker = entity.components[ManeuverMarkerComponent.self] else { continue }
            if marker.bobAmplitude > 0 {
                let bob = sin(time * marker.bobFrequency * 2 * .pi) * marker.bobAmplitude
                entity.position = marker.basePosition + SIMD3<Float>(0, bob, 0)
            }
            if marker.maneuver == .arrive {
                entity.orientation = simd_quatf(angle: time * 0.8, axis: SIMD3<Float>(0, 1, 0))
            }
        }
    }
}

/// Advances the chevron flow phase so shaders/materials can scroll direction
/// indicators along the line. Phase wraps at spacing to stay small.
public struct ChevronFlowSystem: System {
    static let query = EntityQuery(where: .has(ChevronFlowComponent.self))

    public init(scene: RealityKit.Scene) {}

    public func update(context: SceneUpdateContext) {
        let dt = Float(context.deltaTime)
        for entity in context.entities(matching: Self.query, updatingSystemWhen: .rendering) {
            guard var flow = entity.components[ChevronFlowComponent.self] else { continue }
            flow.phase = (flow.phase + flow.speed * dt).truncatingRemainder(dividingBy: flow.spacing)
            entity.components.set(flow)
        }
    }
}

/// Registers all package systems. Safe to call multiple times.
@MainActor
public enum MapNavigationSystemRegistration {
    private static var registered = false
    public static func registerAll() {
        guard !registered else { return }
        registered = true
        ManeuverMarkerSystem.registerSystem()
        ChevronFlowSystem.registerSystem()
    }
}
#endif
