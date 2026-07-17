import Foundation
import simd

/// Geometry utilities over 3D polylines in local map space (meters).
public enum Polyline {
    /// Total arc length of the path.
    public static func length(of points: [SIMD3<Float>]) -> Float {
        guard points.count > 1 else { return 0 }
        var total: Float = 0
        for i in 1..<points.count {
            total += simd_distance(points[i - 1], points[i])
        }
        return total
    }

    /// Cumulative arc length at each vertex. `count == points.count`, first is 0.
    public static func cumulativeLengths(of points: [SIMD3<Float>]) -> [Float] {
        guard !points.isEmpty else { return [] }
        var result: [Float] = [0]
        result.reserveCapacity(points.count)
        for i in 1..<points.count {
            result.append(result[i - 1] + simd_distance(points[i - 1], points[i]))
        }
        return result
    }

    /// Point along the path at arc-length `distance`, clamped to the ends.
    public static func point(alongPath points: [SIMD3<Float>], atDistance distance: Float) -> SIMD3<Float>? {
        guard let first = points.first else { return nil }
        guard points.count > 1 else { return first }
        if distance <= 0 { return first }
        var traveled: Float = 0
        for i in 1..<points.count {
            let segment = simd_distance(points[i - 1], points[i])
            if traveled + segment >= distance, segment > 0 {
                let t = (distance - traveled) / segment
                return simd_mix(points[i - 1], points[i], SIMD3<Float>(repeating: t))
            }
            traveled += segment
        }
        return points[points.count - 1]
    }

    /// Resamples each segment at approximately `spacing` (meters). All original
    /// vertices are preserved, so the path shape and total length are exact;
    /// inserted samples are uniform within each segment.
    public static func resample(_ points: [SIMD3<Float>], spacing: Float) -> [SIMD3<Float>] {
        guard points.count > 1, spacing > 0 else { return points }
        var result: [SIMD3<Float>] = [points[0]]
        for i in 1..<points.count {
            let a = points[i - 1]
            let b = points[i]
            let segment = simd_distance(a, b)
            guard segment > 0 else { continue }
            let divisions = max(1, Int((segment / spacing).rounded(.up)))
            for step in 1...divisions {
                let t = Float(step) / Float(divisions)
                result.append(simd_mix(a, b, SIMD3<Float>(repeating: t)))
            }
        }
        return result
    }

    /// Ramer-Douglas-Peucker simplification with perpendicular `tolerance` in meters.
    public static func simplify(_ points: [SIMD3<Float>], tolerance: Float) -> [SIMD3<Float>] {
        guard points.count > 2, tolerance > 0 else { return points }
        var keep = [Bool](repeating: false, count: points.count)
        keep[0] = true
        keep[points.count - 1] = true
        var stack: [(Int, Int)] = [(0, points.count - 1)]
        while let (start, end) = stack.popLast() {
            guard end - start > 1 else { continue }
            var maxDistance: Float = 0
            var maxIndex = start
            for i in (start + 1)..<end {
                let d = distanceToSegment(points[i], a: points[start], b: points[end])
                if d > maxDistance {
                    maxDistance = d
                    maxIndex = i
                }
            }
            if maxDistance > tolerance {
                keep[maxIndex] = true
                stack.append((start, maxIndex))
                stack.append((maxIndex, end))
            }
        }
        return zip(points, keep).compactMap { $1 ? $0 : nil }
    }

    /// Closest point on segment `ab` to `p`, and the segment parameter t in [0, 1].
    public static func closestPointOnSegment(
        _ p: SIMD3<Float>, a: SIMD3<Float>, b: SIMD3<Float>
    ) -> (point: SIMD3<Float>, t: Float) {
        let ab = b - a
        let lengthSquared = simd_length_squared(ab)
        guard lengthSquared > .ulpOfOne else { return (a, 0) }
        let t = simd_clamp(simd_dot(p - a, ab) / lengthSquared, 0, 1)
        return (a + ab * t, t)
    }

    /// Perpendicular distance from `p` to segment `ab`.
    public static func distanceToSegment(_ p: SIMD3<Float>, a: SIMD3<Float>, b: SIMD3<Float>) -> Float {
        simd_distance(p, closestPointOnSegment(p, a: a, b: b).point)
    }

    /// Nearest location on the whole path to `p`.
    public static func closestPointOnPath(
        _ points: [SIMD3<Float>], to p: SIMD3<Float>
    ) -> (point: SIMD3<Float>, segmentIndex: Int, distanceAlongPath: Float, distanceToPath: Float)? {
        guard points.count > 1 else {
            guard let only = points.first else { return nil }
            return (only, 0, 0, simd_distance(p, only))
        }
        var best: (point: SIMD3<Float>, segmentIndex: Int, distanceAlongPath: Float, distanceToPath: Float)?
        var traveled: Float = 0
        for i in 0..<(points.count - 1) {
            let a = points[i]
            let b = points[i + 1]
            let segment = simd_distance(a, b)
            let (candidate, t) = closestPointOnSegment(p, a: a, b: b)
            let d = simd_distance(p, candidate)
            if best == nil || d < best!.distanceToPath {
                best = (candidate, i, traveled + segment * t, d)
            }
            traveled += segment
        }
        return best
    }
}
