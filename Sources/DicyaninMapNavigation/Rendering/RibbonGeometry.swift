import Foundation
import simd

/// Pure geometry for extruding a polyline into a flat ribbon strip on the
/// ground plane, with mitered joins. Rendering-agnostic and fully testable.
public struct RibbonGeometry: Sendable {
    public var positions: [SIMD3<Float>]
    public var normals: [SIMD3<Float>]
    /// UV.x is 0/1 across the ribbon, UV.y is arc length in meters along it
    /// (drives dash and chevron flow shaders).
    public var uvs: [SIMD2<Float>]
    public var indices: [UInt32]

    /// Builds a ribbon of `width` meters, lifted `elevation` meters above the
    /// path to avoid z-fighting with the floor.
    public static func build(
        path: [SIMD3<Float>],
        width: Float,
        elevation: Float = 0.005
    ) -> RibbonGeometry? {
        guard path.count >= 2, width > 0 else { return nil }
        let halfWidth = width / 2
        let up = SIMD3<Float>(0, 1, 0)
        let lift = up * elevation
        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        var uvs: [SIMD2<Float>] = []
        var indices: [UInt32] = []
        positions.reserveCapacity(path.count * 2)
        normals.reserveCapacity(path.count * 2)
        uvs.reserveCapacity(path.count * 2)
        indices.reserveCapacity((path.count - 1) * 6)

        let arcLengths = Polyline.cumulativeLengths(of: path)
        for i in 0..<path.count {
            let offset = miterOffset(path: path, at: i, halfWidth: halfWidth)
            let center = path[i] + lift
            positions.append(center - offset)
            positions.append(center + offset)
            normals.append(up)
            normals.append(up)
            uvs.append(SIMD2<Float>(0, arcLengths[i]))
            uvs.append(SIMD2<Float>(1, arcLengths[i]))
        }
        for i in 0..<(path.count - 1) {
            let base = UInt32(i * 2)
            // Two counterclockwise triangles per quad, facing +Y.
            indices.append(contentsOf: [base, base + 2, base + 1])
            indices.append(contentsOf: [base + 1, base + 2, base + 3])
        }
        return RibbonGeometry(positions: positions, normals: normals, uvs: uvs, indices: indices)
    }

    /// Sideways offset vector at vertex `i`, miter-scaled so ribbon width stays
    /// constant through corners. Miter length is clamped to avoid spikes at
    /// sharp turns.
    static func miterOffset(path: [SIMD3<Float>], at i: Int, halfWidth: Float) -> SIMD3<Float> {
        let up = SIMD3<Float>(0, 1, 0)
        let inDir: SIMD3<Float>? = i > 0 ? groundDirection(from: path[i - 1], to: path[i]) : nil
        let outDir: SIMD3<Float>? = i < path.count - 1 ? groundDirection(from: path[i], to: path[i + 1]) : nil
        let direction: SIMD3<Float>
        switch (inDir, outDir) {
        case let (a?, b?):
            let sum = a + b
            direction = simd_length(sum) > 1e-5 ? simd_normalize(sum) : a
        case let (a?, nil): direction = a
        case let (nil, b?): direction = b
        case (nil, nil): return SIMD3<Float>(halfWidth, 0, 0)
        }
        let side = simd_normalize(simd_cross(up, direction))
        var scale: Float = 1
        if let a = inDir {
            let referenceSide = simd_cross(up, a)
            let cosHalfAngle = simd_dot(side, simd_normalize(referenceSide))
            if cosHalfAngle > 1e-3 {
                scale = min(1 / cosHalfAngle, 2.5)
            }
        }
        return side * halfWidth * scale
    }

    /// Direction between two points flattened onto the ground plane.
    static func groundDirection(from a: SIMD3<Float>, to b: SIMD3<Float>) -> SIMD3<Float>? {
        var d = b - a
        d.y = 0
        let len = simd_length(d)
        guard len > 1e-5 else { return nil }
        return d / len
    }
}
