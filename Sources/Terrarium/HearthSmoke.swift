import SceneKit
import Village

/// Wisps sample the saved fire at their own release times. Reopening or
/// rebuilding a site therefore preserves the plume, including the dying tail.
final class HearthSmoke {
  let wisps: [[Node]]
  let glow: Node
  init(_ site: Node, stack: Node) {
    let flues = stack.childNodes.filter { $0.name == "Flue" }
    wisps = flues.map { flue in
      (0..<12).map { _ in flue.haze(0, 0, 0, 1, "CBD9ED", 0) }
    }
    glow = site.haze(0.59, 1.032, 1.29, 1.64, "FF7B24", 0)
  }
  func update(_ hearth: Hearth, time: Double, phase: Double) {
    let heat = hearth.heat(at: time)
    glow.opacity = heat * (0.19 + 0.023 * sin(5 * time) + 0.017 * cos(7.7 * time))
    for (i, stream) in wisps.enumerated() {
      for (j, n) in stream.enumerated() {
        let shift = phase + Double(i) * 0.43
        let f = (time / 7 + Double(j) / 12 + shift).truncatingRemainder(dividingBy: 1)
        let warmth = hearth.heat(at: time - 7 * f)
        n.isHidden = warmth <= 0
        if n.isHidden { continue }
        let swirl = 0.119 * sqrt(f) * sin(f * 13 - time * 1.17 + shift)
        let drift = f * f * (0.59 + 0.38 * sin(time * 0.061))
        n.position = SCNVector3(swirl + drift, 1.72 * f, 0.1 * f * sin(shift + 14 * f))
        n.scale = SCNVector3(0.20 + 0.97 * f, 0.33 + 0.93 * f, 1)
        n.opacity = warmth * (1 - f) * Ground.fade(f * 13) * (wisps.count == 2 ? 0.129 : 0.19)
      }
    }
  }
}
