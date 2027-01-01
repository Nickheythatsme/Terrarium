import Foundation

/// A perennial clump sends up new pads each spring. The flower and its
/// visitors use the same clock, including when a passage spans a season.
public struct LilyBed {
  public let centre: Point
  public let colour: String
  public let offset: Double

  public static let beds = [
    LilyBed(centre: Point(3.56, 5.37), colour: "ivory", offset: 0),
    LilyBed(centre: Point(4.88, 5.09), colour: "rose", offset: 172),
    LilyBed(centre: Point(3.18, 7.77), colour: "ivory", offset: 340),
    LilyBed(centre: Point(-1.67, 8.23), colour: "rose", offset: 250),
    LilyBed(centre: Point(-2.68, 8.75), colour: "ivory", offset: 94),
  ]

  public func growth(at time: Double) -> Double {
    let spring = time.truncatingRemainder(dividingBy: 4800) - 0.34 * offset
    return ease(spring / 310) * (1 - ease((spring - 2910) / 535))
  }

  public func flower(at time: Double) -> Double {
    let season = time.truncatingRemainder(dividingBy: 4800) - offset
    let mature = ease((season - 440) / 240) * (1 - ease((season - 2180) / 320))
    let light = 0.36 - 0.65 * sin(time * .pi / 600)
    return mature * (0.12 + 0.88 * ease((light - 0.12) / 0.57))
  }

  private func ease(_ t: Double) -> Double {
    let f = max(0, min(1, t))
    return f * f * (3 - 2 * f)
  }
}

extension World {
  public var lilyOuting: String? {
    LilyBed.beds.prefix(2).contains { $0.flower(at: time) > 0.55 }
      ? "row to see the water lilies" : nil
  }
}

extension Crossing {
  /// At halfway the skiff is alongside the inner beds. Only record flowers
  /// within view there, never blooms that appeared later on the trip home.
  public var lilySighting: String? {
    guard !farBank, let launch else { return nil }
    let instant = launch + duration / 2
    let stop = pose(at: instant).point
    let open = LilyBed.beds.filter {
      $0.centre.distance(stop) < 2.65 && $0.flower(at: instant) > 0.55
    }
    guard let first = open.first else { return nil }
    let hues = Set(open.map(\.colour)).count > 1 ? "ivory and rose" : first.colour
    return "The \(hues) water lilies were open by the skiff."
  }
}
