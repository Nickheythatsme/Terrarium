import SceneKit
import Village

extension Node {
  func crust(_ kind: Bread) {
    let golden = "D67C24"
    func bun(
      _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double, _ tint: String
    ) -> Node {
      let part = ball(x, y, z, w, h, d, tint)
      let material = part.geometry!.firstMaterial!
      material.emission.contents = color(tint).blended(withFraction: 0.17, of: .black)
      if w > 0.02 {
        (part.geometry as? SCNSphere)?.segmentCount = 18
        // Follow the bread onto the lunch table. Wrap the crust pattern in
        // longitude so neither the flour nor the tiny oven blisters slide.
        material.shaderModifiers = [
          .fragment: """
          #pragma body
          float2 uv = _surface.diffuseTexcoord;
          float angle = uv.x * 6.2831853;
          float3 shell = float3(cos(angle),sin(angle),0)*sin(uv.y*3.141593);
          shell.z = cos(uv.y*3.141593);
          float2 grain = shell.xz + shell.y * float2(0.72,-0.38);
          float fleck = fract(sin(dot(floor(shell*38.0),float3(18.13,69.3,38.1)))*7281.43);
          float toast = sin(grain.x*17.0+2.1*sin(13.0*grain.y))*cos(22.0*grain.y+grain.x*6.0);
          float flour = smoothstep(0.48,1.21,toast+fleck*0.53)*smoothstep(0.1,0.68,shell.z);
          float3 crust = _output.color.rgb * (0.47+0.36*fleck+0.11*toast);
          crust *= 0.4+0.6*smoothstep(-0.64,0.38,shell.z);
          _output.color.rgb = mix(crust,float3(1.0,0.79,0.52),0.61*flour);
          """
        ]
      }
      return part
    }
    switch kind {
    case .braid:
      for i in 0..<5 {
        let s = i % 2 == 0 ? 1.0 : -1.0
        bun(
          Double(i - 2) * 0.047, 0.065, s * 0.021, 0.06, 0.076, 0.092,
          i % 2 == 0 ? "E29739" : "C76B23"
        ).eulerAngles.z = s * 0.45
      }
    case .roll:
      _ = bun(0, 0.074, 0, 0.134, 0.098, 0.12, "E49132")
      for i in 0...15 {
        let a = Double(i) * 2.4
        let f = Double(i) / 18
        bun(
          cos(a) * 0.097 * f, 0.078 + 0.093 * cos(f), sin(a) * 0.09 * f, 0.009, 0.006, 0.006,
          "734427"
        ).eulerAngles.y = a
      }
    case .oat, .sour:
      let sour = kind == .sour
      let h = sour ? 0.113 : 0.089
      _ = bun(0, h * 0.81, 0, 0.166, h, 0.128, sour ? "B96327" : golden)
      for i in -1...1 {
        let x = Double(i) * 0.076
        let cut = bun(x, h * (1.553 - Double(abs(i)) * 0.124), 0.074, 0.011, 0.024, 0.072, "DEA662")
        cut.eulerAngles = SCNVector3(0.596, sour ? 0.42 : -0.27, -x * 3.3)
        cut.geometry?.firstMaterial?.emission.contents = color("955020")
      }
    }
  }
}

