#if canImport(RealityKit)
import Foundation
import Observation
import RealityKit
import simd

/// Top-level entry point. Owns the active route, its entity hierarchy, and
/// live progress. Attach `rootEntity` to your RealityView content, then feed
/// user positions (device/head transform translation in the same coordinate
/// space as the route root) into `updateUserPosition(_:)`.
///
///     let manager = MapNavigationManager()
///     try manager.startNavigation(coordinates: geoPath)
///     content.add(manager.rootEntity)
///     // per frame or on location update:
///     manager.updateUserPosition(deviceTranslation)
@MainActor
@Observable
public final class MapNavigationManager {
    public private(set) var route: Route?
    public private(set) var progress: RouteProgress?
    public private(set) var isNavigating = false
    /// Root for all navigation content. Position/orient this to align local
    /// map space with the world (e.g. from a heading anchor).
    public let rootEntity = Entity()
    public var renderOptions: RouteRenderOptions

    @ObservationIgnored private var tracker: RouteTracker?
    @ObservationIgnored private var routeEntity: Entity?

    public init(renderOptions: RouteRenderOptions = RouteRenderOptions()) {
        self.renderOptions = renderOptions
        rootEntity.name = "MapNavigation.Root"
        MapNavigationComponentRegistration.registerAll()
        MapNavigationSystemRegistration.registerAll()
    }

    /// Builds a route from geo coordinates and spawns its entities.
    public func startNavigation(
        coordinates: [GeoCoordinate],
        origin: GeoCoordinate? = nil
    ) throws {
        let route = try Route(coordinates: coordinates, origin: origin)
        try startNavigation(route: route)
    }

    /// Starts navigating a prebuilt route.
    public func startNavigation(route: Route) throws {
        stopNavigation()
        self.route = route
        self.tracker = RouteTracker(route: route)
        let entity = try RouteEntityFactory.makeRouteEntity(route: route, options: renderOptions)
        rootEntity.addChild(entity)
        routeEntity = entity
        isNavigating = true
    }

    /// Tears down the current route and its entities.
    public func stopNavigation() {
        routeEntity?.removeFromParent()
        routeEntity = nil
        route = nil
        tracker = nil
        progress = nil
        isNavigating = false
    }

    /// Feeds a user position in local map space and returns updated progress.
    /// Automatically stops navigation on arrival.
    @discardableResult
    public func updateUserPosition(_ position: SIMD3<Float>) -> RouteProgress? {
        guard isNavigating, var activeTracker = tracker else { return nil }
        let updated = activeTracker.update(userPosition: position)
        tracker = activeTracker
        progress = updated
        if updated.hasArrived {
            isNavigating = false
        }
        return updated
    }

    /// Converts a geo location update into local space and applies it.
    @discardableResult
    public func updateUserLocation(_ coordinate: GeoCoordinate) -> RouteProgress? {
        guard let route else { return nil }
        return updateUserPosition(route.projection.localPosition(of: coordinate))
    }
}
#endif
