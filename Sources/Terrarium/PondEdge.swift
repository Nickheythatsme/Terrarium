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
    // The little cove beside the jetty breaks up the straight cut between
    // the foreground and the wheel. Leave a strip of water by the last pile.
    for (x, z, r) in [
      (-6.52, 5.05, 0.64), (-6.12, 5.52, 0.59), (-5.69, 6.10, 0.58),
      (-5.26, 6.51, 0.42), (-4.93, 6.99, 0.53), (-4.39, 7.19, 0.40),
      (-3.86, 7.63, 0.48), (-3.17, 7.96, 0.47)
    ] {
      line.add(x, -0.035, z, r, moss: true, random: rand)
      for j in 0..<7 {
        let a = Double(j) * 2.4
        line.add(x + 0.71 * r * cos(a), -0.09, z + 0.65 * r * sin(a),
                 r * (0.29 + 0.25 * rand()), moss: true, random: rand)
      }
    }
    for (x, z, h) in [
      (-6.33, 5.27, 0.79), (-5.67, 5.76, 0.61), (-4.24, 7.29, 0.48),
      (-3.28, 7.57, 0.46), (-2.78, 7.76, 0.57), (4.05, 8.63, 0.87)
    ] {
      for j in 0..<14 {
        let a = Double(j) * 2.4 + rand() * 0.48
        sprays[j % 2].blade(x + 0.12 * cos(a), 0.03, z + 0.12 * sin(a),
                            a, h * (0.54 + 0.67 * rand()), 0.019 + 0.016 * rand(), false)
      }
    }
    // Paired oval leaves on arching stems frame the water. These share
    // the grasses' wind, seasonal tints and four draw calls.
    for (x, z, h, bend) in [
      (-6.24, 5.65, 0.83, 0.34), (-5.8, 6.41, 0.86, 0.45),
      (-5.08, 7.55, 1.28, 0.46), (-4.53, 8.17, 1.02, 0.25),
      (-4.13, 8.36, 0.82, -0.32), (4.14, 9.01, 0.96, -0.48),
      (4.58, 8.97, 1.31, 0.06), (4.02, 8.94, 0.92, -0.57),
      (4.62, 8.78, 1.18, -0.12), (4.51, 8.85, 0.96, -0.44)
    ] {
      let green = z < 7 ? 0 : 2
      sprays[green].shoot(x, z, h, bend, phase: rand() * 6.28)
    }
    // Curl the bank around the back of the two near lily beds. There is
    // still open water in front of this ridge at full summer pad spread.
    // Use the same stone mesh and foliage batches as the other bank.
    let oldSeed = seed
    seed = 43729
    for (x, y, z, radius) in [
      (-3.69, 0.05, 9.44, 0.69), (-3.14, 0.14, 9.98, 0.68),
      (-2.49, 0.08, 10.09, 0.75), (-1.83, 0.08, 9.92, 0.59),
      (-1.33, 0.02, 9.70, 0.51), (-0.83, 0.09, 9.53, 0.47),
      (-0.43, 0.12, 9.40, 0.40), (-0.06, -0.06, 9.46, 0.27),
      (-1.73, 0.17, 10.36, 0.71), (-1.08, 0.13, 10.14, 0.66),
      (-0.53, 0.03, 9.91, 0.44)
    ] {
      let rise = 0.39 + 0.47 * Ground.fade(-x / 1.54)
      // Build up from the waterline in overlapping courses.
      let jut = 0.14 * sin(7 * x)
      line.add(x + jut, y + rise * 0.42, z - 0.13, radius * 1.11, moss: true, random: rand)
      line.add(x, y - 0.16, z - 0.24, radius * 1.19, moss: false, random: rand)
      line.add(x, y + rise, z, radius, moss: x < -1.3 || z > 9.8, random: rand)
    }
    // Leave patches of exposed stone between fans. Rim the tips with
    // straw-coloured blades and let wider leaves lean across the corners.
    for (x, z, h) in [
      (-2.90, 9.78, 0.97), (-2.31, 9.96, 0.85), (-1.70, 9.67, 0.58),
      (-1.13, 9.72, 0.60), (-0.63, 9.79, 0.62), (-0.31, 9.33, 0.61),
      (-0.05, 9.53, 0.49)
    ] {
      for j in 0..<16 {
        let a = Double(j) * 2.4 + rand() * 0.52
        let height = h * (0.57 + rand() * 0.63)
        let width = 0.012 + rand() * 0.015
        sprays[j % 3 == 0 ? 1 : 0].blade(x + 0.14 * cos(a), 0.57 + 0.51 * Ground.fade(-x / 1.54), z + 0.12 * sin(a),
                                         a, height, width, false)
      }
    }
    // Low saxifrage leaves wrap the ridge where the stone faces meet.
    for (x, z, y) in [(-1.29, 8.98, 0.36), (-0.86, 8.93, 0.28), (-0.58, 8.86, 0.18),
                      (-0.19, 8.90, 0.08), (-1.62, 9.32, 1.17), (-1.30, 9.51, 1.12), (-0.91, 9.24, 0.72),
                      (-0.52, 9.09, 0.58), (-0.24, 9.13, 0.41), (0.04, 9.35, 0.09)] {
      for j in 0..<24 {
        let a = 2.4 * Double(j)
        let r = 0.16 * rand()
        sprays[j % 5 == 0 ? 1 : 0].blade(x + r * cos(a), y, z + r * sin(a), a,
          0.14 + rand() * 0.21, 0.022 + rand() * 0.035, true)
      }
    }
    sprays[2].shoot(-2.75, 9.77, 1.85, 0.42, phase: 1.7)
    sprays[3].shoot(-2.30, 9.96, 1.94, 0.34, phase: 3.3)
    sprays[2].shoot(-1.71, 10.18, 1.63, -0.27, phase: 4.1)
    // A low willow spray closes the near corner without rising into
    // the reflection of the arched bridge.
    var willow = EdgeLeaves()
    willow.shoot(3.81, 8.89, 1.70, -0.43, phase: 1.17)
    willow.shoot(3.78, 8.83, 1.58, -0.86, phase: 3.88)
    willow.shoot(4.03, 8.91, 1.84, -0.25, phase: 2.43)
    let spray = willow.geometry("1A3934")
    leaves.append(spray.firstMaterial!)
    willowSpray.geometry = spray
    willowSpray.categoryBitMask = 2
    willowSpray.castsShadow = false
    edge.addChildNode(willowSpray)
    seed = oldSeed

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
    for (x, z, height) in [(-6.24, 5.32, 0.98), (-5.95, 5.77, 0.86), (-4.68, 7.61, 0.75), (-3.66, 8.08, 0.61), (-3.26, 8.31, 0.51),
                            (-1.91, 9.65, 1.84), (-1.60, 9.72, 1.76), (-1.32, 9.72, 1.56)] {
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
      coveFlowers.addChildNode(batch.node(material))
    }
    // The lens moves past these stems when following a seated angler.
    edge.addChildNode(coveFlowers)
    return edge
  }
}

