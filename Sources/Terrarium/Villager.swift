import SceneKit
import Village

/// A miniature jointed doll. All animation runs on village time, including pauses.
final class Villager {
  let root = Node()
  let hatchet = Node()
  let body = Node(), head = Node(), load = Node(), rod = Node(), hammer = Node(), bread = Node()
  var boots = [Node]()
  var legs = [Node](), knees = [Node](), arms = [Node](), eyes = [Node]()
  let sewing = Node()
  let heldLamp = Node()
  var heldDesign: WinterLamp?
  let mouth = Node()
  var brows = [Node](), irises = [Node]()
  lazy var tackle = Tackle(rod)
  var sleeves = [Node](), forearms = [Node](), palms = [Node]()
  let jointedArms = Node()
  init(_ p: Person) {
    let baker = p.name == "Bram"
    let gardener = p.name == "Elowen"
    let carver = p.name == "Alden"
    let angler = p.name == "Kit"
    let hair =
      carver ? "B59B7A" : gardener ? "A44225" : angler ? "3F2924" : baker ? "75432E" : "513028"
    let skin = angler ? "C47B54" : baker ? "DE9563" : "F6B687"
    let trim = carver ? "F7CA69" : gardener ? "F4DF90" : angler ? "ED9C32" : "FFF1CF"
    root.addChildNode(body)
    body.addChildNode(jointedArms)
    body.position.y = 0.26
    dress(p, trim: trim)
    body.addChildNode(head)
    head.position.y = 0.44
    portrait(p, skin: skin, hair: hair, trim: trim)
    for side in [-1.0, 1] {
      let leg = root.add(side * 0.078, 0.26, 0)
      legs.append(leg)
      leg.ball(0, -0.057, 0, 0.068, 0.095, 0.071, "49373A")
      let knee = leg.add(0, -0.127, 0)
      knees.append(knee)
      knee.ball(0, -0.026, 0, 0.065, 0.067, 0.065, "49373A")
      let ankle = knee.add(0, -0.115, 0)
      boots.append(ankle)
      footwear(p, knee: knee, ankle: ankle, side: side)
      let arm = body.add(side * 0.171, 0.244, 0)
      arms.append(arm)
      let sleeve = jointedArms.add(0, 0, 0)
      sleeve.ball(0, 0, 0, 0.068, 0.106, 0.071, p.coat)
      sleeves.append(sleeve)
      let lower = jointedArms.add(0, 0, 0)
      lower.ball(0, 0, 0, 0.058, 0.099, 0.063, p.coat)
      lower.ball(0, 0.051, 0, 0.062, 0.031, 0.066, trim)
      forearms.append(lower)
      let hand = Self.hand(side: side, skin: skin)
      jointedArms.addChildNode(hand)
      palms.append(hand)
      arm.ball(0, -0.086, 0, 0.069, 0.134, 0.071, p.coat)
      arm.ball(0, -0.174, 0, 0.065, 0.035, 0.066, trim)
      let grip = hand.clone()
      grip.position.y = -0.221
      arm.addChildNode(grip)
    }
    hat(p, trim: trim)
    body.addChildNode(sewing)
    sewing.position = SCNVector3(0, 0.16, 0.242)
    sewing.box(0, 0, 0, 0.246, 0.031, 0.148, p.coat)
    sewing.box(0, -0.057, 0.06, 0.24, 0.114, 0.028, p.coat)
    for i in 0...7 {
      sewing.box(Double(i) * 0.029 - 0.102, -0.089, 0.076, 0.015, 0.007, 0.007, "F5D995")
    }
    body.addChildNode(load)
    root.addChildNode(heldLamp)
    heldLamp.isHidden = true
    load.position = SCNVector3(0, 0.191, 0.283)
    arms[1].addChildNode(hatchet)
    hatchet.box(0, -0.225, 0.09, 0.031, 0.03, 0.36, "AA6D3E")
    hatchet.box(0, -0.24, 0.24, 0.052, 0.115, 0.06, "494745")
    hatchet.box(0, -0.307, 0.24, 0.025, 0.031, 0.093, "A4A8A6")
    arms[1].addChildNode(hammer)
    hammer.box(0, -0.225, 0.08, 0.024, 0.024, 0.31, "A77847")
    hammer.box(0, -0.22, 0.21, 0.065, 0.146, 0.058, "504A49")
    arms[0].addChildNode(bread)
    root.addChildNode(rod)
    // The fishing rig shares the actor's ankle frame. The deck sits
    // 24 mm below that frame, with the thigh just touching the seat.
    let stool = Node()
    let seat = SCNCylinder(radius: 0.172, height: 0.033)
    stool.add(0, 0.218, 0, SCNCone(topRadius: 0.165, bottomRadius: 0.172, height: 0.005), "D39E62")
    stool.add(0, 0.199, 0, seat, "B37C46").geometry?.firstMaterial?.grain()
    stool.add(0, 0.171, 0, SCNCylinder(radius: 0.131, height: 0.024), "70482C")
    for j in 0...2 {
      let a = Double(j) * 2.094 + 0.62
      let support = stool.add(0, 0, 0)
      support.eulerAngles.y = a
      let foot = support.add(0, 0.086, 0.111,
        SCNCone(topRadius: 0.032, bottomRadius: 0.023, height: 0.18), "885630")
      foot.eulerAngles.x = -0.21
      support.add(0, 0.221, 0.093, SCNCylinder(radius: 0.014, height: 0.002), "66422D")
    }
    let tripod = stool.flattenedClone()
    tripod.name = "Fishing stool"
    tripod.position = SCNVector3(0, -0.024, -0.043)
    rod.addChildNode(tripod)
  }
  /// Shoulder, elbow and hand targets all live in torso space.
  func reach(_ i: Int, to hand: SIMD3<Float>) {
    typealias V = SIMD3<Float>
    func fit(_ node: Node, _ a: V, _ b: V) {
      node.simdPosition = (a + b) / 2
      node.simdOrientation = simd_quatf(from: V(0, 1, 0), to: simd_normalize(b - a))
      node.simdScale.y = simd_distance(a, b) / 0.16
    }
    let shoulder = arms[i].simdPosition
    let delta = hand - shoulder
    let axis = simd_normalize(delta)
    let pole = V(i == 0 ? -0.64 : 0.64, -1, -0.17)
    let outward = simd_normalize(pole - axis * simd_dot(pole, axis))
    let bend = sqrt(max(0.0003, 0.16 * 0.16 - simd_length_squared(delta) / 4))
    let elbow = shoulder + delta / 2 + outward * bend
    jointedArms.isHidden = false
    arms[i].isHidden = true
    fit(sleeves[i], shoulder, elbow)
    fit(forearms[i], elbow, hand)
    palms[i].simdPosition = hand
    palms[i].simdOrientation = simd_quatf(from: V(0, -1, 0), to: simd_normalize(hand - elbow))
  }

