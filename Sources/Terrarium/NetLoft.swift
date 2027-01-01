import SceneKit
import Village

private final class DryingRack: SCNNode {
  var yarn = [SCNMaterial]()
  var beads = [(node: Node, anchor: SIMD3<Float>)]()
  var dampness = 0.0
}

extension Node {
  /// Derive every bead from village time so a paused or reopened rack
  /// holds the same drops. Only the yarn takes on water.
  func wetNet(_ wet: Double, time: Double) {
    guard let rack = self as? DryingRack else { return }
    let water = min(1, max(0, wet))
    if water == 0 && rack.dampness == 0 { return }
    let shade = (water * 64).rounded(.up) / 64
    if shade != rack.dampness {
      rack.dampness = shade
      for m in rack.yarn {
        m.diffuse.intensity = 1 - 0.44 * shade
        m.emission.intensity = 1 - 0.56 * shade
      }
    }
    for (i, bead) in rack.beads.enumerated() {
      let volume = min(1, max(0, (water - 0.1 * Double(i * 5 % 6)) * 2))
      let drop = bead.node
      drop.isHidden = volume == 0
      if drop.isHidden { continue }
      // Each bead swells against its own sinker before breaking free.
      let period = 1.16 + 0.17 * Double(i * 7 % 5)
      let phase = (time / period + Double(i) * 0.618).truncatingRemainder(dividingBy: 1)
      let height = Double(bead.anchor.y) - 0.04
      let flight = sqrt(2 * height / 9.81)
      let fall = max(0, flight - (1 - phase) * period)
      let size = 0.017 * volume * min(1, phase * 1.7) * min(1, (flight - fall) * 30)
      drop.scale = SCNVector3(size, size * (1.35 + 2.7 * fall), size)
      drop.simdPosition = bead.anchor - SIMD3<Float>(0, Float(0.037 + size + 4.905 * fall * fall), 0)
    }
  }

