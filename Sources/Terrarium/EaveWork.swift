import SceneKit
import Village

/// The joinery comes with the shutters. Glass and living plants arrive
/// later. A delivery stacked in the yard cannot advance any of these groups.
final class EaveWork {
  private let trim: Node
  private let stage: Int
  private let planting: Int
  private var leaves: Node?
  private var blooms: Node?
  private var pendants = [Node]()
  private var glows = [Node]()
  private var glass: SCNMaterial?
  private var lightLevel = -1

  init?(_ parent: Node, project: Project) {
    guard let design = project.design else { return nil }
    stage = project.pieces + (project.installation == nil ? 0 : 1)
    guard stage >= 13 else { return nil }
    planting = project.isBoathouse ? 15 : 16
    trim = parent.add(0, 1.64, 1.26)
    trim.name = design.eaves.rawValue
    switch design.eaves {
    case .carved:
      trim.carvedEaves(project)
    case .flowering:
      trim.flowerEaves(project, planted: stage >= planting)
      leaves = trim.childNode(withName: "Eave foliage", recursively: true)
      blooms = trim.childNode(withName: "Eave blossoms", recursively: true)
    case .lanterns:
      hangLights(project)
    }
  }

  func update(_ project: Project, time: Double, growth: Double, daylight: Double, wind: Double) {
    let fitting = project.installation?.progress(at: time) ?? 1
    let seat = stage == 13 ? Ground.fade((fitting - 0.32) / 0.59) : 1
    trim.isHidden = seat == 0
    trim.position.y = 1.64 - 0.59 * (1 - seat)
    trim.position.z = 1.26 + 0.34 * (1 - seat)
    if let leaves, let blooms {
      let planted = stage == planting ? Ground.fade((fitting - 0.22) / 0.7) : 1
      leaves.isHidden = planted == 0 || growth < 0.01
      leaves.opacity = min(1, 2 * growth) * planted
      blooms.isHidden = planted == 0 || growth < 0.14
      blooms.opacity = Ground.fade((growth - 0.14) / 0.64) * planted
    }
    guard let glass else { return }
    // A cool empty pane in sunlight warms to honey as the sun goes down.
    let level = Int((1 - daylight) * 32)
    if level != lightLevel {
      lightLevel = level
      glass.emission.contents = color("552B11").blended(withFraction: Double(level) / 32, of: color("FFAA37"))
    }
    for (i, light) in pendants.enumerated() {
      let hung = stage == 14 ? Ground.fade((fitting - 0.43 * Double(i)) / 0.49) : 1
      let phase = 1.78 * time + 2.77 * Double(i) + project.width
      light.isHidden = hung == 0
      light.position.y = -0.44 * (1 - hung)
      light.position.z = 0.23 * (1 - hung)
      light.eulerAngles.z = (0.026 + 0.075 * wind) * sin(phase) * sin(0.39 * phase)
      glows[i].opacity = hung * (1 - daylight) * (0.28 + 0.018 * sin(phase * 2.6))
    }
  }

  private func hangLights(_ site: Project) {
    let pane = SCNMaterial()
    pane.diffuse.contents = color("F69E45")
    pane.lightingModel = .lambert
    let rails = Node()
    let lantern = Node()
    let bronze = "633620"
    let brass = "CB8A43"
    let length = 0.036 + 0.026 * (1 + sin(317 * site.width))
    for sign in [-1.0, 1.0] {
      let x = sign * (site.width / 2 - (site.isBoathouse ? 0.19 : 0.14))
      let arm = rails.add(x, 0, 0)
      arm.box(0, -0.06, -0.20, 0.089, 0.32, 0.095, "6E402A")
      arm.box(0, 0.034, 0.009, 0.083, 0.081, 0.55, "985E36")
      arm.box(0, -0.08, -0.022, 0.058, 0.055, 0.37, "BA7B49").eulerAngles.x = -0.56
      arm.ball(0, 0.034, 0.295, 0.034, 0.034, 0.016, brass)
      let ring = SCNTorus(ringRadius: 0.029, pipeRadius: 0.007)
      ring.ringSegmentCount = 12
      ring.pipeSegmentCount = 5
      arm.add(0, -0.009, 0.219, ring, bronze).eulerAngles.z = .pi / 2
      if stage >= 14 {
        let pivot = trim.add(x, 0, 0)
        pivot.name = "Eave lantern"
        pendants.append(pivot)
      }
    }
    let brackets = rails.flattenedClone()
    brackets.name = "Eave brackets"
    trim.addChildNode(brackets)
    guard stage >= 14 else { return }
    glass = pane
    let facets = site.width > 2.76 ? 8 : 6
    func cap(_ y: Double, _ top: Double, _ bottom: Double, _ height: Double, _ tint: String) {
      let shell = SCNCone(topRadius: top, bottomRadius: bottom, height: height)
      shell.radialSegmentCount = facets
      lantern.add(0, y, 0, shell, tint)
    }
    cap(0.21 + length / 2, 0.01, 0.01, length, bronze)
    cap(0.198, 0.019, 0.038, 0.032, brass)
    cap(0.15, 0.037, 0.137, 0.07, bronze)
    cap(0.111, 0.139, 0.135, 0.012, brass)
    cap(0.094, 0.114, 0.108, 0.024, bronze)
    cap(-0.107, 0.086, 0.085, 0.019, brass)
    cap(-0.13, 0.098, 0.039, 0.033, bronze)
    lantern.ball(0, -0.157, 0, 0.02, 0.032, 0.02, brass)
    let shade = SCNCone(topRadius: 0.106, bottomRadius: 0.078, height: 0.189)
    shade.radialSegmentCount = facets
    shade.firstMaterial = pane
    for k in 0..<facets {
      let rib = lantern.add(0, 0, 0)
      rib.eulerAngles.y = Double(k) * 2 * .pi / Double(facets)
      rib.box(0, -0.008, 0.093, 0.012, 0.202, 0.012, bronze).eulerAngles.x = 0.15
      rib.ball(0, 0.143, 0.105, 0.007, 0.012, 0.007, brass)
    }
    let frame = lantern.flattenedClone()
    // Keep the luminous glass separate from the fixed metalwork.
    let y = -0.22 - length
    for pivot in pendants {
      let fixture = frame.clone()
      fixture.position = SCNVector3(0, y, 0.219)
      pivot.addChildNode(fixture)
      let light = Node(geometry: shade)
      light.position = SCNVector3(0, y - 0.007, 0.219)
      light.castsShadow = false
      pivot.addChildNode(light)
      glows.append(pivot.haze(0, y, 0.347, 1.18, "FFA139", 0.44))
    }
  }
}
