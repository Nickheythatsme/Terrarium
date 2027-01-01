import SceneKit
import Village

extension Node {
  /// Swept clinker planks, with a broader sheer strake and a turned-up bow.
  func launchSkiff(_ project: Project) {
    let hull = add(0, -0.065, 2.9)
    hull.name = "skiff"
    let paint = project.commission?.savedPaint == nil ? project.roof : "386B89"
    func plank(_ sign: Double, _ h: Double, _ height: Double, _ tint: String, rail: Bool = false) {
      // One closed section for each lap. The lower lip casts a narrow shadow
      // across the board below it. Grain follows the plank even during a turn.
      var points = [SCNVector3]()
      var normals = [SCNVector3]()
      var uv = [CGPoint]()
      var indices = [Int32]()
      let profile: [(Double, Double)] = rail
        ? [(-0.037, 0), (0.017, 0), (0.022, 0.16), (0.013, 0.83), (0.003, 1),
           (-0.051, 1), (-0.055, 0.8), (-0.037, 0)]
        : [(-0.018, 0), (0.012, 0), (0.016, 0.09), (0, 1), (-0.021, 1), (-0.018, 0)]
      let stride = profile.count * 2 - 2
      func point(_ u: Double, _ edge: (Double, Double)) -> SIMD3<Float> {
        let v = h + edge.1 * height
        let radius = (0.29 + max(0, v) * 0.54 + min(0, v) * 0.82 + edge.0) * (1 - 0.96 * u * u)
        return SIMD3<Float>(Float(sign * radius), Float(v + u * u * (0.145 + max(0, -v) * 0.69)), Float(u * 1.37))
      }
      for i in 0...48 {
        let u = Double(i - 24) / 24
        for (a, b) in zip(profile, profile.dropFirst()) {
          let base = Int32(points.count)
          let edge = point(u, b) - point(u, a)
          for end in [a, b] {
            let tangent = point(u + 0.001, end) - point(u - 0.001, end)
            let normal = simd_normalize(simd_cross(edge, tangent)) * Float(sign)
            points.append(SCNVector3(point(u, end)))
            normals.append(SCNVector3(normal))
            uv.append(CGPoint(x: u, y: end.1 + h * 11))
          }
          if i > 0 {
            let rear = base - Int32(stride)
            indices += sign > 0 ? [rear, rear+1, base, base, rear+1, base+1]
              : [rear, base, rear+1, base, base+1, rear+1]
          }
        }
      }
      let mesh = SCNGeometry(
        sources: [.init(vertices: points), .init(normals: normals), .init(textureCoordinates: uv)],
        elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
      let piece = hull.add(0, 0, 0, mesh, tint)
      let surface = piece.geometry!.firstMaterial!
      surface.shaderModifiers = [.surface: """
        #pragma body
        float2 wood = _surface.diffuseTexcoord;
        float weave = wood.y * 35.0 + 2.2*sin(wood.x*9.0+wood.y) + 0.5*sin(wood.x*32.0);
        float pores = sin(weave)*sin(1.41*weave + wood.x*4.0);
        float seam = smoothstep(0.04,0.17,fract(wood.y));
        _surface.diffuse.rgb *= (0.94 + 0.085*pores + 0.052*sin(weave*0.36)) * (0.72+0.28*seam);
        """]
      if tint == "386B89" {
        piece.name = "dyed strake"
        surface.emission.contents = color("123950")
      }
    }
    for i in -7...7 {
      let f = Double(i) / 8
      hull.box(
        0, 0.145 * f * f, 1.37 * f, 0.396 * (1 - 1.07 * f * f), 0.042, 0.173,
        i % 2 == 0 ? "95643E" : "A87A4B")
    }
    for sign in [-1.0, 1] {
      plank(sign, -0.211, 0.184, "4F2E20")
      for (i, tint) in ["492D25", paint, paint, "CA9253"].enumerated() {
        plank(sign, Double(i) * 0.09 - 0.032, i == 3 ? 0.059 : 0.093, tint, rail: i == 3)
      }
      hull.box(0, 0.265, 1.356 * sign, 0.066, 0.39, 0.074, "8F5033")
      for y in [0.214, 0.264] {
        hull.box(0, y, 1.356 * sign, 0.073, 0.024, 0.08, "C79250")
      }
      for i in -6...6 {
        let u = Double(i) / 7
        hull.ball(
          sign * 0.412 * (1 - 0.96 * u * u), 0.206 + u * u * 0.145, u * 1.37, 0.012, 0.012, 0.012,
          "E1B679")
      }
      hull.rowlock(sign, tint: project.bowMark?.tint ?? paint)
    }
    for z in [-0.51, 0.34] { hull.box(0, 0.195, z, z < 0 ? 0.586 : 0.648, 0.066, 0.2, "BA8552") }
    hull.box(0, 0.361, 1.04, 0.241, 0.075, 0.191, "855432")
    hull.skiffLamp()
    if let mark = project.bowMark { hull.bowMark(mark) }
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
    let lift = world.liftedOars
    for side in [-1.0, 1] {
      guard let pivot = childNode(withName: side < 0 ? "port" : "starboard", recursively: false)
      else { continue }
      let pull = (pose?.rowing == true ? 0.57 * sin(phase) * (1 - lift) : 0.12)
      let dip = (pose?.rowing == true ? (0.399 + 0.285 * cos(phase)) * (1 - lift) - 0.14 * lift : 0.09)
      pivot.eulerAngles = SCNVector3(
        0, side * ((1 - open) * 1.57 + open * pull), -side * open * dip)
    }
  }
}
