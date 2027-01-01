import SceneKit
import Village

extension SCNNode {
  /// Paired oak troughs sit just outside the casements. Only the outer
  /// runners trail below the brackets, leaving the doorway and sign clear.
  func flowerEaves(_ project: Project, planted: Bool) {
    typealias V = SIMD3<Float>
    let half = project.width / 2
    let seed = Int(project.width * 10000)
    let timber = SCNNode()
    func finish(_ tint: String, shade: CGFloat = 0.82) -> SCNMaterial {
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: shade, of: .black)
      return m
    }
    let oak = finish("8B5031"), rim = finish("C58953"), earth = finish("42271C")
    oak.grain()
    rim.grain()
    let stud = finish("C69854")
    for sign in [-1.0, 1] {
      let centre = sign * (half - 0.066)
      func board(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double,
                 _ material: SCNMaterial) -> SCNNode {
        let node = timber.box(centre + sign * x, y, z, w, h, d, "87563A")
        node.geometry?.firstMaterial = material
        return node
      }
      // A triangular knee carries the shelf from the corner upright.
      _ = board(0, -0.344, -0.205, 0.092, 0.567, 0.17, oak)
      _ = board(0, -0.271, -0.008, 0.088, 0.068, 0.383, oak)
      board(0, -0.427, -0.017, 0.067, 0.428, 0.067, rim).eulerAngles.x = 0.81
      for y in [-0.594, -0.268] {
        timber.ball(centre, y, -0.113, 0.019, 0.019, 0.013, "BB925A")
          .geometry?.firstMaterial = stud
      }
      _ = board(0, -0.219, 0.021, 0.52, 0.055, 0.256, rim)
      _ = board(0, -0.153, 0.021, 0.523, 0.117, 0.238, oak)
      _ = board(0, -0.082, 0.021, 0.561, 0.043, 0.268, rim)
      _ = board(0, -0.061, 0.024, 0.503, 0.018, 0.21, earth)
      for x in [-0.184, 0.184] {
        _ = board(x, -0.15, 0.142, 0.042, 0.104, 0.019, earth)
        timber.ball(centre + x, -0.151, 0.154, 0.012, 0.012, 0.01, "C79954")
          .geometry?.firstMaterial = stud
      }
    }
    addChildNode(timber.flattenedClone())
    guard planted else { return }

    var green = PetalMesh(), tips = PetalMesh(), petals = PetalMesh(), pale = PetalMesh()
    var pollen = PetalMesh()
    let up = V(0, 1, 0)
    let front = V(0, 0, 1)
    let stalkOrientation = simd_quatf(angle: 0, axis: up)
    for side: Float in [-1, 1] {
      let centre = V(side * Float(half - 0.066), -0.052, 0.064)
      let phase = Float(seed % 917) * 0.14 + side * 2.31
      // Train some stems upwards against the fascia, others over the lip.
      for stem in 0..<10 {
        let a = phase + 2.4 * Float(stem)
        let trailing = stem >= 6
        let offset = trailing ? 0.16 + 0.055 * cos(a) : -0.21 + 0.083 * Float(stem)
        let base = centre + V(side * offset, 0, sin(a) * 0.043)
        let extent = 0.42 + 0.26 * sin(a)
        let count = trailing ? 8 : 4
        var prev = base
        for j in 1...count {
          let t = Float(j) / Float(count)
          let theta = a + 2.4 * Float(j)
          let x = side * (0.043 * sin(a + 4 * t) + (trailing ? 0.112 * t : 0))
          let rise = trailing ? 0.084 * sin(t * .pi) - extent * t * t
            : (0.132 + 0.053 * cos(a)) * t
          let reach = trailing ? 0.167 * min(1, 4 * t) : (0.068 + 0.045 * sin(a)) * t
          let point = base + V(x, rise, reach)
          let delta = point - prev
          let stalk = simd_quatf(from: up, to: simd_normalize(delta))
          green.ellipsoid((point + prev) / 2, [0.009, simd_length(delta) * 0.59, 0.009], stalk)
          prev = point
          for blade: Float in [-1, 1] {
            let axis = V(blade * 0.073, 0.044 * sin(theta) - 0.016, 0.052 * cos(theta) + 0.033)
            let tilt = simd_quatf(from: up, to: simd_normalize(axis))
            let mid = point + axis * 0.51
            if blade * cos(theta) < 0.27 {
              green.ellipsoid(mid, [0.038, 0.062, 0.018], tilt)
            } else {
              tips.ellipsoid(mid, [0.033, 0.053, 0.015], tilt)
            }
          }
          guard j == count || (trailing && j == 4) else { continue }
          let bud = point + front * 0.091
          green.ellipsoid(point + front * 0.045, [0.009, 0.009, 0.047], stalkOrientation)
          let turn = simd_quatf(angle: sin(theta) * 0.64, axis: up)
            * simd_quatf(angle: -0.29 + 0.51 * cos(a), axis: [1, 0, 0])
          let r: Float = trailing ? 0.032 : 0.042
          for k in 0..<5 {
            let spin = turn * simd_quatf(angle: theta + Float(k) * 1.257, axis: front)
            let pos = bud + spin.act(V(r, 0, 0.006))
            let dims = V(r, 0.73 * r, 0.014)
            if (stem + j + seed) % 3 == 0 {
              pale.ellipsoid(pos, dims, spin)
            } else {
              petals.ellipsoid(pos, dims, spin)
            }
          }
          pollen.ellipsoid(bud + turn.act(front * 0.018), [0.021, 0.021, 0.014], turn)
        }
      }
    }
    let leaves = add(0, 0, 0)
    leaves.name = "Eave foliage"
    leaves.addChildNode(green.node(finish("486632", shade: 0.64)))
    leaves.addChildNode(tips.node(finish("90A849", shade: 0.58)))
    let colour = ["DB5472", "AD75D5", "E26A50"][seed % 3]
    let flowers = add(0, 0, 0)
    flowers.name = "Eave blossoms"
    flowers.addChildNode(petals.node(finish(colour, shade: 0.28)))
    flowers.addChildNode(pale.node(finish("FFDAC0", shade: 0.29)))
    flowers.addChildNode(pollen.node(finish("FFC854", shade: 0.26)))
  }
}
