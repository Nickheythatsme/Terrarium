import SceneKit

/// Each pair of wings shares the same two meshes. The wrist can sweep back
/// and lag the shoulder during recovery without bending the leading edge.
final class Swallow {
  let root = Node()
  private let frame = Node()
  private let feet = Node(geometry: Shape.feet)
  private struct Side {
    let sign: Float
    let shoulder, wrist, tail: Node
  }
  private var sides = [Side]()

  init() {
    root.name = "Barn swallow"
    root.addChildNode(frame)
    root.addChildNode(feet)
    frame.addChildNode(Node(geometry: Shape.body))
    for sign: Float in [-1, 1] {
      let mirror = Node()
      mirror.simdScale.x = sign
      frame.addChildNode(mirror)
      let shoulder = Node(geometry: Shape.arm)
      let wrist = Node(geometry: Shape.hand)
      let tail = Node(geometry: Shape.tail)
      shoulder.simdPosition = [0.019, 0.012, 0.029]
      wrist.simdPosition = [0.102, 0.006, 0.012]
      tail.simdPosition = [0.004, 0.004, -0.061]
      mirror.addChildNode(shoulder)
      shoulder.addChildNode(wrist)
      mirror.addChildNode(tail)
      sides.append(Side(sign: sign, shoulder: shoulder, wrist: wrist, tail: tail))
    }
    pose(phase: 0, flap: 0, bank: 0, tucked: 0)
  }

  func pose(phase: Double, flap: Double, bank: Double, tucked: Double) {
    let fold = Float(tucked)
    let beat = Float(flap) * (1 - fold)
    let lift = Float(sin(phase))
    let recovery = Float(max(0, cos(phase)))
    let roll = Float(sin(bank)) * (1 - fold)
    let x = SIMD3<Float>(1, 0, 0)
    let y = SIMD3<Float>(0, 1, 0)
    let z = SIMD3<Float>(0, 0, 1)
    frame.simdPosition.y = 0.060 + 0.004 * fold - 0.004 * beat * lift
    frame.simdOrientation = simd_quatf(angle: -0.16 * fold, axis: x)
    feet.isHidden = fold < 0.12
    feet.simdScale.y = 0.35 + 0.65 * fold
    feet.simdPosition.y = 0.036 * (1 - fold)
    for side in sides {
      let bias = side.sign * roll
      let stroke = 0.13 + beat * (0.74 * lift + 0.11) - 0.16 * bias
      let elevation = stroke * (1 - fold) + 0.05 * fold
      let sweep = 1.38 * fold + 0.09 * beat * recovery
      side.shoulder.simdOrientation =
        simd_quatf(angle: sweep, axis: y) * simd_quatf(angle: elevation, axis: z)
        * simd_quatf(angle: -1.07 * fold, axis: x)
      side.shoulder.simdScale = [1 - 0.31 * fold, 1, 1 - 0.51 * fold]
      let lag = 0.54 * beat * Float(sin(phase - 0.85)) - 0.32 * beat * lift
      let flex = lag - 0.13 * (1 - fold) - 0.18 * fold
      side.wrist.simdOrientation =
        simd_quatf(angle: 0.33 * beat * recovery + 0.19 * fold + bias * 0.10, axis: y)
        * simd_quatf(angle: flex, axis: z)
      side.wrist.simdScale.x = 1 - 0.35 * fold - 0.09 * recovery * beat
      let spread = 0.09 * abs(roll) + 0.06 * beat * lift - 0.17 * fold
      side.tail.simdOrientation =
        simd_quatf(angle: -spread + 0.10 * bias, axis: y)
        * simd_quatf(angle: -0.047 * beat * lift - 0.08 * fold, axis: x)
    }
  }
}

/// Colours are baked into each mesh so the eye, bib and markings don't
/// require individual materials. The two halves of the tail steer separately.
private struct Shape {
  typealias V = SIMD3<Float>
  private var mesh = PetalMesh()
  private var tints = [SIMD4<Float>]()
  private static let navy = V(0.010, 0.022, 0.052)
  private static let blue = V(0.029, 0.086, 0.155)
  private static let cream = V(0.95, 0.77, 0.50)
  private static let rust = V(0.73, 0.158, 0.053)

  mutating func oval(_ p: V, _ size: V, _ colour: V, tilt: Float = 0) {
    mesh.ellipsoid(p, size, simd_quatf(angle: tilt, axis: [1, 0, 0]))
    tints.append(
      contentsOf: repeatElement(SIMD4<Float>(colour, 1), count: mesh.points.count - tints.count))
  }

