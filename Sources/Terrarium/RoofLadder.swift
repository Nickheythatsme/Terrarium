import SceneKit

extension SCNNode {
  /// The climbing rig measures from the foot of the stiles. Preserve that
  /// origin and the tops of the treads even as the worn edges vary.
  func roofLadder(height: Double) {
    let frame = SCNNode()
    let spacing = 0.19
    let count = Int(height / spacing) + 2
    let top = Double(count) * spacing + 0.103
    func finish(_ tint: String, wood: Bool = true) -> SCNMaterial {
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      if wood { m.grain() }
      return m
    }
    func place(_ geometry: SCNGeometry, _ finish: SCNMaterial, _ x: Double, _ y: Double) -> SCNNode {
      geometry.materials = [finish]
      let node = SCNNode(geometry: geometry)
      node.position = SCNVector3(x, y, 0)
      frame.addChildNode(node)
      return node
    }
    let oak = finish("925D38")
    let treads = [finish("C39058"), finish("B47B49"), finish("C9975D")]
    let endGrain = finish("573322")
    let hemp = finish("DEB981", wood: false)
    for k in 1...count {
      let y = Double(k) * spacing
      let radius = 0.008 + 0.002 * sin(Double(k) * 1.8)
      let tread = SCNBox(width: 0.432, height: 0.041, length: 0.061, chamferRadius: radius)
      tread.chamferSegmentCount = 2
      _ = place(tread, treads[k % treads.count], 0, y)
      for x in [-0.206, 0.206] {
        // A dark drawbore peg locks each tenon through the stile.
        let peg = SCNCylinder(radius: 0.010, height: 0.073)
        peg.radialSegmentCount = 8
        place(peg, endGrain, x, y).eulerAngles.x = .pi / 2
      }
    }
    for x in [-0.206, 0.206] {
      let stile = SCNBox(width: 0.057, height: top + 0.06, length: 0.065, chamferRadius: 0.013)
      stile.chamferSegmentCount = 2
      _ = place(stile, oak, x, (top - 0.06) / 2)
      // Close-laid whipping keeps the end grain from splitting at the
      // first and last mortises, leaving the handholds clear.
      for y in [spacing - 0.062, top - 0.052] {
        for i in -1...1 {
          let rope = SCNTorus(ringRadius: 0.035, pipeRadius: 0.0063)
          rope.ringSegmentCount = 12
          rope.pipeSegmentCount = 5
          let wrap = place(rope, hemp, x, y + Double(i) * 0.012)
          wrap.scale.z = 1.11
          wrap.eulerAngles.z = 0.065 + Double(i) * 0.018
        }
      }
    }
    addChildNode(frame.flattenedClone())
  }
}
