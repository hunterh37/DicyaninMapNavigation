#if canImport(RealityKit)
import Foundation
import RealityKit
import simd

/// Configuration for how a route is rendered.
public struct RouteRenderOptions: Sendable {
    public var lineWidth: Float
    public var lineElevation: Float
    /// Uniform resample spacing before extrusion, meters. Smooths corners and
    /// keeps vertex density predictable regardless of source data.
    public var resampleSpacing: Float
    /// Douglas-Peucker tolerance applied before resampling, meters.
    public var simplifyTolerance: Float
    public var showManeuverMarkers: Bool
    public var showDestinationPin: Bool

    public init(
        lineWidth: Float = 0.3,
        lineElevation: Float = 0.005,
        resampleSpacing: Float = 0.5,
        simplifyTolerance: Float = 0.05,
        showManeuverMarkers: Bool = true,
        showDestinationPin: Bool = true
    ) {
        self.lineWidth = lineWidth
        self.lineElevation = lineElevation
        self.resampleSpacing = resampleSpacing
        self.simplifyTolerance = simplifyTolerance
        self.showManeuverMarkers = showManeuverMarkers
        self.showDestinationPin = showDestinationPin
    }
}

/// Builds the RealityKit entity hierarchy for a route:
///
///     routeRoot
///       - line          (ribbon mesh, RouteLineComponent, ChevronFlowComponent)
///       - marker-N      (ManeuverMarkerComponent per turn)
///       - destination   (pin)
@MainActor
public enum RouteEntityFactory {
    public static func makeRouteEntity(
        route: Route,
        options: RouteRenderOptions = RouteRenderOptions()
    ) throws -> Entity {
        MapNavigationComponentRegistration.registerAll()
        let root = Entity()
        root.name = "MapNavigation.RouteRoot"
        let routeID = UUID()

        let simplified = Polyline.simplify(route.localPoints, tolerance: options.simplifyTolerance)
        let sampled = Polyline.resample(simplified, spacing: options.resampleSpacing)
        if let geometry = RibbonGeometry.build(
            path: sampled,
            width: options.lineWidth,
            elevation: options.lineElevation
        ) {
            let mesh = try RouteMeshBuilder.ribbonMesh(for: geometry)
            let line = ModelEntity(mesh: mesh, materials: [RouteMeshBuilder.lineMaterial()])
            line.name = "MapNavigation.RouteLine"
            line.components.set(RouteLineComponent(
                routeID: routeID,
                totalDistance: route.totalDistance,
                lineWidth: options.lineWidth
            ))
            line.components.set(ChevronFlowComponent())
            root.addChild(line)
        }

        if options.showManeuverMarkers {
            for step in route.steps where step.maneuver != .depart && step.maneuver != .arrive {
                let position = route.localPoints[step.coordinateIndex]
                let marker = ModelEntity(
                    mesh: RouteMeshBuilder.markerMesh(),
                    materials: [RouteMeshBuilder.lineMaterial(color: .maneuverYellow)]
                )
                marker.name = "MapNavigation.Marker.\(step.id)"
                marker.position = position + SIMD3<Float>(0, 0.02, 0)
                marker.components.set(ManeuverMarkerComponent(
                    stepID: step.id,
                    maneuver: step.maneuver,
                    basePosition: marker.position
                ))
                root.addChild(marker)
            }
        }

        if options.showDestinationPin, let destination = route.localPoints.last {
            let pin = ModelEntity(
                mesh: RouteMeshBuilder.destinationMesh(),
                materials: [RouteMeshBuilder.lineMaterial(color: .destinationRed)]
            )
            pin.name = "MapNavigation.Destination"
            pin.position = destination + SIMD3<Float>(0, 0.2, 0)
            pin.components.set(ManeuverMarkerComponent(
                stepID: route.steps.last?.id ?? -1,
                maneuver: .arrive,
                basePosition: pin.position,
                bobAmplitude: 0.08,
                bobFrequency: 0.7
            ))
            root.addChild(pin)
        }
        return root
    }
}
#endif
