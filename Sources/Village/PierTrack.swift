import Foundation

/// Mud retains an impression briefly. The compressed strip beneath
/// each of the three approaches recovers over a much longer interval.
public struct PierTrack: Codable, Equatable {
  public struct Print: Codable, Equatable {
    public let point: Point
    public let walker: String
    public let time: Double
    public let direction: Double
    public let lifetime: Double
    public func depth(at t: Double) -> Double {
      max(0, min(1, 1 - (t - time) / lifetime))
    }
  }
  public private(set) var recent = [Print]()
  private var traffic = [0.0, 0.0, 0.0]
  public func wear(at time: Double) -> [Double] {
    let rest = max(0, time - (recent.last?.time ?? time))
    return traffic.map { $0 * exp(-rest / 2400) }
  }
  mutating func stamp(_ p: Person, from old: Person, time: Double, weather: Weather) {
    let dz = p.position.z - old.position.z
    guard dz != 0 else { return }
    let sense = dz > 0 ? 1.0 : -1.0
    let half = (old.gaitCycle ?? 0) * 2
    var next = floor(half) + 1
    while next <= half + abs(dz) / p.stepLength + 1e-10 {
      let z = old.position.z + sense * p.stepLength * (next - half + 0.5)
      let side = Int(next).isMultiple(of: 2) ? -1.0 : 1.0
      next += 1
      guard (0.98...3.65).contains(z) else { continue }
      let x = p.position.x + sense * side * 0.078
      let band = p.position.x < -4.15 ? 0 : p.position.x > -3.85 ? 2 : 1
      traffic = wear(at: time)
      traffic[band] = min(1, traffic[band] + 0.008)
      let life = 18 + 27 * weather.drizzle + 77 * weather.frost
      recent.append(Print(point: Point(x, z), walker: p.name, time: time, direction: sense, lifetime: life))
      if recent.count > 16 { recent.removeFirst() }
    }
  }
}

extension World {
  mutating func markPierWalk(_ p: Person, from old: Person) {
    guard abs(p.position.x + 4) <= 0.42, p.position.x == old.position.x,
      (0.65...4.0).contains(p.position.z) else { return }
    if pierTrack == nil { pierTrack = PierTrack() }
    let now = time, sky = weather
    pierTrack?.stamp(p, from: old, time: now, weather: sky)
  }
}
