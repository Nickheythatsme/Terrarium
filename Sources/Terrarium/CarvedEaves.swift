import SceneKit
import Village

extension SCNNode {
  /// Paired fretwork cut from the shutter stock. The centre of the header
  /// stays clear for the trout sign and the ends bear on the corner posts.
  func carvedEaves(_ project: Project) {
    let half = project.width / 2
    let cut = Int(project.width * 10_000)
    let run = half - 0.515
    let count = max(3, Int((run / (cut.isMultiple(of: 2) ? 0.154 : 0.178)).rounded()))
    let drop = 0.505 + Double(cut % 8) * 0.009
    let pair = SCNNode()
    func timber(_ tint: String, _ bounce: String) -> SCNMaterial {
      let material = SCNMaterial()
      material.lightingModel = .lambert
      material.diffuse.contents = color(tint)
      material.emission.contents = color(bounce)
      material.grain()
      return material
    }
    let dark = timber("583323", "30190D")
    let heartwood = timber(cut % 3 == 0 ? "AE6B39" : "9D572C", "552C13")
    let maple = timber("F2BD70", "966033")
    let stock = project.isBoathouse ? 0.211 : 0.326

    for side in [-1.0, 1.0] {
      // Measure inwards from the outside post on both sides.
      func p(_ u: Double, _ y: Double) -> NSPoint { NSPoint(x: side * (half - u), y: y) }
      func mount(_ geometry: SCNGeometry, _ finish: SCNMaterial, at point: NSPoint, z: Double) {
        geometry.materials = [finish]
        let node = SCNNode(geometry: geometry)
        node.position = SCNVector3(point.x, point.y, z)
        pair.addChildNode(node)
      }
      func cutout(_ outline: NSBezierPath, _ finish: SCNMaterial, _ depth: Double, _ z: Double) {
        outline.close()
        outline.flatness = 0.002
        let shape = SCNShape(path: outline, extrusionDepth: depth)
        shape.chamferRadius = min(0.007, depth * 0.24)
        mount(shape, finish, at: .zero, z: z)
      }
      func pin(_ u: Double, _ y: Double, _ radius: Double, _ z: Double, _ finish: SCNMaterial) {
        let path = NSBezierPath(ovalIn: NSRect(x: p(u, y).x - radius, y: y - radius,
          width: 2 * radius, height: 2 * radius))
        cutout(path, finish, 0.011, z)
      }

      let seat = SCNBox(width: 0.126, height: drop + 0.032, length: stock, chamferRadius: 0.012)
      mount(seat, dark, at: p(0.027, -drop / 2), z: -stock / 2)
      let rail = SCNBox(width: run + 0.08, height: 0.1, length: stock, chamferRadius: 0.009)
      mount(rail, dark, at: p((run - 0.08) / 2, 0.042), z: -stock / 2)
      let brace = NSBezierPath()
      brace.windingRule = .evenOdd
      brace.move(to: p(-0.041, 0.041))
      brace.line(to: p(run - 0.03, 0.041))
      brace.line(to: p(run - 0.03, -0.066))
      brace.curve(to: p(0.088, -drop + 0.048),
        controlPoint1: p(0.271, -0.107), controlPoint2: p(0.139, -0.239))
      brace.line(to: p(0.025, -drop - 0.024))
      brace.line(to: p(-0.041, -drop + 0.048))
      brace.close()
      // A leaf-shaped opening through the timber follows the loaded curve.
      brace.move(to: p(0.104, -0.365))
      brace.curve(to: p(0.318, -0.098),
        controlPoint1: p(0.158, -0.187), controlPoint2: p(0.213, -0.161))
      brace.curve(to: p(0.104, -0.365),
        controlPoint1: p(0.121, -0.125), controlPoint2: p(0.084, -0.263))
      cutout(brace, heartwood, 0.086, 0.012)

      let scallops = NSBezierPath()
      scallops.move(to: p(-0.071, 0.086))
      scallops.line(to: p(-0.071, -0.004))
      let pitch = (run + 0.071) / Double(count)
      for j in 0..<count {
        let u = -0.071 + Double(j) * pitch
        let y = -0.064 - Double((j + cut) % 3) * 0.008
        scallops.curve(to: p(u + pitch, -0.004),
          controlPoint1: p(u + pitch * 0.22, y), controlPoint2: p(u + pitch * 0.78, y))
        pin(u + pitch * 0.5, 0.014, 0.017, 0.104, maple)
      }
      scallops.line(to: p(run, 0.086))
      cutout(scallops, heartwood, 0.054, 0.073)
      let bead = SCNBox(width: run + 0.158, height: 0.034, length: 0.095, chamferRadius: 0.008)
      mount(bead, maple, at: p((run - 0.078) / 2, 0.083), z: 0.071)
      pin(0.025, -drop + 0.061, 0.034, 0.058, dark)
      pin(0.025, -drop + 0.061, 0.021, 0.068, maple)

      // Pale inlay in the solid shoulder above the openwork.
      func mark(_ u: Double, _ y: Double) -> NSPoint { p(0.071 + u, -0.132 + y) }
      let motif = NSBezierPath()
      if project.isBoathouse {
        motif.move(to: mark(-0.092, 0.039))
        motif.line(to: mark(-0.042, 0.012))
        motif.curve(to: mark(0.103, 0.016),
          controlPoint1: mark(0.012, 0.069), controlPoint2: mark(0.066, 0.059))
        motif.curve(to: mark(-0.042, -0.012),
          controlPoint1: mark(0.048, -0.043), controlPoint2: mark(-0.005, -0.052))
        motif.line(to: mark(-0.092, -0.042))
        pin(0.131, -0.114, 0.009, 0.075, dark)
      } else if project.name == "Orchard Cottage" {
        motif.move(to: mark(0, 0.026))
        motif.curve(to: mark(0, -0.054),
          controlPoint1: mark(-0.083, 0.082), controlPoint2: mark(-0.064, -0.079))
        motif.curve(to: mark(0, 0.026),
          controlPoint1: mark(0.064, -0.079), controlPoint2: mark(0.083, 0.082))
        motif.close()
        motif.move(to: mark(0, 0.034))
        motif.curve(to: mark(0.045, 0.072),
          controlPoint1: mark(0.031, 0.032), controlPoint2: mark(0.043, 0.05))
        motif.curve(to: mark(0, 0.034),
          controlPoint1: mark(0.02, 0.073), controlPoint2: mark(0.004, 0.06))
      } else {
        for j in 0...2 {
          let y = Double(j - 1) * 0.041
          for s in [-1.0, 1] {
            motif.move(to: mark(s * 0.004, y - 0.02))
            motif.curve(to: mark(s * 0.054, y + 0.019),
              controlPoint1: mark(s * 0.033, y - 0.021), controlPoint2: mark(s * 0.05, y))
            motif.curve(to: mark(s * 0.004, y - 0.02),
              controlPoint1: mark(s * 0.027, y + 0.02), controlPoint2: mark(s * 0.006, y))
            motif.close()
          }
        }
      }
      cutout(motif, maple, 0.014, 0.061)
    }
    addChildNode(pair.flattenedClone())
  }
}