final class BakeShop {
  weak var home: Node?
  let shelf = Node()
  let jar = Node()
  private var places = [Node]()
  private var steam = [Node]()
  private var previous = [Loaf?]()
  private let models: [Bread: Node]
  init() {
    models = Dictionary(
      uniqueKeysWithValues: Bread.allCases.map { kind in
        let n = Node()
        n.crust(kind)
        return (kind, n.flattenedClone())
      })
    for i in 0..<Bakehouse.capacity {
      let x = 0.59 + Double(i % 4) * 0.357 - 0.536
      let y = [0.693, 0.997, 1.30][i / 4]
      let slot = shelf.add(x, y, 1.477 + 0.016 * sin(Double(i) * 5.8))
      slot.eulerAngles.y = 0.21 * sin(Double(i) * 2.15)
      places.append(slot)
      let wisp = shelf.add(x, y + 0.16, slot.position.z + 0.146)
      for _ in 0..<4 { wisp.haze(0, 0, 0, 0.146, "FFEAC8", 0.15) }
      wisp.isHidden = true
      steam.append(wisp)
    }
    shelf.addChildNode(jar)
    jar.position = SCNVector3(-0.159, 0.805, 1.851)
    jar.add(0, -0.024, 0, SCNCylinder(radius: 0.093, height: 0.19), "B0744A")
    jar.ball(0, 0.07, 0, 0.106, 0.043, 0.102, "FFE1AD")
    jar.add(0, 0.044, 0, SCNTorus(ringRadius: 0.095, pipeRadius: 0.012), "93432C")
    jar.box(0, -0.024, 0.093, 0.094, 0.068, 0.009, "F8DAA1")
    // A stamped ear of wheat on the starter jar.
    let seal = jar.add(0, -0.024, 0.10)
    seal.box(0, -0.009, 0, 0.004, 0.041, 0.003, "83432B")
    for row in 0..<3 {
      for sign in [-1.0, 1] {
        seal.ball(0.008 * sign, Double(row) * 0.012 - 0.01, 0, 0.005, 0.011, 0.003, "83432B")
          .eulerAngles.z = -sign * 0.7
      }
    }
    shelf.box(-0.156, 0.66, 1.773, 0.267, 0.047, 0.433, "804B28")
    // The oven shines through the gaps left when a loaf is taken.
    let lining = shelf.box(0.59, 1.14, 1.294, 1.44, 0.96, 0.046, "964629")
    lining.geometry?.firstMaterial?.emission.contents = color("CE6423")
    lining.geometry?.firstMaterial?.hearthGlass()
    for x in [0.052, 0.58, 1.079] {
      shelf.haze(x, 1.094, 1.326, 1.215, "FFB340", 0.49)
    }
    shelf.haze(0.746, 1.117, 1.749, 1.682, "FFB444", 0.16)
    stoneApron()
    awning()
    flowerPot()
    shelf.box(0.59, 1.596, 1.469, 1.568, 0.074, 0.254, "7C4426")
    for x in [0.237, 0.95] {
      shelf.box(x, 1.068, 1.223, 0.026, 0.954, 0.064, "784327")
    }
  }

