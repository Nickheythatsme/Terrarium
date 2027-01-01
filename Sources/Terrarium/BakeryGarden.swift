import SceneKit

extension Node {
  /// A pot of chamomile beside the bread counter. Keep the stems and foliage
  /// on the house, but let the flowers fade with the other gardens.
  func bakeryGarden(blooms: Node) {
    typealias V = SIMD3<Float>
    func finish(_ tint: String, shade: CGFloat) -> SCNMaterial {
      let material = SCNMaterial()
      material.lightingModel = .lambert
      material.diffuse.contents = color(tint)
      material.emission.contents = color(tint).blended(withFraction: shade, of: .black)
      return material
    }
    let clay = finish("AE5B3E", shade: 0.63)
    let lip = finish("D58A58", shade: 0.65)
    let centre = V(1.64, 0.36, 1.55)
    let pot = Node()
    for (base, top, y, height, tint) in [
      (0.135, 0.169, 0.051, 0.102, clay), (0.169, 0.219, 0.185, 0.168, clay),
      (0.219, 0.201, 0.299, 0.062, clay), (0.217, 0.224, 0.342, 0.04, lip),
      (0.210, 0.213, 0.24, 0.012, lip),
    ] {
      let ring = SCNCone(topRadius: top, bottomRadius: base, height: height)
      ring.radialSegmentCount = 18
      pot.add(0, y, 0, ring).geometry?.firstMaterial = tint
    }
    pot.ball(0, 0.36, 0, 0.197, 0.029, 0.197, "483226")
    let vessel = pot.flattenedClone()
    vessel.position = SCNVector3(V(centre.x, 0, centre.z))
    addChildNode(vessel)

    var green = PetalMesh(), tips = PetalMesh(), cream = PetalMesh(), pollen = PetalMesh()
    let up = V(0, 1, 0)
    for i in 0..<13 {
      let a = Float(i) * 2.39996
      let radial = V(cos(a), 0, sin(a))
      let reach = sqrt(Float(i)) * 0.073
      let root = centre + radial * reach * 0.45
      let head = centre + radial * reach + up * (0.392 - reach * 0.7 + 0.066 * sin(2.4 * a))
      let stem = simd_quatf(from: up, to: simd_normalize(head - root))
      green.ellipsoid((root + head) / 2, [0.008, simd_distance(head, root) / 2, 0.008], stem)
      for j in 0..<5 {
        let t = Float(j) * 2.2 + a
        let axis = simd_normalize(V(cos(t), 0.46 + 0.39 * sin(a), sin(t)))
        let base = root + (head - root) * (0.06 + Float(j) * 0.111)
        let rotation = simd_quatf(from: up, to: axis)
        if j < 3 {
          green.ellipsoid(base + axis * 0.068, [0.039, 0.093, 0.031], rotation)
        } else {
          tips.ellipsoid(base + axis * 0.057, [0.027, 0.072, 0.018], rotation)
        }
      }
      let face = simd_quatf(angle: cos(a) * 0.67, axis: up)
        * simd_quatf(angle: -0.46 + 0.38 * sin(a), axis: [1, 0, 0])
      for j in 0..<7 {
        let spin = face * simd_quatf(angle: a + Float(j) * .pi * 2 / 7, axis: [0, 0, 1])
        cream.ellipsoid(head + spin.act([0.039, 0, 0]), [0.029, 0.014, 0.011], spin)
      }
      pollen.ellipsoid(head + face.act([0, 0, 0.011]), [0.024, 0.024, 0.016], face)
    }

    // Side shoots break up the straight edge of the old wisteria without
    // covering the hanging lantern or the front door.
    for i in 0..<11 {
      let a = Float(i) * 2.39996
      let base = V(-1.46, 0.31 + Float(i) * 0.134, 1.141)
      let axis = simd_normalize(V(i % 2 == 0 ? 1 : -1, sin(a) * 0.72, 0.27))
      for j in 1...4 {
        let point = base + axis * (Float(j) * 0.051)
        let tilt = Float(j % 2 == 0 ? 1 : -1) * 0.78
        let leaf = simd_quatf(angle: tilt, axis: [0, 0, 1]).act(axis)
        tips.ellipsoid(point, [0.032, 0.066, 0.018], simd_quatf(from: up, to: leaf))
      }
    }
    addChildNode(green.node(finish("365731", shade: 0.72)))
    addChildNode(tips.node(finish("789448", shade: 0.63)))
    let heads = Node()
    heads.simdTransform = simdWorldTransform
    heads.addChildNode(cream.node(finish("FFF5DE", shade: 0.37)))
    heads.addChildNode(pollen.node(finish("F6AD3E", shade: 0.36)))
    blooms.addChildNode(heads)
  }
}
