import SceneKit
import Village

/// The current delivery is a separate subtree until its joints are fixed.
/// All transforms are evaluated at absolute village time, including after a restore.
final class Raising {
  let work: Installation
  let batch: Node
  let stage: Int
  let landing: Bool
  private var parts: [(Node, SCNVector3)] = []
  private var courses: [Node] = []
  private var slings: [Node] = []
  private var masonry: Node?
  private var courseHeight = 0.0
  private var pane: Node?
  private var purchase: Node?
  private var haul: Node?
  private var roof: RoofWork?
  private var block = SCNVector3Zero
  private var posts: Bool { landing ? (3...4).contains(stage) : (2...4).contains(stage) }
  private var lifting: Bool { posts || (5...(landing ? 7 : 6)).contains(stage) }

  init(_ site: Node, _ project: Project, _ job: Installation) {
    work = job
    stage = job.slot + 1
    landing = project.isBoathouse
    batch = site.add(0, 0, 0)
    batch.name = "Fitting " + project.supplies[job.slot]
    if landing {
      batch.boatHouse(project, assembling: true)
    } else {
      batch.house(
        project.width, project.roof, stage, style: project.design?.roof,
        craft: project.design?.eaves, front: project.frontPlan, hearth: project.hearth, assembling: true)
    }
    for node in batch.childNodes {
      parts.append((node, node.position))
      node.enumerateChildNodes { part, _ in
        if part.name == "Course" { self.courses.append(part) }
      }
    }
    courses.reverse()
    if preview { precondition(!parts.isEmpty && job.slot == project.pieces) }
    if lifting { rig(project.width) }
    if let stack = batch.childNode(withName: "Chimney", recursively: false),
      stack.childNodes.first?.name == "Masonry" {
      masonry = stack
      masonHoist(width: project.width, centre: stack.position.x)
    }
    if let window = batch.childNode(withName: "Loft glazing", recursively: false) {
      pane = window
      // Hang a small pulley from the ridge pole. The bridle catches
      // the oak frame at two points without loading the glass.
      block = SCNVector3(0, 2.54, 1.62)
      batch.box(0, 2.63, 1.39, 0.076, 0.081, 0.64, "9C6234")
      batch.ball(block.x, block.y, block.z, 0.051, 0.084, 0.049, "825030")
      func cord() -> Node {
        let strand = SCNCylinder(radius: 0.009, height: 1)
        strand.radialSegmentCount = 6
        return batch.add(0, 0, 0, strand, "DCC08B")
      }
      purchase = cord()
      haul = cord()
      slings = [cord(), cord()]
    }
    if !courses.isEmpty {
      if preview { precondition(courses.count == Shingling.count(project)) }
      let walk = project.width * 0.41 * (stage == 11 ? -1.0 : 1.0)
      let frame = batch.add(landing ? walk : -0.31, landing ? 0.18 : 0, 1.86)
      frame.name = "Roof ladder"
      frame.eulerAngles.x = landing ? -0.265 : -0.186
      roof = RoofWork(frame: frame, landing: landing, count: courses.count)
    }
  }

  private func lengthwise(_ n: Node, _ a: SCNVector3, _ b: SCNVector3) {
    let start = SIMD3<Float>(a)
    let end = SIMD3<Float>(b)
    let delta = end - start
    n.simdPosition = (start + end) / 2
    n.simdOrientation = simd_quatf(from: [0, 1, 0], to: simd_normalize(delta))
    n.simdScale.y = simd_length(delta)
  }

  // Put the mast beyond the left verge. A second sheave above the apron
  // turns the purchase down to the mason, clear of the finished tiles.
  private func masonHoist(width: Double, centre: Double) {
    let mast = -width * 0.5 - 0.48
    let rig = batch.add(0, 0, 0)
    rig.name = "Mason hoist"
    let height = 4.68
    rig.box(mast, height / 2, -0.30, 0.106, height, 0.105, "875335")
    rig.box((mast + centre) / 2, height, -0.30, centre - mast + 0.22, 0.104, 0.11, "B27D47")
    let brace = rig.box(0, 0, 0, 0.077, 1, 0.077, "855337")
    lengthwise(brace, SCNVector3(mast, height - 0.83, -0.30), SCNVector3(centre - 0.27, height, -0.30))
    let outer = -width * 0.5 - 0.42
    rig.box(outer, height, 0.68, 0.094, 0.09, 2.15, "996132")
    rig.box(outer, height / 2, 1.43, 0.09, height, 0.09, "855337")
    block = SCNVector3(outer, height - 0.13, 1.67)
    let pivot = SCNVector3(centre, height - 0.13, -0.30)
    let corner = SCNVector3(outer, height - 0.13, -0.30)
    for pin in [pivot, corner, block] {
      rig.ball(pin.x, pin.y, pin.z, 0.08, 0.12, 0.063, "62402B")
      rig.ball(pin.x, pin.y, pin.z + 0.052, 0.041, 0.041, 0.023, "D7984D")
    }
    func rope() -> Node {
      let line = SCNCylinder(radius: 0.011, height: 1)
      line.radialSegmentCount = 6
      return rig.add(0, 0, 0, line, "E4BE7D")
    }
    lengthwise(rope(), pivot, corner)
    lengthwise(rope(), corner, block)
    purchase = rope()
    haul = rope()
    slings = [rope(), rope()]
    for cord in slings { cord.name = "Stone sling" }
  }

