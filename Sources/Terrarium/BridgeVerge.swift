import SceneKit

extension Node {
  /// The lane bends towards the slip beyond the eastern kerb. A short
  /// hurdle protects the drop here, stopping short of the widest landing.
  /// Mount the timber on westRail so it fades with the existing uprights.
  func bridgeVerge(flowers: Node) {
    let wood = Node()
    let timber = ["694A36", "916342", "C79864", "503C33", "D0AE7B"].map { tint in
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.74, of: .black)
      m.grain()
      return m
    }
    // Split chestnut exposes a pale facet along its uneven upper edge.
    // Share the rail slope with the bevel so the grain follows the split.
    func split(_ a: Double, _ b: Double, _ y: Double, _ rise: Double, _ z: Double) {
      let section = wood.add((a + b) / 2, y + rise / 2, z)
      section.eulerAngles.z = atan2(rise, b - a)
      let length = hypot(b - a, rise) + 0.037
      let body = section.box(0, 0, 0, length, 0.073, 0.082, "916342")
      body.geometry?.firstMaterial = timber[1]
      let bevel = section.box(0, 0.031, 0.016, length, 0.018, 0.049, "C79864")
      bevel.geometry?.firstMaterial = timber[2]
      bevel.eulerAngles.x = 0.24
      let scar = section.box(-length * 0.17, 0.006, 0.041, length * 0.39, 0.009, 0.005, "503C33")
      scar.geometry?.firstMaterial = timber[3]
      scar.eulerAngles.z = 0.047
    }
    let west = Bridge.centre - Bridge.reach + 0.10
    let east = Bridge.centre + Bridge.reach
    // Add the second rail below the original lamp rail. A strip of exposed
    // sapwood catches the bakery light on the chamfer of the top piece.
    let joints = [(west - 1.57, 0.48), (west - 0.82, 0.492), (west, 0.428)]
    for i in 0..<2 {
      let (x, y) = joints[i]
      let (end, height) = joints[i + 1]
      split(x, end, y - 0.212, height - y, 0.784)
      let edge = wood.box(
        (x + end) / 2, (y + height) / 2 + 0.038, 0.799, end - x - 0.10, 0.017, 0.046, "C79864")
      edge.eulerAngles.z = atan2(height - y, end - x)
      edge.geometry?.firstMaterial = timber[2]
    }
    let left = east - 0.39
    let right = east + 0.09
    for i in 0...1 {
      let x = i == 0 ? left : right
      let top = i == 0 ? 0.633 : 0.573
      let base = min(-0.15, Ground.height(x, 0.878) - 0.11)
      let post = wood.add(x, (top + base) / 2, 0.878)
      post.eulerAngles.z = i == 0 ? 0.084 : -0.042
      let half = (top - base) / 2
      post.box(0, 0, 0, 0.111, half * 2, 0.117, "694A36").geometry?.firstMaterial = timber[0]
      let cap = post.box(0, half, 0, 0.117, 0.034, 0.119, "D0AE7B")
      cap.eulerAngles.x = 0.146
      cap.geometry?.firstMaterial = timber[4]
      post.box(0, half - 0.056, 0, 0.12, 0.031, 0.123, "503C33").geometry?.firstMaterial = timber[3]
      for h in [0.141, 0.341] {
        let peg = post.add(0, half - h, 0.061, SCNCylinder(radius: 0.021, height: 0.013))
        peg.eulerAngles.x = .pi / 2
        peg.geometry?.firstMaterial = timber[2]
      }
    }
    split(left, right, 0.492, -0.06, 0.829)
    split(left, right, 0.292, -0.06, 0.829)
    addChildNode(wood.flattenedClone())

    // The low mats stay in winter. The loose heads of meadowsweet follow
    // the same bloom and retreat as the existing purple spikes on the bank.
    typealias V = SIMD3<Float>
    let tones = ["364A2A", "688041", "96A854", "FFF0C5", "DB9F45", "658142"]
    var beds = Array(repeating: PetalMesh(), count: tones.count)
    for (i, x) in [1.43, 2.19, 2.91, 5.93, 6.31].enumerated() {
      let z = i < 3 ? 0.956 : 1.018
      let foot = V(Float(x), Float(max(-0.04, Ground.height(x, z))), Float(z))
      for j in 0..<16 {
        let t = Float(i * 16 + j)
        let spin = simd_quatf(angle: t * 2.4, axis: [0, 1, 0])
        let turn = spin * simd_quatf(angle: 0.98 + 0.41 * sin(t), axis: [0, 0, 1])
        let size = 0.117 + 0.047 * cos(t * 1.23)
        let base = foot + spin.act([-0.058, 0.035, 0])
        beds[j % 3].ellipsoid(base + turn.act([0, size * 0.75, 0]), [0.032, size, 0.023], turn)
      }
      for j in 0..<3 {
        let t = Float(i * 3 + j)
        let rise = 0.34 + 0.086 * sin(t * 2.81)
        let lean = simd_quatf(angle: 0.39 * cos(t * 2.4), axis: [0, 0, 1])
        let tip = foot + lean.act([0, rise, 0])
        beds[5].ellipsoid((foot + tip) / 2, [0.007, rise * 0.54, 0.007], lean)
        for k in 0..<7 {
          let angle = Float(k) * 2.4
          let radius = 0.019 * sqrt(Float(k))
          let bud = tip + V(radius * cos(angle), 0.027 - radius * 0.68, radius * sin(angle))
          beds[k == 0 ? 4 : 3].ellipsoid(bud, [0.018, 0.021, 0.018], lean)
        }
      }
    }
    for (i, tint) in tones.enumerated() {
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.70, of: .black)
      let part = beds[i].node(m)
      part.castsShadow = false
      (i < 3 ? self : flowers).addChildNode(part)
    }
  }
}
