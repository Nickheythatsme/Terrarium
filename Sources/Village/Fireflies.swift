import Foundation

/// A caller and a quieter answering light share a patch of the bank.
/// Heights are in world space, including for the reeds above open water.
public struct Firefly: Equatable {
  public let point: Point
  public let height, glow: Double
  public let patch: Int?
  public let answering: Bool
  public let pair: Int
}

extension World {
  /// Evaluate from village time so a pause or reload never skips the reply.
  /// The five reed colonies keep their IDs even as gardeners add new beds.
  public var fireflies: [Firefly] {
    let local = time.truncatingRemainder(dividingBy: 4800)
    guard local > 0, local < 3150 else { return [] }
    let daylight = 0.36 - 0.65 * sin(time * .pi / 600)
    guard daylight < 0.5 else { return [] }
    let drizzle = weather.drizzle
    guard drizzle < 0.36 else { return [] }

    func ease(_ x: Double) -> Double {
      let f = min(1, max(0, x))
      return f * f * (3 - 2 * f)
    }
    let twilight = ease((0.5 - daylight) / 0.42)
    let season = ease(local / 85) * ease((3150 - local) / 750)
    let strength = twilight * season * ease((0.36 - drizzle) / 0.32)
    var lights = [Firefly]()
    lights.reserveCapacity(24)

    func couple(_ id: Int, _ centre: Point, patch: Int? = nil, bloom: Double = 1) {
      // Each patch has its own clock. Sowing or replacing an adjacent bed
      // doesn't alter the choreography here or consume village decisions.
      var seed = (landscapeSeed ?? 673) &+ UInt64(id) &* 0x9E37_79B9_7F4A_7C15
      func sample() -> Double {
        seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(seed >> 32) / 4_294_967_296
      }
      let period = 4.8 + 2.7 * sample()
      let clock = time + sample() * period
      let cycle = floor(clock / period)
      let phase = clock - cycle * period
      let beat = 2 * Double.pi * sample()
      let delay = 1.55 + 0.27 * sin(beat + 2.4 * cycle)
      let orbit = beat + time * (0.31 + sample() * 0.19) + 0.53 * sin(0.67 * time + beat)
      let across = 0.24 * cos(orbit)
      let along = 0.15 * sin(orbit)
      for answering in [false, true] {
        let age = phase - (answering ? delay : 0)
        let flash = ease(age / 0.32) * ease((1.18 - age) / 0.83)
        let glow = flash * strength * bloom * (answering ? 0.86 : 1)
        let sign = answering ? -1.0 : 1.0
        let wander = time * (0.57 + 0.2 * sample()) + 2 * Double.pi * sample()
        let x = centre.x + sign * across + 0.15 * sin(wander)
        let z = centre.z + sign * along + 0.09 * cos(1.27 * wander)
        let base = patch == nil ? 0.52 : 0.45 + 0.29 * bloom
        let y = base + 0.17 * sin(0.61 * wander) + 0.08 * cos(1.71 * wander + orbit)
        lights.append(
          Firefly(
            point: Point(x, z), height: y, glow: glow, patch: patch,
            answering: answering, pair: id))
      }
    }

    couple(0, Point(-5.67, 5.76))
    couple(1, Point(-2.78, 7.76))
    couple(2, Point(4.05, 8.63))
    couple(3, Point(3.42, 1.32))
    couple(4, Point(6.08, 1.22))
    if let meadow {
      for (i, bed) in meadow.beds.prefix(7).enumerated() {
        let bloom = ease((bed.bloom(at: time) - 0.25) / 0.56)
        if bloom > 0 { couple(5 + i, bed.place, patch: i, bloom: bloom) }
      }
    }
    return lights
  }
}
