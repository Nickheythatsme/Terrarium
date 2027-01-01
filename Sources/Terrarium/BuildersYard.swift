import SceneKit
import Village

extension Node {
  /// A portable trestle on the pond side of the framing. At the boathouse
  /// it sits beyond the right-hand piles, back from the waterline.
  func buildersYard(_ project: Project) {
    guard project.completed == nil else { return }
    let half = project.width / 2
    let x = project.isBoathouse ? half + 0.66 : min(1.21, half - 0.12)
    let z = project.isBoathouse ? 1.18 : 1.46
    let corner = convertPosition(SCNVector3(x, 0, z), to: nil)
    let yard = add(x, 0, z)
    yard.name = "Builders yard"
    yard.worldPosition = SCNVector3(corner.x, Ground.height(corner.x, corner.z), corner.z)
    yard.eulerAngles.y = project.isBoathouse ? -0.18 : 0.13

    // Sample each foot separately so the horse stays level on the terrace.
    func ground(_ u: Double, _ v: Double) -> Double {
      let p = yard.convertPosition(SCNVector3(u, 0, v), to: nil)
      return (Ground.height(p.x, p.z) - yard.worldPosition.y) / scale.y
    }

    let bench = Node()
    let aged = "825030"
    let oak = "A77346"
    let endGrain = "DAA261"
    let iron = "453933"
    for end in [-1.0, 1] {
      let u = end * 0.295
      for side in [-1.0, 1] {
        let low = ground(u, side * 0.204) - 0.048
        let rise = 0.447 - low
        let leg = bench.box(
          u, low + rise / 2, side * 0.124, 0.08, hypot(rise, 0.16), 0.067, side < 0 ? aged : oak)
        leg.eulerAngles.x = -side * atan2(0.16, rise)
        bench.ball(u, 0.395, side * 0.1, 0.014, 0.014, 0.009, iron)
      }
      bench.box(u + end * 0.052, 0.177, 0, 0.031, 0.071, 0.405, aged)
      bench.box(0.454 * end, 0.459, 0, 0.006, 0.084, 0.131, endGrain)
    }
    bench.box(0, 0.459, 0, 0.91, 0.108, 0.151, aged)
    bench.box(0, 0.17, 0, 0.76, 0.067, 0.071, "69422F")
    let board = bench.box(-0.032, 0.549, 0, 1.071, 0.073, 0.235, "C28A52")
    board.geometry?.firstMaterial?.emission.contents = color("693816")
    for cut in [-0.4, -0.38, 0.056] {
      bench.box(cut, 0.586, 0, 0.007, 0.003, 0.227, "72452C")
    }
    // The saw stands in its kerf. A raised wooden grip and brass rivets
    // keep the silhouette distinct from the loose boards below.
    let kerf = bench.add(-0.218, 0.585, 0)
    kerf.eulerAngles.y = -0.67
    kerf.box(0, 0.001, 0, 0.365, 0.003, 0.01, "62402B")
    let saw = kerf.add(0, 0, 0)
    let blade = NSBezierPath()
    blade.move(to: NSPoint(x: -0.23, y: 0))
    for i in 0..<16 {
      let u = -0.23 + 0.025 * Double(i)
      blade.line(to: NSPoint(x: u + 0.017, y: -0.021))
      blade.line(to: NSPoint(x: u + 0.025, y: 0))
    }
    blade.line(to: NSPoint(x: 0.17, y: 0.118))
    blade.line(to: NSPoint(x: -0.23, y: 0.046))
    blade.close()
    saw.add(0, 0, 0, SCNShape(path: blade, extrusionDepth: 0.012), "A6A799")
    saw.box(0.191, 0.065, 0, 0.087, 0.154, 0.046, "793B22")
    for h in [0.021, 0.108] {
      saw.box(0.264, h, 0, 0.103, 0.032, 0.04, "A45A2C")
      saw.ball(0.187, h, 0.024, 0.012, 0.012, 0.004, "ECB867")
    }
    saw.box(0.31, 0.065, 0, 0.039, 0.121, 0.047, "793B22")
    saw.eulerAngles.z = 0.128

    let lamp = bench.add(0.335, 0.706, 0)
    lamp.cargo("lanterns")
    yard.haze(0.335, 0.716, 0.104, 0.933, "FF962D", 0.304)

    let pile = bench.add(0.04, ground(0.04, 0.299), 0.299)
    for i in 0..<3 {
      let piece = pile.box(
        0.04 * Double(i), 0.025 + 0.048 * Double(i), 0,
        0.53 - Double(i) * 0.119, 0.05, 0.105, [aged, oak, endGrain][i])
      piece.eulerAngles.y = 0.29 * sin(Double(i) * 2.13)
    }
    yard.addChildNode(bench)

    // Chips spread as more joints are cut. Keep them in one draw.
    var chips = PetalMesh()
    for i in 0..<(14 + min(project.pieces, 8) * 5) {
      let angle = Double(i) * 2.4
      let distance = 0.219 + 0.171 * sin(Double(i) * 3.81)
      let u = -0.228 + distance * cos(angle)
      let v = 0.155 + distance * sin(angle)
      let here = SIMD3<Float>(Float(u), Float(ground(u, v) + 0.007), Float(v))
      let turn = simd_quatf(angle: Float(angle * 1.34), axis: [0, 1, 0])
      chips.ellipsoid(here, [i % 5 == 0 ? 0.047 : 0.023, 0.008, 0.012], turn)
    }
    let straw = SCNMaterial()
    straw.diffuse.contents = color("E9BA79")
    straw.emission.contents = color("5B3518")
    let scatter = chips.node(straw)
    scatter.castsShadow = false
    yard.addChildNode(scatter)
  }
}
