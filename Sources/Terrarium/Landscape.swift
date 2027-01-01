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
  func house(
    _ w: Double, _ roof: String, _ step: Int = 16, style: Design.Roof? = nil,
    craft: Design.Eaves? = nil, front: FrontPlan? = nil, hearth: Hearth? = nil, assembling: Bool = false
  ) {
    // The moving batch and the fixed frame share one architectural grammar.
    func includes(_ stage: Int) -> Bool { assembling ? step == stage : step >= stage }
    let wood = "644034"
    if step == 0 {
      for a in [-1.0, 1] { box(a * w / 2, 0.2, 0.9, 0.06, 0.4, 0.06, wood) }
      return
    }
    if includes(1) {
      box(0, 0.1, 0, w + 0.12, 0.25, 2, "817571")
      footings(width: w, roof: roof)
    }
    for (i, x) in [-w / 2, 0, w / 2].enumerated() where step > i + 1 {
      if includes(i + 2) {
        for z in [-0.9, 0.9] { box(x, 0.95, z, 0.13, 1.7, 0.13, wood) }
      }
      if includes(5) { box(x, 1.75, 0, 0.12, 0.13, 2, wood) }
    }
    guard step >= 6 else { return }
    if includes(6) {
      for z in [-0.91, 0.91] { box(0, 1.75, z, w + 0.14, 0.14, 0.14, wood) }
    }
    for a in [-1.0, 1] {
      if includes(7) {
        let plaster = box(a * w / 2, 0.94, 0, 0.08, 1.5, 1.8, "EAC698")
        plaster.geometry?.firstMaterial?.limewash()
        plaster.geometry?.firstMaterial?.emission.contents = color("554032")
        shadeEndWall(plaster, glazed: step >= 14)
      }
      if includes(8) { box(a * w / 4, 0.94, 0, w / 2 - 0.09, 1.5, 1.77, "F4D6A2") }
      if includes(a < 0 ? 10 : 11) {
        let side = add(0, 2.23, a * 0.56)
        side.eulerAngles.x = 0.78
        if a < 0 { side.eulerAngles.y = .pi }
        if preview {
          let foot = side.convertPosition(SCNVector3(0, 0, 0.86), to: self)
          let top = side.convertPosition(SCNVector3(0, 0, -0.86), to: self)
          precondition(foot.y < top.y && foot.z * a > 1.0 && abs(top.z) < 0.07)
        }
        side.box(0, 0, 0, w + 0.56, 0.13, 1.72, "513A30")
        side.tiles(width: w + 0.61, tint: roof, style: style, courses: assembling)
      }
    }
    if includes(9) { gableEnds(width: w, roof: roof) }
    if includes(11) { ridge(w + 0.64, 2.894, roof) }
    if includes(12) {
      if let hearth, !hearth.inherited { craftedChimney(-w * 0.29, hearth) }
      else {
        chimney(-w * 0.29)
        if hearth != nil {
          childNode(withName: "Chimney", recursively: false)?.add(0, 1.193, 0).name = "Flue"
        }
      }
    }
    if let front {
      for glass in [false, true] where includes(glass ? 14 : 13) {
        let door = add(-0.55, 0, 0.883)
        door.name = glass ? "Door glazing" : "Door joinery"
        door.entryDoor(front, glass: glass)
        let light = add(0.59, 1.054, 0.883)
        light.name = glass ? "Window glazing" : "Window joinery"
        light.frontWindow(front, glass: glass)
        if glass {
          light.haze(0, 0, 0.33, 1.85, "FF942E", 0.16)
          door.haze(0, 1.14, 0.23, 1.15, "FFAB42", 0.10)
        }
      }
    } else if includes(13) {
      box(-0.55, 0.8, 0.93, 0.62, 1.25, 0.1, "425953")
      ball(-0.35, 0.8, 1, 0.05, 0.05, 0.05, "FFD487")
    }
    if includes(14) {
      for side in [-1.0, 1] {
        let window = Casement(roof: roof, craft: craft, side: side)
        window.eulerAngles.y = side * .pi / 2
        window.position = SCNVector3(side * (w / 2 + 0.04), 1.054, 0)
        addChildNode(window)
      }
      if front == nil {
        box(0.62, 1.05, 0.94, 0.82, 0.86, 0.09, wood)
        for a in [-0.17, 0.17] {
          for b in [-0.17, 0.17] { box(0.62 + a, 1.05 + b, 1, 0.29, 0.3, 0.03, "FFD487") }
        }
      }
    }
    if includes(15) { box(-0.55, 0.12, 1.12, 0.92, 0.2, 0.4, "A99985") }
    if step == 16 {
      if craft == .flowering || (craft == nil && roof == "516B80") { windowGarden(width: w) }
      sillGarden(width: w, roof: roof)
      if let front {
        childNode(withName: "Sill garden", recursively: false)?.position =
          SCNVector3(0.59, 0.56, front.window == .oriel ? 1.20 : 1.1)
      }
    }
  }
}
final class Landscape {
  private var windowBoxes = [Int: Node]()
  private var casements = [Int: [Casement]]()
  let coppiceScene = CoppiceScene()
  let lilies = Lilies()
  let ducks = [Mallard(drake: true), Mallard(drake: false)]
  let scene = SCNScene()
  var houseFrames = Array(repeating: matrix_identity_float4x4, count: (Ground.plots + 1) / 2)
  let earth = Node(geometry: Ground.surface())
  let apiary = Apiary()
  let harvest = HarvestScene()
  let workshop = Workshop()
  let seasons = Seasons()
  var root: Node { scene.rootNode }
  var foregroundBranches = Node()
  let willowSpray = Node()
  let westRail = Node()
  let camera = Node()
  var skyLight: SCNLight!
  var sunLight: SCNLight!
  var lamps = [SCNLight]()
  var leaves = [SCNMaterial]()
  var spray = [Node](), fireflies = [Node]()
  var smoke = [Node]()
  private var ovenStack = -1
  var water: SCNMaterial!
  let reflection = Reflection()
  var aspect = 16.0 / 9
  var actors = [Node]()
  var rigs = [Villager]()
  var paving = SCNMaterial()
  var pierDeck = SCNMaterial()
  var navigation = PondNavigation() { didSet { reflection.nextTime = -1 } }
  private var basePose: (eye: SCNVector3, mirror: SCNVector3, angle: CGFloat)?
  private var atWorkshop = false
  var following: Int? { didSet { if following != nil { viewMode = .pond } } }
  enum ViewMode { case pond, harvest, bakery, landing, building, bench, lilies, brook, nest, mill, skiff, mallards }
  var viewMode: ViewMode = .pond {
    didSet {
      navigation.reset()
      netView = false
      rooftop = false
      doorstep = false
      if viewMode != .building { pinnedBuild = nil }
      // At arm’s length the pond-wide occlusion radius darkens whole faces.
      camera.camera?.screenSpaceAmbientOcclusionRadius = (viewMode == .bench || viewMode == .nest || viewMode == .harvest || viewMode == .bakery) ? 0.095 : 0.32
      camera.camera?.screenSpaceAmbientOcclusionIntensity = (viewMode == .bench || viewMode == .nest || viewMode == .harvest || viewMode == .bakery) ? 0.76 : 1.26
    }
  }
  var watchLanding: Bool {
    get { viewMode == .landing }
    set { viewMode = newValue ? .landing : .pond }
  }
  var watchBuild: Bool {
    get { viewMode == .building }
    set { viewMode = newValue ? .building : .pond }
  }
  private var detailView: ViewMode?
  var netView = false {
    didSet {
      navigation.reset()
      trackedBuild = nil
    }
  }
  var rooftop = false {
    didSet {
      navigation.reset()
      trackedBuild = nil
    }
  }
  var doorstep = false {
    didSet {
      if oldValue != doorstep {
        navigation.reset()
        if viewMode == .building {
          camera.camera?.screenSpaceAmbientOcclusionRadius = doorstep ? 0.087 : 0.32
          camera.camera?.screenSpaceAmbientOcclusionIntensity = doorstep ? 0.73 : 1.26
        }
      }
    }
  }
  private var trackedDoorstep = false
  private var framedRose = false
  private var framedGallery = false
  private var framedLift = false
  private var trackedBuild: String?
  var pinnedBuild: Int? { didSet { navigation.reset() } }
  func buildingIndex(in world: World) -> Int? {
    if let pinnedBuild, world.projects.indices.contains(pinnedBuild) { return pinnedBuild }
    return world.projects.indices.last
  }
  private var atLanding = false
  private var tracked: Int?
  private var focus = SCNVector3Zero
  private var trackedAt = 0.0
  var sites = [Node]()
  var hearthSmoke = [Int: HearthSmoke]()
  private var eaves = [Int: EaveWork]()
  var stages = [Int]()
  private var roses = [Int: (phase: Int, node: Node)]()
  var raising: Raising?
  let mist = ValleyMist()
  let swallow = Swallow()
  let darters = Darters()
  var stream: SCNMaterial?
  var spill: SCNMaterial?
  let wheel = Node()
  let millGate = Node()
  let bankFlowers = Node()
  let coveFlowers = Node()
  let roseBlooms = Node()
  private var haven: ReedHaven?
  let winterBank = WinterBank()
  let bakeShop = BakeShop()
  let wheat = Wheat()
  weak var millHome: Node?
  var seed: UInt64 = 718
  func rand() -> Double {
    seed = seed &* 6_364_136_223_846_793_005 &+ 1
    return Double(seed >> 11) / 9_007_199_254_740_992
  }
  init(plantingSeed: UInt64?) {
    scene.background.contents = color("587CA0")
    scene.fogColor = color("41668A")
    scene.fogStartDistance = 29
    scene.fogEndDistance = 45
    camera.camera = SCNCamera()

    camera.camera?.wantsHDR = true
    camera.camera?.wantsExposureAdaptation = false
    camera.camera?.bloomIntensity = 0.87
    camera.camera?.bloomThreshold = 0.61
    camera.camera?.bloomBlurRadius = 14
    camera.camera?.screenSpaceAmbientOcclusionIntensity = 1.26
    camera.camera?.screenSpaceAmbientOcclusionRadius = 0.32
    camera.camera?.screenSpaceAmbientOcclusionBias = 0.012
    camera.camera?.zNear = 1
    camera.camera?.zFar = 85
    framePond()
    root.addChildNode(camera)
    // Bounce from the lamps lets faces read under broad hat brims.
    let bounce = root.add(3, 2, 9)
    bounce.look(at: SCNVector3Zero)
    bounce.light = SCNLight()
    bounce.light?.type = .directional
    bounce.light?.categoryBitMask = 4
    bounce.light?.color = color("FFE0AF")
    bounce.light?.intensity = 340
    let sky = root.add(0, 0, 0)
    sky.light = SCNLight()
    sky.light?.type = .ambient
    sky.light?.color = color("B9D3FF")
    sky.light?.intensity = 470
    let sun = root.add(-8, 11, 8)
    sun.look(at: SCNVector3Zero)
    sun.light = SCNLight()
    sun.light?.type = .directional
    sun.light?.color = color("FFDFA3")
    sun.light?.intensity = 1050
    sun.light?.castsShadow = true
    sun.light?.orthographicScale = 17
    sun.light?.shadowMapSize = CGSize(width: 2048, height: 2048)
    sun.light?.shadowRadius = 4
    sun.light?.shadowColor = NSColor.black.withAlphaComponent(0.45)
    skyLight = sky.light
    sunLight = sun.light
    earth.categoryBitMask = 2
    root.addChildNode(earth)
    root.box(0, -1.13, -16, 64, 1, 12, "495C34").categoryBitMask = 2
    pond()
    bridge()
    var line = Waterline()
    banks(&line)
    // Keep the path, channel, framing trees and building pads art-directed.
    // Scatter the brook stones and the valley woodland from the saved seed.
    let arrangement = seed
    if let plantingSeed { seed = plantingSeed }
    shoreVerge(&line)
    brook(&line)
    marshFlowers(line)
    root.addChildNode(mist.node)
    root.addChildNode(darters.node)
    root.addChildNode(swallow.root)
    seed = arrangement
    ridges()
    var houseIndex = 0
    var roses = Ramblers()
    for (x, z, w, c) in [
      (-8.11, -3.14, 3.4, "4F6173"), (-0.88, -2.24, 3.1, "A55037"), (2.65, -2.85, 2.34, "516B80"),
      (3.36, -5.76, 2.04, "9F5840"), (-3.6, -6.28, 2.58, "596572"),
    ] {
      let home = root.add(x, Ground.height(x, z) - 0.035, z)
      home.eulerAngles.y = rand() * 0.38 - 0.19
      if x < -6 { home.eulerAngles.y = 0.35; home.scale.y = 1.09 }
      if z < -5 { home.scale.y = 1.14 }
      if x > 2 { home.scale = SCNVector3(0.87, 0.85, 0.91) }
      if x > 3 {
        home.eulerAngles.y = -0.43
        home.scale = SCNVector3(0.85, 0.93, 0.85)
      }
      if w == 3.1 {
        home.scale.y = 0.99
        home.eulerAngles.y = 0.28
      }
      if w == 2.34 {
        home.scale = SCNVector3(0.81, 0.78, 0.82)
        home.eulerAngles.y = -0.31
      }
      if w == 2.58 { home.scale.y = 1.26 }
      stampHouse(home, index: houseIndex, width: w, light: w == 3.1 ? 1.0 : 0.49)
      houseIndex += 1
      home.house(w, c)
      windowBoxes[-houseIndex] = home.childNode(withName: "Sill planting", recursively: true)
      casements[-houseIndex] = home.childNodes.compactMap { $0 as? Casement }
      home.box(0, -0.21, 0, w, 0.54, 1.95, "787368")
      let lamp = w == 3.1 ? home.add(0.29, 1.54, 2.0) : home.add(0.55, 1, 1.55)
      lamp.light = SCNLight()
      lamp.light?.type = .omni
      lamp.light?.color = color("FF9A42")
      lamp.light?.attenuationStartDistance = 0.62
      lamp.light?.attenuationEndDistance = 3.35
      lamps.append(lamp.light!)
      home.frontage(w, w == 3.1)
      // The low windows shine between plants even when the centre ray of
      // the mirror camera falls on a rock. Anchor rough glints to the panes.
      if x > -6 && z > -4 {
        let key = w == 3.1 ? "shop" : "cottage"
        for (side, offset) in [("Door", -0.55), ("Window", 0.62)] {
          let pane = home.convertPosition(SCNVector3(offset, 1.09, 1.04), to: root)
          water.setValue(NSValue(scnVector3: pane), forKey: key + side)
        }
      }
      if x < -6 {
        home.millGable()
        millHome = home
      }
      if w != 3.1 {
        roses.train(on: home, at: x < -6 ? 1.53 : -w * 0.5, phase: x)
      }
      let stack = home.childNode(withName: "Chimney", recursively: false)!
      if w == 3.1 {
        // Clear the neighbouring slate roof and put the flue over the oven.
        stack.position.x = 0.88
        stack.scale.y = 1.29
        ovenStack = smoke.count / 14
      }
      let vent = stack.add(0, 1.193, 0)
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
        home.shadeBakeryGable()
        home.bakeryGarden(blooms: roseBlooms)
        home.addChildNode(bakeShop.shelf)
        bakeShop.home = home
      } else if w < 3 {
        home.dormer(c, at: 0.42, glazed: true)
      }
    }
    for i in houseIndex..<Ground.plots { stampHouse(root, index: i, width: 0, light: 0) }
    roses.install(in: self)
    root.addChildNode(winterBank.root)
    root.addChildNode(bankFlowers)
    plantBank()
    root.addChildNode(lilies.root)

