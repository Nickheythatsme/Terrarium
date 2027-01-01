import SceneKit

extension SCNNode {
  /// A low slipware bowl. The strip of the neighbour's cloth stays visible
  /// through winter, even when the plant is down to its bare canes.
  func rosePot(trellis: Bool, ribbon: String) {
    typealias V = SIMD3<Float>
    let up = V(0, 1, 0), front = V(0, 0, 1)
    func mount(_ batch: PetalMesh, _ tint: String, _ name: String, light: CGFloat = 0.36) {
      let mat = SCNMaterial()
      mat.diffuse.contents = color(tint)
      mat.emission.contents = color(tint).blended(withFraction: 1 - light, of: .black)
      mat.lightingModel = .lambert
      if name == "Hazel" { mat.grain() }
      else if name == "Keepsake" { mat.isDoubleSided = true }
      else { mat.limewash() }
      let piece = batch.node(mat)
      piece.name = name
      addChildNode(piece)
    }

    var clay = PetalMesh(), slip = PetalMesh(), earth = PetalMesh(), cloth = PetalMesh()
    // Profiles run up the outside and back down into the hollow of the rim.
    clay.turned([(0.122, 0), (0.146, 0.009), (0.148, 0.022), (0.143, 0.027),
                 (0.165, 0.042), (0.191, 0.093), (0.198, 0.126), (0.193, 0.144),
                 (0.194, 0.159), (0.210, 0.166), (0.216, 0.18), (0.213, 0.193),
                 (0.203, 0.200), (0.192, 0.198), (0.184, 0.19), (0.181, 0.166)])
    slip.turned([(0.214, 0.188), (0.214, 0.193), (0.209, 0.197)])
    slip.turned([(0.165, 0.04), (0.169, 0.046), (0.170, 0.05)])
    earth.turned([(0.188, 0.175), (0.143, 0.182), (0.064, 0.184), (0, 0.18)])
    // Pairs of raised leaves pressed into the warm clay before firing.
    for j in 0..<13 {
      let a = Float(j) * (2 * .pi / 13)
      let radial = V(sin(a), 0, cos(a))
      let across = V(cos(a), 0, -sin(a))
      for side: Float in [-1, 1] {
        let centre = radial * 0.183 + across * (0.015 * side) + up * 0.078
        let dir = up + radial * 0.5 + across * (0.81 * side)
        slip.ellipsoid(centre, [0.009, 0.026, 0.008], simd_quatf(from: up, to: simd_normalize(dir)))
      }
    }
    mount(clay, "BB5F3F", "Earthenware")
    mount(slip, "F5CD8F", "Slip")
    mount(earth, "493529", "Soil", light: 0.22)

    cloth.turned([(0.196, 0.111), (0.201, 0.115), (0.201, 0.13), (0.197, 0.141)])
    let knot = V(0, 0.128, 0.218)
    cloth.ellipsoid(knot, [0.022, 0.021, 0.024], simd_quatf(angle: 0, axis: up))
    for side: Float in [-1, 1] {
      let tilt = V(side, 0.36 + side * 0.11, 0.02)
      for j in 0...16 {
        let a = Float(j) * .pi / 8
        let loop = knot + tilt * (0.046 * (1 - cos(a))) + front * (0.022 * sin(a))
        cloth.silk(loop, up * (0.011 + 0.007 * sin(a / 2)), join: j > 0)
      }
      for j in 0...7 {
        let t = Float(j) / 7
        let drop = V(side * (0.044 * t + 0.008 * sin(t * 5)), -t * (0.09 - side * 0.016),
                     0.009 * sin(6 * t + side) + 0.009)
        cloth.silk(knot + drop, [0.014, side * (j == 7 ? -0.009 : 0.004), 0], join: j > 0)
      }
    }
    mount(cloth, ribbon, "Keepsake", light: 0.63)
    guard trellis else { return }

    var wood = PetalMesh(), withe = PetalMesh()
    for side: Float in [-1, 1] {
      var stake = [V]()
      for i in 0...14 {
        let y = 0.17 + 0.10 * Float(i)
        stake.append(V(side * (0.14 + 0.005 * sin(y * 5)), y, 0.004 * sin(8 * y + side)))
      }
      wood.hazel(stake, radius: 0.018)
      withe.ellipsoid(stake.last!, [0.018, 0.009, 0.018], simd_quatf(angle: 0, axis: up))
      // Flexible rods alternate in front of and behind the crossed rods.
      for row in 0..<4 {
        var strand = [V]()
        for i in 0...8 {
          let t = Float(i) / 8
          let x = (t - 0.5) * 0.303 * side
          let y = 0.265 + (Float(row) + t) * 0.308
          strand.append(V(x, y, 0.019 + side * 0.012 * cos(2 * .pi * t)))
        }
        withe.hazel(strand, radius: 0.010)
      }
      for row in 0...4 {
        let y = 0.265 + Float(row) * 0.308
        var tie = [V]()
        for i in 0...18 {
          let a = Float(i) * .pi / 4
          tie.append(V(side * 0.142 + cos(a) * 0.025, y + 0.002 * Float(i - 9), 0.01 + sin(a) * 0.031))
        }
        withe.hazel(tie, radius: 0.006)
      }
    }
    mount(wood, "885334", "Hazel")
    mount(withe, "C38B52", "Withies")
  }
}

private extension PetalMesh {
  mutating func turned(_ profile: [(Float, Float)]) {
    for (i, ring) in profile.enumerated() {
      let before = profile[max(i - 1, 0)], after = profile[min(i + 1, profile.count - 1)]
      let foot = Int32(points.count)
      for k in 0..<32 {
        let a = Float(k) * .pi / 16
        let radial = V(sin(a), 0, cos(a))
        let r = ring.0 * (1 + 0.009 * sin(a * 3) + 0.006 * cos(a * 5))
        points.append(SCNVector3(radial * r + V(0, ring.1 + 0.0015 * sin(4 * a), 0)))
        let normal = radial * (after.1 - before.1) + V(0, before.0 - after.0, 0)
        normals.append(SCNVector3(simd_normalize(normal)))
        if i > 0 {
          let u = foot + Int32(k), v = foot + Int32((k + 1) % 32)
          indices += [u-32, v-32, u, u, v-32, v]
        }
      }
    }
  }

  mutating func silk(_ centre: V, _ half: V, join: Bool) {
    let i = Int32(points.count)
    points += [SCNVector3(centre - half), SCNVector3(centre + half)]
    normals += [SCNVector3(0, 0, 1), SCNVector3(0, 0, 1)]
    if join { indices += [i-2, i-1, i, i, i-1, i+1] }
  }

  mutating func hazel(_ line: [V], radius: Float) {
    let guide = abs(line.last!.y - line[0].y) < 0.1 ? V(0, 1, 0) : V(0, 0, 1)
    for (i, centre) in line.enumerated() {
      let tangent = line[min(i + 1, line.count - 1)] - line[max(0, i - 1)]
      let across = simd_normalize(simd_cross(tangent, guide))
      let radial = simd_normalize(simd_cross(across, tangent))
      let foot = Int32(points.count)
      for k in 0..<6 {
        let a = Float(k) * .pi / 3
        let normal = across * sin(a) + radial * cos(a)
        points.append(SCNVector3(centre + radius * normal))
        normals.append(SCNVector3(normal))
        if i > 0 {
          let u = foot + Int32(k), v = foot + Int32((k + 1) % 6)
          indices += [u-6, v-6, u, u, v-6, v]
        }
      }
    }
  }
}
