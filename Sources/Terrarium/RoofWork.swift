import SceneKit
import Village

enum Shingling {
  static let start = 0.335
  static let span = 0.369
  static let impact = 0.72
  static func courses(scale: Double, style: Design.Roof?) -> Int {
    max(3, Int((scale * (style == .clay ? 6 : 5)).rounded()))
  }
  static func count(_ site: Project) -> Int {
    let scale = site.isBoathouse ? (hypot(site.width / 2, 0.9) + 0.47) / 1.72 : 1
    return courses(scale: scale, style: site.design?.roof)
  }
  static func strikes(_ job: Installation, count: Int, from: Double, to: Double) -> Bool {
    func beat(_ time: Double) -> Double {
      (job.progress(at: time) - start) / span * Double(count) - impact
    }
    let index = floor(beat(to))
    return index >= 0 && index < Double(count) && index > floor(beat(from))
  }
}

/// The eaves are fastened one course at a time. Position the hammer in
/// ladder space and solve the arm back to its handle, including on a sloping roof.
final class RoofWork {
  let ladder: Node
  let tool = Node()
  let top: Double
  let count: Int
  private let face: Node
  private var pins = [Node]()

  init(frame: Node, landing: Bool, count: Int) {
    ladder = frame
    top = landing ? 7 : 6
    self.count = count
    frame.roofLadder(height: landing ? 1.84 : 1.77)
    let level = top * 0.19 + 0.571
    // Short working batten clamped across the head of the ladder.
    frame.box(-0.301, level, -0.076, 0.31, 0.081, 0.072, "A4693C")
    for i in 0..<count {
      let pin = frame.add(-0.264 - 0.021 * Double(i), level, -0.023,
        SCNCylinder(radius: 0.009, height: 0.04), "DFA758")
      pin.eulerAngles.x = .pi / 2
      pins.append(pin)
    }
    frame.addChildNode(tool)
    tool.name = "Slater's hammer"
    let haft = tool.add(0, 0.036, -0.028, SCNCylinder(radius: 0.019, height: 0.242), "AD6730")
    haft.eulerAngles.x = -0.69
    let steel = tool.box(0, 0.139, -0.116, 0.061, 0.064, 0.137, "434751")
    steel.geometry?.firstMaterial?.emission.contents = color("28262A")
    face = tool.add(0, 0.139, -0.193, SCNCylinder(radius: 0.035, height: 0.027), "A5A5A4")
    face.eulerAngles.x = .pi / 2
    tool.ball(0, 0.139, -0.046, 0.029, 0.029, 0.039, "625D56")
  }

  func strokes(_ p: Double) -> Double {
    max(0, min(1, (p - Shingling.start) / Shingling.span)) * Double(count)
  }

  func seat(_ index: Int, progress: Double) -> Double {
    Ground.fade((strokes(progress) - Double(index) - 0.03) / 0.69)
  }

  func pose(_ actor: Villager, at p: Double, rung: Double, approach: Double) {
    let beats = strokes(p)
    let index = min(count - 1, Int(beats))
    let phase = beats - Double(index)
    let contact = Ground.fade((phase - Shingling.impact) / 0.09)
    for (i, pin) in pins.enumerated() {
      pin.position.z = -0.023 - 0.032 * (i < index ? 1 : i == index ? contact : 0)
    }
    let recoil = Ground.fade((phase - 0.81) / 0.19)
    let lift = 0.16 + 0.84 * Ground.fade(phase / 0.48)
      - Ground.fade((phase - 0.48) / 0.24) + 0.16 * recoil
    let shift = index == 0 ? 0 : Ground.fade(phase / 0.38) - 1
    tool.position = SCNVector3(-0.264 - 0.021 * (Double(index) + shift),
      top * 0.19 + 0.432, 0.2035 - 0.032 * (contact - recoil) + lift * 0.056)
    tool.eulerAngles.x = 1.06 * lift
    let work = Ground.fade((p - 0.304) / 0.031) - Ground.fade((p - (Shingling.start + Shingling.span)) / 0.032)
    tool.isHidden = work < 0.98
    actor.hammer.isHidden = true
    actor.body.eulerAngles.x = 0.155 + 0.053 * work * (1 - lift)
    actor.head.eulerAngles.x = -0.29 + work * (0.29 - 0.088 * lift)
    actor.head.eulerAngles.y = 0.51 * work
    actor.climbLadder(ladder, rung: rung, top: Int(top), approach: approach)
    guard approach > 0 else { return }
    for i in 0...1 {
      let side = i == 0 ? 1.0 : -1.0
      // Slide one grip upwards while the opposite hand braces on the stile.
      let step = 0.5 * (rung + Double(i))
      let travel = step - floor(step)
      let brace = 2 * (floor(step) + Ground.fade(2 * travel)) - Double(i)
      let grip = SCNVector3(0.205 * side, 0.19 * (brace + 2.39), 0.042)
      var goal = ladder.simdConvertPosition(SIMD3<Float>(grip), to: actor.body)
      if i == 1 {
        let handle = tool.simdConvertPosition(.zero, to: actor.body)
        goal += (handle - goal) * Float(work)
      }
      let rest = actor.arms[i].simdPosition + SIMD3<Float>(0, -0.221, 0)
      actor.reach(i, to: rest + (goal - rest) * Float(approach))
      if preview && approach == 1 {
        precondition(simd_distance(actor.palms[i].simdWorldPosition,
          actor.body.simdConvertPosition(goal, to: nil)) < 0.001)
      }
    }
    if preview && phase >= Shingling.impact && phase <= 0.81 {
      let strike = face.simdConvertPosition([0, -0.0135, 0], to: ladder)
      let pin = pins[index].simdPosition + SIMD3<Float>(0, 0, 0.02)
      precondition(simd_distance(strike, pin) < 0.001)
    }
  }
}
