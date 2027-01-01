import AppKit
import SceneKit
import Village

extension SCNNode {
  func showPlates(_ plates: [SupperPlate], bay: Bool) {
    guard !plates.isEmpty else { return }
    let shelf = add(0.59, 0.49, bay ? 1.361 : 1.261)
    shelf.scale = SCNVector3(0.96, 0.80, 1)
    shelf.name = "Supper rack"
    shelf.box(0, 0, 0, 0.975, 0.303, 0.06, "613A29")
    for y in [-0.154, 0.154] {
      shelf.box(0, y, 0.033, 1.015, 0.032, 0.099, "A57044")
    }
    let displayed = plates.suffix(3)
    for (i, plate) in displayed.enumerated() {
      let cup = shelf.add((Double(i) - Double(displayed.count - 1) / 2) * 0.311, 0, 0.034)
      cup.name = plate.story
      cup.supperPlate(plate)
    }
  }

  private func supperPlate(_ plate: SupperPlate) {
    let enamel = SCNMaterial()
    let design = plateGlaze(plate)
    enamel.lightingModel = .blinn
    enamel.diffuse.contents = design
    enamel.diffuse.mipFilter = .linear
    enamel.specular.contents = color("AC957A")
    enamel.shininess = 0.46
    enamel.emission.contents = design
    enamel.emission.intensity = 0.19
    enamel.emission.mipFilter = .linear
    let dish = turnedPlate()
    dish.firstMaterial = enamel
    addChildNode(SCNNode(geometry: dish))

    let clips = SCNNode()
    for side in [-1.0, 1] {
      let peg = clips.add(
        side * 0.063, -0.11, 0.023, SCNCylinder(radius: 0.009, height: 0.046), "58362A")
      peg.eulerAngles.x = .pi / 2
      clips.ball(side * 0.063, -0.11, 0.045, 0.01, 0.01, 0.007, "DAA353")
    }
    addChildNode(clips.flattenedClone())
  }

