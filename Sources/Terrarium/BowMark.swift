import AppKit
import SceneKit
import Village

extension SCNNode {
  /// A small carved extension of the stem. The two faces share one pierced
  /// brass pattern so a returning boat shows the same tally as a departing one.
  func bowMark(_ mark: BowMark) {
    let carving = SCNNode()
    // Work in millimetres along the keel, with height measured from the floor.
    func p(_ z: Double, _ y: Double) -> NSPoint { NSPoint(x: z, y: y) }
    func finish(_ tint: String, metal: Bool = false) -> SCNMaterial {
      let m = SCNMaterial()
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint)
      m.emission.intensity = metal ? 0.34 : 0.12
      m.lightingModel = .blinn
      m.specular.contents = color(metal ? "FFE6AF" : "583B2A")
      m.shininess = metal ? 0.48 : 0.19
      return m
    }
    let wood = finish("8F4D2C")
    wood.grain()
    let lining = finish("D69856")
    let paint = finish(mark.tint)
    let dark = finish("492D23")
    let brass = finish("F1B548", metal: true)
    let light = finish("FFDD83", metal: true)

    func cut(_ path: NSBezierPath, _ depth: Double, _ bevel: Double, _ material: SCNMaterial) {
      path.close()
      path.flatness = 0.4
      let shape = SCNShape(path: path, extrusionDepth: depth)
      shape.chamferRadius = bevel
      shape.firstMaterial = material
      carving.addChildNode(SCNNode(geometry: shape))
    }

    // The lower spur laps over the stem post. A tapered heel meets the gunwales
    // behind it, leaving the lantern seat and glass clear of the carving.
    let cheek = NSBezierPath()
    cheek.move(to: p(1152, 402))
    cheek.curve(to: p(1340, 357), controlPoint1: p(1240, 387), controlPoint2: p(1310, 451))
    cheek.curve(to: p(1404, 345), controlPoint1: p(1354, 328), controlPoint2: p(1371, 334))
    cheek.curve(to: p(1540, 591), controlPoint1: p(1415, 471), controlPoint2: p(1552, 482))
    cheek.curve(to: p(1481, 601), controlPoint1: p(1536, 627), controlPoint2: p(1501, 631))
    cheek.curve(to: p(1152, 402), controlPoint1: p(1405, 515), controlPoint2: p(1187, 567))
    cut(cheek, 80, 7, wood)

    func field(_ inset: Double, _ depth: Double, _ material: SCNMaterial) {
      let path = NSBezierPath()
      path.move(to: p(1174 + inset * 2, 417 + inset))
      path.curve(
        to: p(1495 - inset, 575 - inset * 2),
        controlPoint1: p(1213, 531 - inset), controlPoint2: p(1406, 494 - inset))
      path.curve(
        to: p(1174 + inset * 2, 417 + inset),
        controlPoint1: p(1444, 423 + inset), controlPoint2: p(1290, 430 + inset))
      cut(path, depth, 1.5, material)
    }
    field(0, 85, lining)
    field(6, 90, paint)

    // Pointed hazel leaves with asymmetric lobes and a dark engraved midrib.
    // No leaves are cut for a bundle from the old yard stock.
    for i in 0..<mark.leaves {
      let t = Double(i) - Double(mark.leaves - 1) / 2
      let z = 1328 + 54 * t
      let y = 475 + 10 * t + 2 * t * t
      func leaf(_ scale: Double, _ depth: Double, _ material: SCNMaterial) {
        func at(_ u: Double, _ v: Double) -> NSPoint {
          p(z + scale * (u + 0.35 * v), y + scale * v)
        }
        let outline = NSBezierPath()
        outline.move(to: at(0, -26))
        outline.curve(to: at(0, 27), controlPoint1: at(-27, -14), controlPoint2: at(-17, 9))
        outline.curve(to: at(0, -26), controlPoint1: at(24, 8), controlPoint2: at(21, -18))
        cut(outline, depth, 0.6, material)
      }
      leaf(1.12, 93, dark)
      leaf(1, 96, light)
      let vein = NSBezierPath()
      vein.move(to: p(z - 10, y - 27))
      vein.curve(to: p(z + 6, y + 17), controlPoint1: p(z - 4, y - 8), controlPoint2: p(z, y + 6))
      vein.line(to: p(z - 6, y - 26))
      cut(vein, 99, 0, dark)
    }

    // The two pins bind the scarf joint and cap the curled tip.
    for (z, y, r) in [(1371.0, 382.0, 13.0), (1503.0, 585.0, 17.0)] {
      for (radius, depth, metal) in [
        (r + 4, 87.0, dark), (r, 93.0, brass), (r * 0.48, 99.0, light),
      ] {
        let oval = NSRect(x: z - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
        cut(NSBezierPath(ovalIn: oval), depth, 1, metal)
      }
    }
    let markNode = carving.flattenedClone()
    markNode.name = "Bow mark"
    markNode.eulerAngles.y = -.pi / 2
    markNode.scale = SCNVector3(0.001, 0.001, 0.001)
    addChildNode(markNode)
  }
}