    fishingPier()
    spillway()
    root.box(-2.85, 0.75, -1.13, 0.08, 1.6, 0.08, "694331")
    lantern(-2.85, 1.32, -1.05, reflectionKey: "pathLamp")
    bridgeRail()
    westRail.bridgeVerge(flowers: bankFlowers)
    installWheel()
    root.millAbutment()
    root.addChildNode(wheat.node)

    for _ in 0..<110 {
      let x = rand() * 21 - 10.5
      if x > 3.3 && x < 5.9 || abs(x + 4) < 0.76 { continue }
      root.ball(
        Ground.plantingX(x), 0.06, rand() * 0.43 + 0.56, 0.07, rand() * 0.16, 0.08,
        rand() < 0.2 ? "F4C660" : "647D39"
      )
    }
    foliage(&line, plantingSeed: plantingSeed)
    nearBough()
    foregroundBranches.addChildNode(pondEdge(&line))
    foregroundBranches.forebank(&line, flowers: bankFlowers, leaves: &leaves)
    let shore = line.mesh()
    root.addChildNode(Node(geometry: shore))
    water.setValue(line.contactMap(), forKey: "bankShade")
    root.addChildNode(apiary.node)
    root.addChildNode(harvest.node)
    root.addChildNode(workshop.node)
    root.addChildNode(seasons.fall)
    millrace()
  }
  // The water plane is at -0.23. Mirror the entire composition about it.
  private var landingStart: Double?
  private var landingFrame = 0.0
  private func framePond() {
    let u = landingFrame
    let origin = SCNVector3(0.81 + 2.79 * u, 3.88 + 0.69 * u, 12.86 + 3.05 * u)
    let aim = SCNVector3(-0.48 + 1.14 * u, 0.84 - 0.26 * u, 0)
    let lens = 43.8 - 1.7 * u
    camera.position = origin
    camera.look(at: aim)
    reflection.eye.position = SCNVector3(origin.x, -0.46 - origin.y, origin.z)
    reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z))
    camera.camera?.fieldOfView = lens
    reflection.eye.camera?.fieldOfView = lens
  }

  func draw(_ world: World) {
    let t = world.time
    updateTracks(world)
    lilies.update(world)
    apiary.update(world)
    bakeShop.update(world)
    winterBank.update(world)
    wheat.update(world)
    harvest.update(world)
    if viewMode == .harvest && world.orchard?.feast == nil { viewMode = .pond }
    updateCoppice(world)
    for m in leaves { m.setValue(Float(t), forKey: "breeze") }
    let daylight = max(0, min(1, 0.36 - 0.65 * sin(t * Double.pi / 600)))
    earth.geometry?.firstMaterial?.setValue(Float(1 - daylight), forKey: "lamplight")
    skyLight.intensity = 475 + daylight * 155
    skyLight.color = NSColor(
      srgbRed: 0.58 + daylight * 0.18, green: 0.74 + daylight * 0.12, blue: 1, alpha: 1)
    sunLight.intensity = 720 + daylight * 600
    sunLight.color = NSColor(
      srgbRed: 0.78 + daylight * 0.22, green: 0.79 + daylight * 0.04, blue: 0.95 - daylight * 0.27,
      alpha: 1)
    for l in lamps { l.intensity = 80 + 1400 * (1 - daylight) }
    for (i, n) in smoke.enumerated() {
      let stack = Double(i / 14)
      let f = (t / 6 + Double(i % 14) / 14 + stack * 0.13).truncatingRemainder(dividingBy: 1)
      n.position.y = 1.85 * f
      let drift = 0.59 + 0.38 * sin(t * 0.061)
      n.position.x = f * f * drift + sin(f * 12 - t * 1.17 + stack) * 0.17 * sqrt(f)
      n.position.z = 0.13 * f * cos(f * 11 - t * 1.27 + stack)
      // A wisp carries the heat it had on leaving the chimney, so that
      // a fresh batch thickens the smoke from the pot upwards.
      let oven = i / 14 == ovenStack
      let heat = oven ? world.bakery?.ovenHeat(at: t - f * 6) ?? 0 : 0
      let density = oven ? 0.092 + 0.182 * heat : 0.164
      n.opacity = (density + 0.036 * sin(f * 14 - t * 1.9)) * (1 - f) * Ground.fade(f * 16)
      n.scale = SCNVector3(0.28 + f * (0.89 + heat * 0.56), 0.49 + f * 0.78, 1)
    }
    if let pose = world.boatPose {
      water.setValue(
        NSValue(scnVector3: SCNVector3(pose.point.x, pose.point.z, pose.yaw)), forKey: "boat")
      water.setValue(
        Float(pose.rowing ? min(1, max(0, pose.point.z - 3.38)) * (1 - world.liftedOars) : 0), forKey: "strength")
    } else {
      water.setValue(Float(0), forKey: "strength")
    }
    let weather = world.weather
    mist.update(t, daylight: daylight, weather: weather)
    darters.update(world)
    let visit = world.swallowVisit
    let house = world.projects.first { $0.isBoathouse }
    let perch = visit?.shelf == true ? house.map { Swallow.Position($0.shelfPost.x, 1.12, $0.shelfPost.z) } : nil
    swallow.update(visit, boat: world.boatPose?.point, water: water, shelf: perch,
      delivering: (house?.shelf?.stage ?? 5) < 5)
    let seasonTime = t.truncatingRemainder(dividingBy: 4800)
    let growth = Ground.fade((seasonTime + 48) / 110) * (1 - Ground.fade((seasonTime - 2190) / 635))
    if let bank = world.reedReserve {
      if haven == nil {
        let reeds = ReedHaven(seed: world.landscapeSeed ?? 0)
        root.addChildNode(reeds.root)
        haven = reeds
      }
      let bloom = bank.flowered.map { Ground.fade((t - $0) / 26) } ?? 0
      haven?.update(time: t, growth: bloom * growth, spread: bank.spread(at: t) * growth, frost: weather.frost)
    }
    haven?.root.isHidden = world.reedReserve == nil
    workshop.update(world, growth: growth)
    // Stand just inside the arch when inspecting the cottage door.
    workshop.node.childNode(withName: "Elowen", recursively: false)?.isHidden =
      doorstep && buildingIndex(in: world).map { world.projects[$0].name == "Orchard Cottage" } == true
    roseBlooms.isHidden = growth < 0.08
    roseBlooms.opacity = growth
    bankFlowers.isHidden = growth < 0.04
    bankFlowers.scale.y = max(growth, 0.01)
    coveFlowers.scale.y = bankFlowers.scale.y
    coveFlowers.isHidden = bankFlowers.isHidden
    // SceneKit binds each shader parameter separately. Pack the four
    // scalar inputs together to stay within Metal's fragment buffer limit.
    let pondClock = SCNVector4(t, daylight, weather.drizzle, world.boatPose?.stroke ?? 0)
    water.setValue(NSValue(scnVector4: pondClock), forKey: "pondClock")
    let opening = Mill.lift(world)
    millGate.position.y = Mill.closed + Mill.travel * opening
    spill?.setValue(Float(opening), forKey: "sluice")
    wheel.eulerAngles.z = -t * GrainMill.angularSpeed
    stream?.setValue(Float(t), forKey: "flow")
    spill?.setValue(Float(t), forKey: "clockTime")
    let insects = world.fireflies
    animatePond(t, insects)
    let pair = [world.mallard(0), world.mallard(1)]
    for (i, pose) in pair.enumerated() {
      let bird = ducks[i]
      let beat = 3.1 * t + 1.8 * Double(i)
      bird.root.position = SCNVector3(pose.point.x, -0.23 + 0.006 * sin(beat), pose.point.z)
      bird.root.eulerAngles = SCNVector3(0.026 * sin(beat), pose.yaw, 0.038 * sin(beat * 0.73))
      bird.pose(time: t + Double(i), dabble: pose.dabble, glance: pose.glance)
      let track = SCNVector4(pose.point.x, pose.point.z, pose.yaw, pose.speed * 3)
      water.setValue(NSValue(scnVector4: track), forKey: i == 0 ? "duck0" : "duck1")
    }
    water.setValue(NSValue(scnVector3: SCNVector3(pair[0].dabble, pair[1].dabble, 0)), forKey: "feeding")
    var skiff: Node?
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
      let rigger =
        b.isBoathouse ? world.people.first(where: { $0.pennantWork?.phase == .rigging }) : nil
      let flags = (b.pennants?.count ?? 0) * 2 + (rigger == nil ? 0 : 1)
      let tokens = b.pennants?.reduce(0) { $0 + ($1.returnTrip == nil ? 0 : 1) } ?? 0
      let detail = b.changes?.count ?? 0
      let fitter = b.isBoathouse ? world.people.first { $0.shelfTask?.phase == .fitting } : nil
      let shelfStage = b.shelf?.stage ?? (fitter.map { $0.wait > 9 ? 0 : $0.wait > 3 ? 1 : 2 } ?? 0)
      let nest = shelfStage + (fitter == nil ? 0 : 8)
      let plateChanges = b.plates?.reduce(0) { $0 + 1 + $1.reunions.count } ?? 0
      let signature =
        plateChanges * 536870912 + nest * 16777216 + tokens * 1048576 + flags * 16384 + 1024 * (b.addition.map { $0.loads.count + 1 } ?? 0) + b.pieces + detail + 32
        * (b.deliveries?.count ?? 0)
      if stages[i] != signature {
        sites[i].childNodes.forEach { $0.removeFromParentNode() }
        stampHouse(sites[i], index: i + 5, width: b.pieces > 0 && !b.isBoathouse ? b.width : 0,
          light: b.pieces >= 14 ? 0.47 : 0)
        if b.isBoathouse {
          sites[i].boatHouse(b)
          sites[i].landingLine(b, raising: rigger?.pennantWork?.cloth)
          sites[i].mountShelf(b, fitter: fitter, stage: shelfStage)
        } else {
          sites[i].house(b.width, b.roof, b.pieces, style: b.design?.roof, craft: b.design?.eaves, front: b.frontPlan, hearth: b.hearth)
          if b.hearth != nil, let stack = sites[i].childNode(withName: "Chimney", recursively: false) {
            hearthSmoke[i] = HearthSmoke(sites[i], stack: stack)
          }
          if b.name == "Orchard Cottage" && b.pieces >= 11 {
            sites[i].dormer(b.roof, at: b.width * 0.076, glazed: b.pieces >= 14, round: true)
          }
          if b.pieces >= 14 {
            if b.frontPlan == nil { sites[i].frontage(b.width, false) }
            else { sites[i].shadeJoinery(b.width, bakery: false) }
          }
          if b.pieces > 0 { sites[i].box(0, -0.42, 0, b.width, 0.89, 2, "817571") }
          if b.pieces >= 12 && (b.name == "Honeysuckle Lodge" || b.name == "Lantern Workshop") {
            sites[i].loft(b.roof, wide: b.name == "Honeysuckle Lodge", glazed: b.pieces >= 14)
          }
        }
        let site = sites[i]
        site.buildersYard(b)
        let waiting = (b.deliveries ?? []).filter {
          $0.slot >= b.pieces && $0.slot != b.installation?.slot
        }
        for (k, d) in waiting.enumerated() {
          let stacked = site.add(-0.79, 0.29 + Double(k) * 0.26, 1.28)
          stacked.name = "Waiting for stage " + String(d.slot + 1)
          stacked.eulerAngles.y = 1.51
          stacked.cargo(d.material, pane: b.loftGlass)
          if d.slot == 14, let pact = b.netPact { stacked.netBundle(pact) }
        }
        if i == world.projects.count - 1 {
          raising = b.installation.map { Raising(site, b, $0) }
        }
        eaves[i] = EaveWork(site, project: b)
        site.upperRoom(b)
        if let plates = b.plates {
          site.showPlates(plates, bay: b.frontPlan?.window == .oriel)
        }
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
        if preview && !b.isBoathouse {
          let gables = site.childNodes.filter { $0.name == "Louvered gable" }
          precondition(gables.count == (b.pieces < 9 ? 0 : 2))
        }
        windowBoxes[i] = site.childNode(withName: "Sill planting", recursively: true)
        casements[i] = site.childNodes.compactMap { $0 as? Casement }
        if preview {
          precondition(casements[i]?.count == (b.isBoathouse || b.pieces < 14 ? 0 : 2))
        }
        stages[i] = signature
      }
      if let hearth = b.hearth { hearthSmoke[i]?.update(hearth, time: t, phase: Double(i) * 0.21) }
      if let rose = b.rose {
        let winter = world.season == .winter
        let bloom = rose.flowering(at: t)
        let phase = rose.stage * 4 + (winter ? 1 : bloom ? 2 : 0)
        if roses[i]?.phase != phase || roses[i]?.node.parent == nil {
          roses[i]?.node.removeFromParentNode()
          let root = sites[i].add(-b.width / 2 + 0.06, 0, 1.18)
          root.name = "House rose"
          let foot = root.worldPosition
          let ground = Ground.height(foot.x, foot.z)
          root.position.y = (ground - foot.y) / sites[i].scale.y + 0.044
          // A flat stone beds the pot into the uneven verge.
          let slab = root.add(0, -0.074, 0, SCNCylinder(radius: 0.199, height: 0.146), "77675B")
          slab.geometry?.firstMaterial?.limewash()
          slab.geometry?.firstMaterial?.emission.contents = color("423731")
          root.ball(0, 0, 0, 0.165, 0.006, 0.165, "44382F")
          root.rosePot(trellis: rose.stage > 1, ribbon: rose.ribbon)
          root.climbingRose(stage: rose.stage, variety: rose.variety, seed: Int(rose.planted),
            winter: winter, bloom: bloom)
          roses[i] = (phase, root)
          reflection.nextTime = -1
        }
      }
      eaves[i]?.update(b, time: t, growth: growth, daylight: daylight,
        wind: max(weather.drizzle, weather.snowfall))
      if b.isBoathouse, let boat = sites[i].childNode(withName: "skiff", recursively: false) {
        sites[i].flutter(t, hoist: 1 - (rigger?.wait ?? 0) / 6, maker: rigger?.name)
        boat.floatSkiff(world, site: b.site)
        if let pact = b.netPact, let rack = sites[i].childNode(withName: "Drying net", recursively: true) {
          rack.isHidden = world.crossing?.netAboard == true
          if let trip = world.crossing, trip.netAboard {
            boat.skimGear(pact, amount: trip.spread(at: t), leaves: trip.leaves(at: t))
          } else {
            boat.childNode(withName: "Skimming net", recursively: false)?.isHidden = true
            rack.wetNet(b.wetness(at: t), time: t)
          }
        }
        skiff = boat
      }
    }
    for box in windowBoxes.values {
      box.isHidden = growth < 0.03
      box.scale.y = max(0.01, growth)
    }
    let precipitation = max(weather.drizzle, weather.snowfall)
    for pair in casements.values {
      for window in pair { window.respond(to: precipitation) }
    }
    for (i, p) in world.people.enumerated() {
      if rigs.count <= i {
        let rig = Villager(p)
        rig.root.enumerateChildNodes { node, _ in
          if node.categoryBitMask == 1 { node.categoryBitMask = 5 }
        }
        rigs.append(rig)
        actors.append(rig.root)
        root.addChildNode(rig.root)
      }
      rigs[i].animate(p, world, i)
      if let visit, !visit.shelf, visit.perched, let cast = p.cast,
        (0.18...0.60).contains(cast.phase(at: t)), p.position.distance(Point(-3.308, 5.59)) < 1.7 {
        let gaze = Ground.fade((visit.elapsed - 7) / 0.7) * Ground.fade((20 - visit.elapsed) / 0.7)
        let local = rigs[i].root.convertPosition(swallow.root.worldPosition, from: nil)
        rigs[i].head.eulerAngles.y += max(-0.69, min(0.69, atan2(local.x, local.z))) * gaze
      }
      if let visit = p.life?.fireflyVisit, p.position.distance(p.destination) < 0.01,
        let garden = world.meadow, garden.beds.indices.contains(visit.patch),
        let subject = insects.filter({ $0.patch == visit.patch }).max(by: { $0.glow < $1.glow })
      {
        rigs[i].watchLight(subject, over: garden.beds[visit.patch], remaining: p.wait)
      }
      if p.activity == World.brookAction && p.position.distance(World.brookPoint) < 0.001 {
        rigs[i].watch(darters.blue, time: t, remaining: p.wait)
      }
      if let skiff, p.activity == "rowing", let pose = world.boatPose, pose.boarding == 1,
        pose.point.z > 4.01
      {
        rigs[i].grasp(skiff)
      }
      if let visit = p.upstairs, visit.entered != nil,
        let index = world.projects.firstIndex(where: { $0.name == visit.site })
      {
        rigs[i].climb(visit, at: t, site: sites[index], project: world.projects[index])
      }
      if i < 5 {
        let feet = NSValue(scnVector3: actors[i].position)
        let key = "resident" + String(i)
        earth.geometry?.firstMaterial?.setValue(feet, forKey: key)
        paving.setValue(feet, forKey: key)
        pierDeck.setValue(feet, forKey: key)
        let wave = rigs[i].rod.isHidden ? SCNVector4Zero : rigs[i].tackle.disturbance
        let rise = rigs[i].rod.isHidden ? SCNVector4Zero : rigs[i].tackle.rise
        water.setValue(NSValue(scnVector4: rise), forKey: "troutRise" + String(i))
        water.setValue(NSValue(scnVector4: wave), forKey: "castWave" + String(i))
      }
    }
    if let raising, let worker = world.people.firstIndex(where: { $0.name == raising.work.worker })
    {
      raising.pose(rigs[worker], time: t, precipitation: precipitation)
    }
    for (i, person) in world.people.enumerated() {
      guard let chat = world.conversation(with: person), chat.first == person.name,
        let j = world.people.firstIndex(where: { $0.name == chat.second }) else { continue }
      let first = chat.speaker(at: t) == person.name
      rigs[i].listen(to: rigs[j], during: chat, at: t, speaking: first)
      rigs[j].listen(to: rigs[i], during: chat, at: t, speaking: !first)
    }
    // Always start from the authored shot, so input never accumulates frame to frame.
    if let pose = basePose {
      camera.position = pose.eye
      reflection.eye.position = pose.mirror
      camera.camera?.fieldOfView = pose.angle
      reflection.eye.camera?.fieldOfView = pose.angle
      basePose = nil
    }
    // Make space for the eastern landing as the first loads arrive.
    // Opening an existing village starts at the settled composition.
    if landingFrame < 1, world.reedReserve != nil || world.projects.contains(where: { $0.isBoathouse }) {
      if landingStart == nil { landingStart = trackedAt == 0 ? t - 48 : t }
      let progress = Ground.fade((t - (landingStart ?? t)) / 48)
      if progress != landingFrame {
        landingFrame = progress
        // Ease the near spray out of the skiff’s sight line during the pan.
        willowSpray.opacity = 1 - Ground.fade(progress * 1.6)
        if following == nil && viewMode == .pond {
          framePond()
          // This pan covers less than a pixel per frame at normal speed.
          if progress == 1 { reflection.nextTime = -1 }
        }
      }
    }
    var pairWeight = 0.0, pairAngle = 0.0, pairWidth = 0.0
    var pierTurn: CGFloat = 0
    var desired = following.map { actors[$0].position } ?? SCNVector3Zero
    if let following {
      let person = world.people[following]
      if let chat = world.conversation(with: person),
        let other = world.people.firstIndex(where: {
          $0.name == (chat.first == person.name ? chat.second : chat.first)
        }) {
        let a = actors[following].position, b = actors[other].position
        let dx = b.x - a.x, dz = b.z - a.z
        desired.x += dx * 0.5
        if person.cast == nil && world.people[other].cast == nil {
          pairWeight = Ground.fade((t - chat.started) / 0.72)
            * Ground.fade((chat.started + Conversation.duration - t) / 0.72)
          pairAngle = max(-1.17, min(1.17, atan2(dx < 0 ? dz : -dz, abs(dx))))
          pairWidth = hypot(dx, dz)
          desired.z += dz * 0.5 * pairWeight
          desired.y += ((b.y - a.y) * 0.5 + 0.105) * pairWeight
        }
      }
      if person.activity == World.fireflyAction, person.position.distance(person.destination) < 0.01 {
        if let visit = person.life?.fireflyVisit, let garden = world.meadow,
          garden.beds.indices.contains(visit.patch) {
          desired.x += 0.45 * (garden.beds[visit.patch].place.x - desired.x)
        }
        desired.z += 0.10
        desired.y += 0.08
      }
      if person.activity == World.brookAction && person.position.distance(World.brookPoint) < 0.1 {
        desired.x -= 0.35
        desired.y += 0.056
      }
      if let cast = person.cast {
        desired.x += 0.61
        if person.position.x < -4 && person.position.z > 4.6 {
          pierTurn = Ground.fade((t - cast.started) / 2.2)
            * Ground.fade((cast.started + cast.duration - t) / 1.8)
        }
        desired.z += 0.57 + 0.41 * pierTurn
        desired.y += 0.09 - 0.15 * pierTurn
      }
      if person.pennantWork?.phase == .rigging || person.activity == "watching the pennants" {
        desired.y += 0.48
        desired.x += 0.46
      }
    }
    let fishingPair = following.map { i in
      let angler = world.people[i]
      guard angler.cast != nil, let talk = world.conversation(with: angler) else { return false }
      let other = talk.first == angler.name ? talk.second : talk.first
      return world.people.contains { $0.name == other && $0.cast != nil }
    } ?? false
    let atPierEnd = fishingPair && world.people.filter {
      $0.position.z > 4.6 && world.conversation(with: $0)?.net != nil
    }.count == 2
    if atPierEnd { desired = SCNVector3(-4.0, 0.14, 4.85) }
    let roofing = following.map { i in
      guard let site = world.projects.last, let job = site.installation else { return false }
      return job.worker == world.people[i].name && site.supplies[job.slot] == "shingles"
    } ?? false
    let watching = following.map { i in
      world.people[i].activity == World.brookAction &&
        world.people[i].position.distance(World.brookPoint) < 0.08
    } ?? false
    let crafting = following.map { i in
      let p = world.people[i]
      let atBench = p.position.distance(Point(8.77, -2.90)) < 1.18
      return (p.lampWork?.phase == .crafting || (p.activity == "making lanterns" && atBench))
        && p.position.distance(p.destination) < 0.08
    } ?? false
    if atWorkshop != crafting {
      atWorkshop = crafting
      camera.camera?.zNear = crafting ? 3.22 : 1
      tracked = nil
      if following == nil { framePond() }
      reflection.nextTime = -1
    }
    if viewMode == .mallards {
      if detailView != .mallards { reflection.nextTime = -1 }
      detailView = .mallards
      tracked = nil
      trackedBuild = nil
      atLanding = false
      foregroundBranches.isHidden = true
      let x = 0.5 * (pair[0].point.x + pair[1].point.x)
      let z = 0.5 * (pair[0].point.z + pair[1].point.z)
      // Rise above a passing boat so the cabin lamp and rower cannot
      // obscure the birds, then settle back down to the water.
      let pass = world.boatPose.map { Ground.fade((4.8 - hypot(x - $0.point.x, z + 1.9 - $0.point.z)) / 3.4) } ?? 0
      let eye = SCNVector3(x + 0.46, 0.64 + 4.4 * pass, z + 3.04 + 2.4 * pass)
      camera.position = eye
      camera.look(at: SCNVector3(x, -0.054, z + 1.36 * pass))
      reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
      reflection.eye.look(at: SCNVector3(x, -0.406, z + 1.36 * pass))
      camera.camera?.fieldOfView = 22 + 16 * pass
      reflection.eye.camera?.fieldOfView = 22 + 16 * pass
    } else if viewMode == .skiff, let skiff {
      if detailView != .skiff { reflection.nextTime = -1 }
      detailView = .skiff
      tracked = nil
      trackedBuild = nil
      atLanding = false
      foregroundBranches.isHidden = true
      // Follow the keel but keep the horizon level as the boat rocks.
      let yaw = skiff.eulerAngles.y
      let centre = skiff.worldPosition
      func along(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> SCNVector3 {
        SCNVector3(centre.x + x * cos(yaw) + z * sin(yaw), y, centre.z + z * cos(yaw) - x * sin(yaw))
      }
      let eye = along(2.55, 0.98, 2.38)
      let aim = world.crossing?.netAboard == true ? along(0.24, 0.23, 0.80) : along(0, 0.34, 0.86)
      let up = SCNVector3(0, 1, 0), front = SCNVector3(0, 0, -1)
      camera.position = eye
      camera.look(at: aim, up: up, localFront: front)
      reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
      reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z), up: up, localFront: front)
      let lens: CGFloat = world.crossing?.netAboard == true ? 31 : 25
      camera.camera?.fieldOfView = lens
      reflection.eye.camera?.fieldOfView = lens
    } else if viewMode == .harvest || viewMode == .bakery || viewMode == .bench || viewMode == .lilies || viewMode == .brook || viewMode == .nest || viewMode == .mill {
      if detailView != viewMode {
        detailView = viewMode
        tracked = nil
        atLanding = false
        trackedBuild = nil
        foregroundBranches.isHidden = true
        let eye, aim: SCNVector3
        let angle: CGFloat
        switch viewMode {
        case .harvest:
          eye = SCNVector3(-0.56, 1.69, 3.71)
          aim = SCNVector3(-0.84, 0.72, 0.08)
          angle = 31
        case .bakery:
          eye = bakeShop.shelf.convertPosition(SCNVector3(0.96, 1.45, 4.96), to: nil)
          aim = bakeShop.shelf.convertPosition(SCNVector3(0.19, 1.14, 1.36), to: nil)
          angle = 31
        case .mill:
          eye = SCNVector3(-4.37, 2.47, 8.13)
          aim = SCNVector3(Mill.x + 0.48, 1.35, Mill.z)
          angle = 37.5
        case .brook:
          eye = SCNVector3(5.8, 2.84, 1.24)
          aim = SCNVector3(5.04, 1.21, -5.24)
          angle = 32
        case .lilies:
          eye = SCNVector3(-1.95, 2.69, 10.30)
          aim = SCNVector3(3.15, 0.13, 5.41)
          angle = 23
        case .nest where house != nil:
          let post = house!.shelfPost
          eye = house?.shelf == nil ? SCNVector3(post.x + 2.78, 1.48, post.z + 0.62)
            : SCNVector3(post.x + 1.47, 1.62, post.z + 2.16)
          aim = SCNVector3(post.x - 0.02, 1.04, post.z - 0.12)
          angle = 23
        default:
          eye = SCNVector3(5.76, 3.37, 2.95)
          aim = SCNVector3(World.benchPoint.x, 0.66, World.benchPoint.z)
          angle = 23
        }
        camera.position = eye
        camera.look(at: aim, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1))
        reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
        reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z), up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1))
        camera.camera?.fieldOfView = angle
        reflection.eye.camera?.fieldOfView = angle
        reflection.nextTime = -1
      }
    } else if watchBuild, let index = buildingIndex(in: world) {
      let site = world.projects[index]
      detailView = nil
      let gallery = site.isBoathouse && (site.addition?.loads.count ?? 0) >= 3
      let hoist = site.loftGlass != nil && site.pieces < 14
      if trackedBuild != site.name || framedLift != hoist || framedGallery != gallery || trackedDoorstep != doorstep || framedRose != (site.rose != nil) {
        framedLift = hoist
        framedGallery = gallery
        framedRose = site.rose != nil
        trackedDoorstep = doorstep
        trackedBuild = site.name
        tracked = nil
        atLanding = false
        foregroundBranches.isHidden = true
        let level = sites[index].position.y
        let x = site.site.x
        let z = site.site.z
        if netView && site.netPact != nil {
          let building = sites[index]
          let x = -site.width / 2
          let aim = building.convertPosition(SCNVector3(x - 0.18, 0.88, 0.17), to: nil)
          let eye = building.convertPosition(SCNVector3(x - 2.86, 1.32, 1.35), to: nil)
          let up = SCNVector3(0, 1, 0), front = SCNVector3(0, 0, -1)
          camera.position = eye
          camera.look(at: aim, up: up, localFront: front)
          reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
          reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z), up: up, localFront: front)
          camera.camera?.fieldOfView = 32
          reflection.eye.camera?.fieldOfView = 32
        } else if rooftop && site.hearth != nil {
          let building = sites[index]
          let centre = -site.width * 0.29
          let aim = building.convertPosition(SCNVector3(centre, 3.43, -0.30), to: nil)
          let eye = building.convertPosition(SCNVector3(centre - 2.13, 4.41, 2.04), to: nil)
          camera.position = eye
          let up = SCNVector3(0, 1, 0), front = SCNVector3(0, 0, -1)
          camera.look(at: aim, up: up, localFront: front)
          reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
          reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z), up: up, localFront: front)
          camera.camera?.fieldOfView = 33
          reflection.eye.camera?.fieldOfView = 33
        } else if doorstep && site.isBoathouse {
          let aim = SCNVector3(x, gallery ? 2.57 : hoist ? 1.43 : 2.08, z + (gallery ? 2.13 : 1.13))
          let eye = SCNVector3(x + (hoist ? 1.58 : 0.31), aim.y + 0.21, aim.z + (hoist ? 4.68 : 2.58))
          camera.position = eye
          camera.look(at: aim)
          reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
          reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z))
          camera.camera?.fieldOfView = hoist ? 34 : 26
          reflection.eye.camera?.fieldOfView = hoist ? 34 : 26
        } else if doorstep {
          let building = sites[index]
          let lodge = site.name == "Honeysuckle Lodge"
          let eye = building.convertPosition(SCNVector3(lodge ? 0 : 0.32, lodge ? 0.95 : 1.38, 5.8), to: nil)
          let aim = building.convertPosition(SCNVector3(0, 0.95, 1), to: nil)
          let up = SCNVector3(0, 1, 0), front = SCNVector3(0, 0, -1)
          camera.position = eye
          camera.look(at: aim, up: up, localFront: front)
          reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
          reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z), up: up, localFront: front)
          let doorAngle: CGFloat = site.rose == nil || site.name == "Orchard Cottage" ? 28 : 31
          camera.camera?.fieldOfView = doorAngle
          reflection.eye.camera?.fieldOfView = doorAngle
        } else {
          // Look down past the neighbouring rooftops on the upper terrace.
          let high = site.name == "Honeysuckle Lodge"
          let upstream = site.name == "Lantern Workshop"
          let side = high ? 0.1 : site.isBoathouse ? 7.1 : (x < 0 ? 0.62 : 3.1)
          let eye = SCNVector3(x + side, level + (high ? 12.7 : upstream ? 8.12 : 5.15), z + (high ? 6.4 : 10.9))
          camera.position = eye
          // Cottage deliveries pass between the hive and the shop. Keep the
          // road in frame so the carrier stays visible through the handoff.
          let cottage = site.name == "Orchard Cottage"
          let targetY = level + (cottage ? 0.92 : 1.22)
          let angle: CGFloat = cottage ? 24 : 20
          camera.look(at: SCNVector3(x, targetY, z + 0.47))
          reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
          reflection.eye.look(at: SCNVector3(x, -0.46 - targetY, z + 0.47))
          camera.camera?.fieldOfView = angle
          reflection.eye.camera?.fieldOfView = angle
        }
        reflection.nextTime = -1
      }
    } else if watchLanding, world.reedReserve != nil {
      detailView = nil
      trackedBuild = nil
      if !atLanding {
        atLanding = true
        tracked = nil
        foregroundBranches.isHidden = true
        camera.position = SCNVector3(6.4, 1.1, 5.09)
        camera.look(at: SCNVector3(8.25, 0.17, 1.76))
        reflection.eye.position = SCNVector3(6.4, -1.56, 5.09)
        reflection.eye.look(at: SCNVector3(8.25, -0.63, 1.76))
        camera.camera?.fieldOfView = 29
        reflection.eye.camera?.fieldOfView = 29
        reflection.nextTime = -1
      }
    } else if watchLanding, let site = world.projects.first(where: { $0.isBoathouse }) {
      detailView = nil
      trackedBuild = nil
      if !atLanding {
        atLanding = true
        tracked = nil
        foregroundBranches.isHidden = true
        let x = site.site.x
        camera.position = SCNVector3(x + 0.45, 3.18, 13.6)
        camera.look(at: SCNVector3(x, 1.33, 0.32))
        reflection.eye.position = SCNVector3(x + 0.45, -3.64, 13.6)
        reflection.eye.look(at: SCNVector3(x, -1.79, 0.32))
        camera.camera?.fieldOfView = 17.4
        reflection.eye.camera?.fieldOfView = 17.4
        reflection.nextTime = -1
      }
    } else if following != tracked || atLanding || detailView != nil || trackedBuild != nil {
      detailView = nil
      trackedBuild = nil
      atLanding = false
      foregroundBranches.isHidden = following != nil
      focus = desired
      tracked = following
      if following == nil {
        framePond()
      } else {
        camera.camera?.fieldOfView = 5.4
        reflection.eye.camera?.fieldOfView = 5.4
        camera.position = SCNVector3(0, 7.15, 24)
        camera.look(at: SCNVector3(0, 0.36, 0))
        reflection.eye.position = SCNVector3(0, -7.61, 24)
        reflection.eye.look(at: SCNVector3(0, -0.82, 0))
      }
      reflection.nextTime = -1
    } else if following != nil {
      let blend = CGFloat(1 - exp(-6 * max(0, t - trackedAt)))
      focus.x += (desired.x - focus.x) * blend
      focus.y += (desired.y - focus.y) * blend
      focus.z += (desired.z - focus.z) * blend
    }
    trackedAt = t
    let target = focus
    // As the lens passes the low rail, fade the whole assembly together
    // instead of leaving a cross-section in front of a neighbour's face.
    let nearRail = Ground.fade((2.1 - abs(target.x - 2.42)) / 0.76)
    westRail.opacity = 1 - (following == nil ? 0 : nearRail * Ground.fade(pairWeight / 0.65))
    var trackingDistance = 25.0

    if following != nil && !crafting && !watching && !roofing && !fishingPair {
      // Look over the wheel on the approach to the wood yard. Ease back
      // to the pond lens before reaching the fishing places on the pier.
      let approach = max(0, min(1, (-target.x - 3.64) / 1.08))
      let yard = approach * approach * (3 - 2 * approach) * Ground.fade((2.46 - target.z) / 1.62)
      // Look back over open water to see the float beyond the outer pile.
      // Keep the mill gable at the edge of the shot when looking past
      // the wood rack. Beyond the yard, line up square to the speakers.
      let byRack = Ground.fade(1 - abs(target.x + 8) / 1.15)
      var angle: CGFloat = 0.67 * pierTurn + pairAngle * pairWeight * (1 - 0.36 * byRack)
      if let i = following, world.people[i].slot == 13, world.people[i].carrying,
        world.projects.last?.loftGlass != nil {
        angle += 0.46 * Ground.fade((1.88 - abs(target.x - Bridge.centre)) / 1.36)
      }
      let pitch: CGFloat = atan2(6.79, 24.0) + 0.235 * yard * (1 - pairWeight) + 0.08 * pierTurn
      let longLens = hypot(6.79, 24.0)
      // Dolly closer during the conversation. Preserve the framing as the
      // focal length changes so the mist stays behind the speakers.
      let distance = longLens - (longLens - 6.4) * pairWeight
      trackingDistance = distance
      let aimHeight = target.y + 0.36 + 0.11 * yard * (1 - pairWeight)
      let eye = SCNVector3(target.x + distance * cos(pitch) * sin(angle), aimHeight + distance * sin(pitch),
                           target.z + distance * cos(pitch) * cos(angle))
      if abs(eye.x - camera.position.x) + abs(eye.z - camera.position.z) > 0.02 {
        reflection.nextTime = -1
      }
      // As the lane passes the bearing pier the near plane must clear
      // the stone sill but still leave room for a carried timber bundle.
      let byWheel = Ground.fade((1.38 - abs(target.x - Mill.x)) / 0.48)
      // The long lens looks through the near bank when following a cast.
      // Clear that bank while leaving the whole rod and its float in view.
      let nearPier = Ground.fade((target.z - 2.7) / 1.2) * Ground.fade((1.9 - abs(target.x + 4)) / 0.7)
      let clip = 1 + max((distance - 2.56 + 0.94 * byWheel) * yard, (distance - 3.32) * nearPier)
      let field = 5.4 - 1.66 * yard
      let pairField = max(3.42, (pairWidth + 1.03) * 1.46)
      camera.camera?.zNear = clip + (distance - 0.48 - clip) * pairWeight
      let span = tan((field + (pairField - field) * pairWeight) * .pi / 360) * longLens
      camera.camera?.fieldOfView = atan(span / distance) * 360 / .pi
      reflection.eye.camera?.fieldOfView = camera.camera!.fieldOfView
      camera.position = eye
      let up = SCNVector3(0, 1, 0), front = SCNVector3(0, 0, -1)
      camera.look(at: SCNVector3(target.x, aimHeight, target.z), up: up, localFront: front)
      reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
      reflection.eye.look(at: SCNVector3(target.x, -0.46 - aimHeight, target.z), up: up, localFront: front)
    } else if !crafting {
      // The orchard canopy grows between the bridge and the lower pool.
      let hillside = watchBuild && trackedBuild == "Orchard Cottage"
      camera.camera?.zNear = hillside ? 8.4 : viewMode == .brook ? 4.07 : 1
    }
    if rooftop || netView { camera.camera?.zNear = 0.5 }
    if doorstep, let i = buildingIndex(in: world), !world.projects[i].isBoathouse {
      camera.camera?.zNear = sites[i].scale.z * (world.projects[i].name == "Honeysuckle Lodge" ? 4.155 : 3.85)
    }
    if crafting || watching || roofing || fishingPair {
      let eye = atPierEnd ? SCNVector3(target.x + 0.24, target.y + 1.23, target.z + 3.14)
        : fishingPair ? SCNVector3(target.x + 2.06, target.y + 1.43, target.z + 2.61)
        : roofing ? SCNVector3(target.x - 1.71, target.y + 1.31, target.z + 2.64)
        : watching ? SCNVector3(5.20, 1.51, -1.86)
        : SCNVector3(target.x - 2.83, target.y + 1.55, target.z + 2.69)
      camera.camera?.zNear = fishingPair ? 0.3 : roofing ? 2.3 : watching ? 0.3 : 3.22
      if abs(eye.z - camera.position.z) > 0.01 { reflection.nextTime = -1 }
      camera.position = eye
      camera.look(at: SCNVector3(target.x, target.y + 0.45, target.z), up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1))
      reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
      reflection.eye.look(at: SCNVector3(target.x, -0.91 - target.y, target.z), up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1))
      camera.camera?.fieldOfView = watching ? 42 : 26
      reflection.eye.camera?.fieldOfView = watching ? 42 : 26
    }
    if preview && CommandLine.arguments.contains("--overhead-track") {
      let eye = SCNVector3(-5.35, 2.94, 3.78)
      let aim = SCNVector3(-4, 0.13, 2.27)
      camera.position = eye
      camera.look(at: aim)
      reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
      reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z))
      camera.camera?.fieldOfView = 35
      reflection.eye.camera?.fieldOfView = 35
    }
    let nav = navigation
    if nav.zoom != 1 || nav.x != 0 || nav.y != 0 {
      let angle = camera.camera!.fieldOfView
      basePose = (camera.position, reflection.eye.position, angle)
      let halfHeight = tan(angle * .pi / 360)
      let distance: CGFloat
      if fishingPair { distance = 3.51 }
      else if roofing { distance = 3.24 }
      else if watching { distance = 2.1 }
      else if crafting { distance = 4 }
      else if following != nil { distance = trackingDistance }
      else {
        switch viewMode {
        case .pond: distance = 15.4 + landingFrame
        case .harvest: distance = 3.43
        case .bakery: distance = 3.7
        case .brook: distance = 6.7
        case .nest: distance = 2.7
        case .mill: distance = 6.4
        case .skiff, .mallards: distance = 3
        default: distance = netView ? 2.78 : rooftop ? 3.33 : doorstep ? (trackedBuild == "Reed Boathouse" ? (framedLift ? 4.9 : 2.6) : 4.7) : 10
        }
      }
      let height = 2 * halfHeight * distance
      camera.localTranslate(by: SCNVector3(-nav.x * height, -nav.y * height, 0))
      let eye = camera.position
      reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
      let field = atan(halfHeight / nav.zoom) * 360 / .pi
      camera.camera?.fieldOfView = field
      reflection.eye.camera?.fieldOfView = field
    }
    seasons.update(scene, world: world, stages: stages)
    reflection.refresh(scene: scene, time: t, stages: stages, aspect: aspect,
      trackingBoat: viewMode == .mallards || (viewMode == .skiff && world.crossing?.launch != nil))
  }
}
