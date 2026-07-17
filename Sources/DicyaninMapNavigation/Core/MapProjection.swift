import Foundation
import simd

/// Projects WGS84 coordinates onto a local east-north-up (ENU) tangent plane
/// centered at `origin`, in meters. RealityKit convention: +X east, +Z south
/// (so north maps to -Z), +Y up. Accurate to centimeter level within a few
/// kilometers of the origin, which is the operating envelope for walking
/// navigation.
public struct MapProjection: Sendable {
    public let origin: GeoCoordinate
    private let metersPerDegreeLat: Double
    private let metersPerDegreeLon: Double

    public init(origin: GeoCoordinate) {
        self.origin = origin
        let latRad = origin.latitude.degreesToRadians
        // Local linearization of the sphere used by GeoCoordinate's geodesic
        // math, so projected distances agree with haversine distances.
        let metersPerRadian = GeoCoordinate.earthRadius
        metersPerDegreeLat = metersPerRadian * .pi / 180
        metersPerDegreeLon = metersPerDegreeLat * cos(latRad)
    }

    /// Geo -> local RealityKit-space position in meters.
    public func localPosition(of coordinate: GeoCoordinate) -> SIMD3<Float> {
        let east = (coordinate.longitude - origin.longitude) * metersPerDegreeLon
        let north = (coordinate.latitude - origin.latitude) * metersPerDegreeLat
        let up = coordinate.altitude - origin.altitude
        return SIMD3<Float>(Float(east), Float(up), Float(-north))
    }

    /// Local RealityKit-space position in meters -> geo.
    public func coordinate(of localPosition: SIMD3<Float>) -> GeoCoordinate {
        let east = Double(localPosition.x)
        let north = Double(-localPosition.z)
        let up = Double(localPosition.y)
        return GeoCoordinate(
            latitude: origin.latitude + north / metersPerDegreeLat,
            longitude: origin.longitude + east / metersPerDegreeLon,
            altitude: origin.altitude + up
        )
    }

    /// Projects a geo path into local space.
    public func localPath(of coordinates: [GeoCoordinate]) -> [SIMD3<Float>] {
        coordinates.map(localPosition(of:))
    }
}
