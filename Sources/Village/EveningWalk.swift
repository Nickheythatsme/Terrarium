import Foundation

public struct FireflyVisit: Codable, Equatable {
  public let patch, parcel: Int
  public var firstFlash: Double?
}

public struct EveningNote: Codable, Equatable {
  public let parcel, day: Int
  public let visitor, gardener, variety: String
  public let time: Double
  public var story: String {
    let planted = visitor == gardener ? "their own" : gardener + "’s"
    return "Day \(day) · \(visitor) saw a firefly flash above \(planted) \(variety) and a second one answer. Those flowers grew from your parcel \(parcel)."
  }
}

extension World {
  public static let fireflyAction = "watching fireflies"

  /// A new packet can bring a gardener back to the same plot another year.
  private func eveningBed(_ p: Person) -> Int? {
    guard let garden = meadow, garden.beds.count > 3, p.activity != Self.fireflyAction,
      !people.contains(where: { $0.life?.fireflyVisit != nil })
    else { return nil }
    for i in garden.beds.indices {
      let bed = garden.beds[i]
      guard bed.seeds != nil, let gardener = bed.gardener,
        p.name == gardener || p.friends[gardener, default: 0] >= 2,
        bed.bloom(at: time) > 0.72, bed.evening == nil
      else { continue }
      if fireflies.contains(where: { $0.patch == i }) { return i }
    }
    return nil
  }

  public func eveningContext(_ p: Person) -> String? {
    if let i = eveningBed(p), let bed = meadow?.beds[i], let gardener = bed.gardener {
      return "Fireflies are out by the \(bed.variety) that \(gardener) sowed. You could spend a little time watching fireflies."
    }
    return p.life?.evening?.story
  }

  func canWatchFireflies(_ p: Person) -> Bool { eveningBed(p) != nil }

  func visitFlowers(_ p: inout Person) -> Bool {
    let chosen = p.plan == Self.fireflyAction
    if chosen { p.plan = nil }
    guard p.plan == nil, let life = p.life, life.energy > 0.28, life.appetite < 0.76,
      let i = eveningBed(p), let bed = meadow?.beds[i], let packet = bed.seeds,
      chosen || (bed.gardener == p.name && life.company < 0.8)
    else { return false }
    p.life?.fireflyVisit = FireflyVisit(patch: i, parcel: packet.serial)
    p.life?.intention = "Looking for fireflies in the " + bed.variety
    p.activity = Self.fireflyAction
    // Step off the haul route into the gap between the flower clumps.
    let side = bed.place.x > 1 && bed.place.x < 2 ? -0.53 : 0.53
    p.destination = Point(bed.place.x + side, bed.place.z - 0.22)
    p.wait = 22
    return true
  }

  mutating func watchFlowers(_ p: inout Person) {
    guard var visit = p.life?.fireflyVisit, let garden = meadow,
      garden.beds.indices.contains(visit.patch), p.wait < 21,
      p.position.distance(p.destination) < 0.01 else { return }
    let bed = garden.beds[visit.patch]
    guard bed.seeds?.serial == visit.parcel, bed.evening == nil, let gardener = bed.gardener else { return }
    let pair = fireflies.filter { $0.patch == visit.patch }
    if pair.contains(where: { !$0.answering && $0.glow > 0.46 }) {
      visit.firstFlash = time
      p.life?.fireflyVisit = visit
    }
    guard let start = visit.firstFlash, time - start > 0, time - start < 2.5,
      pair.contains(where: { $0.answering && $0.glow > 0.46 }) else { return }
    let note = EveningNote(parcel: visit.parcel, day: day, visitor: p.name, gardener: gardener,
      variety: bed.variety, time: time)
    meadow!.beds[visit.patch].evening = note
    p.life?.evening = note
    p.life?.intention = "Watching two fireflies answer each other"
    p.remember(note.story)
    record("Garden", "Lights in the " + bed.variety, note.story, [p.name])
  }
}