  func grasp(_ boat: Node) {
    for i in 0...1 {
      let pivot = boat.childNode(withName: i == 0 ? "starboard" : "port", recursively: false)!
      let target = SIMD3<Float>(i == 0 ? -0.24 : 0.24, 0, 0)
      reach(i, to: pivot.simdConvertPosition(target, to: body))
      if preview {
        precondition(
          simd_distance(palms[i].simdWorldPosition, pivot.simdConvertPosition(target, to: nil))
            < 0.001)
      }
    }
  }

  func carry(_ material: String, sway: Double, slope: Double) {
    // Run beams along the shoulder so they clear the bridge parapets.
    // For smaller parcels cup the base or grip the sides at their real width.
    typealias V = SIMD3<Float>
    let grip: V
    let across: Bool
    let forward: Double
    switch material {
    case "timber", "blue hull planks", "hazel":
      let stack = material == "blue hull planks"
      body.eulerAngles.z += 0.06
      head.eulerAngles.z = -0.18
      load.position = SCNVector3(stack ? -0.31 : -0.284, 0.345, 0.037)
      load.eulerAngles = SCNVector3(-0.12 + sway * 0.036 - slope, 0, 0.042)
      let support = V(0.012, stack ? -0.115 : -0.108, 0.208)
      reach(0, to: load.simdConvertPosition(support, to: body))
      // Keep the other sleeve free for balance.
      sleeves[1].isHidden = true
      forearms[1].isHidden = true
      palms[1].isHidden = true
      arms[1].eulerAngles.x = 0.29 * sway
      arms[1].eulerAngles.z = 0.26
      if preview {
        precondition(
          simd_distance(palms[0].simdWorldPosition, load.simdConvertPosition(support, to: nil))
            < 0.001)
      }
      return
    case "glass", "stone", "shingles", "flowers", "plaster":
      across = true
      forward = material == "glass" ? 0.23 : 0.31
      grip = V(-0.065, material == "glass" ? -0.11 : -0.072, 0.2)
    default:
      across = false
      forward = 0.268
      switch material {
      case "rose cutting": grip = V(0.154, -0.016, 0)
      case "sheaf": grip = V(0.106, 0, 0)
      case "honey", "lanterns": grip = V(0.093, -0.024, 0)
      case "seeds": grip = V(0.12, -0.033, 0)
      case "tea set": grip = V(0.149, -0.088, 0)
      case "flour": grip = V(0.162, -0.063, 0)
      case "apples": grip = V(0.18, -0.055, 0)
      default: grip = V(0.17, -0.039, 0)
      }
    }
    load.position = SCNVector3(0, (material == "glass" ? 0.125 : 0.185) + 0.007 * abs(sway), forward)
    load.eulerAngles = SCNVector3(
      -body.eulerAngles.x * 0.74, across ? Double.pi / 2 : 0, 0.032 * sway)
    for i in 0...1 {
      var target = grip
      if i == 0 {
        if across { target.z *= -1 } else { target.x *= -1 }
      }
      reach(i, to: load.simdConvertPosition(target, to: body))
      if preview {
        precondition(
          simd_distance(palms[i].simdWorldPosition, load.simdConvertPosition(target, to: nil))
            < 0.001)
      }
    }
  }

