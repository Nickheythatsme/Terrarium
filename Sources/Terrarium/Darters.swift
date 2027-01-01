import SceneKit
import Village

/// The two sheltered pools are a shelf apart. Each darter flies from the
/// same rush, pauses over the run, then backs up and lands on the seed head.
/// All movement comes from village time so a pause or save preserves the pose.
final class Darters {
  let node = Node()
  private struct Insect {
    let body: Node
    let wings: [Node]
    let perch: SCNVector3
    let reach: SCNVector3
  }
  private var insects = [Insect]()

  init() {
    let rushes = Node()
    for (sign, z, colour) in [(1.0, -3.72, "29C7D5"), (-1.0, -5.91, "E58643")] {
      let x = Ground.channel(z) + sign * (Ground.streamWidth(z) - 0.176)
      let water = Ground.shelf(z)
      let centre = SCNVector3(Ground.channel(z), water, z)
      let spray = rushes.add(x, water - 0.13, z)
      for j in 0..<11 {
        let a = Double(j) * 2.39996
        let reed = spray.add(sign * 0.055 * cos(a), 0, 0.081 * sin(a))
        reed.eulerAngles.y = a
        let height = 0.29 + 0.148 * cos(a * 3.78)
        let leaf = reed.ball(0, height * 0.53, 0.071, 0.014, height * 0.65, 0.018, "55763F")
        leaf.eulerAngles.x = 0.43
      }
      for j in 0...2 {
        let h = [0.62, 0.43, 0.51][j]
        let reed = spray.add(sign * 0.076 * Double(j), 0, -0.048 * Double(j))
        reed.eulerAngles.z = -sign * Double(j) * 0.106
        reed.add(0, h / 2, 0, SCNCylinder(radius: 0.006, height: h), "7A8C44")
        reed.ball(0, h - 0.034, 0, 0.018, 0.074, 0.018, "985939")
      }
      let perch = SCNVector3(x, water + 0.55, z)
      let rig = node.add(0, 0, 0)
      let shell = Node()
      shell.ball(0, 0, 0, 0.019, 0.018, 0.037, "18383F")
      for j in 0..<8 {
        let scale = 1 - Double(j) * 0.046
        let ring = shell.ball(0, 0, -0.026 - 0.016 * Double(j),
          0.011 * scale, 0.011 * scale, 0.011, j == 6 ? "153331" : colour)
        ring.geometry?.firstMaterial?.emission.contents = color(colour)
        ring.geometry?.firstMaterial?.emission.intensity = 0.54
      }
      for side in [-1.0, 1.0] {
        let eye = shell.ball(side * 0.011, 0.006, 0.038, 0.013, 0.014, 0.014, colour)
        eye.geometry?.firstMaterial?.emission.contents = color(colour)
        for j in -1...1 {
          let leg = shell.box(side * 0.012, -0.014, Double(j) * 0.008, 0.003, 0.02, 0.003, "292D27")
          leg.eulerAngles.z = side * 0.32
        }
      }
      rig.addChildNode(shell.flattenedClone())
      var wings = [Node]()
      for side in [-1.0, 1.0] {
        for j in 0...1 {
          let hinge = rig.add(side * 0.006, 0.011, j == 0 ? 0.016 : -0.009)
          let wing = hinge.ball(side * 0.071, 0, 0, 0.077, 0.003, 0.019, "ABDAE7")
          wing.geometry?.firstMaterial?.emission.contents = color("89BEC8")
          wing.geometry?.firstMaterial?.writesToDepthBuffer = false
          wing.opacity = 0.52
          hinge.eulerAngles.y = side * (j == 0 ? -0.15 : 0.39)
          wings.append(hinge)
        }
      }
      rig.enumerateChildNodes { child, _ in child.castsShadow = false }
      insects.append(Insect(body: rig, wings: wings, perch: perch, reach: centre))
    }
    node.addChildNode(rushes.flattenedClone())
  }

  // Exercise a full village year without advancing the live session.
  func checkSeasons(in village: World) {
    var sample = village
    var sawFlight = false
    var soughtShelter = false
    for tick in 0..<9600 {
      sample.time = Double(tick) * 0.5
      update(sample)
      for insect in insects {
        if sample.season == .winter { precondition(insect.body.isHidden) }
        guard !insect.body.isHidden else { continue }
        let away = abs(insect.body.position.x - insect.perch.x)
        if sample.weather.drizzle > 0.36 {
          precondition(away < 0.001)
          soughtShelter = true
        }
        if away > 0.25 { sawFlight = true }
      }
    }
    precondition(sawFlight && soughtShelter)
    update(village)
  }

  func update(_ world: World) {
    let t = world.time
    let season = t.truncatingRemainder(dividingBy: 4800)
    let active = Ground.fade((season - 76) / 50) * Ground.fade((2660 - season) / 210)
    let fair = 1 - Ground.fade(world.weather.drizzle / 0.36)
    let seed = Double((world.landscapeSeed ?? 0) % 127) * 0.19
    for (i, insect) in insects.enumerated() {
      let rig = insect.body
      rig.isHidden = active == 0
      if rig.isHidden { continue }
      rig.opacity = active
      let sign = i == 0 ? 1.0 : -1.0
      let clock = t + seed + 5.3 * Double(i)
      let phase = clock.truncatingRemainder(dividingBy: i == 0 ? 13.7 : 17.4)
      let flight = Ground.fade(phase / 1.7) * Ground.fade((10.1 - phase) / 1.9) * fair
      let beat = Ground.fade(phase / 0.35) * Ground.fade((10.54 - phase) / 0.51) * fair
      let dart = tanh(2.8 * sin(clock * 1.35))
      let x = insect.reach.x - sign * 0.26 * dart
      let z = insect.reach.z + 0.27 * cos(1.41 * clock) + 0.044 * sin(4.2 * clock)
      let y = insect.reach.y + 0.26 + 0.125 * cos(2.7 * clock) + 0.018 * sin(12 * clock)
      let p = insect.perch
      rig.position = SCNVector3(p.x + flight * (x - p.x), p.y + flight * (y - p.y),
                                p.z + flight * (z - p.z))
      rig.eulerAngles.y = -sign * 0.91 + flight * (0.64 * sin(clock * 1.9) + 0.57 * dart)
      rig.eulerAngles.x = 0.12 - 0.23 * flight + 0.09 * sin(clock * 4.7) * flight
      for (j, hinge) in insect.wings.enumerated() {
        let flap = sin(59.4 * clock + Double(j % 2) * 1.24)
        hinge.eulerAngles.z = (j < 2 ? -1.0 : 1.0) * (0.15 + 0.65 * beat * flap)
      }
      if preview {
        precondition(rig.position.y > Ground.shelf(rig.position.z) + 0.065)
        if flight == 0 { precondition(abs(rig.position.x - p.x) < 0.001) }
      }
    }
  }
}
