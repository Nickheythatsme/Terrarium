import AppKit
import SceneKit
import Village

/// One painted light and a turned oak surround. The delivered pane and the
/// fitted one share a pattern even when their scales and lighting differ.
extension Node {
  func loftGlass(_ plan: LoftGlass, radius: Double) {
    let ring = Node()
    let oak = SCNMaterial()
    oak.diffuse.contents = color("814A2E")
    oak.emission.contents = color("402317")
    oak.lightingModel = .lambert
    oak.grain()
    let brass = SCNMaterial()
    brass.diffuse.contents = color("D69245")
    brass.emission.contents = color("77421D")
    brass.lightingModel = .blinn
    brass.specular.contents = color("FFD382")

    let rim = min(0.027, radius * 0.13)
    for (size, width, z, finish) in [
      (radius, rim, 0.0, oak), (radius - rim * 0.64, 0.19 * rim, 0.72 * rim, brass)
    ] {
      let mould = SCNTorus(ringRadius: size, pipeRadius: width)
      mould.ringSegmentCount = 48
      mould.pipeSegmentCount = 10
      mould.firstMaterial = finish
      let part = Node(geometry: mould)
      part.eulerAngles.x = .pi / 2
      part.position.z = z
      ring.addChildNode(part)
    }
    for i in 0..<8 {
      let a = Double(i) * .pi / 4 + 0.012 * sin(Double(i) * 13.8)
      let r = rim * (0.28 + 0.034 * cos(a * 3))
      let pin = ring.ball(radius * cos(a), radius * sin(a), rim, r, r, r * 0.56, "CE9144")
      pin.geometry?.firstMaterial = brass
    }
    addChildNode(ring.flattenedClone())

    // Explicit UVs keep the motif upright and the leading attached to the
    // glass when a villager turns the crate in their hands.
    var vertices = [SCNVector3Zero], uv = [CGPoint(x: 0.5, y: 0.5)]
    var faces = [Int32]()
    for i in 0..<48 {
      let a = Double(i) * .pi / 24
      vertices.append(SCNVector3(radius * cos(a), radius * sin(a), 0))
      uv.append(CGPoint(x: 0.5 + 0.5 * cos(a), y: 0.5 - 0.5 * sin(a)))
      faces += [0, Int32(i + 1), Int32((i + 1) % 48 + 1)]
    }
    let disk = SCNGeometry(
      sources: [.init(vertices: vertices), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: faces, primitiveType: .triangles)])
    let light = SCNMaterial()
    light.isDoubleSided = true
    light.lightingModel = .constant
    light.diffuse.contents = roundel(plan)
    light.diffuse.mipFilter = .linear
    light.shaderModifiers = [
      .fragment: """
      #pragma body
      float2 uv = _surface.diffuseTexcoord;
      float2 q = uv + 0.015 * sin(32.0 * uv.yx + 1.6 * sin(21.0 * uv));
      float roll = sin(q.x * 48.0 + q.y * 10.0) * cos(37.0 * q.y - 2.3 * sin(25.0*q.x));
      float bubble = fract(sin(dot(floor(q*154.0),float2(17.53,8.95)))*8531.2);
      float rim = smoothstep(0.31,0.45,length(uv - 0.5));
      float gleam = smoothstep(0.78,0.99,roll+0.135*bubble);
      _output.color.rgb *= 0.91+0.23*roll+0.19*(bubble-0.5)-0.44*rim;
      _output.color.rgb += float3(0.13,0.115,0.08)*gleam;
      """
    ]
    disk.firstMaterial = light
    let pane = Node(geometry: disk)
    pane.castsShadow = false
    addChildNode(pane)
  }

  private static let roundels = NSCache<NSString, NSImage>()

  private func roundel(_ plan: LoftGlass) -> NSImage {
    let key = "\(plan.pattern)-\(plan.sign?.pattern ?? -1)-\(plan.sponsorTint)-\(plan.friendTint)" as NSString
    if let old = Node.roundels.object(forKey: key) { return old }
    let image = NSImage(size: NSSize(width: 256, height: 256))
    image.lockFocus()
    let centre = NSPoint(x: 128, y: 128)
    let lead = color("372133")
    let gold = color("FFBA39")
    let pearl = color("FFF9B4")
    let dyers = [plan.sponsorTint, plan.friendTint].map { hex -> NSColor in
      let dye = color(hex)
      return NSColor(srgbRed: min(1, dye.redComponent * 1.55),
                     green: min(1, dye.greenComponent * 1.65),
                     blue: min(1, dye.blueComponent * 1.76), alpha: 1)
    }
    func point(_ a: CGFloat, _ r: CGFloat) -> NSPoint {
      NSPoint(x: 128 + cos(a) * r, y: 128 + sin(a) * r)
    }
    func pane(_ path: NSBezierPath, _ inner: NSColor, _ outer: NSColor, width: CGFloat = 4) {
      path.close()
      NSGraphicsContext.saveGraphicsState()
      path.addClip()
      NSGradient(colors: [inner, outer])!.draw(
        fromCenter: centre, radius: 12, toCenter: centre, radius: 113,
        options: [.drawsBeforeStartingLocation, .drawsAfterEndingLocation])
      NSGraphicsContext.restoreGraphicsState()
      path.lineWidth = width
      path.lineJoinStyle = .round
      lead.setStroke()
      path.stroke()
    }
    func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> NSBezierPath {
      NSBezierPath(ovalIn: NSRect(x: x-r, y: y-r, width: 2*r, height: 2*r))
    }
    lead.setFill()
    disc(128, 128, 128).fill()
    for i in 0..<16 {
      let a = CGFloat(i) * .pi / 8
      let b = a + .pi / 8
      let cut = NSBezierPath()
      cut.move(to: centre)
      cut.line(to: point(a, 122))
      cut.line(to: point(b, 122))
      let jewel = dyers[i % 2]
      pane(cut, jewel.blended(withFraction: 0.52, of: pearl)!, jewel)
      pane(disc(point(a, 98).x, point(a, 98).y, 5), pearl, gold, width: 2)
    }
    switch plan.pattern {
    case .star:
      let star = NSBezierPath()
      for i in 0..<16 {
        let a = CGFloat(i) * .pi / 8
        let tip = point(a, i % 4 == 0 ? 95 : i % 2 == 0 ? 72 : 35)
        if i == 0 { star.move(to: tip) } else { star.line(to: tip) }
      }
      pane(star, pearl, gold, width: 6)
      pane(disc(128, 128, 17), gold, pearl)
    case .sun:
      for i in 0..<12 {
        let a = CGFloat(i) * .pi / 6
        let ray = NSBezierPath()
        ray.move(to: point(a - 0.24, 41))
        ray.line(to: point(a + 0.12, i % 2 == 0 ? 94 : 79))
        ray.line(to: point(a + 0.19, 41))
        pane(ray, pearl, gold)
      }
      pane(disc(128, 128, 49), pearl, gold, width: 6)
    case .trout:
      let fish = NSBezierPath()
      fish.move(to: NSPoint(x: 36, y: 129))
      fish.curve(to: NSPoint(x: 175, y: 137), controlPoint1: NSPoint(x: 70, y: 196),
                 controlPoint2: NSPoint(x: 136, y: 172))
      fish.line(to: NSPoint(x: 212, y: 167))
      fish.line(to: NSPoint(x: 202, y: 130))
      fish.line(to: NSPoint(x: 212, y: 97))
      fish.line(to: NSPoint(x: 175, y: 121))
      fish.curve(to: NSPoint(x: 36, y: 129), controlPoint1: NSPoint(x: 134, y: 75),
                 controlPoint2: NSPoint(x: 69, y: 80))
      let marks = plan.sign?.pattern
      let body = marks == 3 || marks == 5 ? color("70ADAF") : color("FFE58C")
      pane(fish, body, marks == 4 ? color("CF482A") : gold, width: 6)
      lead.setFill()
      disc(66, 139, 8).fill()
      // Use the same individual markings as the fish at the pier.
      switch marks {
      case 1:
        let stripe = NSBezierPath()
        stripe.move(to: NSPoint(x: 89, y: 118))
        stripe.curve(to: NSPoint(x: 170, y: 129), controlPoint1: NSPoint(x: 121, y: 116),
                     controlPoint2: NSPoint(x: 143, y: 127))
        stripe.lineWidth = 8
        color("E56588").setStroke()
        stripe.stroke()
      case 2:
        for i in 0..<3 { disc(191, 114 + 16 * CGFloat(i), 4.4).fill() }
      case 4:
        let fin = NSBezierPath()
        fin.move(to: NSPoint(x: 107, y: 118))
        fin.line(to: NSPoint(x: 127, y: 105))
        fin.line(to: NSPoint(x: 135, y: 126))
        pane(fin, color("E95328"), color("AC3113"), width: 3)
      case 5:
        let moon = NSBezierPath()
        moon.appendArc(withCenter: NSPoint(x: 114, y: 131), radius: 15, startAngle: 105, endAngle: 255)
        moon.lineWidth = 6
        pearl.setStroke()
        moon.stroke()
      default:
        (marks == 3 ? color("FFFEED") : color("B45420")).setFill()
        for i in 0..<5 {
          disc(96 + 14 * CGFloat(i), 149 - CGFloat(i*i), 4.5).fill()
          disc(101 + 12 * CGFloat(i), 125 - CGFloat(i % 2) * 6, 3.2).fill()
        }
      }
      lead.setStroke()
      let gill = NSBezierPath()
      gill.move(to: NSPoint(x: 82, y: 162))
      gill.curve(to: NSPoint(x: 77, y: 97), controlPoint1: NSPoint(x: 97, y: 136),
                 controlPoint2: NSPoint(x: 96, y: 120))
      gill.lineWidth = 4
      gill.stroke()
    }
    image.unlockFocus()
    Node.roundels.setObject(image, forKey: key)
    return image
  }
}
