import SceneKit

extension Landscape {
  /// Continue the near bank around the two rose and ivory lily beds. Keep
  /// the sedge on the shore side of the oars, even on the mill crossing.
  func pondEdge(_ line: inout Waterline) -> SCNNode {
    let saved = seed
    defer { seed = saved }
    seed = 72213
    let edge = Node()
    let stones = [
      (-4.61, 7.50, 0.44), (-4.09, 7.73, 0.55), (-3.57, 7.95, 0.39),
      (-3.19, 7.95, 0.35), (-2.81, 7.83, 0.23), (-2.59, 7.91, 0.19),
      (-3.53, 8.51, 0.39), (-3.47, 9.09, 0.41), (-3.04, 9.48, 0.36),
      (3.95, 8.72, 0.37), (4.41, 8.46, 0.34), (4.85, 8.31, 0.42)
    ]
    var sprays = Array(repeating: EdgeLeaves(), count: 4)
    for (x, z, size) in stones {
      line.add(x, -0.085, z, size, moss: true, random: rand)
      for i in 0..<4 {
        let px = x + (rand() - 0.5) * size * 1.6
        let pz = z + (rand() - 0.20) * size
        line.add(px, -0.14, pz, size * (0.34 + rand() * 0.4), moss: true, random: rand)
        for j in 0..<11 {
          let a = Double(j) * 2.4 + rand()
          let h = size * (0.59 + rand() * 1.07)
          sprays[(i + j) % 2].blade(px, 0.015, pz, a, h, 0.017 + 0.016 * rand(), false)
        }
      }
    }
    // Broad leaves form a darker, closer silhouette than the thin grasses.
    for (x, z, scale) in [
      (-4.93, 7.71, 0.97), (-4.34, 8.44, 0.93), (-3.86, 8.68, 0.75),
      (3.69, 9.04, 0.58), (4.24, 8.79, 0.81), (4.82, 8.91, 0.78)
    ] {
      for j in 0..<23 {
        let h = scale * (0.42 + rand() * 0.76)
        sprays[2 + j % 2].blade(x, 0.02, z, 2.4 * Double(j), h, h * (0.083 + rand() * 0.061), true)
      }
    }
    for (spray, tint) in zip(sprays, ["617433", "9E9C4C", "1C3B37", "294C43"]) {
      let geometry = spray.geometry(tint)
      leaves.append(geometry.firstMaterial!)
      let node = Node(geometry: geometry)
      node.categoryBitMask = 2
      node.castsShadow = false
      edge.addChildNode(node)
    }

    typealias V = SIMD3<Float>
    var flowers = Array(repeating: PetalMesh(), count: 3)
    for (x, z, height) in [(-4.68, 7.61, 0.75), (-3.66, 8.08, 0.61), (-3.26, 8.31, 0.51)] {
      for j in 0..<8 {
        let base = V(Float(x + 0.24 * (rand() - 0.5)), 0, Float(z + 0.2 * (rand() - 0.5)))
        let d = V(Float(0.21 * sin(Double(j) * 2.4)), Float(height * (0.61 + 0.43 * rand())), 0)
        let bud = base + d
        let turn = simd_quatf(from: V(0, 1, 0), to: simd_normalize(d))
        flowers[0].ellipsoid(base + 0.5 * d, V(0.009, simd_length(d) * 0.51, 0.009), turn)
        let tilt = simd_quatf(angle: Float(-0.21 - rand()), axis: [1, 0, 0])
        let r = Float(0.029 + 0.018 * rand())
        for i in 0..<6 {
          let spin = simd_quatf(angle: Float(i) * .pi / 3, axis: [0, 0, 1])
          let rotation = tilt * spin
          flowers[1].ellipsoid(bud + rotation.act(V(0, r, 0)), V(0.41, 0.73, 0.22) * r, rotation)
        }
        flowers[2].ellipsoid(bud + tilt.act(V(0, 0, 0.011)), V(repeating: r * 0.48), tilt)
      }
    }
    for (batch, tint) in zip(flowers, ["6B753B", "FFF9E3", "E4AA3D"]) {
      let material = SCNMaterial()
      material.diffuse.contents = color(tint)
      material.lightingModel = .lambert
      bankFlowers.addChildNode(batch.node(material))
    }
    return edge
  }
}

private struct EdgeLeaves {
  var vertices = [SCNVector3]()
  var normals = [SCNVector3]()
  var uv = [CGPoint]()
  var indices = [Int32]()

  mutating func blade(_ x: Double, _ y: Double, _ z: Double, _ a: Double, _ height: Double,
                      _ width: Double, _ broad: Bool) {
    typealias V = SIMD3<Float>
    let base = V(Float(x), Float(y), Float(z))
    let radial = V(Float(cos(a)), 0, Float(sin(a)))
    let side = V(-radial.z, 0, radial.x)
    let up = V(0, 1, 0)
    let lean = Float(0.57 + 0.37 * cos(a * 3))
    for row in 0...6 {
      let t = Float(row) / 6
      let rise = t * (1 - 0.39 * lean * t)
      let center = base + (radial * (lean * t * t) + up * rise) * Float(height)
      let normal = simd_normalize(up * (2 * lean * t) - radial * (1 - 0.78 * lean * t))
      let taper = broad ? pow(max(0, sin(.pi * t)), 0.59 as Float) : 1 - t * t
      let radius = Float(width) * taper
      for i in -1...1 {
        let p = center + side * (Float(i) * radius) + normal * (i == 0 ? 0.24 * radius : 0)
        vertices.append(SCNVector3(p))
        normals.append(SCNVector3(simd_normalize(normal + side * (0.32 * Float(i)))))
        uv.append(CGPoint(x: CGFloat(i), y: CGFloat(t)))
        if row > 0 && i > -1 {
          let k = Int32(vertices.count - 1)
          indices += [k - 4, k - 3, k - 1, k - 3, k, k - 1]
        }
      }
    }
  }

  func geometry(_ tint: String) -> SCNGeometry {
    let g = SCNGeometry(sources: [.init(vertices: vertices), .init(normals: normals),
                                  .init(textureCoordinates: uv)],
                        elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.name = "canopy" + tint
    m.diffuse.contents = color(tint)
    m.isDoubleSided = true
    m.lightingModel = .lambert
    m.shaderModifiers = [
      .geometry: """
      #pragma arguments
      float breeze;
      #pragma body
      float t = _geometry.texcoords[0].y;
      float3 p = _geometry.position.xyz;
      _geometry.position.x += 0.026*t*t*sin(1.31*breeze + p.x*1.6 + p.z*0.64);
      """,
      .surface: """
      #pragma body
      float2 uv = _surface.diffuseTexcoord;
      float rib = 1.0-smoothstep(0.0,0.10,abs(uv.x));
      _surface.diffuse.rgb *= 0.48 + 0.57*uv.y + 0.19*rib;
      """
    ]
    g.materials = [m]
    return g
  }
}
