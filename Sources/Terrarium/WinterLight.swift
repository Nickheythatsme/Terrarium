import SceneKit
import Village

extension Node {
  /// The bail touches the origin so the same lamp can swing under a hand or a hook.
  func winterLight(_ lamp: WinterLamp) {
    let glass = add(
      0, -0.226, 0, SCNBox(width: 0.147, height: 0.155, length: 0.147, chamferRadius: 0))
    glass.name = "Winter glass"
    glass.castsShadow = false
    let pane = glass.geometry!.firstMaterial!
    pane.shaderModifiers = nil
    pane.lightingModel = .constant
    pane.diffuse.contents = winterPane(lamp)
    pane.diffuse.mipFilter = .linear

    let frame = Node()
    func metal(_ tint: String, _ gleam: String) -> SCNMaterial {
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(gleam)
      return m
    }
    let brass = metal("B87C37", "71411A")
    let bronze = metal("653B22", "311C10")
    func part(_ geometry: SCNGeometry, _ y: Double, _ m: SCNMaterial) -> Node {
      geometry.firstMaterial = m
      let n = Node(geometry: geometry)
      n.position.y = y
      frame.addChildNode(n)
      return n
    }
    let bail = SCNTorus(ringRadius: 0.039, pipeRadius: 0.005)
    bail.ringSegmentCount = 20
    bail.pipeSegmentCount = 6
    part(bail, -0.044, brass).eulerAngles.x = .pi / 2
    for (y, top, bottom, height, finish) in [
      (-0.084, 0.021, 0.026, 0.018, brass),
      (-0.106, 0.028, 0.071, 0.029, bronze),
      (-0.123, 0.071, 0.109, 0.011, brass),
      (-0.327, 0.047, 0.025, 0.020, brass),
    ] {
      let cap = SCNCone(topRadius: top, bottomRadius: bottom, height: height)
      cap.radialSegmentCount = 8
      _ = part(cap, y, finish)
    }
    for (y, width, h, finish) in [
      (-0.135, 0.188, 0.015, bronze), (-0.146, 0.169, 0.008, brass),
      (-0.304, 0.167, 0.008, brass), (-0.313, 0.178, 0.013, bronze),
    ] {
      _ = part(SCNBox(width: width, height: h, length: width, chamferRadius: 0.003), y, finish)
    }
    for x in [-0.073, 0.073] {
      for z in [-0.073, 0.073] {
        let post = SCNBox(width: 0.014, height: 0.166, length: 0.014, chamferRadius: 0.003)
        part(post, -0.225, bronze).position = SCNVector3(x, -0.225, z)
        for y in [-0.159, -0.29] {
          let bead = SCNSphere(radius: 0.012)
          bead.segmentCount = 8
          part(bead, y, brass).position = SCNVector3(x, y, z)
        }
      }
    }
    let fitting = frame.flattenedClone()
    fitting.castsShadow = false
    fitting.enumerateChildNodes { n, _ in n.castsShadow = false }
    addChildNode(fitting)
    let halo = add(0, -0.225, 0)
    halo.constraints = [SCNBillboardConstraint()]
    halo.haze(0, 0, 0.112, 0.93, "FFAD3D", 0.34)
  }

  /// A single backlit pane repeats around the frame. Paint the leading into
  /// the glass so the fine lines soften into amber at pond scale.
  private func winterPane(_ lamp: WinterLamp) -> NSImage {
    let pane = NSImage(size: NSSize(width: 128, height: 128))
    pane.lockFocus()
    defer { pane.unlockFocus() }
    let centre = NSPoint(x: 64, y: 64)
    let stain = color(lamp.colour)
    NSGradient(colors: [color("FFCF72"), color("FFA132"), stain, stain])!.draw(
      fromCenter: centre, radius: 0, toCenter: centre, radius: 82,
      options: [.drawsAfterEndingLocation])
    let hole = NSBezierPath()
    switch lamp.motif {
    case "leaf":
      hole.move(to: NSPoint(x: 32, y: 18))
      hole.curve(
        to: NSPoint(x: 96, y: 110), controlPoint1: NSPoint(x: 0, y: 88),
        controlPoint2: NSPoint(x: 67, y: 73))
      hole.curve(
        to: NSPoint(x: 32, y: 18), controlPoint1: NSPoint(x: 109, y: 51),
        controlPoint2: NSPoint(x: 97, y: 17))
    case "wave":
      hole.move(to: NSPoint(x: 10, y: 31))
      hole.curve(
        to: NSPoint(x: 118, y: 83), controlPoint1: NSPoint(x: 45, y: 53),
        controlPoint2: NSPoint(x: 46, y: 144))
      hole.curve(
        to: NSPoint(x: 118, y: 38), controlPoint1: NSPoint(x: 65, y: 101),
        controlPoint2: NSPoint(x: 69, y: 26))
      hole.curve(
        to: NSPoint(x: 10, y: 31), controlPoint1: NSPoint(x: 89, y: 17),
        controlPoint2: NSPoint(x: 42, y: 13))
    default:
      for j in 0..<12 {
        let a = Double(j) * .pi / 6
        let r = j.isMultiple(of: 2) ? 57.0 : 29.0
        let p = NSPoint(x: 64 + r * sin(a), y: 64 + r * cos(a))
        if j == 0 { hole.move(to: p) } else { hole.line(to: p) }
      }
    }
    hole.close()
    color("FFD05C").setStroke()
    hole.lineWidth = 8
    hole.stroke()
    color("6D381F").setStroke()
    hole.lineWidth = 5
    hole.stroke()
    hole.addClip()
    NSGradient(colors: [color("FFFFE1"), color("FFF6AB"), color("FFBB42")])!.draw(
      fromCenter: centre, radius: 0, toCenter: centre, radius: 56,
      options: [.drawsAfterEndingLocation])
    return pane
  }
}