  private func rig(_ width: Double) {
    let rig = batch.add(0, 0, 0)
    let half = width / 2
    block = SCNVector3(-0.32, stage < 6 ? 2.58 : 3.34, 0.25)
    for z in [-1.18, 1.16] {
      let spar = rig.box(0, 0, 0, 0.083, 1, 0.087, "AF7847")
      lengthwise(spar, SCNVector3(-half - 0.23, 0, z), block)
    }
    let stay = rig.add(0, 0, 0, SCNCylinder(radius: 0.012, height: 1), "BCA679")
    lengthwise(stay, block, SCNVector3(half + 0.25, 0, -1.12))
    rig.ball(block.x, block.y, block.z, 0.091, 0.125, 0.08, "76412A")
    rig.add(
      block.x, block.y, block.z + 0.068, SCNCylinder(radius: 0.054, height: 0.036),
      "E5B35B"
    ).eulerAngles.x = .pi / 2
    func rope() -> Node {
      let strand = SCNCylinder(radius: 0.012, height: 1)
      strand.radialSegmentCount = 6
      return rig.add(0, 0, 0, strand, "D8B379")
    }
    purchase = rope()
    haul = rope()
    for _ in 0..<min(2, parts.count) { slings.append(rope()) }
  }

  func pose(_ actor: Villager, time: Double, precipitation: Double) {
    let p = work.progress(at: time)
    func ease(_ start: Double, _ span: Double) -> Double { Ground.fade((p - start) / span) }
    let f = ease(0, 0.88)
    for (i, pair) in parts.enumerated() {
      let (node, goal) = pair
      if let window = node as? Casement { window.respond(to: precipitation) }
      let order = Double(i) / Double(max(1, parts.count - 1))
      if posts {
        // Hinge around the mortise. Paired landing uprights lie along the
        // slip, while the cottage posts lie across the stone sill.
        let half = landing ? 0.91 : 0.85
        let rotation: simd_quatf
        if landing {
          rotation = simd_quatf(
            angle: Float((1 - f) * (stage == 3 ? 1.36 : -1.36)), axis: [1, 0, 0])
        } else {
          // Bring the final pair up diagonally within the foundation.
          // Swinging outward would strike a neighbouring cottage.
          let axis: SIMD3<Float> = stage == 4 ? [goal.z < 0 ? 0.44 : -0.44, 0, 0.9] : [0, 0, -1]
          rotation = simd_quatf(angle: Float((1 - f) * 1.38), axis: simd_normalize(axis))
        }
        node.simdOrientation = rotation
        let foot = SIMD3<Float>(0, Float(half), 0)
        node.simdPosition = SIMD3<Float>(goal) - foot + rotation.act(foot)
        if preview {
          let base = node.convertPosition(SCNVector3(0, -half, 0), to: batch)
          precondition(
            simd_distance(SIMD3<Float>(base), SIMD3<Float>(goal) - [0, Float(half), 0]) < 0.001)
        }
      } else if lifting {
        let clearance = stage >= 6 && landing ? 1.85 : 0.23
        node.position.y = goal.y - max(0, goal.y - clearance) * (1 - f) + 0.085 * sin(f * .pi)
      } else if !courses.isEmpty {
        let cap = node.name == "Ridge"
        let seat = cap ? ease(0.86, 0.14) : ease(0, 0.21)
        node.isHidden = cap && seat == 0
        node.position.y = goal.y + 0.25 * (1 - seat)
      } else if node.name == "Chimney", !landing, node.childNodes.first?.name == "Masonry" {
        let courses = node.childNodes.filter { $0.name == "Masonry" }
        for (row, blocks) in courses.enumerated() {
          let seat = ease(Double(row) * 0.094, 0.094)
          blocks.isHidden = seat <= 0
          blocks.position.y = (1 - seat) * 0.19
          if seat > 0 {
            let base = row < 8 ? -0.148 + Double(row) * 0.132 : row == 8 ? 0.94 : 1.073
            courseHeight = base + blocks.position.y
          }
        }
      } else if landing && node.name == "Loft glazing" {
        let lift = ease(0.07, 0.63)
        let seat = ease(0.65, 0.29)
        node.position.y = 0.69 + (goal.y - 0.69) * lift
        node.position.z = goal.z + 0.47 * (1 - seat)
        node.eulerAngles.x = -0.14 * (1 - lift)
      } else if landing && node.name == "Drying net" {
        let tension = ease(0.14, 0.73)
        node.isHidden = p < 0.14
        node.position.y = goal.y - (1 - tension) * 0.36
        node.position.x = goal.x - (1 - tension) * 0.22
        node.eulerAngles.x = (1 - tension) * 0.27
      } else if landing && stage == 16 {
        node.position.y = goal.y + 0.32 * (1 - f)
        node.position.z = goal.z - 0.57 * (1 - f)
        node.eulerAngles.z = sin(4 * .pi * p) * 0.09 * (1 - f)
      } else {
        let local = ease(0.71 * order, 0.29)
        node.isHidden = local <= 0
        if let name = node.name, name.hasSuffix("joinery") || name.hasSuffix("glazing") {
          node.position.z = goal.z + 0.62 * (1 - local)
          node.eulerAngles.y = (name.hasPrefix("Door") ? -0.32 : 0.32) * (1 - local)
        }
        node.position.y = goal.y + (stage == 1 ? 0.43 : 0.14) * (1 - local)
      }
    }
    if let roof {
      for (i, row) in courses.enumerated() {
        let seat = roof.seat(i, progress: p)
        row.isHidden = seat == 0
        row.position.y = 0.15 * (1 - seat)
        row.position.z = 0.21 * (1 - seat)
      }
      let ladder = roof.ladder
      let approach = ease(0, 0.087) - ease(0.92, 0.08)
      let climb = ease(0.075, 0.26) - ease(0.704, 0.225)
      let rung = roof.top * climb
      let feet = ladder.convertPosition(SCNVector3(0, 0.19 * rung, 0.147), to: actor.root.parent)
      let base = actor.root.position
      actor.root.position = SCNVector3(
        base.x + (feet.x - base.x) * approach,
        base.y + (feet.y - base.y) * approach, base.z + (feet.z - base.z) * approach)
      actor.root.eulerAngles.y = .pi + (batch.parent?.eulerAngles.y ?? 0)
      roof.pose(actor, at: p, rung: rung, approach: approach)
    }
    guard let purchase, let haul else { return }
    let anchor = batch.convertPosition(block, to: actor.root.parent)
    let position = actor.root.position
    actor.root.eulerAngles.y = atan2(anchor.x - position.x, anchor.z - position.z)
    actor.hammer.isHidden = true
    let pull = masonry == nil ? 0.5 - 0.5 * cos(p * .pi * 8) :
      0.5 + 0.5 * cos(min(p, 0.94) * .pi * 2 / 0.094)
    actor.body.eulerAngles.x = 0.11 - 0.24 * pull
    actor.head.eulerAngles.x = -0.43 + 0.11 * pull
    let grip = SCNVector3(0, 0.65 - 0.21 * pull, 0.193)
    let top = actor.root.convertPosition(grip, to: batch)
    lengthwise(purchase, block, top)
    let free = actor.root.convertPosition(SCNVector3(0, 0.21, 0.241), to: batch)
    lengthwise(haul, top, free)
    for i in 0...1 {
      let target =
        SIMD3<Float>(grip) + SIMD3<Float>(i == 0 ? -0.026 : 0.026, i == 0 ? -0.073 : 0, 0)
      actor.reach(i, to: actor.root.simdConvertPosition(target, to: actor.body))
      if preview {
        let palm = actor.palms[i].simdWorldPosition
        precondition(simd_distance(palm, actor.root.simdConvertPosition(target, to: nil)) < 0.001)
      }
    }
    for (i, rope) in slings.enumerated() {
      if let masonry {
        let pin = SCNVector3(i == 0 ? -0.222 : 0.222, courseHeight, 0.03)
        lengthwise(rope, SCNVector3(masonry.position.x, 4.55, -0.30), masonry.convertPosition(pin, to: batch))
        rope.isHidden = p <= 0 || p >= 0.94
        continue
      }
      if let pane {
        let pin = SCNVector3(i == 0 ? -0.151 : 0.151, 0.156, 0.02)
        lengthwise(rope, block, pane.convertPosition(pin, to: batch))
        continue
      }
      let member = parts[i == 0 ? 0 : parts.count - 1].0
      let end = member.convertPosition(SCNVector3(0, posts ? 0.71 : 0, 0), to: batch)
      lengthwise(rope, block, end)
    }
  }
}
