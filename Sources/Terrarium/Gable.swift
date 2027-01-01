import AppKit
import SceneKit

extension Node {
  /// Stage nine lifts two complete trusses. Model one in the XY plane with
  /// the weather face towards +Z, then share its geometry between both ends.
  func gableEnds(width: Double, roof: String) {
    let frame = Node()
    let pitch = 0.78
    let peak = 2.23 + 0.56 * tan(pitch)
    let base = 1.79
    let run = (peak - base) / tan(pitch)
    let outline = NSBezierPath()
    outline.move(to: NSPoint(x: -run, y: base))
    outline.line(to: NSPoint(x: run, y: base))
    outline.line(to: NSPoint(x: 0, y: peak))
    outline.close()
    let plaster = SCNShape(path: outline, extrusionDepth: 0.108)
    frame.add(0, 0, 0, plaster, "EAC698").geometry?.firstMaterial?.limewash()

    plaster.firstMaterial?.emission.contents = color("503E32")

    func timber(_ tint: String) -> SCNMaterial {
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.59, of: .black)
      m.grain()
      return m
    }
    let oak = timber("704330")
    let recess = timber("392620")
    let slats = timber(roof)
    @discardableResult
    func beam(
      _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ depth: Double,
      _ finish: SCNMaterial
    ) -> Node {
      let shape = SCNBox(
        width: w, height: h, length: depth,
        chamferRadius: min(0.014, w * 0.16, h * 0.16, depth * 0.16))
      shape.firstMaterial = finish
      let node = Node(geometry: shape)
      node.position = SCNVector3(x, y, z)
      frame.addChildNode(node)
      return node
    }

    // Recess the slatted vent between the queen posts. The slats tilt
    // out at the bottom and tuck into the shadow of the drip cap.
    beam(0, 2.12, 0.063, 0.412, 0.373, 0.04, recess)
    for i in 0..<4 {
      beam(0, 2.005 + Double(i) * 0.079, 0.103, 0.36, 0.031, 0.102, slats)
        .eulerAngles.x = 0.47
    }
    beam(0, 1.94, 0.112, 0.524, 0.058, 0.135, oak)
    beam(0, 2.311, 0.113, 0.524, 0.068, 0.162, oak)
    for sign in [-1.0, 1] {
      beam(sign * 0.217, 2.152, 0.078, 0.072, 0.708, 0.092, oak)
      beam(sign * 0.467, 1.987, 0.076, 0.067, 0.514, 0.081, oak)
        .eulerAngles.z = sign * 0.785
      let span = 0.94
      let mid = peak - 0.063 - span * 0.5 * tan(pitch)
      beam(sign * span / 2, mid, 0.129, span / cos(pitch), 0.133, 0.197, oak)
        .eulerAngles.z = -sign * pitch
      for x in [0.216, 0.818] {
        beam(sign * x, peak - 0.062 - x * tan(pitch), 0.228, 0.034, 0.034, 0.02, recess)
          .eulerAngles.z = -sign * pitch
      }
    }

    let panel = frame.flattenedClone()
    for sign in [-1.0, 1] {
      let end = panel.clone()
      end.name = "Louvered gable"
      end.position.x = sign * width / 2
      end.eulerAngles.y = sign * .pi / 2
      addChildNode(end)
    }
  }
}
