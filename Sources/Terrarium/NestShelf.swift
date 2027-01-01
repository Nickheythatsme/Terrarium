import SceneKit

extension Node {
  /// The origin lies on the support at deck height. Leave the outer lip clear
  /// for the swallow's feet. Both knees and all three boards share one mesh.
  func nestingShelf(stage: Int, trim: String) {
    guard stage > 0 else { return }
    var joinery = WheelMesh()
    for x in [-0.177, 0.177] {
      joinery.board(-0.143, -x, 0.037, 0.212, 0.052, "855236", offset: 0.016)
      joinery.board(-0.055, -x, 0.329, 0.042, 0.055, "AA7043", offset: 0.166)
      joinery.board(-0.143, -x, 0.267, 0.038, 0.039, "CA8B52", lean: 0.64, offset: 0.137)
    }
    if stage >= 2 {
      for (i, oak) in ["AB7147", "CC935C", "B58050"].enumerated() {
        joinery.board(
          -0.018, 0, 0.118, 0.036, 0.54 - 0.003 * Double(i % 2), oak,
          offset: 0.059 + 0.121 * Double(i))
      }
    }
    let wood = Node(geometry: joinery.geometry())
    wood.eulerAngles.y = -.pi / 2
    addChildNode(wood)
    guard stage >= 2 else { return }

    // An ochre inlay follows the forked tail and swept wings on the painted rail.
    var rail = WheelMesh()
    rail.board(-0.045, 0.355, 0.534, 0.078, 0.028, trim)
    rail.board(-0.008, 0.358, 0.536, 0.012, 0.023, "E6B576")
    rail.board(-0.082, 0.357, 0.524, 0.011, 0.023, "764328")
    let ivory = "FFE7A1"
    for side in [-1.0, 1.0] {
      rail.board(-0.039, 0.369, 0.053, 0.015, 0.009, ivory, lean: side * 0.44, offset: side * 0.025)
      rail.board(
        -0.033, 0.369, 0.046, 0.009, 0.008, ivory, lean: -side * 0.23, offset: side * 0.067)
      rail.board(
        -0.061, 0.369, 0.032, 0.008, 0.008, ivory, lean: -side * 0.57, offset: side * 0.013)
      for x in [0.116, 0.229] {
        rail.board(-0.045, 0.369, 0.019, 0.019, 0.007, "EAB560", lean: .pi / 4, offset: x * side)
      }
      rail.board(-0.045, 0.369, 0.018, 0.018, 0.009, "48362D", offset: side * 0.177)
    }
    rail.board(-0.041, 0.37, 0.016, 0.033, 0.01, ivory)
    addChildNode(Node(geometry: rail.geometry()))
    if stage >= 3 { addChildNode(clayNest(courses: min(stage - 2, 3))) }
  }
}

/// Irregular pellets laid in staggered courses around a dark hollow. Existing
/// courses keep their shapes as the next load of mud or dry grass arrives.
private func clayNest(courses: Int) -> Node {
  typealias V = SIMD3<Float>
  var mesh = PetalMesh()
  var pigments = [SIMD4<Float>]()
  func oval(_ centre: V, _ radius: V, _ tint: V, _ turn: simd_quatf) {
    mesh.ellipsoid(centre, radius, turn)
    let count = mesh.points.count - pigments.count
    pigments.append(contentsOf: repeatElement(SIMD4<Float>(tint, 1), count: count))
  }
  let up = V(0, 1, 0)
  let flat = simd_quatf(angle: 0, axis: up)
  let base = V(0, 0, 0.116)
  oval(base + up * 0.005, [0.162, 0.006, 0.105], [0.056, 0.022, 0.011], flat)
  oval(base + up * 0.018, [0.144, 0.021, 0.087], [0.114, 0.054, 0.026], flat)
  for row in 0..<(courses * 2) {
    let f = Float(row) / 5
    let rx = 0.133 + 0.034 * f
    let rz = 0.078 + 0.014 * f
    for j in 0..<21 {
      let a = (Float(j) + 0.5 * Float(row % 2)) * (2 * Float.pi / 21)
      let wobble = sin(4 * a + Float(row) * 1.36)
      let height = 0.022 + 0.021 * Float(row) + 0.004 * wobble - 0.007 * sin(a)
      let centre = base + V(rx * cos(a), height, rz * sin(a))
      let tangent = V(-rx * sin(a), 0.018 * wobble, rz * cos(a))
      let tilt = simd_quatf(from: V(1, 0, 0), to: simd_normalize(tangent))
      let tint = V(0.302, 0.151, 0.075) * (0.63 + 0.28 * f + 0.27 * cos(7 * a + Float(row)))
      oval(centre, [0.037, 0.019 + 0.003 * wobble, 0.021], tint, tilt)
    }
  }
  if courses == 3 {
    // Dry fibres overlap inside the rim. A few tips stick out on the sides.
    for i in 0..<43 {
      let a = Float(i) * 2.39996
      let radius: Float = i % 7 == 0 ? 1.09 : 0.68 + 0.28 * sin(a * 5)
      let centre =
        base + V(0.141 * radius * cos(a), 0.042 + radius * 0.081, 0.074 * radius * sin(a))
      let strand = simd_normalize(V(-sin(a), 0.13 * cos(6 * a), 0.56 * cos(a)))
      let tilt = simd_quatf(from: V(1, 0, 0), to: strand)
      let tint = V(0.78, 0.49, 0.17) * (0.69 + 0.28 * sin(a * 4))
      oval(centre, [0.061, 0.003, 0.004], tint, tilt)
    }
  }
  let paint = SCNGeometrySource(
    data: pigments.withUnsafeBytes { Data($0) }, semantic: .color,
    vectorCount: pigments.count, usesFloatComponents: true, componentsPerVector: 4,
    bytesPerComponent: 4, dataOffset: 0, dataStride: MemoryLayout<SIMD4<Float>>.stride)
  let geometry = SCNGeometry(
    sources: [.init(vertices: mesh.points), .init(normals: mesh.normals), paint],
    elements: [SCNGeometryElement(indices: mesh.indices, primitiveType: .triangles)])
  let finish = SCNMaterial()
  finish.lightingModel = .lambert
  finish.diffuse.contents = NSColor.white
  finish.shaderModifiers = [
    .surface: """
    #pragma body
    float3 p = (scn_frame.inverseViewTransform * float4(_surface.position, 1.0)).xyz;
    float grit = fract(sin(dot(floor(p * 362.0), float3(13.7, 18.4, 4.5))) * 6514.1);
    _surface.diffuse.rgb *= 0.81 + grit * 0.38;
    _surface.emission.rgb = _surface.diffuse.rgb * 0.15;
    """
  ]
  geometry.materials = [finish]
  return Node(geometry: geometry)
}
