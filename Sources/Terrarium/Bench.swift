import AppKit
import SceneKit

extension Node {
  /// The right end meets the path. Four piles carry the other end over the brook.
  func overlook() {
    var deck = WheelMesh()
    let shades = ["997254", "A77C5A", "926950", "A27556", "8D6549"]
    let pitch = 0.95 / 8
    for i in 0..<8 {
      let z = -0.29 + (Double(i) + 0.5) * pitch
      deck.board(-0.039, z, 1.78, 0.078, pitch - 0.006, shades[(3 * i) % 5], offset: 0.02)
    }
    for x in [-0.78, 0.02, 0.82] {
      deck.board(-0.134, 0.185, 0.12, 0.118, 0.946, "593C2E", offset: x)
      for z in [-0.185, 0.56] {
        deck.board(-0.485, z, 0.144, 0.717, 0.141, "724732", offset: x)
        deck.board(-0.236, z, 0.153, 0.049, 0.15, "493630", offset: x)
      }
    }
    for z in [-0.186, 0.559] {
      deck.board(-0.141, z, 1.747, 0.109, 0.102, "73503D", offset: 0.02)
      for side in [-1.0, 1] {
        deck.board(
          -0.291, z, 0.545, 0.082, 0.084, "664833", lean: 0.59 * side, offset: 0.02 + side * 0.254)
      }
    }
    let platform = Node(geometry: deck.geometry())
    platform.name = "Brook overlook"
    addChildNode(platform)
  }

  /// Three pegged seat boards, a bowed crest rail and one colour per dedication.
  /// Keep all the timber in the same mesh so even the small pegs share one draw.
  func carvedBench(inlays: [String], paint: String) {
    var frame = WheelMesh()
    let oak = "885031"
    let sapwood = "C98B51"
    let walnut = "563222"
    for (i, tint) in ["B57B4B", "C58B57", "AF7549"].enumerated() {
      frame.board(0.321, Double(i) * 0.106 - 0.126, 1.55, 0.068, 0.1, tint)
    }
    frame.board(0.238, 0.072, 1.35, 0.101, 0.065, oak)
    frame.board(0.233, 0.102, 1.351, 0.016, 0.019, sapwood)
    frame.board(0.452, -0.219, 1.36, 0.075, 0.053, oak)
    for i in -3...3 {
      let x = Double(i) * 0.164
      frame.board(0.535, -0.227, 0.094, 0.188, 0.049, i % 2 == 0 ? "B77844" : "A1673D", offset: x)
    }
    for sign in [-1.0, 1] {
      let x = sign * 0.674
      frame.board(0.143, 0.053, 0.09, 0.292, 0.096, oak, lean: sign * 0.084, offset: x)
      frame.board(0.237, -0.036, 0.096, 0.092, 0.342, walnut, offset: x)
      frame.board(0.407, -0.23, 0.106, 0.82, 0.102, oak, offset: x)
      frame.board(0.77, -0.23, 0.134, 0.037, 0.116, walnut, offset: x)
      frame.board(0.803, -0.23, 0.118, 0.026, 0.11, sapwood, offset: x)
      for z in [-0.126, -0.02, 0.086] {
        frame.board(0.354, z, 0.022, 0.009, 0.022, walnut, offset: x)
      }
      for y in [0.45, 0.666] {
        frame.board(y, -0.178, 0.03, 0.03, 0.012, sapwood, lean: .pi / 4, offset: x)
      }
      let finial = ball(x, 0.878, -0.23, 0.061, 0.074, 0.056, paint)
      finial.geometry?.firstMaterial?.emission.contents = color(paint).blended(
        withFraction: 0.56, of: .black)
      finial.name = sign < 0 ? "Bench crest" : "Bench finial"
    }

    let arch = NSBezierPath()
    arch.move(to: NSPoint(x: -0.629, y: 0.579))
    arch.line(to: NSPoint(x: 0.629, y: 0.579))
    arch.line(to: NSPoint(x: 0.629, y: 0.721))
    arch.curve(
      to: NSPoint(x: 0, y: 0.83), controlPoint1: NSPoint(x: 0.32, y: 0.668),
      controlPoint2: NSPoint(x: 0.235, y: 0.83))
    arch.curve(
      to: NSPoint(x: -0.629, y: 0.721), controlPoint1: NSPoint(x: -0.235, y: 0.83),
      controlPoint2: NSPoint(x: -0.32, y: 0.668))
    arch.close()
    arch.flatness = 0.004
    let rail = SCNShape(path: arch, extrusionDepth: 0.068)
    rail.chamferRadius = 0.009
    add(0, 0, -0.23, rail, "A76939")
    rail.firstMaterial?.grain()
    rail.firstMaterial?.emission.contents = color("532C17")

    for (i, tint) in inlays.enumerated() {
      let x = (Double(i) - Double(inlays.count - 1) / 2) * 0.144
      let y = 0.697 - 0.48 * x * x
      frame.board(y, -0.195, 0.096, 0.096, 0.013, walnut, lean: .pi / 4, offset: x)
      frame.board(y, -0.188, 0.08, 0.08, 0.012, "E0B369", lean: .pi / 4, offset: x)
      frame.board(y, -0.182, 0.063, 0.063, 0.008, tint, lean: .pi / 4, offset: x)
    }
    for sign in [-1.0, 1] {
      for i in 0..<3 {
        let angle = sign * Double(i - 1) * 0.58
        frame.board(
          0.647 + 0.051 * sin(angle), -0.193, 0.129, 0.018, 0.014, sapwood,
          lean: angle * sign, offset: sign * (0.421 + 0.055 * cos(angle)))
      }
    }
    addChildNode(Node(geometry: frame.geometry()))
  }
}