  func climb(_ visit: Upstairs, at time: Double, site: Node, project: Project) {
    let f = visit.ascent(at: time)
    let high = min(1, f / 0.78)
    let across = max(0, (f - 0.78) / 0.22)
    let x = project.ladderOffset * (1 - across)
    let top = site.convertPosition(SCNVector3(x, 1.82, 2.34 - 0.57 * across), to: root.parent)
    let base = root.position
    root.position = SCNVector3(
      base.x + (top.x - base.x) * high, base.y + (top.y - base.y) * high,
      base.z + (top.z - base.z) * high)
    root.eulerAngles.y = Double.pi * (1 - across) + site.eulerAngles.y
    for j in 0...1 {
      let step = sin(f * 34) * (j == 0 ? 1.0 : -1.0)
      arms[j].eulerAngles.x = (-2.15 + 0.64 * step) * (1 - across) - 0.56 * across
      legs[j].eulerAngles.x = (-0.49 + 0.43 * step) * (1 - across)
      knees[j].eulerAngles.x = (0.54 - 0.42 * step) * (1 - across)
    }
  }
  func animate(_ original: Person, _ world: World, _ index: Int) {
    let p = original.bridgeWalker
    let glance = p.bridgeStep?.glance ?? 0
    jointedArms.isHidden = true
    heldLamp.isHidden = true
    for j in 0...1 {
      sleeves[j].isHidden = false
      forearms[j].isHidden = false
      palms[j].isHidden = false
    }
    head.eulerAngles.z = 0
    body.eulerAngles.y = 0
    for arm in arms { arm.isHidden = false }
    let a = p.position
    let b = original.nextStep
    let t = world.time
    let phase = t + Double(index) * 1.71
    let walking = original.position.distance(b) > 0.001
    let stride = walking ? -cos((p.gaitCycle ?? 0) * 2 * .pi) : 0
    let falloff = a.z < 0 ? 1.0 : 1.0 / 2.38
    var lane = a.z + Ground.lane(a.x) * max(0, 1 - abs(a.z) * (a.x > 5.97 ? falloff : 1.0))
    // Project bakery stops onto the apron in front of the deep display case.
    // Keep the same position on the return trip as the activity changes.
    let apron = Ground.fade((a.x + 2.5) / 0.4) * Ground.fade((0.72 - a.x) / 0.44)
    if a.z < 0 { lane += apron * min(-a.z, 1.0) * Ground.fade((a.z + 1.8) / 0.78) * 0.925 }
    // Keep the same passing side through an overtake, even as x ordering reverses.
    // Fade back to the route centre at doorways and take a side on the arch.
    if abs(a.z) < 0.48 {
      var shift = 0.0
      for (j, peer) in world.people.enumerated() where j != index {
        let other = peer.position
        let close = Ground.fade((1.24 - abs(other.x - a.x)) / 0.74)
        shift += (index < j ? -1 : 1) * close * Ground.fade(1 - abs(other.z) / 0.48)
      }
      lane += min(1, max(-1, shift)) * 0.28 * Ground.fade(1 - abs(a.z) / 0.48)
    }
    // The table stands pondward of the path. Bend the bakery lane behind
    // the guests so arrivals step up to their plates from the shop side.
    var atTable = 0.0
    if world.orchard?.feast != nil {
      let near = Ground.fade((2.08 - abs(a.x + 0.84)) / 0.53)
      let seat = -1.82 + 0.49 * Double(index)
      atTable = Ground.fade(1 - abs(a.x - seat) / 0.28) * Ground.fade(-a.z / 0.64)
        * Ground.fade((a.z + 1.12) / 0.35)
      let aisle = -0.91 + 0.18 * lane
      let behind = near * Ground.fade((a.z + 1.52) / 0.53) * Ground.fade((0.85 - a.z) / 0.58)
      lane += behind * (aisle + atTable * (-0.49 - aisle) - lane)
    }
    if let step = p.bridgeStep { lane += step.blend * (step.side - lane) }
    // The lane turns inland over the landing threshold. Keep walkers off
    // the water between the two mooring walks when the deck is in place.
    var deck = 0.0
    if abs(a.x - 8) < 1.95,
      let house = world.projects.first(where: { $0.isBoathouse && $0.pieces >= 2 }) {
      // Turn onto the landing only after both boots clear the parapet.
      let approach = Ground.fade((1.95 - abs(a.x - 8)) / 0.54)
        * Ground.fade((a.x - Bridge.centre - Bridge.reach) / 0.37)
      let frontage = Ground.fade((a.z + 0.6) / 0.6) * (1 - Ground.fade(a.z / 1.24))
      lane += approach * frontage * (0.19 + 0.54 * a.z - lane)
      deck = Ground.fade((house.width * 0.41 + 0.37 - abs(a.x - 8)) / 0.27)
        * Ground.fade((lane + 0.09) / 0.18)
    }
    let crossing = abs(a.x - Bridge.centre) < Bridge.reach && abs(a.z) < 0.5
    var rise =
      crossing
      ? Bridge.deck(a.x - Bridge.centre)
      : (a.z > 0.92 ? 0.135 : Ground.height(a.x, lane) * (1 - deck) + 0.151 * deck)
    // The lower rush grows beside a raised mossy lip.
    rise += 0.143 * Ground.fade(1 - a.distance(World.brookPoint) / 0.51)
    // Both the walk in and the return route use the same landing boards.
    // The seat reservation is already released on the way out.
    if (4.45...6.231).contains(a.x), (-1.76 ... -0.39).contains(a.z),
      world.projects.contains(where: { $0.isBoathouse && $0.pieces >= 2 })
    {
      let platform = Ground.fade((-a.z - 0.39) / 0.21) * Ground.fade((a.z + 1.76) / 0.21)
      lane += platform * (a.z - lane)
      rise += platform * (Ground.benchHeight - rise)
      deck = max(deck, platform)
    }
    let baking = !walking && ["baking", "baking pies"].contains(p.activity)
    let fishing = !walking && p.activity == "fishing"
    let working =
      !walking
      && (p.shelfTask != nil || p.additionTask?.phase == .installing || p.activity.hasPrefix("making a ")
        || ["woodworking", "building", "cutting hazel"].contains(p.activity))
    let tending =
      !walking
      && [
        ReedReserve.planting, ReedReserve.collecting, "sowing wheat", "cutting wheat", "sowing wildflowers", "collecting honey", "picking apples",
        "planting a tree", "planting a climbing rose", "training a climbing rose", "weaving a trellis",
        "watering the orchard", "grafting a tree", "gardening",
      ].contains(p.activity)
    let hemming = !walking && p.activity == "eating pie" && world.orchard?.feast?.stitching(p.name) == true
    let eating = !walking && !hemming && ["lunch", "eating pie", "sharing supper"].contains(p.activity)
    let resting = !walking && p.activity == "resting"
    // Fan out the bakery's lunch places so neighbours can lift their bowls.
    let spacing = apron * Ground.fade(-a.z / 0.74) * Ground.fade((a.z + 1.38) / 0.64)
    var seatX = a.x + 0.36 * (a.x + 0.94) * spacing * (world.orchard?.feast == nil ? 1 : 0)
    seatX += atTable * (-0.84 + Double(index - 2) * 0.52 - seatX)
    if let site = world.projects.last, let job = site.installation, job.worker != p.name,
      p.slot != nil || p.activity == "building" {
      let near = Ground.fade((1.1 - abs(a.x - site.site.x)) / 0.7)
      let priority = world.people.prefix(index).filter {
        $0.name != job.worker && ($0.activity == "building" || $0.slot != nil)
          && $0.position.distance(a) < 0.55
      }.count
      seatX += (priority % 2 == 0 ? -0.59 : 0.59) * near
    }
    root.position = SCNVector3(seatX, rise + (fishing ? 0.024 : 0), lane)
    var turn = walking ? atan2(b.x - original.position.x, b.z - original.position.z) : 0
    if p.lampWork != nil && !walking {
      turn = 0
    } else if p.pennantWork?.phase == .rigging {
      turn = 2.9
    } else if p.activity == "watching the pennants" {
      turn = 2.28
    } else if baking {
      turn = Double.pi + 0.3 * sin(phase * 0.8)
    } else if fishing {
      turn = Tackle.yaw(at: a)
    } else if tending {
      turn = p.roseWork == nil ? 1.35 : Double.pi
    } else if working {
      if p.activity == "making a carved bench" {
        turn = -.pi + 0.39
      } else {
        turn = p.cutting != nil ? -.pi / 2 : p.additionTask == nil ? -0.64 : Double.pi
      }
    } else if !walking && !resting,
      let peer = world.people.filter({
        $0.name != p.name && $0.position.distance(a) < 1
          && $0.position.distance($0.nextStep) < 0.001
      }).min(by: { $0.position.distance(a) < $1.position.distance(a) })
    {
      turn = atan2(peer.position.x - a.x, peer.position.z - a.z) * 0.77
    }
    if !walking && atTable > 0.99 {
      turn = Double(2 - index) * 0.24 + 0.13 * sin(phase * 0.63)
    }
    root.eulerAngles.y = turn
    body.position = SCNVector3(0, 0.26 + 0.005 * sin(phase * 2.3), 0)
    body.eulerAngles.z = 0
    body.eulerAngles.x = working || tending ? 0.32 + 0.14 * sin(phase * 3) : walking ? 0.085 : 0
    head.eulerAngles.y = walking ? 0.05 * stride : 0.23 * sin(phase * 0.74)
    head.eulerAngles.x = resting ? 0.37 : 0.048 * sin(phase * 1.94)
    head.eulerAngles.y += 0.55 * glance
    head.eulerAngles.x += 0.15 * glance
    let asleep = resting && p.life?.benchSeat == nil
    let opening = asleep ? 0.065 : Self.eyelid(time: t, index: index)
    for eye in eyes { eye.scale.y = opening }
    for iris in irises {
      iris.position.x = 0.002 * tanh(3.2 * sin(phase * 1.41)) + 0.002 * glance
      iris.position.y = working || eating || tending ? -0.003 : 0
    }
    let present =
      p.activity == ReedReserve.planting && walking ? "iris roots" :
      p.activity == "bringing honey" ? "honey" : p.activity == "sowing wildflowers" ? "seeds" : nil
    let cargo = p.kindling != nil && p.basket == nil ? "apple wood" : p.cutting != nil && p.carrying ? "hazel" : p.basket == nil ? p.load ?? p.carryingForFriend ?? present : "apples"
    let pane = cargo == "glass" && p.slot == 13 ? world.projects.last?.loftGlass : nil
    let pact = p.slot == 14 ? world.projects.last?.netPact : nil
    let cargoKey = pact.map { "net-" + $0.firstColour } ?? pane?.pattern.rawValue ?? (cargo == "apples" ? "apples-\(p.appleBatch?.count ?? 6)" : cargo)
    let label = cargo == "rose cutting" ? "rose cutting" + (p.roseWork?.rose.ribbon ?? "") : cargoKey
    if p.lampWork == nil, let material = cargo, load.name != label {
      load.childNodes.forEach { $0.removeFromParentNode() }
      if material == "rose cutting", let rose = p.roseWork?.rose {
        let sprig = load.add(0, -0.085, 0)
        sprig.scale = SCNVector3(0.8, 0.8, 0.8)
        sprig.rosePot(trellis: false, ribbon: rose.ribbon)
        sprig.climbingRose(stage: 1, variety: rose.variety, seed: Int(rose.planted), winter: false, bloom: false)
      } else if material == "iris roots" {
        load.irisRoots()
      } else if material == "shelf boards" {
        load.shelfBundle(p.coat)
      } else if material == "pennant", let flag = p.pennantWork?.cloth {
        load.foldedPennant(flag.field, flag.edging)
      } else if material == "hazel" {
        load.hazelBundle()
      } else if material == "apples" {
        load.fruitBasket(p.appleBatch?.count ?? 6)
        if p.kindling != nil { load.add(0, -0.044, 0.175).appleWood() }
      } else if material == "apple wood" {
        load.appleWood()
      } else {
        load.cargo(material, pane: pane)
        if let pact { load.netBundle(pact) }
      }
      load.name = label
    }
    load.isHidden = p.lampWork != nil
      || (p.kindling == nil && present == nil && !p.carrying && p.basket == nil && p.carryingForFriend == nil)
    hammer.eulerAngles.x = 0
    hammer.position = SCNVector3Zero
    hammer.isHidden = !working || p.cutting != nil
    hatchet.isHidden = !working || p.cutting == nil
    if eating {
      let food = p.activity == "lunch" ? p.lunchLoaf?.kind.rawValue ?? "soup" : "pie"
      if bread.name != food {
        bread.childNodes.forEach { $0.removeFromParentNode() }
        let snack = bread.add(0, -0.242, 0.051)
        if let kind = Bread(rawValue: food) {
          snack.scale = SCNVector3(0.62, 0.62, 0.62)
          snack.crust(kind)
        } else if food == "soup" {
          snack.add(
            0, 0, 0, SCNCone(topRadius: 0.094, bottomRadius: 0.043, height: 0.076), "90B2BC")
          snack.add(0, 0.038, 0, SCNCylinder(radius: 0.08, height: 0.009), "E7A642")
        } else {
          snack.appleSlice(honey: world.orchard?.feast?.honey != nil)
        }
        bread.name = food
      }
    }
    bread.isHidden = !eating
    rod.isHidden = !fishing
    for j in 0...1 {
      let step = j == 0 ? stride : -stride
      legs[j].position.y = 0.26
      legs[j].eulerAngles.x = fishing ? -1.36 : 0
      knees[j].eulerAngles.x = fishing ? 1.21 + 0.11 * sin(t * 2 + Double(j)) : 0
      boots[j].position.y = -0.077
      boots[j].eulerAngles.x = 0
      arms[j].eulerAngles.x = load.isHidden && !fishing ? -step * 0.48 : -1.23
      arms[j].eulerAngles.z = 0
      if baking { arms[j].eulerAngles.x = -1.64 + 0.37 * sin(phase * 3.7 + Double(j) * 0.74) }
      if tending { arms[j].eulerAngles.x = -1.48 + (j == 0 ? 0.56 : -0.33) * sin(t * 3) }
    }
    sewing.isHidden = !hemming && p.pennantWork?.phase != .sewing || walking
    if p.pennantWork?.phase == .rigging {
      head.eulerAngles.x = -0.53
      for j in 0...1 {
        arms[j].eulerAngles.x = -2.24 + (j == 0 ? 1.0 : -1.0) * 0.64 * sin(4 * t)
      }
    } else if p.activity == "watching the pennants" {
      head.eulerAngles.x = -0.56
    } else if hemming || (p.pennantWork?.phase == .sewing && !walking) {
      head.eulerAngles.x = 0.38
      reach(0, to: SIMD3<Float>(-0.127, 0.145, 0.237))
      reach(1, to: SIMD3<Float>(0.079, Float(0.238 + 0.063 * sin(5 * t)), 0.25))
    }
    if walking && p.activity != "rowing" && p.activity != "riding in the skiff" {
      walk(p, turn: turn, crossing: crossing, deck: deck)
    }
    if !load.isHidden, let cargo {
      let d = a.x - Bridge.centre
      let slope = atan2(Bridge.deck(d + 0.68) - Bridge.deck(d - 0.68), 1.36)
      if pane != nil {
        body.eulerAngles.y = -0.38
        head.eulerAngles.y += 0.30
      }
      carry(cargo, sway: stride, slope: slope * sin(turn) * (p.bridgeStep?.blend ?? 0))
    }
    let passenger = p.activity == "riding in the skiff"
    if passenger || p.activity == "rowing", let pose = world.boatPose {
      let f = pose.boarding
      root.position = SCNVector3(
        a.x, 0.17 * (1 - f) + (-0.097 + 0.024 * sin(t * 1.77)) * f + 0.17 * sin(f * Double.pi), a.z)
      root.eulerAngles.y = pose.yaw + (passenger ? 0 : Double.pi)
      let sway = passenger ? 0.21 * sin(t * 1.77) : pose.rowing ? sin(pose.stroke) * (1 - world.liftedOars) : 0
      body.eulerAngles.x = passenger ? 0.11 + sway * 0.21 : 0.23 - sway * 0.34
      if passenger {
        head.eulerAngles.y = 0.53 * sin(phase * 0.47)
        head.eulerAngles.x = 0.093 * sin(phase * 1.53)
      }
      for i in 0...1 {
        legs[i].eulerAngles.x = -1.39 * f
        knees[i].eulerAngles.x = 1.03 * f
        arms[i].eulerAngles.x = passenger ? -0.72 + sway * 0.25 : -1.11 - 0.48 * sway
        arms[i].eulerAngles.z = (i == 0 ? -0.18 : 0.18)
      }
    }
    if working { arms[1].eulerAngles.x = -1.34 + 0.84 * sin(phase * 5) }
    if p.shelfTask?.phase == .fitting {
      let climb = Ground.fade((14 - p.wait) / 1.45) * Ground.fade(p.wait / 1.45)
      root.position = SCNVector3(a.x + climb * 0.34, 0.18 + climb * 0.336, 1.18)
      root.eulerAngles.y = 3.68
      body.eulerAngles.x = 0.05
      head.eulerAngles.x = -0.34
      arms[0].eulerAngles.x = -2.12
      arms[1].eulerAngles.x = -2.11 + 0.54 * sin(phase * 6)
    }
    if eating {
      arms[0].eulerAngles.x = -1.87 - 0.54 * sin(phase * 2)
      arms[0].eulerAngles.z = 0.48
    }
    if fishing { tackle.pose(self, p, world) }
    if resting, p.life?.benchSeat != nil { sit(p, in: world, phase: phase) }
    mouth.isHidden = true
    for (i, brow) in brows.enumerated() {
      let side = i == 0 ? -1.0 : 1.0
      brow.position.y = 0.047 - (1 - opening) * 0.005
      brow.eulerAngles.z = side * (working ? 0.115 : -0.1)
    }
    if !walking, let chat = world.conversation(with: p),
      let other = world.people.first(where: {
        $0.name == (chat.first == p.name ? chat.second : chat.first)
      })
    {
      let elapsed = t - chat.started
      let speaking = chat.speaker(at: t) == p.name
      let beat = elapsed.truncatingRemainder(dividingBy: 2)
      let emphasis = Ground.fade(beat / 0.32) * Ground.fade((2 - beat) / 0.39)
      let attention =
        Ground.fade(elapsed / 0.34) * Ground.fade((Conversation.duration - elapsed) / 0.46)
      let target = atan2(other.position.x - a.x, other.position.z - a.z)
      let angle = atan2(sin(target - turn), cos(target - turn))
      if working {
        // Roll the tool around the grip to rest beside the leg.
        hammer.eulerAngles.x = 0.89 * attention
        hammer.position.y = -0.225 * (1 - cos(hammer.eulerAngles.x))
        hammer.position.z = 0.225 * sin(hammer.eulerAngles.x)
        arms[1].eulerAngles.z += 0.25 * attention
      }
      if working || tending {
        body.eulerAngles.x *= 1 - attention
        arms[1].eulerAngles.x *= 1 - 0.85 * attention
        if tending { arms[0].eulerAngles.x *= 1 - 0.91 * attention }
      }
      let pivot = fishing || resting ? 0.0 : 0.59
      let face = eating ? target * 0.39 : turn + angle * pivot
      root.eulerAngles.y += attention * (face - turn)
      if eating {
        arms[0].eulerAngles.x += attention * (-1.31 - arms[0].eulerAngles.x)
        arms[0].eulerAngles.z -= attention * 0.29
      }
      head.eulerAngles.z = (speaking ? 0.074 : -0.104) * emphasis
      for brow in brows { brow.position.y += emphasis * (speaking ? 0.012 : 0.005) }
      if speaking {
        mouth.isHidden = false
        mouth.scale.y = 0.08 + emphasis * (0.62 + 0.41 * sin(beat * 20) + 0.12 * sin(beat * 31))
        mouth.scale.x = 0.87 + 0.19 * cos(beat * 15)
        if !baking && !fishing && !resting && !eating && load.isHidden && p.lampWork == nil {
          gesture(p, beat: beat, strength: emphasis, hammerInHand: !hammer.isHidden)
        }
      }
    }
    if let task = p.lampWork { tendLight(task, p, phase: phase, walking: walking) }
  }
}

