import SceneKit
import Village

extension Node {
  /// Swept clinker planks, with a broader sheer strake and a turned-up bow.
  func launchSkiff(_ project: Project) {
    let hull = add(0, -0.065, 2.9)
    hull.name = "skiff"
    let paint = project.commission?.savedPaint == nil ? project.roof : "386B89"
    func plank(_ sign: Double, _ h: Double, _ height: Double, _ tint: String) {
      var points = [SCNVector3]()
      var normals = [SCNVector3]()
      var indices = [Int32]()
      for i in 0...32 {
        let u = Double(i - 16) / 16
        for v in [h, h + height] {
          let radius = (0.29 + max(0, v) * 0.54 + min(0, v) * 0.82) * (1 - 0.96 * u * u)
          points.append(
            SCNVector3(sign * radius, v + u * u * (0.145 + max(0, -v) * 0.69), u * 1.37))
          let normal = simd_normalize(SIMD3<Float>(Float(sign), -0.23, Float(u * 0.65)))
          normals.append(SCNVector3(normal))
        }
        if i > 0 { indices += [0, 1, 2, 2, 1, 3].map { Int32(2 * i - 2 + $0) } }
      }
      let mesh = SCNGeometry(
        sources: [.init(vertices: points), .init(normals: normals)],
        elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
      let piece = hull.add(0, 0, 0, mesh, tint)
      piece.geometry?.firstMaterial?.isDoubleSided = true
      piece.geometry?.firstMaterial?.grain()
      if tint == "386B89" {
        piece.name = "dyed strake"
        piece.geometry?.firstMaterial?.emission.contents = color("123950")
      }
    }
    for i in -7...7 {
      let f = Double(i) / 8
      hull.box(
        0, 0.145 * f * f, 1.37 * f, 0.395 * (1 - 0.96 * f * f), 0.042, 0.183,
        i % 2 == 0 ? "95643E" : "A87A4B")
    }
    for sign in [-1.0, 1] {
      plank(sign, -0.211, 0.184, "4F2E20")
      for (i, tint) in ["492D25", paint, paint, "CA9253"].enumerated() {
        plank(sign, Double(i) * 0.09 - 0.032, i == 3 ? 0.059 : 0.093, tint)
      }
      hull.box(0, 0.29, 1.356 * sign, 0.064, 0.34, 0.074, "8F5033")
      for i in -6...6 {
        let u = Double(i) / 7
        hull.ball(
          sign * 0.408 * (1 - 0.96 * u * u), 0.206 + u * u * 0.145, u * 1.37, 0.012, 0.012, 0.012,
          "E1B679")
      }
      let pivot = hull.add(sign * 0.427, 0.302, 0.05)
      pivot.name = sign < 0 ? "port" : "starboard"
      pivot.box(sign * 0.28, 0, 0, 1.27, 0.038, 0.039, "CF9358")
      pivot.ball(sign * 0.956, 0, 0, 0.251, 0.039, 0.093, "AF6E40")
      hull.ball(sign * 0.427, 0.293, 0.05, 0.048, 0.058, 0.048, "C4935C")
    }
    for z in [-0.51, 0.34] { hull.box(0, 0.195, z, z < 0 ? 0.586 : 0.648, 0.066, 0.2, "BA8552") }
    hull.box(0, 0.361, 1.04, 0.241, 0.075, 0.191, "855432")
    let lamp = hull.add(0, 0.54, 1.04)
    lamp.box(0, 0, 0, 0.122, 0.19, 0.12, "FFD487")
    for y in [-0.111, 0.111] { lamp.box(0, y, 0, 0.165, 0.038, 0.166, "513020") }
    for s in [-1.0, 1] {
      lamp.box(0, 0, 0.064 * s, 0.012, 0.208, 0.012, "603924")
      lamp.box(0.064 * s, 0, 0, 0.012, 0.208, 0.012, "603924")
    }
    lamp.add(0, 0.18, 0, SCNTorus(ringRadius: 0.052, pipeRadius: 0.009), "E4AD65").eulerAngles.x =
      .pi / 2
    let glow = lamp.haze(0, 0, 0, 0.85, "FF9D4C", 0.49)
    glow.constraints = [SCNBillboardConstraint()]
    for j in 0...3 {
      hull.add(
        0, 0.055 + Double(j) * 0.027, -0.81, SCNTorus(ringRadius: 0.128, pipeRadius: 0.021),
        "D09F63")
    }
  }

  func floatSkiff(_ world: World, site: Point) {
    let t = world.time
    let pose = world.boatPose
    let centre = pose?.point ?? Point(site.x, site.z + 2.9)
    position = SCNVector3(centre.x - site.x, -0.065 + 0.024 * sin(t * 1.77), centre.z - site.z)
    eulerAngles = SCNVector3(0.018 * sin(t * 1.77), pose?.yaw ?? 0, 0.044 * sin(t * 1.4))
    let phase = pose?.stroke ?? 0
    let open = min(1, max(0, (centre.z - 3.39) * 1.6))
    for side in [-1.0, 1] {
      guard let pivot = childNode(withName: side < 0 ? "port" : "starboard", recursively: false)
      else { continue }
      let pull = (pose?.rowing == true ? 0.57 * sin(phase) : 0.12)
      let dip = (pose?.rowing == true ? 0.399 + 0.285 * cos(phase) : 0.09)
      pivot.eulerAngles = SCNVector3(
        0, side * ((1 - open) * 1.57 + open * pull), -side * open * dip)
    }
  }
}