  /// The same rope delivery provides the two long lines. Keep this gear
  /// against the west posts, away from the oars and the landing walkway.
  func dryingNet(_ project: Project) {
    guard let pact = project.netPact else { return }
    let rack = DryingRack()
    rack.position = SCNVector3(-project.width / 2, 0, 0)
    addChildNode(rack)
    rack.name = "Drying net"
    let seed = project.width * 73
    let colours = ["E6C990", "AA8E65", "FFD999", "63412A", pact.firstColour,
                   pact.secondColour, "B96833", "E49749", "5E6159"]
    let materials = colours.enumerated().map { (i, hex) -> SCNMaterial in
      let m = SCNMaterial()
      m.diffuse.contents = color(hex)
      m.emission.contents = color(hex).blended(withFraction: i == 4 || i == 5 ? 0.44 : 0.67, of: .black)
      m.lightingModel = .lambert
      return m
    }
    rack.yarn = [0, 1, 2, 4, 5].map { materials[$0] }
    var mesh = Array(repeating: PetalMesh(), count: materials.count)
    typealias V = SIMD3<Float>
    let across = 24, drop = 12
    // Ease the spacing near the hitches. The heavier foot line hangs
    // more deeply and the loose lower mesh folds back towards the boards.
    func knot(_ i: Int, _ j: Int) -> V {
      let u = Double(i) / Double(across), v = Double(j) / Double(drop)
      let bow = 4 * u * (1 - u)
      let fold = sin(24 * u + seed + 1.7 * v)
      let x = -0.16 - bow * (0.04 + 0.056 * sin(v * .pi) + 0.047 * fold * v)
      let y = 1.448 - 0.036 * u - bow * (0.172 + 0.114 * v)
      let z = -0.83 + 1.87 * u + 0.044 * v * sin(8.1 * u + seed)
      let length = 0.784 + 0.032 * cos(11 * u + seed) + 0.021 * fold
      return V(Float(x), Float(y - length * v), Float(z))
    }
    let first = 6 + 2 * (Int(seed) % 2)
    let second = 16 + 2 * (Int(seed / 5) % 2)
    // Darn each broken diamond with doubled yarn and a closer cross-thread.
    func repair(_ i: Int, _ j: Int) -> Int? {
      if abs(i - first) + abs(j - 4) <= 2 { return 4 }
      if abs(i - second) + abs(j - 8) <= 2 { return 5 }
      return nil
    }
    let identity = simd_quatf(angle: 0, axis: V(0, 1, 0))
    for i in 0...across {
      for j in 0...drop where (i + j).isMultiple(of: 2) {
        let p = knot(i, j)
        let patch = repair(i, j)
        let r: Float = patch == nil ? 0.012 : 0.016
        mesh[patch ?? 2].ellipsoid(p, V(r, r * 1.16, r), identity)
        if j < drop {
          for k in [i - 1, i + 1] where (0...across).contains(k) {
            let thread = patch ?? repair(k, j + 1)
            let shade = thread ?? (k < i ? 0 : 1)
            mesh[shade].strand(p, knot(k, j + 1), radius: thread == nil ? 0.0056 : 0.009)
          }
        }
        if let patch, repair(i, j + 2) == patch {
          mesh[patch].strand(p, knot(i, j + 2), radius: 0.006)
        }
        if j == 0 || j == drop {
          if i < across {
            let q = knot(i + 2, j)
            mesh[1].strand(p, q, radius: j == 0 ? 0.019 : 0.012)
            if j == 0 {
              for n in 0..<7 {
                let t = Float(n) / 7
                let a = simd_mix(p, q, V(repeating: t))
                mesh[2].strand(a + V(-0.014, -0.011, 0), a + V(-0.016, 0.013, 0.012), radius: 0.005)
              }
            }
          }
          if j == drop && i % 4 == 2 {
            mesh[8].ellipsoid(p, V(0.032, 0.038, 0.026), identity)
            mesh[2].strand(p - V(0, 0, 0.005), p + V(0, 0, 0.005), radius: 0.038, sides: 10)
            let bead = rack.ball(0, 0, 0, 0.01, 0.01, 0.01, "A3D9EF")
            bead.name = "Net drip"
            bead.isHidden = true
            bead.castsShadow = false
            bead.geometry?.firstMaterial?.emission.contents = color("6896B2")
            bead.ball(-0.74, 0.35, 0, 0.34, 0.23, 0.34, "FFD487").castsShadow = false
            rack.beads.append((bead, p))
          }
        }
        if (i == 0 || i == across) && j < drop {
          mesh[0].strand(p, knot(i, j + 2), radius: 0.011)
        }
      }
    }
    for i in [0, across] {
      let p = knot(i, 0)
      mesh[3].strand(p + V(0.14, 0, 0), p - V(0.071, 0, 0), radius: 0.03, sides: 10)
      mesh[7].ellipsoid(p - V(0.072, 0, 0), V(0.016, 0.043, 0.043), identity)
      for n in -1...1 {
        let centre = p + V(0.023 * Float(n), 0, 0)
        var last = centre + V(0, 0.042, 0)
        for step in 1...12 {
          let phase = Float(step) * .pi / 6
          let next = centre + V(0, 0.042 * cos(phase), 0.042 * sin(phase))
          mesh[2].strand(last, next, radius: 0.013)
          last = next
        }
      }
    }
    // Cork barrels run along the local tangent of the upper line. Keep
    // the middle float separate for projecting its position in the inspector.
    for i in stride(from: 4, through: 20, by: 4) {
      let p = knot(i, 0)
      let tangent = simd_normalize(knot(i + 1, 0) - knot(i - 1, 0))
      let size = Float(0.055 + 0.006 * sin(seed + Double(i)))
      let turn = simd_quatf(from: V(0, 0, 1), to: tangent)
      let radii = V(size, size, 0.081)
      let tint = i % 8 == 0 ? 6 : 7
      if i == 12 {
        var cork = PetalMesh()
        cork.ellipsoid(.zero, radii, turn)
        let float = cork.node(materials[tint])
        float.name = "Net float"
        float.simdPosition = p
        rack.addChildNode(float)
      } else {
        mesh[tint].ellipsoid(p, radii, turn)
      }
      for side: Float in [-1, 1] {
        let ring = p + side * 0.033 * tangent
        mesh[2].strand(ring - tangent * 0.006, ring + tangent * 0.006, radius: size * 0.94, sides: 12)
      }
      mesh[i < 12 ? 4 : 5].strand(p - tangent * 0.012, p + tangent * 0.012, radius: size * 1.02, sides: 12)
    }
    for i in mesh.indices where !mesh[i].indices.isEmpty {
      rack.addChildNode(mesh[i].node(materials[i]))
    }
  }
}

private extension PetalMesh {
  /// A shared pair of rings per segment. The knots cover both open ends.
  mutating func strand(_ a: V, _ b: V, radius: Float, sides: Int = 5) {
    let axis = simd_normalize(b - a)
    let cross = abs(axis.y) > 0.91 ? V(1, 0, 0) : V(0, 1, 0)
    let u = simd_normalize(simd_cross(axis, cross))
    let v = simd_cross(axis, u)
    let base = Int32(points.count)
    for i in 0..<sides {
      let phase = Float(i) * 2 * .pi / Float(sides)
      let normal = cos(phase) * u + sin(phase) * v
      for centre in [a, b] {
        points.append(SCNVector3(centre + radius * normal))
        normals.append(SCNVector3(normal))
      }
      let j = base + Int32(i * 2), k = base + Int32((i + 1) % sides * 2)
      indices += [j, k, j + 1, k, k + 1, j + 1]
    }
  }
}

extension Node {
  func netBundle(_ pact: NetPact) {
    let bundle = add(0, 0, 0)
    bundle.name = "Net corks"
    for i in 0..<5 {
      let a = Double(i - 2) * 0.93
      let cork = bundle.add(0.164 * sin(a), 0.058 + 0.038 * cos(2 * a), 0.164 * cos(a))
      cork.eulerAngles.y = a
      cork.ball(0, 0, 0, 0.058, 0.041, 0.041, i % 2 == 0 ? "B96833" : "E49749")
      let stripe = cork.add(0, 0, 0, SCNTorus(ringRadius: 0.04, pipeRadius: 0.008),
        i < 2 ? pact.firstColour : pact.secondColour)
      stripe.eulerAngles.z = .pi / 2
    }
  }
}