extension Villager {
  /// Follow the actual flight, including the return to a reed during rain.
  func watchLight(_ light: Firefly, over bed: FlowerBed, remaining: Double) {
    let attention = Ground.fade((22 - remaining) / 1.4) * Ground.fade(remaining / 1.6)
    let weight = Ground.fade(light.glow / 0.72)
    let x = bed.place.x + (light.point.x - bed.place.x) * weight
    let z = bed.place.z + (light.point.z - bed.place.z) * weight
    let height = 0.65 + (light.height - 0.65) * weight
    let lean = (0.08 + 0.12 * weight) * attention
    let facing = atan2(bed.place.x - root.position.x, bed.place.z - root.position.z)
    root.eulerAngles.y = facing * 0.85
    body.eulerAngles.x = lean
    let pos = head.worldPosition
    head.eulerAngles.y = max(-0.63, min(0.63, atan2(x - pos.x, z - pos.z) - root.eulerAngles.y)) * attention
    head.eulerAngles.x = (atan2(pos.y - height, hypot(x - pos.x, z - pos.z)) - lean) * attention
    head.eulerAngles.z = (light.answering ? -0.09 : 0.09) * attention * weight
    for arm in arms { arm.eulerAngles.x = -lean }
  }

  func watch(_ dragonfly: Node, time: Double, remaining: Double) {
    let focus = Ground.fade((26 - remaining) / 1.2) * Ground.fade(remaining / 1.2)
    let to = dragonfly.worldPosition
    root.eulerAngles.y = -1.33
    let headPos = head.worldPosition
    let dx = to.x - headPos.x, dz = to.z - headPos.z
    let yaw = atan2(dx, dz) - root.eulerAngles.y
    let pitch = atan2(headPos.y - to.y, hypot(dx, dz))
    let lean = (0.21 + 0.045 * sin(1.7 * time)) * focus
    body.eulerAngles.x = lean
    head.eulerAngles.y = max(-0.68, min(0.68, yaw)) * focus
    head.eulerAngles.x = (min(0.45, max(-0.29, pitch)) - lean) * focus
    head.eulerAngles.z = 0.115 * sin(time * 1.16) * focus
    arms[0].eulerAngles.x = -lean - 0.18 * focus
    arms[1].eulerAngles.x = -lean
  }
}
