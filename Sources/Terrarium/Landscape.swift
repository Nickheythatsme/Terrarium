import AppKit
import SceneKit
import Village

func color(_ hex: String) -> NSColor {
  let v = Int(hex, radix: 16)!
  return NSColor(
    srgbRed: Double(v >> 16) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255,
    alpha: 1)
}
typealias Node = SCNNode
extension Node {
  @discardableResult func add(
    _ x: Double, _ y: Double, _ z: Double, _ shape: SCNGeometry? = nil, _ paint: String = "FFFFFF"
  ) -> Node {
    let n = Node(geometry: shape)
    n.position = SCNVector3(x, y, z)
    if let shape {
      let m = SCNMaterial()
      m.diffuse.contents = color(paint)
      m.lightingModel = .lambert
      if paint == "FFD487" { m.emission.contents = color("FFB552") }
      shape.materials = [m]
    }
    addChildNode(n)
    return n
  }
  @discardableResult func box(
    _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double, _ c: String
  ) -> Node {
    add(
      x, y, z,
      SCNBox(
        width: w, height: h, length: d, chamferRadius: min(0.024, w * 0.12, h * 0.12, d * 0.12)), c)
  }
  @discardableResult func ball(
    _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double, _ c: String
  ) -> Node {
    let g = SCNSphere(radius: 1)
    g.segmentCount = 10
    let n = add(x, y, z, g, c)
    n.scale = SCNVector3(w, h, d)
    return n
  }
  func house(_ w: Double, _ roof: String, _ step: Int = 16) {
    let wood = "644034"
    if step == 0 {
      for a in [-1.0, 1] { box(a * w / 2, 0.2, 0.9, 0.06, 0.4, 0.06, wood) }
      return
    }
    box(0, 0.1, 0, w + 0.12, 0.25, 2, "817571")
    for (i, x) in [-w / 2, 0, w / 2].enumerated() where step > i + 1 {
      for z in [-0.9, 0.9] { box(x, 0.95, z, 0.13, 1.7, 0.13, wood) }
      if step >= 5 { box(x, 1.75, 0, 0.12, 0.13, 2, wood) }
    }
    guard step >= 6 else { return }
    for z in [-0.91, 0.91] { box(0, 1.75, z, w + 0.14, 0.14, 0.14, wood) }
    for a in [-1.0, 1] {
      if step >= 7 { box(a * w / 2, 0.94, 0, 0.08, 1.5, 1.8, "EAC698") }
      if step >= 8 { box(a * w / 4, 0.94, 0, w / 2 - 0.09, 1.5, 1.77, "F4D6A2") }
      if step >= 9 {
        for k in 0..<10 {
          let t = Double(k) / 10
          box(a * w / 2, 1.8 + t, 0, 0.11, 0.11, 1.88 * (1 - t), "D6B48E")
        }
      }
      if step >= (a < 0 ? 10 : 11) {
        let side = add(0, 2.23, a * 0.56)
        side.eulerAngles.x = a * 0.78
        side.box(0, 0, 0, w + 0.56, 0.13, 1.72, roof)
        side.tiles(width: w + 0.61, tint: roof)
      }
    }
    if step >= 12 { box(-w * 0.29, 2.5, -0.3, 0.37, 1.28, 0.4, "946153") }
    if step >= 13 {
      box(-0.55, 0.8, 0.93, 0.62, 1.25, 0.1, "425953")
      ball(-0.35, 0.8, 1, 0.05, 0.05, 0.05, "FFD487")
    }
    if step >= 14 {
      box(0.62, 1.05, 0.94, 0.82, 0.86, 0.09, wood)
      for a in [-0.17, 0.17] {
        for b in [-0.17, 0.17] { box(0.62 + a, 1.05 + b, 1, 0.29, 0.3, 0.03, "FFD487") }
      }
    }
    if step >= 15 { box(-0.55, 0.12, 1.12, 0.92, 0.2, 0.4, "A99985") }
    if step == 16 {
      box(0.62, 0.6, 1.1, 1, 0.16, 0.25, wood)
      for i in 0..<8 {
        ball(
          0.21 + Double(i) * 0.115, 0.72, 1.1, 0.085, 0.1, 0.08, i % 3 == 0 ? "DC664D" : "718441")
      }
    }
  }
}
final class Landscape {
  let scene = SCNScene()
  var root: Node { scene.rootNode }
  let camera = Node()
  var skyLight: SCNLight!
  var sunLight: SCNLight!
  var lamps = [SCNLight]()
  var smoke = [Node]()
  var water: SCNMaterial!
  var actors = [Node]()
  var sites = [Node]()
  var stages = [Int]()
  let wheel = Node()
  var seed: UInt64 = 718
  func rand() -> Double {
    seed = seed &* 6_364_136_223_846_793_005 &+ 1
    return Double(seed >> 11) / 9_007_199_254_740_992
  }
  init() {
    scene.background.contents = color("99ADC0")
    scene.fogColor = color("5489A8")
    scene.fogStartDistance = 28
    scene.fogEndDistance = 46
    camera.camera = SCNCamera()
    camera.camera?.usesOrthographicProjection = true
    camera.camera?.orthographicScale = 6.3
    camera.position = SCNVector3(0, 8.3, 25)
    camera.look(at: SCNVector3(0, 0.76, 0))
    root.addChildNode(camera)
    let sky = root.add(0, 0, 0)
    sky.light = SCNLight()
    sky.light?.type = .ambient
    sky.light?.color = color("B9D3FF")
    sky.light?.intensity = 470
    let sun = root.add(-8, 12, 6)
    sun.look(at: SCNVector3Zero)
    sun.light = SCNLight()
    sun.light?.type = .directional
    sun.light?.color = color("FFDFA3")
    sun.light?.intensity = 1050
    sun.light?.castsShadow = true
    sun.light?.orthographicScale = 17
    sun.light?.shadowMapSize = CGSize(width: 2048, height: 2048)
    sun.light?.shadowRadius = 4
    sun.light?.shadowColor = NSColor.black.withAlphaComponent(0.55)
    skyLight = sky.light
    sunLight = sun.light
    root.box(-9.6, -0.52, -10, 26, 1, 22, "829652")
    root.box(16, -0.52, -10, 20.4, 1, 22, "829652")
    root.box(4.6, -0.52, -13, 3, 1, 20, "829652")
    pond()
    bridge()
    root.box(-3, -0.01, 0, 12.6, 0.04, 0.85, "BC9865")
    root.box(7.6, -0.01, 0, 3.6, 0.04, 0.85, "BC9865")
    for i in 0..<22 {
      let x = Double(i) - 11
      if x >= 3 && x <= 6 { continue }
      root.ball(x, -0.36, 0.7 + rand() * 0.45, 1.3, 0.39, 0.65, "839650")
      root.ball(x + 0.4, -0.18, 1.42, 0.3 + rand() * 0.4, rand() * 0.32, 0.36, "777870")
    }
    for i in 0..<20 {
      root.ball(
        rand() * 50 - 25, -1, -10 - rand() * 14, 6 + rand() * 5, 4 + rand() * 7, 5,
        i % 2 == 0 ? "536D53" : "486458")
    }
    for i in 0..<105 {
      let x = rand() * 34 - 17
      let z = abs(x) > 10 ? rand() * 12 - 12 : -8 - rand() * 10
      let tree = root.add(x, 0, z)
      let h = 2 + rand() * 5
      tree.add(0, h / 3, 0, SCNCylinder(radius: h * 0.045, height: h * 0.7), "543C31")
      let leaf = ["34594C", "516F42", "748340", "355849", "56743E"][i % 5]
      for _ in 0..<5 {
        tree.ball(rand() * 1.8 - 0.9, h - rand() * 1.5, rand() - 0.5, 1.35, 1.6, 1.25, leaf)
      }
    }
    for (x, z, w, c) in [
      (-6.2, -2.0, 3.6, "4F6173"), (-2.0, -2.6, 3.1, "A55037"), (2.5, -2.4, 2.7, "647847"),
      (5.6, -3.9, 2.5, "84463C"), (-4.2, -5.8, 3.0, "596572"),
    ] {
      let home = root.add(x, 0, z)
      home.eulerAngles.y = rand() * 0.38 - 0.19
      home.house(w, c)
      let lamp = home.add(0.55, 1, 1.55)
      lamp.light = SCNLight()
      lamp.light?.type = .omni
      lamp.light?.color = color("FF9A42")
      lamp.light?.attenuationStartDistance = 0.4
      lamp.light?.attenuationEndDistance = 3
      lamps.append(lamp.light!)
      for _ in 0..<7 {
        let cloud = home.ball(-w * 0.29, 3, -0.3, 0.1, 0.1, 0.1, "B1BDCB")
        cloud.castsShadow = false
        smoke.append(cloud)
      }
      for _ in 0..<14 {
        home.ball(
          rand() * w - w / 2, 0.03, 1.35 + rand() * 0.46, 0.12, rand() * 0.25, 0.1, "68783A")
      }
      if w > 3 && w < 3.5 {
        home.bakery()
        for j in 0..<9 {
          let stripe = home.box(
            Double(j - 4) * 0.33, 1.6, 1.35, 0.33, 0.08, 0.9, j % 2 == 0 ? "B34528" : "FFE5AA")
          stripe.eulerAngles.x = 0.3
        }
      } else if w < 3 {
        let dormer = home.add(0.42, 2.1, 0.78)
        dormer.box(0, 0, 0, 0.65, 0.65, 0.62, "EDBC80")
        dormer.box(0, 0, 0.32, 0.4, 0.41, 0.04, "FFD487")
        for a in [-1.0, 1] {
          dormer.box(0.22 * a, 0.36, 0, 0.56, 0.1, 0.85, c).eulerAngles.z = -a * 0.58
        }
      }
    }
    plantBank()
    woodland()
    lantern(-4.46, 0.78, 3.3)
    lantern(-2.85, 1.32, -1.13)
    lantern(3.06, 0.65, 0.54)
    for x in [-4.48, -3.52] {
      for z in [1.7, 3.3, 5.1] {
        root.add(x, 0, z, SCNCylinder(radius: 0.099, height: 0.94), "845339")
      }
    }
    wheel.position = SCNVector3(-6.3, 1.13, 1.2)
    root.addChildNode(wheel)
    for z in [-0.3, 0.3] {
      wheel.add(0, 0, z, SCNTorus(ringRadius: 1.19, pipeRadius: 0.075), "643B27").eulerAngles.x =
        Double.pi / 2
    }
    for i in 0..<16 {
      let arm = wheel.add(0, 0, 0)
      arm.eulerAngles.z = Double(i) * Double.pi / 8
      arm.box(0, 1.2, 0, 0.24, 0.1, 0.8, "75432C")
      if i % 2 == 0 { arm.box(0, 0.6, 0, 0.09, 1.2, 0.14, "583621") }
    }
    root.box(-6.3, 1.13, 0, 0.29, 0.29, 3.4, "644535")
    for i in 0..<29 { root.box(-4, 0.06, 0.8 + Double(i) * 0.16, 1.2, 0.14, 0.149, "976642") }
    for _ in 0..<110 {
      let x = rand() * 21 - 10.5
      if x > 3.3 && x < 5.9 { continue }
      root.ball(
        x, 0.06, rand() * 0.43 + 0.56, 0.07, rand() * 0.16, 0.08, rand() < 0.2 ? "F4C660" : "647D39"
      )
    }
    for x in [-10.0, 10] {
      root.ball(x, -0.6, 9, 4.2, 1, 4, "557139")
      for _ in 0..<60 {
        let a = x + rand() * 6 - 3
        let b = rand() * 3 + 6
        root.ball(a, 0.05, b, 0.26, rand() * 0.8, 0.29, rand() < 0.5 ? "335633" : "456745")
        if rand() < 0.24 { root.ball(a, 0.55, b, 0.09, 0.09, 0.09, "E5B58A") }
      }
    }
  }
  func draw(_ world: World) {
    let t = world.time
    let daylight = max(0, min(1, 0.36 - 0.65 * sin(t * Double.pi / 600)))
    skyLight.intensity = 390 + daylight * 330
    skyLight.color = NSColor(
      srgbRed: 0.44 + daylight * 0.32, green: 0.65 + daylight * 0.21, blue: 1, alpha: 1)
    sunLight.intensity = 210 + daylight * 1050
    sunLight.color = NSColor(
      srgbRed: 0.54 + daylight * 0.46, green: 0.65 + daylight * 0.18, blue: 0.95 - daylight * 0.27,
      alpha: 1)
    for l in lamps { l.intensity = 30 + 450 * (1 - daylight) }
    for (i, n) in smoke.enumerated() {
      let f = (t / 6 + Double(i) / 7).truncatingRemainder(dividingBy: 1)
      n.position.y = 3 + f * 2
      n.position.x = -0.87 + f * f * 0.9 + sin(f * 6 + t) * 0.1
      n.opacity = 0.21 * (1 - f)
      n.scale = SCNVector3(0.1 + f * 0.3, 0.2 + f * 0.3, 0.16)
    }
    water.setValue(Float(t), forKey: "phase")
    water.setValue(Float(daylight), forKey: "sun")
    wheel.eulerAngles.z = t * 0.17
    for (i, p) in world.people.enumerated() {
      if actors.count <= i {
        let n = root.add(0, 0, 0)
        n.box(-0.08, 0.14, 0, 0.12, 0.28, 0.13, "493126")
        n.box(0.08, 0.14, 0, 0.12, 0.28, 0.13, "493126")
        n.add(0, 0.4, 0, SCNCone(topRadius: 0.15, bottomRadius: 0.21, height: 0.35), p.coat)
        n.ball(0, 0.69, 0, 0.175, 0.18, 0.17, "ECAC78")
        n.ball(0, 0.8, -0.02, 0.21, 0.13, 0.21, p.coat)
        n.add(0, 0.46, 0.29)
        for x in [-0.065, 0.065] { n.ball(x, 0.7, 0.16, 0.017, 0.024, 0.017, "342527") }
        for sign in [-1.0, 1] {
          let arm = n.add(sign * 0.177, 0.51, 0)
          arm.ball(0, -0.1, 0, 0.061, 0.14, 0.066, p.coat)
          arm.ball(0, -0.215, 0, 0.054, 0.065, 0.055, "ECAC78")
        }
        let fishing = n.add(0.17, 0.44, 0.16)
        fishing.box(0, 0.46, 0.72, 0.026, 0.026, 1.73, "AC7544").eulerAngles.x = -0.57
        fishing.box(0, 0.35, 1.44, 0.009, 1.17, 0.009, "DDD3B4")
        fishing.ball(0, -0.23, 1.44, 0.06, 0.085, 0.06, "ED6534")
        if p.job == "fishing" || p.job == "gardening" {
          n.ball(0, 0.794, 0.02, 0.275, 0.033, 0.263, "D7AE66")
        }
        actors.append(n)
      }
      let n = actors[i]
      let a = p.position
      let b = p.destination
      let walking = a.distance(b) > 0.001
      let stride = walking ? sin(world.time * 9) : 0
      let rise = abs(a.z) < 0.5 ? 1.04 * sqrt(max(0, 1 - pow((a.x - 4.6) / 1.51, 2))) : 0
      n.position = SCNVector3(a.x, abs(stride) * 0.045 + rise, a.z)
      n.eulerAngles.y = walking ? atan2(b.x - a.x, b.z - a.z) : 0
      n.childNodes[0].eulerAngles.x = stride * 0.6
      n.childNodes[1].eulerAngles.x = -stride * 0.6
      let load = n.childNodes[5]
      if let material = p.load, p.carrying && load.name != material {
        load.childNodes.forEach { $0.removeFromParentNode() }
        load.cargo(material)
        load.name = material
      }
      load.isHidden = !p.carrying
      let fishing = !walking && p.activity == "fishing"
      n.childNodes[10].isHidden = !fishing
      for j in 0...1 {
        n.childNodes[8 + j].eulerAngles.x =
          p.carrying || fishing ? -1.23 : (j == 0 ? stride : -stride) * 0.48
      }
      if fishing { n.eulerAngles.y = 0.88 }
      if !walking { n.childNodes[3].eulerAngles.y = sin(t * 0.74 + Double(i)) * 0.25 }
    }
    for (i, b) in world.projects.enumerated() {
      if sites.count <= i {
        sites.append(root.add(b.site.x, 0, b.site.z))
        stages.append(-1)
      }
      let detail = b.changes?.count ?? 0
      let signature = b.pieces + detail + 32 * (b.deliveries?.count ?? 0)
      if stages[i] != signature {
        sites[i].childNodes.forEach { $0.removeFromParentNode() }
        if b.isBoathouse {
          sites[i].boatHouse(b)
        } else {
          sites[i].house(b.width, b.roof, b.pieces)
        }
        for (k, d) in (b.deliveries ?? []).filter({ $0.slot >= b.pieces }).enumerated() {
          sites[i].add(-0.7, 0.25 + Double(k) * 0.2, 0.65).cargo(d.material)
        }
        let site = sites[i]
        site.personalize(b)
        if detail >= 1 { site.box(-1.03, 1.32, 1.06, 0.15, 0.24, 0.16, "FFD487") }
        if detail >= 2 {
          for j in 0..<17 {
            site.ball(
              b.width / 2 + sin(Double(j)) * 0.11, Double(j) * 0.1, 1, 0.14, 0.12, 0.1,
              j % 4 == 0 ? "DA6C79" : "679458")
          }
        }
        if detail >= 3 {
          site.box(0.71, 0.26, 1.49, 0.96, 0.07, 0.29, "BC8052")
          for x in [0.32, 1.1] { site.box(x, 0.12, 1.49, 0.08, 0.25, 0.18, "8A532F") }
        }
        if detail >= 4 {
          for j in 0..<13 {
            site.ball(
              Double(j) * 0.19 - 1.14, 1.74 - 0.15 * sin(Double(j) * 0.26), 1.35, 0.044, 0.052,
              0.05, "FFD487")
          }
        }
        stages[i] = signature
      }
      if b.isBoathouse, let boat = sites[i].childNode(withName: "skiff", recursively: false) {
        boat.position.y = -0.065 + 0.024 * sin(t * 1.77)
        boat.eulerAngles.z = 0.044 * sin(t * 1.4)
      }
    }
  }
}