  // Cross-section from the well over the rolled lip to the foot ring, in millimetres.
  private func turnedPlate() -> SCNGeometry {
    let profile: [(r: Double, z: Double)] = [
      (0, 17), (80, 17), (94, 20), (112, 32), (126, 37), (132, 40),
      (136, 38), (137, 34), (135, 30), (114, 23), (88, 9), (72, 7), (70, 0),
    ]
    let count = 48
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var uv = [CGPoint]()
    var indices = [Int32]()
    for (j, ring) in profile.enumerated() {
      let prev = profile[max(0, j - 1)]
      let next = profile[min(profile.count - 1, j + 1)]
      let tilt = atan2(prev.z - next.z, next.r - prev.r)
      let start = points.count
      for i in 0..<(j == 0 ? 1 : count) {
        let a = 2 * Double.pi * Double(i) / Double(count)
        let r = ring.r * (1 + 0.005 * sin(5 * a))
        let height = ring.z + min(r / 120, ring.z) * sin(3 * a)
        points.append(SCNVector3(r * cos(a) / 1000, r * sin(a) / 1000, height / 1000))
        normals.append(SCNVector3(sin(tilt) * cos(a), sin(tilt) * sin(a), cos(tilt)))
        uv.append(CGPoint(x: 0.5 + r * cos(a) / 276, y: 0.5 - r * sin(a) / 276))
        if j == 0 { continue }
        let b = Int32(start + i)
        let c = Int32(start + (i + 1) % count)
        let a0 = j == 1 ? 0 : b - Int32(count)
        indices += [a0, b, c]
        if j > 1 { indices += [a0, c, c - Int32(count)] }
      }
    }
    return SCNGeometry(
      sources: [
        SCNGeometrySource(vertices: points), SCNGeometrySource(normals: normals),
        SCNGeometrySource(textureCoordinates: uv),
      ], elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
  }

  // Paint the slip in one pass, so the brushwork shrinks into bands of colour at pond scale.
  private func plateGlaze(_ plate: SupperPlate) -> NSImage {
    let image = NSImage(size: NSSize(width: 256, height: 256))
    image.lockFocus()
    defer { image.unlockFocus() }
    let c = NSGraphicsContext.current!.cgContext
    c.translateBy(x: 128, y: 128)
    let first = color(plate.firstColour)
    let second = color(plate.secondColour)
    let ivory = color("FFF0CD")
    let ink = color("54352B")
    let gold = color("E7A537")
    let green = color("567443")
    let red = color("B64229")
    c.setLineCap(.round)
    func dab(
      _ paint: NSColor, _ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ angle: Double = 0
    ) {
      c.saveGState()
      c.translateBy(x: x, y: y)
      c.rotate(by: angle)
      c.setFillColor(paint.cgColor)
      c.fillEllipse(in: CGRect(x: -rx, y: -ry, width: 2 * rx, height: 2 * ry))
      c.restoreGState()
    }
    func stroke(_ paint: NSColor, _ width: Double, _ points: CGPoint...) {
      c.setStrokeColor(paint.cgColor)
      c.setLineWidth(width)
      c.addLines(between: points)
      c.strokePath()
    }
    func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
    c.setFillColor(ink.cgColor)
    c.fill(CGRect(x: -128, y: -128, width: 256, height: 256))
    for (radius, paint) in [(124.0, gold), (120, first), (95, ivory), (90, second), (84, ivory)] {
      dab(paint, 0, 0, radius, radius)
    }
    for i in 0..<24 {
      let a = Double(i) * .pi / 12
      let r = 107 + sin(7 * a)
      let x = r * cos(a)
      let y = r * sin(a)
      dab(ivory, x, y, 9, 6, a + 0.35)
      dab(second, x, y, 5, 3, a + 0.35)
      dab(gold, 107 * cos(a + 0.13), 107 * sin(a + 0.13), 3, 3)
    }
    // A hand-gilded star for each year the two diners meet again.
    for i in plate.reunions.indices {
      let a = .pi / 2 + Double(i - 2) * .pi / 12
      let x = 107 * cos(a), y = 107 * sin(a)
      dab(ink, x, y, 12, 12)
      for j in 0..<4 { dab(gold, x, y, 12, 3, Double(j) * .pi / 4) }
      dab(ivory, x, y, 4, 4)
    }
    switch plate.pattern {
    case "apple":
      stroke(ink, 7, p(-3, 22), p(0, 45), p(9, 61))
      dab(green, -20, 48, 23, 10, -0.45)
      for side in [-1.0, 1] {
        dab(red, side * 17, -12, 33, 43, -side * 0.27)
      }
      dab(color("EB7236"), -14, -8, 28, 36, 0.27)
      dab(ivory, -27, 10, 5, 11, -0.52)
    case "trout":
      stroke(first, 6, p(-55, -38), p(-28, -43), p(9, -36), p(44, -40))
      stroke(second, 5, p(-22, -57), p(5, -52), p(28, -55))
      dab(red, 9, 29, 18, 10, 0.48)
      for side in [-1.0, 1] { dab(green, -47, 7 + side * 8, 19, 8, -side * 0.56) }
      dab(color("39665B"), 9, 8, 52, 24, 0.06)
      dab(gold, 7, 1, 47, 13, 0.06)
      dab(ivory, 39, 14, 8, 8)
      dab(ink, 40, 14, 5, 5)
      for i in 0..<5 { dab(red, Double(i * 10 - 20), Double(9 + i % 2 * 7), 3.5, 3.5) }
    case "wheat":
      for i in -1...1 {
        c.saveGState()
        c.translateBy(x: 0, y: -45)
        c.rotate(by: Double(i) * 0.47)
        stroke(ink, 4, p(0, -20), p(0, 94))
        for j in 0..<4 {
          for side in [-1.0, 1] {
            dab(i == 0 ? gold : color("BA7026"), 9 * side, Double(j * 15 + 30), 7, 13, -side * 0.66)
          }
        }
        dab(gold, 0, 94, 6, 14)
        c.restoreGState()
      }
      dab(second, 0, -42, 17, 6, 0.13)
    case "forget-me-not":
      stroke(green, 6, p(-16, -60), p(0, -27), p(0, 8))
      dab(green, 11, -41, 23, 9, 0.49)
      for i in 0..<5 {
        let a = Double(i) * 2 * .pi / 5
        dab(color("4277A2"), 34 * sin(a), 9 + 34 * cos(a), 20, 26, -a)
        dab(ivory, 16 * sin(a), 9 + 16 * cos(a), 5, 11, -a)
      }
      dab(gold, 0, 9, 14, 14)
    default:
      stroke(ink, 6, p(-40, -53), p(30, 45))
      for i in 0..<3 {
        let x = Double(i * 17 - 25)
        let y = Double(i * 26 - 31)
        dab(green, x - 7, y + 23, 14, 28, 0.21)
        dab(color("859240"), x + 23, y + 4, 29, 13, 0.12)
      }
      dab(green, 32, 43, 14, 29, -0.65)
    }
    let fleck = ink.withAlphaComponent(0.16)
    for i in 0..<128 {
      let a = Double(i) * 2.4
      let r = 11 * sqrt(Double(i))
      dab(fleck, r * cos(a), r * sin(a), 0.8, 1.2, a)
    }
    return image
  }
}
