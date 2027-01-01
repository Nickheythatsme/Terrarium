import SceneKit
import Village

extension Mill {
  // Skew the upstream end into the mill wall, leaving the outlet square
  // to the buckets. Apply the same transform to the water surface.
  static let skew = 0.49
  static func channelX(_ x: Double, _ z: Double) -> Double {
    x + skew * (z + 0.27)
  }
}

extension Node {
  // The wooden launder crosses the gap between the stone pier and the
  // buckets. Work in axle coordinates so the mouth follows the wheel.
  func headrace(gate: Node) {
    let frame = Node()
    for side in [-1.0, 1] {
      let x = 0.33 + side * 0.304
      for z in [-0.99, -0.69] {
        frame.box(x, 0.95, z, 0.126, 1.08, 0.139, "764D31")
        frame.box(x, 1.27, z, 0.136, 0.062, 0.151, "493B32")
      }
      frame.box(x, 0.94, -1.29, 0.107, 0.107, 1.09, "96633F").eulerAngles.x = 0.78
      frame.box(x, 1.397, -2.43, 0.113, 0.145, 4.32, "65402D")
      frame.box(x, 1.595, -2.43, 0.074, 0.27, 4.32, "8C5C38")
      frame.box(x, 1.735, -2.43, 0.083, 0.028, 4.36, "B38456")
      for z in [-3.84, -2.82, -1.78, -0.83, -0.39] {
        frame.box(x, 1.6, z, 0.089, 0.283, 0.063, "473931")
        frame.ball(x + side * 0.049, 1.62, z, 0.013, 0.021, 0.021, "BBA078")
      }
    }
    frame.box(0.33, 1.458, -2.43, 0.624, 0.072, 4.32, "553524")
    for z in [-3.82, -1.65, -0.87] {
      frame.box(0.33, 1.324, z, 0.91, 0.087, 0.127, "794931")
    }
    // The gate slides between two iron guides above the sill. Even when
    // the stones are disengaged the bottom slot lets the wheel turn.
    let sill = Mill.channelX(0.33, -0.44)
    for side in [-1.0, 1] {
      let x = sill + side * 0.317
      box(x, 1.778, -0.44, 0.086, 0.61, 0.105, "805035")
      box(x, 1.82, -0.379, 0.053, 0.476, 0.021, "41352E")
      ball(x, 1.993, -0.361, 0.019, 0.019, 0.015, "DBA765")
      gate.box(side * 0.183, 0.11, 0.035, 0.033, 0.219, 0.025, "554333")
    }
    box(sill, 2.05, -0.44, 0.84, 0.081, 0.144, "A76C45")
    gate.box(0, 0.11, 0, 0.564, 0.22, 0.063, "AF6837")
    gate.box(0, 0.305, 0, 0.056, 0.48, 0.047, "745536")
    gate.box(0, 0.553, 0, 0.166, 0.041, 0.057, "CA9554")
    gate.position = SCNVector3(sill, Mill.closed, -0.44)
    addChildNode(gate)
    for child in frame.childNodes + gate.childNodes {
      guard let mat = child.geometry?.firstMaterial, let tint = mat.diffuse.contents as? NSColor
      else { continue }
      mat.emission.contents = tint.blended(withFraction: 0.75, of: .black)
    }
    let outlet = frame.flattenedClone()
    var transform = matrix_identity_float4x4
    transform.columns.2.x = Float(Mill.skew)
    transform.columns.3.x = Float(Mill.channelX(0, 0))
    outlet.simdTransform = transform
    addChildNode(outlet)
  }
}

extension Mill {
  static let closed = 1.534
  static let travel = 0.153

  // Derive the lift from the actual delivery time so that pausing and
  // reloading mid-turn preserve both the gate and the increased flow.
  static func lift(_ world: World) -> Double {
    guard let start = world.mill?.hopper?.received else { return 0 }
    let elapsed = world.time - start
    let remaining = 2 * Double.pi / GrainMill.angularSpeed - elapsed
    return Ground.fade(min(elapsed, remaining) / 2)
  }
}
