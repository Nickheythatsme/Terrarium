import AppKit
import SceneKit

extension SCNNode {
  /// A fixed deck lantern. Keep the glow on the same axis as the moving
  /// reflection and batch the brasswork separately from the luminous glass.
  func skiffLamp() {
    let lamp = add(0, 0.54, 1.04)
    lamp.name = "Skiff lantern"
    let metal = SCNNode()
    func patina(_ tint: String, _ sheen: String) -> SCNMaterial {
      let m = SCNMaterial()
      m.lightingModel = .blinn
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint)
      m.emission.intensity = 0.15
      m.specular.contents = color(sheen)
      m.shininess = 0.39
      return m
    }
    let bronze = patina("69402D", "9C653C")
    let brass = patina("D79949", "FFD886")
    let iron = patina("382727", "824A32")

    // Turning profiles in millimetres, from the oak block upwards.
    func turn(_ profile: [(y: Double, r: Double)], _ material: SCNMaterial, fluted: Bool = false)
      -> SCNNode
    {
      var points = [SCNVector3]()
      var normals = [SCNVector3]()
      var uv = [CGPoint]()
      var faces = [Int32]()
      let n = fluted ? 40 : 24
      for (j, ring) in profile.enumerated() {
        let above = profile[min(profile.count - 1, j + 1)]
        let below = profile[max(0, j - 1)]
        let slope = atan2(below.r - above.r, above.y - below.y)
        for i in 0..<n {
          let a = 2 * Double.pi * Double(i) / Double(n)
          let ridge = fluted ? cos(10 * a) : 0
          let radial = ring.r * (1 + 0.038 * ridge) / 1000
          let b = a + (fluted ? 0.34 * sin(10 * a) : 0)
          points.append(SCNVector3(radial * sin(a), ring.y / 1000, radial * cos(a)))
          normals.append(SCNVector3(cos(slope) * sin(b), sin(slope), cos(slope) * cos(b)))
          uv.append(CGPoint(x: 0.5, y: (94 - ring.y) / 178))
          if j > 0 {
            let u = Int32((j - 1) * n + i)
            let v = Int32((j - 1) * n + (i + 1) % n)
            let step = Int32(n)
            faces += [u, v, u + step, v, v + step, u + step]
          }
        }
      }
      let geometry = SCNGeometry(
        sources: [.init(vertices: points), .init(normals: normals), .init(textureCoordinates: uv)],
        elements: [SCNGeometryElement(indices: faces, primitiveType: .triangles)])
      geometry.firstMaterial = material
      return SCNNode(geometry: geometry)
    }
    metal.addChildNode(
      turn(
        [
          (-142, 73), (-138, 81), (-131, 81), (-125, 73),
          (-111, 71), (-99, 60), (-91, 46), (-85, 49), (-83, 0),
        ], bronze))
    metal.addChildNode(turn([(-137, 81), (-135, 83), (-131, 83), (-129, 79)], brass))
    metal.addChildNode(turn([(-94, 44), (-92, 72), (-87, 78), (-81, 76), (-80, 52)], brass))
    metal.addChildNode(turn([(88, 42), (89, 83), (94, 88), (99, 84), (100, 66)], bronze))
    metal.addChildNode(turn([(92, 87), (94, 89), (97, 88)], brass))
    metal.addChildNode(turn([(99, 80), (104, 73), (123, 46), (132, 38)], bronze, fluted: true))
    metal.addChildNode(turn([(127, 37), (152, 37)], iron))
    metal.addChildNode(
      turn([(148, 37), (151, 48), (155, 49), (163, 37), (168, 18), (168, 0)], brass))

    func rod(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ radius: Double, _ material: SCNMaterial) {
      let shape = SCNCylinder(radius: radius, height: Double(simd_length(b - a)))
      shape.radialSegmentCount = 7
      shape.firstMaterial = material
      let tube = SCNNode(geometry: shape)
      tube.simdPosition = (a + b) / 2
      tube.simdOrientation = simd_quatf(from: [0, 1, 0], to: simd_normalize(b - a))
      metal.addChildNode(tube)
    }
    for i in 0..<10 {
      let a = Float(i) * .pi / 5
      let stem = SIMD3<Float>(0.037 * sin(a), 0, 0.037 * cos(a))
      rod(stem + [0, 0.129, 0], stem + [0, 0.152, 0], 0.0035, brass)
    }
    for i in 0..<6 {
      let a = (Float(i) + 0.5) * .pi / 3
      let guardPost = SIMD3<Float>(0.075 * sin(a), 0, 0.075 * cos(a))
      rod(guardPost + [0, -0.087, 0], guardPost + [0, 0.094, 0], 0.004, bronze)
    }
    let band = SCNTorus(ringRadius: 0.075, pipeRadius: 0.0025)
    band.ringSegmentCount = 24
    band.pipeSegmentCount = 6
    band.firstMaterial = brass
    let guardRing = SCNNode(geometry: band)
    guardRing.position.y = -0.031
    metal.addChildNode(guardRing)

    // A folded wire bail rises from the two hinge pins and clears the vent.
    for side: Float in [-1, 1] {
      rod([side * 0.078, 0.094, 0], [side * 0.101, 0.094, 0], 0.008, brass)
      rod([side * 0.097, 0.094, 0], [side * 0.097, 0.142, -0.007], 0.004, bronze)
    }
    func hook(_ i: Int) -> SIMD3<Float> {
      let a = Float(i) * .pi / 20
      return [0.097 * cos(a), 0.142 + 0.091 * sin(a), -0.007 - 0.014 * sin(a)]
    }
    for i in 0..<20 { rod(hook(i), hook(i + 1), 0.004, brass) }
    lamp.addChildNode(metal.flattenedClone())

    let pane = SCNMaterial()
    pane.lightingModel = .constant
    let light = NSImage(size: NSSize(width: 8, height: 128))
    light.lockFocus()
    NSGradient(
      colors: ["DA6424", "FFB340", "FFF2AC", "FFE38A", "FFBB4D", "D37429"].map { color($0) })!
      .draw(in: NSRect(x: 0, y: 0, width: 8, height: 128), angle: 90)
    light.unlockFocus()
    pane.diffuse.contents = light
    let globe = turn(
      [
        (-84, 52), (-75, 60), (-55, 67), (-33, 70), (-1, 68),
        (37, 61), (76, 53), (94, 54),
      ], pane)
    globe.castsShadow = false
    lamp.addChildNode(globe)
    let glow = lamp.haze(0, 0, 0, 0.85, "FF9D4C", 0.49)
    glow.constraints = [SCNBillboardConstraint()]
  }
}
