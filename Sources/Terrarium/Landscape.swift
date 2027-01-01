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
      if ["34594C", "516F42", "748340", "355849", "56743E", "366150", "355541", "374B37"].contains(
        paint)
      {
        m.name = "canopy" + paint
      }
      m.lightingModel = .lambert
      if shape is SCNBox && paint != "FFD487" { m.grain() }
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
  let harvest = HarvestScene()
  let seasons = Seasons()
  var root: Node { scene.rootNode }
  let camera = Node()
  var skyLight: SCNLight!
  var sunLight: SCNLight!
  var lamps = [SCNLight]()
  var leaves = [SCNMaterial]()
  var waves = [Node](), spray = [Node](), fireflies = [Node]()
  var smoke = [Node]()
  var water: SCNMaterial!
  let reflection = Reflection()
  var aspect = 16.0 / 9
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
    scene.fogColor = color("537CA6")
    scene.fogStartDistance = 29
    scene.fogEndDistance = 45
    camera.camera = SCNCamera()
    camera.camera?.fieldOfView = 25.4
    camera.camera?.wantsHDR = true
    camera.camera?.wantsExposureAdaptation = false
    camera.camera?.bloomIntensity = 1.3
    camera.camera?.bloomThreshold = 0.61
    camera.camera?.bloomBlurRadius = 14
    camera.camera?.screenSpaceAmbientOcclusionIntensity = 2.2
    camera.camera?.screenSpaceAmbientOcclusionRadius = 0.44
    camera.camera?.screenSpaceAmbientOcclusionBias = 0.012
    camera.camera?.zNear = 1
    camera.camera?.zFar = 85
    camera.position = SCNVector3(0, 7.15, 24)
    camera.look(at: SCNVector3(0, 0.36, 0))
    root.addChildNode(camera)
    let sky = root.add(0, 0, 0)
    sky.light = SCNLight()
    sky.light?.type = .ambient
    sky.light?.color = color("B9D3FF")
    sky.light?.intensity = 470
    let sun = root.add(-9, 13, 4)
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
    let earth = Node(geometry: Ground.surface())
    earth.categoryBitMask = 2
    root.addChildNode(earth)
    root.box(0, -1.13, -16, 64, 1, 12, "495C34").categoryBitMask = 2
    pond()
    bridge()
    banks()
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
      (-7.58, -1.72, 3.4, "4F6173"), (-0.88, -2.24, 3.1, "A55037"), (2.65, -2.85, 2.34, "647847"),
      (5.7, -4.5, 2.04, "84463C"), (-3.6, -6.28, 2.58, "596572"),
    ] {
      let home = root.add(x, Ground.height(x, z) - 0.035, z)
      home.eulerAngles.y = rand() * 0.38 - 0.19
      if x < -6 { home.eulerAngles.y = 0.35 }
      if z < -5 { home.scale.y = 1.14 }
      if x > 2 { home.scale.y = x > 5 ? 0.76 : 0.9 }
      if w == 3.1 { home.scale.y = 1.06 }
      home.house(w, c)
      home.box(0, -0.21, 0, w, 0.54, 1.95, "787368")
      let lamp = home.add(0.55, 1, 1.55)
      lamp.light = SCNLight()
      lamp.light?.type = .omni
      lamp.light?.color = color("FF9A42")
      lamp.light?.attenuationStartDistance = 0.62
      lamp.light?.attenuationEndDistance = 3.35
      lamps.append(lamp.light!)
      home.frontage(w, w == 3.1)
      let vent = home.add(-w * 0.29, 3.24, -0.3)
      for _ in 0..<14 {
        let cloud = vent.haze(0, 0, 0, 1, "CCDAEB", 0.16)
        cloud.castsShadow = false
        smoke.append(cloud)
      }
      for _ in 0..<14 {
        home.ball(
          rand() * w - w / 2, 0.03, 1.35 + rand() * 0.46, 0.12, rand() * 0.25, 0.1, "68783A")
      }
      if w == 3.1 {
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
    lantern(-4.46, 0.60, 3.3)
    root.box(-2.85, 0.75, -1.13, 0.08, 1.6, 0.08, "694331")
    lantern(-2.85, 1.32, -1.05)
    lantern(3.06, 0.65, 0.54)
    for x in [-4.48, -3.52] {
      for z in [1.7, 3.3, 5.1] {
        root.add(x, 0, z, SCNCylinder(radius: 0.099, height: 0.94), "845339")
      }
    }

    let axle = root.add(-6.3, 1.13, 1.2)
    axle.eulerAngles.y = -0.48
    wheel.position = SCNVector3Zero
    axle.addChildNode(wheel)
    for z in [0.40, 0.49] {
      wheel.add(0, 0, z, SCNCylinder(radius: z < 0.45 ? 0.24 : 0.14, height: 0.12), "966541")
        .eulerAngles.x = Double.pi / 2
    }
    for z in [-0.3, 0.3] {
      wheel.add(0, 0, z, SCNTorus(ringRadius: 1.19, pipeRadius: 0.075), "643B27").eulerAngles.x =
        Double.pi / 2
    }
    for i in 0..<16 {
      let arm = wheel.add(0, 0, 0)
      arm.eulerAngles.z = Double(i) * Double.pi / 8
      arm.box(0, 1.2, 0, 0.28, 0.14, 0.78, "9E6846")
      arm.box(0, 1.15, 0.341, 0.45, 0.13, 0.085, "805031")
      arm.ball(0, 1.16, 0.4, 0.035, 0.035, 0.034, "D6B086")
      if i % 2 == 0 { arm.box(0, 0.6, 0.28, 0.14, 1.2, 0.14, "976746") }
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
    foliage()
    root.addChildNode(harvest.node)
    root.addChildNode(seasons.fall)
    millrace()
  }
  func draw(_ world: World) {
    let t = world.time
    harvest.update(world)
    for m in leaves { m.setValue(Float(t), forKey: "breeze") }
    let daylight = max(0, min(1, 0.36 - 0.65 * sin(t * Double.pi / 600)))
    skyLight.intensity = 350 + daylight * 280
    skyLight.color = NSColor(
      srgbRed: 0.44 + daylight * 0.32, green: 0.65 + daylight * 0.21, blue: 1, alpha: 1)
    sunLight.intensity = 520 + daylight * 800
    sunLight.color = NSColor(
      srgbRed: 0.54 + daylight * 0.46, green: 0.65 + daylight * 0.18, blue: 0.95 - daylight * 0.27,
      alpha: 1)
    for l in lamps { l.intensity = 80 + 1400 * (1 - daylight) }
    for (i, n) in smoke.enumerated() {
      let stack = Double(i / 14)
      let f = (t / 6 + Double(i % 14) / 14 + stack * 0.13).truncatingRemainder(dividingBy: 1)
      n.position.y = 1.85 * f
      n.position.x = f * f * 0.76 + sin(f * 9 + t * 0.56 + stack) * 0.14 * sqrt(f)
      n.opacity = (0.067 + 0.019 * sin(f * 7 + t)) * (1 - f)
      n.scale = SCNVector3(0.26 + f * 0.83, 0.49 + f * 0.78, 1)
    }
    water.setValue(Float(t), forKey: "phase")
    water.setValue(Float(daylight), forKey: "sun")
    wheel.eulerAngles.z = -t * 0.17
    animatePond(t, world.season == .winter ? 1 : daylight)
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
        fishing.box(0, 0.15, 1.44, 0.014, 1.55, 0.014, "DDD3B4")
        fishing.ball(0, -0.62, 1.44, 0.06, 0.085, 0.06, "ED6534")
        fishing.add(0, -0.65, 1.44, SCNTorus(ringRadius: 0.5, pipeRadius: 0.011), "ABC8D6")
        if p.job == "fishing" || p.job == "gardening" {
          n.ball(0, 0.794, 0.02, 0.275, 0.033, 0.263, "D7AE66")
        }
        actors.append(n)
      }
      let n = actors[i]
      let a = p.position
      let b = p.nextStep
      let walking = a.distance(b) > 0.001
      let stride = walking ? sin(world.time * 9) : 0
      let lane = a.z + Ground.lane(a.x) * max(0, 1 - abs(a.z))
      let crossing = abs(a.x - 4.6) < 1.5 && abs(a.z) < 0.5
      let rise =
        crossing
        ? max(0, 1.12 * sqrt(max(0, 1 - pow((a.x - 4.6) / 1.51, 2))) - 0.06)
        : (a.z > 0.92 ? 0.135 : Ground.height(a.x, lane))
      n.position = SCNVector3(a.x, abs(stride) * 0.045 + rise, lane)
      n.eulerAngles.y = walking ? atan2(b.x - a.x, b.z - a.z) : 0
      n.childNodes[0].eulerAngles.x = stride * 0.6
      n.childNodes[1].eulerAngles.x = -stride * 0.6
      if p.activity == "joining the table" || p.activity == "eating pie" {
        if !walking { n.eulerAngles.y = -0.53 * (a.x + 0.9) }
      }
      let load = n.childNodes[5]
      let cargo = p.basket == nil ? p.load : "apples"
      if let material = cargo, load.name != material {
        load.childNodes.forEach { $0.removeFromParentNode() }
        load.cargo(material)
        load.name = material
      }
      load.isHidden = !p.carrying && p.basket == nil
      let fishing = !walking && p.activity == "fishing"
      n.childNodes[10].isHidden = !fishing
      for j in 0...1 {
        n.childNodes[8 + j].eulerAngles.x =
          p.carrying || p.basket != nil || fishing ? -1.23 : (j == 0 ? stride : -stride) * 0.48
      }
      if !walking
        && ["picking apples", "planting a tree", "watering the orchard", "grafting a tree"]
          .contains(p.activity)
      {
        n.eulerAngles.y = 1.35
        n.eulerAngles.x = 0.29 + 0.21 * sin(t * 2)
        n.childNodes[8].eulerAngles.x = -1.42 + 0.57 * sin(t * 3)
        n.childNodes[9].eulerAngles.x = -1.57 - 0.33 * sin(t * 3)
      } else {
        n.eulerAngles.x = 0
      }
      if fishing {
        n.eulerAngles.y = 0.88
        n.position.y -= 0.135
        for leg in n.childNodes.prefix(2) {
          leg.eulerAngles.x = -1.26
          leg.position.z = 0.13
          leg.position.y = 0.21
        }
        let rod = n.childNodes[10]
        let ripple = 0.18 + (t * 0.36).truncatingRemainder(dividingBy: 1)
        rod.childNodes[2].position.y = -0.62 + sin(t * 3) * 0.032
        rod.childNodes[3].scale = SCNVector3(ripple, 1, ripple)
        rod.childNodes[3].opacity = 1.18 - ripple
      } else {
        for leg in n.childNodes.prefix(2) {
          leg.position.y = 0.14
          leg.position.z = 0
        }
      }
      if !walking { n.childNodes[3].eulerAngles.y = sin(t * 0.74 + Double(i)) * 0.25 }
    }
    for (i, b) in world.projects.enumerated() {
      if sites.count <= i {
        sites.append(
          root.add(b.site.x, b.isBoathouse ? 0 : Ground.height(b.site.x, b.site.z) - 0.03, b.site.z)
        )
        if b.name == "Honeysuckle Lodge" { sites[i].scale.y = 1.21 }
        if b.name == "Lantern Workshop" { sites[i].scale.y = 1.16 }
        if b.name == "Orchard Cottage" {
          sites[i].scale = SCNVector3(0.79, 0.81, 0.84)
          sites[i].eulerAngles.y = 0.12
        }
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
          if b.pieces >= 14 { sites[i].frontage(b.width, false) }
          if b.pieces > 0 { sites[i].box(0, -0.42, 0, b.width, 0.89, 2, "817571") }
          if b.pieces >= 12 && (b.name == "Honeysuckle Lodge" || b.name == "Lantern Workshop") {
            sites[i].loft(b.roof, wide: b.name == "Honeysuckle Lodge", glazed: b.pieces >= 14)
          }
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
    seasons.update(scene, world: world, stages: stages)
    reflection.refresh(scene: scene, time: t, stages: stages, aspect: aspect)
  }
}
