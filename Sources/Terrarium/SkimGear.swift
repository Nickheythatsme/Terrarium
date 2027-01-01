import SceneKit
import Village

extension Node {
  /// The net stays lashed ahead of the starboard rowlock. Blend between
  /// a gathered fold and two water levels so the corks ride the pond
  /// independently of the rocking gunwale. All three meshes share topology.
  func skimGear(_ pact: NetPact, amount: Double, leaves: Int) {
    let gear = childNode(withName: "Skimming net", recursively: false) ?? rigSkimmer(pact)
    gear.isHidden = false
    let reach = Float(max(0, min(1, amount)))
    let centre = simdConvertPosition(SIMD3<Float>(0.65, 0, 0.66), to: nil)
    let high = min(1, max(0, (-0.23 - centre.y + 0.265) / 0.2))
    var caught = 0
    for item in gear.childNodes {
      if let rig = item.morpher {
        rig.setWeight(CGFloat(reach * (1 - high)), forTargetAt: 0)
        rig.setWeight(CGFloat(reach * high), forTargetAt: 1)
      } else {
        caught += 1
        item.isHidden = caught > leaves
        if !item.isHidden {
          let i = (caught * 7) % 15 + 1
          let j = 11 - (caught % 3)
          let gathered = skimKnot(i, j, nil)
          let loose = skimKnot(i, j, -0.265 + 0.2 * high)
          item.simdPosition = gathered + (loose - gathered) * reach + SIMD3<Float>(0.018, 0.012, 0)
        }
      }
    }
  }

  private func rigSkimmer(_ pact: NetPact) -> Node {
    let gear = add(0, 0, 0)
    gear.name = "Skimming net"
    let rest = skimWeave(nil), low = skimWeave(-0.265), high = skimWeave(-0.065)
    let palette = ["E6C990", "A77B4D", pact.firstColour, pact.secondColour, "CD7634", "FFD999"]
    for (i, hex) in palette.enumerated() {
      let mat = SCNMaterial()
      mat.diffuse.contents = color(hex)
      mat.emission.contents = color(hex)
      mat.emission.intensity = (2...3).contains(i) ? 0.43 : 0.23
      let part = rest[i].node(mat)
      if i == 4 { part.name = "Cork line" }
      let rig = SCNMorpher()
      rig.calculationMode = .normalized
      rig.targets = [low[i].node(mat).geometry!, high[i].node(mat).geometry!]
      part.morpher = rig
      gear.addChildNode(part)
    }
    for i in 0..<8 { gear.autumnLeaf(i).name = "Caught leaf \(i + 1)" }
    return gear
  }

  func autumnLeaf(_ i: Int) -> Node {
    let colours = ["D88031", "BC4D27", "F4B93E", "C89A38"]
    let leaf = add(0, 0, 0)
    leaf.eulerAngles = SCNVector3(0.35 * cos(Double(i)), 0.87 * sin(Double(i) * 2), -1.0)
    let tint = colours[i % 4]
    let length = 0.056 + 0.006 * Double(i % 3)
    for sign in [-1.0, 1] {
      let blade = leaf.ball(sign * 0.013, 0, 0, 0.023, 0.005, length, tint)
      blade.eulerAngles.z = sign * 0.29
      blade.geometry?.firstMaterial?.emission.contents = color(tint)
      blade.geometry?.firstMaterial?.emission.intensity = 0.32
    }
    leaf.ball(0, 0.005, -0.012, 0.003, 0.003, length + 0.012, "FFCE70")
    return leaf
  }
}

private typealias SkimPoint = SIMD3<Float>

