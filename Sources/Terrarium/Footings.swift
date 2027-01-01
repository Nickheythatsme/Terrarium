import SceneKit

/// A single draw for the fieldstone facing. The slab behind it shows through the
/// recessed joints. Alternate which wall owns each corner, like a bonded quoin.
extension Node {
  func footings(width: Double, roof: String) {
    let halfX = width / 2 + 0.116
    let halfZ = 1.056
    let depth = 0.193
    let seed = width * 76 + Double((Int(roof, radix: 16) ?? 0) % 499)
    var facing = Fieldstone()
    for row in 0..<4 {
      // Keep the last course just below the door step and the timber sill.
      let y = 0.216 - (3.5 - Double(row)) * 0.167
      for wall in 0..<4 {
        let side = wall % 2 == 1
        let full = wall % 2 == row % 2
        let half = (side ? halfZ : halfX) - (full ? 0 : depth)
        let distance = (side ? halfX : halfZ) - depth / 2
        let sign = wall < 2 ? 1.0 : -1.0
        let count = Int((half * 2 / 0.37).rounded())
        let pitch = half * 2 / Double(count)
        var left = -half
        for i in 1...count {
          let key = seed + Double(row * 71 + wall * 17 + i) * 4.17
          let offset = i == count ? 0 : 0.21 * sin(key)
          let right = (Double(i) + offset) * pitch - half
          let mid = (left + right) / 2
          let face = sign * (distance + 0.008 * cos(key * 1.83))
          let length = right - left - 0.007
          facing.stone(
            x: side ? face : mid, y: y, z: side ? mid : face,
            width: side ? depth : length, length: side ? length : depth, key: key)
          left = right
        }
      }
    }
    let base = add(0, 0, 0, facing.geometry())
    base.name = "Fieldstone footing"
    base.geometry?.firstMaterial?.granite()
  }
}

private struct Fieldstone {
  private var vertices = [SCNVector3]()
  private var normals = [SCNVector3]()
  private var tints = [SIMD4<Float>]()
  private var indices = [Int32]()

  mutating func stone(x: Double, y: Double, z: Double, width: Double, length: Double, key: Double) {
    // Walk the perimeter from the near left. Vary the size of each
    // clipped corner independently, retaining the same cut through the bevel.
    let hx = width / 2
    let hz = length / 2
    let tint = SIMD3<Float>(0.35, 0.275, 0.217) * Float(1 + 0.23 * cos(key * 2.7))
    let start = Int32(vertices.count)
    for layer in 0..<4 {
      let rim = layer == 0 || layer == 3
      let up = layer < 2 ? -1.0 : 1.0
      for i in 0..<8 {
        let sx = (2...5).contains(i) ? 1.0 : -1.0
        let sz = i < 4 ? 1.0 : -1.0
        let chip = 0.029 + 0.012 * sin(key + Double(i / 2) * 3.79)
        let inset = rim ? 0.016 : 0.0
        let end = i % 4 == 0 || i % 4 == 3
        let dx = sx * (hx - inset - (end ? 0 : chip))
        let dz = sz * (hz - inset - (end ? chip : 0))
        let dy = up * (rim ? 0.08 : 0.062) + 0.004 * sin(key + Double(i))
        vertices.append(SCNVector3(x + dx, y + dy, z + dz))
        let normal = SIMD3<Float>(
          Float(sx * (end ? 1 : 0.31)), Float(up * (rim ? 1.95 : 0.18)),
          Float(sz * (end ? 0.31 : 1)))
        normals.append(SCNVector3(simd_normalize(normal)))
        tints.append(SIMD4(tint * (layer == 0 ? 0.51 : 1), 1))
        let a = start + Int32(layer * 8 + i)
        let b = i == 7 ? a - 7 : a + 1
        if layer > 0 { indices += [a - 8, b - 8, b, a - 8, b, a] }
        if i >= 2 && layer == 0 { indices += [start, a, a - 1] }
        if i >= 2 && layer == 3 { indices += [start + 24, a - 1, a] }
      }
    }
  }

  func geometry() -> SCNGeometry {
    let colors = SCNGeometrySource(
      data: tints.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: tints.count,
      usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0,
      dataStride: MemoryLayout<SIMD4<Float>>.stride)
    return SCNGeometry(
      sources: [.init(vertices: vertices), .init(normals: normals), colors],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
  }
}
