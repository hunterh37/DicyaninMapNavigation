#if canImport(RealityKit)
import Foundation
import RealityKit
import simd
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Platform-independent RGBA color for route rendering.
public struct RouteColor: Sendable, Hashable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public static let routeBlue = RouteColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 0.95)
    public static let maneuverYellow = RouteColor(red: 1.0, green: 0.8, blue: 0.0, alpha: 0.95)
    public static let destinationRed = RouteColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1.0)

    var platformColor: SimpleMaterial.Color {
        SimpleMaterial.Color(
            red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha)
        )
    }
}

/// Converts pure ribbon geometry into RealityKit mesh resources and materials.
@MainActor
public enum RouteMeshBuilder {
    /// Builds a `MeshResource` for the route ribbon.
    public static func ribbonMesh(for geometry: RibbonGeometry) throws -> MeshResource {
        var descriptor = MeshDescriptor(name: "RouteRibbon")
        descriptor.positions = MeshBuffer(geometry.positions)
        descriptor.normals = MeshBuffer(geometry.normals)
        descriptor.textureCoordinates = MeshBuffer(geometry.uvs)
        descriptor.primitives = .triangles(geometry.indices)
        return try MeshResource.generate(from: [descriptor])
    }

    /// Default unlit route line material: reads well against passthrough and
    /// costs nothing to shade.
    public static func lineMaterial(color: RouteColor = .routeBlue) -> UnlitMaterial {
        var material = UnlitMaterial(color: color.platformColor)
        material.blending = .transparent(opacity: .init(floatLiteral: Float(color.alpha)))
        return material
    }

    /// Flat disc used for maneuver markers.
    public static func markerMesh(radius: Float = 0.18) -> MeshResource {
        .generateCylinder(height: 0.02, radius: radius)
    }

    /// Destination pin: cone on a short cylinder.
    public static func destinationMesh() -> MeshResource {
        .generateCone(height: 0.35, radius: 0.12)
    }
}
#endif