  /// Cambered vanes taper at the tip and overlap along a dark leading seam.
  mutating func plume(_ start: V, _ end: V, _ width: Float, _ colour: V, curve: Float = 0) {
    let up = V(0, 1, 0)
    let side = simd_normalize(simd_cross(end - start, up))
    for i in 0...5 {
      let t = Float(i) * 0.2
      let span = width * sqrt(1 - t * t) * (0.78 + 0.34 * t)
      let shaft = start + (end - start) * t + up * (4 * curve * t * (1 - t))
      for j in -1...1 {
        let k = Int32(mesh.points.count)
        let across = Float(j)
        let p = shaft + side * (span * across) - up * (span * 0.18 * abs(across))
        mesh.points.append(SCNVector3(p))
        mesh.normals.append(SCNVector3(simd_normalize(up + side * (0.33 * across))))
        let value: Float = (j == 0 ? 1.24 : j < 0 ? 0.67 : 0.93) * (1 - 0.31 * t)
        tints.append(SIMD4<Float>(colour * value, 1))
        if i > 0 && j > -1 {
          mesh.indices += [k - 4, k - 3, k - 1, k - 3, k, k - 1]
        }
      }
    }
  }

  func geometry() -> SCNGeometry {
    let paint = SCNGeometrySource(
      data: tints.withUnsafeBytes { Data($0) }, semantic: .color,
      vectorCount: tints.count, usesFloatComponents: true, componentsPerVector: 4,
      bytesPerComponent: 4, dataOffset: 0, dataStride: MemoryLayout<SIMD4<Float>>.stride)
    let g = SCNGeometry(
      sources: [.init(vertices: mesh.points), .init(normals: mesh.normals), paint],
      elements: [SCNGeometryElement(indices: mesh.indices, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.isDoubleSided = true
    m.lightingModel = .lambert
    m.diffuse.contents = NSColor.white
    m.shaderModifiers = [
      .surface: """
      #pragma body
      _surface.emission.rgb = 0.18 * _surface.diffuse.rgb;
      """
    ]
    g.materials = [m]
    return g
  }

  static let body: SCNGeometry = {
    var s = Shape()
    s.oval([0, 0, 0], [0.034, 0.030, 0.084], navy)
    s.oval([0, -0.010, 0.009], [0.032, 0.027, 0.065], cream, tilt: 0.11)
    s.oval([0, 0.012, -0.013], [0.031, 0.023, 0.068], blue)
    s.oval([0, 0.011, 0.057], [0.032, 0.034, 0.036], navy)
    s.oval([0, 0.025, 0.054], [0.029, 0.023, 0.032], blue)
    s.oval([0, 0, 0.073], [0.025, 0.023, 0.021], rust)
    s.oval([0, 0.028, 0.079], [0.017, 0.010, 0.011], rust)
    s.oval([0, 0.014, 0.093], [0.015, 0.007, 0.020], navy, tilt: 0.15)
    for side: Float in [-1, 1] {
      s.oval([0.026 * side, 0.021, 0.071], [0.007, 0.007, 0.007], navy * 0.08)
      s.oval([0.031 * side, 0.024, 0.074], V(repeating: 0.0021), cream)
    }
    return s.geometry()
  }()

  static let feet: SCNGeometry = {
    var s = Shape()
    for side: Float in [-1, 1] {
      s.oval([side * 0.014, 0.022, 0], [0.0024, 0.022, 0.0024], navy, tilt: -0.28)
      s.oval([side * 0.014, 0.003, 0.012], [0.004, 0.003, 0.019], navy)
    }
    return s.geometry()
  }()

  static let arm: SCNGeometry = {
    var s = Shape()
    for i in 0...7 {
      let f = Float(i) / 7
      let x = f * 0.102
      s.plume(
        [x, 0.006 * f, 0.012 * f], [x + 0.016, -0.004, -0.068 + 0.014 * f],
        0.013, navy + blue * (0.34 * f), curve: 0.004)
    }
    s.plume([-0.012, 0.003, -0.013], [0.13, 0.009, 0.008], 0.027, blue, curve: 0.006)
    return s.geometry()
  }()

  static let hand: SCNGeometry = {
    var s = Shape()
    for i in 0...8 {
      let f = Float(i) / 8
      let reach = 0.023 + 0.151 * f
      let sweep = 0.079 + 0.038 * f - 0.024 * f * f
      s.plume(
        [0.004 * f, 0.003 * f, -0.042 + 0.05 * f],
        [reach, -0.012 - 0.013 * f, -sweep], 0.016 - 0.008 * f, navy + blue * (0.48 * f),
        curve: 0.006)
    }
    s.plume([-0.009, 0.006, -0.013], [0.105, 0, -0.038], 0.021, blue, curve: 0.009)
    return s.geometry()
  }()

  static let tail: SCNGeometry = {
    var s = Shape()
    for i in 0...4 {
      let f = Float(i) / 4
      let tip = V(0.003 + 0.054 * f, -0.004, -0.046 - 0.095 * f * f * f)
      s.plume([0.011 * f, 0.001 * f, 0], tip, 0.011 - f * 0.005, navy + blue * (0.24 * f))
      if i < 4 {
        s.oval(tip * 0.73 + V(0, 0.002, 0), [0.003, 0.001, 0.005], cream)
      }
    }
    return s.geometry()
  }()
}