private func skimKnot(_ i: Int, _ j: Int, _ water: Float?) -> SkimPoint {
  let u = Float(i) / 16, v = Float(j) / 12
  let z = 0.45 + 0.71 * u
  let edge = 0.472 * (1 - 0.512 * z * z)
  let rail = 0.318 + 0.077 * z * z
  let sag = 4 * u * (1 - u)
  let fold = sin(15 * u + 12 * v)
  guard let water else {
    let x = edge + 0.019 + 0.053 * v + 0.023 * (1 - cos(17 * v))
    return SkimPoint(x, rail - (0.155 + 0.045 * sag) * v + 0.012 * fold * v, z)
  }
  let out = 0.64 + 0.055 * sag - 0.088 * u
  let x = edge + 0.019 + (out - edge - 0.019) * pow(v, 1.35) + 0.013 * fold * v
  let y = rail + (water + 0.012 - rail) * v - 0.047 * sag * sin(.pi * v)
  return SkimPoint(x, y, z - (0.12 + 0.037 * sag) * v)
}

private func skimWeave(_ water: Float?) -> [PetalMesh] {
  typealias V = SkimPoint
  var mesh = Array(repeating: PetalMesh(), count: 6)
  func knot(_ i: Int, _ j: Int) -> V { skimKnot(i, j, water) }
  func patch(_ i: Int, _ j: Int) -> Int? {
    if abs(i - 5) + abs(j - 3) <= 2 { return 2 }
    if abs(i - 11) + abs(j - 7) <= 2 { return 3 }
    return nil
  }
  let identity = simd_quatf(angle: 0, axis: V(0, 1, 0))
  for i in 0...16 {
    for j in 0...12 where (i + j).isMultiple(of: 2) {
      let p = knot(i, j)
      let yarn = patch(i, j)
      mesh[yarn ?? 5].ellipsoid(p, V(repeating: 0.008), identity)
      if j < 12 {
        for k in [i - 1, i + 1] where (0...16).contains(k) {
          let strand = yarn ?? patch(k, j + 1)
          mesh[strand ?? (k < i ? 0 : 1)].twine(p, knot(k, j + 1), strand == nil ? 0.004 : 0.006)
        }
        if let yarn, patch(i, j + 2) == yarn { mesh[yarn].twine(p, knot(i, j + 2), 0.004) }
        if i == 0 || i == 16 { mesh[0].twine(p, knot(i, j + 2), 0.008) }
      }
      if (j == 0 || j == 12) && i < 16 { mesh[1].twine(p, knot(i + 2, j), 0.011) }
      if j == 0 && i % 4 == 0 {
        mesh[0].twine(p, p + V(-0.082, 0, 0), 0.011)
        mesh[0].twine(p, p + V(-0.008, -0.073, 0), 0.01)
      }
      if j == 12 && i % 4 == 0 {
        let axis = simd_normalize(knot(min(i + 1, 16), j) - knot(max(i - 1, 0), j))
        let turn = simd_quatf(from: V(0, 0, 1), to: axis)
        mesh[4].ellipsoid(p, V(0.036, 0.036, 0.062), turn)
        mesh[i < 8 ? 2 : 3].twine(p - 0.009 * axis, p + 0.009 * axis, 0.039)
        for side: Float in [-1, 1] {
          let band = p + side * 0.024 * axis
          mesh[5].twine(band - 0.004 * axis, band + 0.004 * axis, 0.036)
        }
      }
    }
  }
  return mesh
}

private extension PetalMesh {
  mutating func twine(_ a: V, _ b: V, _ radius: Float) {
    let axis = simd_normalize(b - a)
    // Keep each ring's seam on the same side across all three poses.
    let u = simd_normalize(simd_cross(axis, V(1, 0.4, 0)))
    let v = simd_cross(axis, u)
    let base = Int32(points.count)
    for i in 0..<6 {
      let angle = Float(i) * .pi / 3
      let normal = cos(angle) * u + sin(angle) * v
      for p in [a, b] {
        points.append(SCNVector3(p + radius * normal))
        normals.append(SCNVector3(normal))
      }
      let j = base + Int32(2 * i), k = base + Int32(2 * ((i + 1) % 6))
      indices += [j, k, j + 1, k, k + 1, j + 1]
    }
  }
}