struct EdgeLeaves {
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

  mutating func shoot(_ x: Double, _ z: Double, _ height: Double, _ bend: Double, phase: Double) {
    typealias V = SIMD3<Float>
    let base = V(Float(x), 0, Float(z))
    let scale = Float(height)
    func stem(_ t: Float) -> V {
      let dx = Float(bend) * t * t + 0.042 * sin(5 * t)
      return base + V(dx, scale * t, 0.12 * t * sin(Float(phase) + 3 * t))
    }
    for i in 0...12 {
      let t = Float(i) / 12
      for side: Float in [-1, 1] {
        let p = stem(t) + V(side * (0.018 - 0.011 * t), 0, 0)
        vertices.append(SCNVector3(p))
        normals.append(SCNVector3(0, 0, 1))
        uv.append(CGPoint(x: CGFloat(side), y: CGFloat(t)))
      }
      if i > 0 {
        let k = Int32(vertices.count - 1)
        indices += [k - 3, k - 2, k, k - 3, k, k - 1]
      }
    }
    for i in 0...9 {
      let t = 0.25 + Float(i) / 12
      let a = Float(phase) + Float(i) * 2.4
      let size = (0.31 + 0.054 * sin(a * 4)) * scale * (1.23 - 0.52 * t)
      let tangent = simd_normalize(V(cos(a), 0.32 + 0.46 * t, sin(a)))
      let axis = simd_normalize(simd_cross(V(0, 0.8, 1), tangent))
      let face = simd_cross(tangent, axis)
      let joint = stem(t)
      for row in 0...8 {
        let u = Float(row) / 8
        let oval = sqrt(max(0, 4 * u * (1 - u)))
        let width = size * 0.30 * oval * (0.78 + 0.38 * u)
        let mid = joint + size * (tangent * u + face * (0.32 * u * (1 - u)))
        for j in -1...1 {
          let v = Float(j)
          let p = mid + axis * (width * v) - face * (abs(v) * width * 0.34)
          let n = simd_normalize(face + axis * (0.42 * v) + tangent * (0.64 * u - 0.32))
          vertices.append(SCNVector3(p))
          normals.append(SCNVector3(n))
          // Use the attachment height for wind so a leaf stays on its stem.
          uv.append(CGPoint(x: CGFloat(v), y: CGFloat(t)))
          if row > 0 && j > -1 {
            let k = Int32(vertices.count - 1)
            indices += [k - 4, k - 3, k - 1, k - 3, k, k - 1]
          }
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
      float glint = smoothstep(0.72,0.99,abs(uv.x));
      _surface.diffuse.rgb *= 0.48 + 0.57*uv.y + 0.23*rib;
      _surface.emission.rgb = _surface.diffuse.rgb * (0.13 + uv.y*(0.11 + 0.23*glint));
      """
    ]
    g.materials = [m]
    return g
  }
}
