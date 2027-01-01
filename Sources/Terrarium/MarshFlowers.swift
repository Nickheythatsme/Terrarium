import SceneKit

extension Landscape {
  /// Marsh marigolds root in the seams above the water. The foliage remains
  /// through the cold months while the flowers share the rose garden's fade.
  func marshFlowers(_ bank: Waterline) {
    typealias V = SIMD3<Float>
    let up = V(0, 1, 0)
    var leaves = PetalMesh(), shoots = PetalMesh(), petals = PetalMesh(), gold = PetalMesh()

    func stem(_ base: V, _ end: V, _ thickness: Float) {
      let axis = end - base
      let turn = simd_quatf(from: up, to: simd_normalize(axis))
      shoots.ellipsoid((base + end) * 0.5, V(thickness, simd_length(axis) * 0.51, thickness), turn)
    }

    let sites: [(Double, Double, Int)] = [
      (-3.62, -1, 3), (-4.04, 1, 5), (-5.57, 1, 3), (-6.18, -1, 4)
    ]
    for (z, side, count) in sites {
      let x = Ground.channel(z) + side * (Ground.streamWidth(z) + 0.14)
      let floor = Float(Ground.height(x, z))
      let base = V(Float(x), floor - 0.062, Float(z))
      var moss = max(floor, Float(Ground.shelf(z)) + 0.12)
      for rock in bank.rocks where abs(rock.center.z - base.z) < rock.radius {
        let delta = rock.center - base
        let r = simd_length(SIMD2<Float>(delta.x, delta.z)) / rock.radius
        if r < 1 {
          moss = max(moss, rock.center.y + rock.height * rock.radius * sqrt(1 - r * r))
        }
      }
      let crown = V(base.x, moss, base.z)
      let phase = Float(z) * 3.7
      for i in 0..<10 {
        let a = phase + Float(i) * 2.39996
        let reach = V(cos(a), 0, sin(a))
        let lift = 0.077 + 0.054 * sin(3.4 * a)
        let tip = crown + reach * (0.124 + 0.046 * cos(a * 1.7)) + up * lift
        let stemEnd = tip - reach * 0.046
        stem(base, stemEnd, 0.006)
        let normal = simd_normalize(up - reach * (0.25 + 0.55 * cos(a * 1.4)))
        let turn = simd_quatf(from: up, to: normal) * simd_quatf(angle: -a, axis: up)
        if i % 3 == 0 {
          shoots.ellipsoid(tip, [0.075, 0.018, 0.065], turn)
        } else {
          leaves.ellipsoid(tip, [0.089, 0.021, 0.076], turn)
        }
      }
      for i in 0...count {
        let a = phase + Float(i) * 2.39996
        let outward = V(cos(a), 0, sin(a))
        let rise = 0.233 + 0.054 * sin(a * 2.4)
        let head = crown + outward * (0.076 * sqrt(Float(i))) + up * rise
        stem(base, head, 0.007)
        let face = simd_quatf(from: V(0, 0, 1), to: simd_normalize(V(0.57 * cos(a), 0.88, 0.75 + 0.31 * sin(a))))
        if i == count {
          shoots.ellipsoid(head - up * 0.014, [0.026, 0.027, 0.026], face)
          petals.ellipsoid(head, [0.022, 0.022, 0.032], face)
          continue
        }
        for j in 0..<5 {
          let angle = a + Float(j) * 2 * .pi / 5
          let spin = face * simd_quatf(angle: angle, axis: [0, 0, 1])
          let curl = simd_quatf(angle: -0.31, axis: [0, 1, 0])
          petals.ellipsoid(head + spin.act([0.034, 0, 0.009]), [0.033, 0.029, 0.012], spin * curl)
        }
        gold.ellipsoid(head + face.act([0, 0, 0.014]), [0.024, 0.024, 0.019], face)
      }
    }

    func finish(_ tint: String, _ shade: CGFloat) -> SCNMaterial {
      let mat = SCNMaterial()
      mat.lightingModel = .lambert
      mat.diffuse.contents = color(tint)
      mat.emission.contents = color(tint).blended(withFraction: shade, of: .black)
      return mat
    }
    root.addChildNode(leaves.node(finish("28533B", 0.81)))
    root.addChildNode(shoots.node(finish("628336", 0.72)))
    roseBlooms.addChildNode(petals.node(finish("FFE469", 0.39)))
    roseBlooms.addChildNode(gold.node(finish("F39B22", 0.47)))
  }
}