  private func stoneApron() {
    // A short stone skirt protects the limewash from splash beside the step.
    let base = Node()
    let stone = ["A88360", "93765B", "BE9A70", "CEA57B"].map { tint in
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.48, of: .black)
      m.granite()
      return m
    }
    for row in 0..<3 {
      let split = [0.32, 0.16, 0.28][row]
      for i in 0...1 {
        let width = i == 0 ? split : 0.51 - split
        let x = i == 0 ? -1.498 + width / 2 : -0.988 - width / 2
        let brick = base.box(
          x, 0.15 + Double(row) * 0.122, 1.033, width - 0.006, 0.12, 0.089, "AC8968")
        brick.geometry?.firstMaterial = stone[row + i]
        brick.eulerAngles.z = 0.022 * sin(Double(5 * row + i))
      }
    }
    // A lighter threshold catches the lantern light above two uneven steps.
    for (x, y, z, w, h, tint) in [
      (-0.815, 0.089, 1.32, 0.38, 0.13, 1),
      (-0.363, 0.089, 1.33, 0.51, 0.13, 0),
      (-0.552, 0.192, 1.24, 0.909, 0.073, 3),
    ] {
      base.box(x, y, z, w, h, 0.22, "AC8968").geometry?.firstMaterial = stone[tint]
    }
    shelf.addChildNode(base.flattenedClone())
  }

  private func awning() {
    // Stitched panels drape from the lintel, turn around the front rail
    // and hang in shallow scallops. Share materials across all eight panels.
    let columns = 10
    let stride = columns + 1
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var faces = [[Int32]](repeating: [], count: 3)
    for panel in 0..<8 {
      for row in 0...14 {
        for col in 0...columns {
          let u = Double(col) / Double(columns)
          let x = (Double(panel) + u - 4) * 0.221
          let fold = sin(.pi * u)
          let sag = 0.022 * (1 - x * x)
          let y: Double, z: Double, pitch: Double, tilt: Double
          if row <= 8 {
            let v = Double(row) / 8
            // Canvas is taut at each end and fuller between the seams.
            let depth = 0.047 - 0.016 * fold
            y = 2.017 - (0.193 + sag) * v - depth * sin(.pi * v)
            z = 1.435 + 0.621 * v
            pitch = atan((0.193 + sag + .pi * depth * cos(.pi * v)) / 0.621)
            tilt = -0.225 * sin(.pi * v) * cos(.pi * u)
          } else {
            pitch = min(.pi / 2, Double(row - 8) * .pi / 8)
            let drop = max(0, Double(row - 12))
            let hem = 0.072 + 0.062 * sqrt(max(0, 1 - pow(2 * u - 1, 2)))
            y = 1.824 - sag - 0.036 * (1 - cos(pitch))
              - (drop > 0 ? hem - (2 - drop) * 0.012 : 0)
            z = 2.056 + 0.036 * sin(pitch) + drop * 0.007 * fold
            tilt = -drop * 0.1 * cos(.pi * u)
          }
          let scale = 1 / sqrt(1 + tilt * tilt)
          normals.append(SCNVector3(tilt * scale, cos(pitch) * scale, sin(pitch) * scale))
          points.append(SCNVector3(x, y, z))
          if col > 0 && row > 0 {
            let a = Int32(points.count - stride - 2)
            let b = a + Int32(stride)
            faces[row == 14 ? 2 : panel % 2] += [a, b, a + 1, a + 1, b, b + 1]
          }
        }
      }
    }
    let cloth = SCNGeometry(
      sources: [SCNGeometrySource(vertices: points), SCNGeometrySource(normals: normals)],
      elements: faces.map { SCNGeometryElement(indices: $0, primitiveType: .triangles) })
    cloth.materials = [("F3D5A3", "A07954"), ("B65C35", "833E20"), ("E8AC68", "955A30")].map {
      let m = SCNMaterial()
      m.diffuse.contents = color($0.0)
      m.emission.contents = color($0.1)
      m.isDoubleSided = true
      m.lightingModel = .lambert
      return m
    }
    let canvas = shelf.add(0.59, 0, 0)
    canvas.addChildNode(Node(geometry: cloth))
    for side in [-1.0, 1.0] {
      canvas.box(side * 0.76, 1.667, 1.863, 0.034, 0.034, 0.498, "563724").eulerAngles.x = -0.47
      canvas.ball(side * 0.895, 1.782, 2.048, 0.044, 0.044, 0.044, "C28343")
    }
  }

  private func flowerPot() {
    let pot = shelf.add(1.535, 0, 1.479)
    pot.add(0, 0.143, 0, SCNCone(topRadius: 0.197, bottomRadius: 0.128, height: 0.296), "B45E3B")
    pot.add(0, 0.275, 0, SCNTorus(ringRadius: 0.198, pipeRadius: 0.026), "CA784F")
    for i in 0..<18 {
      let a = Double(i) * 2.4
      let x = 0.173 * cos(a)
      let z = 0.161 * sin(a)
      pot.ball(x, 0.334, z, 0.073, 0.124, 0.066, i % 2 == 0 ? "729044" : "516636").eulerAngles.z =
        -cos(a)
      pot.ball(
        x * 1.17, 0.447 + 0.055 * cos(a * 3), z, 0.045, 0.051, 0.048,
        i % 3 == 0 ? "FFDF8C" : "FFF2DA")
    }
  }

  func slot(of node: Node) -> Int? {
    places.firstIndex { $0 === node }
  }

  func loafCentre(_ i: Int) -> SCNVector3 {
    places[i].convertPosition(SCNVector3(0, 0.08, 0), to: nil)
  }

  func checkDisplay(_ shop: Bakehouse, time: Double) {
    precondition(jar.isHidden == shop.starters.isEmpty)
    for (i, slot) in places.enumerated() {
      precondition(steam[i].isHidden == ((shop.shelves[i]?.steam(at: time) ?? 0) == 0))
      precondition(slot.childNodes.first?.name == shop.shelves[i]?.kind.rawValue)
      if shop.shelves[i] != nil { precondition(slot.boundingSphere.radius > 0.06) }
    }
  }
  func update(_ world: World) {
    guard let shop = world.bakery else { return }
    jar.isHidden = shop.starters.isEmpty
    let t = world.time
    for (i, plume) in steam.enumerated() {
      let warmth = shop.shelves[i]?.steam(at: t) ?? 0
      plume.isHidden = warmth == 0
      guard warmth > 0 else { continue }
      for (index, puff) in plume.childNodes.enumerated() {
        let u = (t * 0.63 + Double(index) / 4 + Double(i) * 0.17).truncatingRemainder(dividingBy: 1)
        let curl = sin(u * 6 + t + Double(i)) * 0.053 * u
        puff.position = SCNVector3(curl, u * 0.24, 0)
        puff.scale = SCNVector3(0.47 + u, 0.87 + u, 1)
        puff.opacity = 0.38 * (1 - u) * warmth
      }
    }
    guard previous != shop.shelves else { return }
    for i in places.indices where !previous.indices.contains(i) || previous[i] != shop.shelves[i] {
      let slot = places[i]
      slot.childNodes.forEach { $0.removeFromParentNode() }
      if let loaf = shop.shelves[i], let model = models[loaf.kind] {
        let fresh = model.clone()
        fresh.name = loaf.kind.rawValue
        slot.addChildNode(fresh)
      }
    }
    previous = shop.shelves
  }
}
