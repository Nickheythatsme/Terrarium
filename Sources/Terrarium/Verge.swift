import SceneKit

extension Landscape {
  /// Two shallow shelves taper into the pond on either side of the bakery.
  /// Their shape keeps the reflected doorway open, with the larger group
  /// west of the mallards' retreat and well short of the fishing pier.
  func shoreVerge(_ line: inout Waterline) {
    let saved = seed
    defer { seed = saved }
    // Clear exposed stones from the inside bend used when the skiff passes.
    // The nearest part of the ducks' return stroke is at z = 1.95.
    line.rocks.removeAll { rock in
      let p = rock.center
      return p.x > 0.28 && p.x < 3.9 && p.z < 2.3 && p.z + rock.radius * 0.9 > 1.78
    }
    for (x, z, size) in [
      (-2.36, 1.70, 0.24), (-1.92, 1.80, 0.38), (-1.51, 1.93, 0.32),
      (-1.23, 2.13, 0.17), (-0.94, 1.80, 0.18), (-0.68, 1.64, 0.28),
      (0.42, 1.34, 0.26), (1.75, 1.29, 0.40), (2.15, 1.34, 0.45),
      (2.62, 1.53, 0.21), (3.36, 1.40, 0.22),
      (5.94, 1.57, 0.36), (6.06, 1.91, 0.25), (6.21, 2.15, 0.14),
      (-5.95, 5.66, 0.47), (-5.45, 5.97, 0.28), (-5.16, 6.40, 0.20)
    ] {
      let reach = size * (0.87 + 0.13 * rand())
      let y = -0.225 + reach * 0.10
      line.add(x, y, z, reach, moss: true, random: rand)
      // Chip-sized stones at the toe of each slab share the contact map.
      for j in 0..<3 {
        let angle = 0.38 + Double(j) * 1.12 + 0.18 * rand()
        let px = x + reach * cos(angle) * (0.94 + 0.28 * rand())
        let pz = z + reach * sin(angle) * 0.82
        let r = reach * (0.17 + 0.19 * rand())
        if px > 0.2 && px < 4 && pz + r > 1.79 { continue }
        line.add(px, -0.24, pz, r, moss: rand() > 0.62, random: rand)
      }
    }

    // Pack the gravel walk with broken stone, stepping down in size
    // under the side seats to leave the trout room below the corks.
    for side in [-1.0, 1] {
      for i in 0...10 {
        let z = 1.36 + Double(i) * 0.224
        let x = -4.0 + side * (0.76 + 0.057 * sin(z * 6))
        let radius = 0.15 + 0.16 * rand()
        line.add(x, -0.084, z, radius, moss: i % 4 != 0, random: rand)
        line.add(x + side * 0.19, -0.21, z + 0.08, 0.08 + 0.12 * rand(), moss: false, random: rand)
      }
    }
    for (x, z, r) in [(-4.88,3.67,0.38), (-5.36,4.03,0.52), (-5.11,4.37,0.34),
                       (-5.63,4.40,0.31), (-5.96,4.53,0.43), (-5.15,4.98,0.36)] {
      line.add(x, 0.015, z, r, moss: true, random: rand)
    }
    // Pale seedheads and arcing rushes pick up the light between dark
    // outcrops. Keep the tall fans in pockets, leaving bare wet rock too.
    var blades = [EdgeLeaves(), EdgeLeaves()]
    var stems = PetalMesh(), heads = PetalMesh(), petals = PetalMesh()
    typealias V = SIMD3<Float>
    let up = V(0, 1, 0)
    let pockets: [(Double, Double, Double, Int)] = [
      (-4.68, 2.23, 0.50, 0), (-4.72, 3.29, 0.66, 4), (-4.92, 3.95, 0.72, 0),
      (-5.49, 4.31, 0.76, 6), (-5.14, 4.76, 0.48, 0), (-3.31, 2.05, 0.65, 4),
      (-3.29, 2.51, 0.42, 0), (-3.21, 3.26, 0.36, 0),
      (-2.23, 1.78, 0.54, 0), (-1.65, 1.96, 0.42, 5), (-1.04, 1.92, 0.29, 0),
      (-0.60, 1.65, 0.56, 0), (0.58, 1.42, 0.4, 0), (1.82, 1.47, 0.57, 4),
      (2.51, 1.47, 0.39, 0), (3.16, 1.33, 0.48, 0), (5.76, 1.62, 0.62, 5),
      (6.01, 1.95, 0.37, 0), (-5.73, 5.92, 0.63, 5), (-5.25, 6.28, 0.44, 0)
    ]
    for (x, z, height, flowers) in pockets {
      let phase = rand() * 6.28
      for j in 0..<18 {
        let a = phase + Double(j) * 2.4 + rand() * 0.29
        let r = 0.04 + rand() * 0.095
        let h = height * (0.57 + rand() * 0.61)
        let broad = j % 4 == 1
        let w = broad ? h * 0.095 : 0.015 + rand() * 0.011
        blades[j % 3 == 0 ? 1 : 0].blade(
          x + r * cos(a), -0.13, z + r * sin(a), a, h, w, broad)
      }
      let base = V(Float(x), -0.13, Float(z))
      for j in 0..<flowers {
        let a = Float(phase + Double(j) * 2.4)
        let head = base + V(cos(a) * 0.16, Float(height * (0.8 + 0.33 * rand())), sin(a) * 0.1)
        let axis = head - base
        let stem = simd_quatf(from: up, to: simd_normalize(axis))
        stems.ellipsoid((base + head) * 0.5, V(0.008, simd_length(axis) * 0.51, 0.008), stem)
        let normal = simd_normalize(V(0.37 * cos(a), 0.7, 1))
        let face = simd_quatf(from: V(0, 0, 1), to: normal)
        let radius = Float(0.023 + 0.013 * rand())
        for k in 0..<5 {
          let turn = face * simd_quatf(angle: a + Float(k) * 1.25664, axis: [0, 0, 1])
          petals.ellipsoid(head + turn.act(up * radius), V(0.53, 0.89, 0.23) * radius, turn)
        }
        heads.ellipsoid(head + normal * 0.008, V(0.53, 0.53, 0.36) * radius, face)
      }
    }
    for (batch, tint) in zip(blades, ["709442", "C2B856"]) {
      let geometry = batch.geometry(tint)
      leaves.append(geometry.firstMaterial!)
      let node = Node(geometry: geometry)
      node.castsShadow = false
      node.categoryBitMask = 2
      root.addChildNode(node)
    }
    for (batch, tint) in [(stems, "758537"), (heads, "FFC141"), (petals, "FFF4D9")] {
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint)
      m.emission.intensity = 0.20
      let node = batch.node(m)
      node.castsShadow = false
      node.categoryBitMask = 2
      bankFlowers.addChildNode(node)
    }
  }
}
