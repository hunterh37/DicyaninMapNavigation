import Foundation

/// A WGS84 geographic coordinate.
public struct GeoCoordinate: Hashable, Sendable, Codable {
    public var latitude: Double
    public var longitude: Double
    public var altitude: Double

    public init(latitude: Double, longitude: Double, altitude: Double = 0) {
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
    }

    /// Mean Earth radius in meters (IUGG).
    public static let earthRadius: Double = 6_371_008.8

    public var isValid: Bool {
        latitude >= -90 && latitude <= 90
            && longitude >= -180 && longitude <= 180
            && latitude.isFinite && longitude.isFinite && altitude.isFinite
    }

    /// Great-circle distance in meters (haversine).
    public func distance(to other: GeoCoordinate) -> Double {
        let lat1 = latitude.degreesToRadians
        let lat2 = other.latitude.degreesToRadians
        let dLat = (other.latitude - latitude).degreesToRadians
        let dLon = (other.longitude - longitude).degreesToRadians
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))
        return Self.earthRadius * c
    }

    /// Initial bearing to another coordinate, degrees clockwise from true north in [0, 360).
    public func bearing(to other: GeoCoordinate) -> Double {
        let lat1 = latitude.degreesToRadians
        let lat2 = other.latitude.degreesToRadians
        let dLon = (other.longitude - longitude).degreesToRadians
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let deg = atan2(y, x).radiansToDegrees
        return (deg + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Destination coordinate after traveling `distance` meters along `bearingDegrees`.
    public func destination(bearingDegrees: Double, distance: Double) -> GeoCoordinate {
        let delta = distance / Self.earthRadius
        let theta = bearingDegrees.degreesToRadians
        let lat1 = latitude.degreesToRadians
        let lon1 = longitude.degreesToRadians
        let lat2 = asin(sin(lat1) * cos(delta) + cos(lat1) * sin(delta) * cos(theta))
        let lon2 = lon1 + atan2(
            sin(theta) * sin(delta) * cos(lat1),
            cos(delta) - sin(lat1) * sin(lat2)
        )
        var lonDeg = lon2.radiansToDegrees
        if lonDeg > 180 { lonDeg -= 360 }
        if lonDeg < -180 { lonDeg += 360 }
        return GeoCoordinate(latitude: lat2.radiansToDegrees, longitude: lonDeg, altitude: altitude)
    }
}

extension Double {
    @usableFromInline var degreesToRadians: Double { self * .pi / 180 }
    @usableFromInline var radiansToDegrees: Double { self * 180 / .pi }
}
