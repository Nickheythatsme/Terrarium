import Foundation

/// Activity is the seasonal visibility of the insect. Flight and beat are
/// independent because the wings start before takeoff and settle after landing.
public struct DarterFlight: Equatable {
  public let activity, flight, beat, clock: Double
}

extension World {
  /// The blue darter lives in the lower pool (0), the copper one upstream (1).
  /// Derive their timing without consuming the village decision generator.
  public func darter(_ index: Int) -> DarterFlight {
    precondition(index == 0 || index == 1)
    func fade(_ x: Double) -> Double {
      let f = max(0, min(1, x))
      return f * f * (3 - 2 * f)
    }
    let season = time.truncatingRemainder(dividingBy: 4800)
    let activity = fade((season - 76) / 50) * fade((2660 - season) / 210)
    let seed = Double((landscapeSeed ?? 0) % 127) * 0.19
    let clock = time + seed + 5.3 * Double(index)
    let phase = clock.truncatingRemainder(dividingBy: index == 0 ? 13.7 : 17.4)
    let fair = activity == 0 ? 0 : 1 - fade(weather.drizzle / 0.36)
    let flight = fade(phase / 1.7) * fade((10.1 - phase) / 1.9) * fair
    let beat = fade(phase / 0.35) * fade((10.54 - phase) / 0.51) * fair
    return DarterFlight(activity: activity, flight: flight, beat: beat, clock: clock)
  }
}
