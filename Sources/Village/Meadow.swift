import Foundation

public struct FlowerBed: Codable {
  public let place: Point
  public let variety: String
  public let laid: Double
  public let gardener: String?
  public let seeds: Parcel?
  public var evening: EveningNote?
  public var visits = 0
  public func bloom(at time: Double) -> Double {
    let age = max(0, time - laid)
    let local = time.truncatingRemainder(dividingBy: 4800)
    let season = min(1, max(0, (3330 - local) / 740), 0.26 + local / 235)
    return season * min(1, age / 168)
  }
}

public struct Foraging: Codable {
  public let start: Double
  public let patch: Int
  public let blossom: Int?
  public let insect: Int
  public var duration: Double { blossom == nil ? 25 : 35 }
}

public struct Honey: Codable, Equatable {
  public let day: Int
  public let collectedBy: String
  public let flowers: [String]
  public let gardeners: [String]
  public let parcels: [Int]
  public var note: String {
    var story =
      "Day " + String(day) + " · " + collectedBy + " collected honey from "
      + flowers.joined(separator: ", ") + "."
    if !gardeners.isEmpty {
      story +=
        " The bees visited flowers sown by " + gardeners.joined(separator: " and ") + " from your "
        + (parcels.count == 1 ? "parcel " : "parcels ")
        + parcels.map(String.init).joined(separator: ", ") + "."
    }
    return story
  }
}

public struct Meadow: Codable {
  public static let hive = Point(-3.39, -0.49)
  static let plots = [Point(-2.45, 0.76), Point(1.85, 0.83), Point(-5.49, 0.76), Point(2.62, 0.66)]
  public var beds: [FlowerBed] = [
    FlowerBed(place: Point(-1.54, 0.85), variety: "clover", laid: -200, gardener: nil, seeds: nil),
    FlowerBed(place: Point(0.85, 0.88), variety: "daisies", laid: -200, gardener: nil, seeds: nil),
    FlowerBed(place: Point(-3.02, 0.74), variety: "vetch", laid: -200, gardener: nil, seeds: nil),
  ]
  public var flights = [Foraging]()
  public var packets = [Parcel]()
  public var nectar = 0
  public var stores = [FlowerBed]()
  var plot: Int? {
    if beds.count < 3 + Self.plots.count { return beds.count }
    return beds.indices.filter { $0 >= 3 }.min { beds[$0].laid < beds[$1].laid }
  }
  public var harvested = [Honey]()
  public var blossoms = 0
  public var pollinationYear: Int?
  public var pollinated = [Int: Int]()
  public func fruitCount(_ tree: Int, year: Int) -> Int {
    6 + (pollinationYear == year ? min(6, pollinated[tree, default: 0]) : 0)
  }
  public var ready: Bool { nectar >= 36 }
  public var almanac: String {
    let activity =
      String(flights.count) + " bees foraging · " + String(blossoms) + " orchard visits"
    let comb =
      ready ? "Honey ready for the bakery" : "Filling the comb · " + String(100 * nectar / 36) + "%"
    let seeds = packets.isEmpty ? [] : [String(packets.count) + " packets awaiting sowing"]
    let patches = beds.map { bed in
      bed.variety.capitalized + " · " + String(bed.visits) + " visits"
        + (bed.gardener.map { " · sown by " + $0 } ?? "")
        + (bed.evening.map { "\n" + $0.story } ?? "")
    }
    return ([activity, comb] + seeds + patches + harvested.suffix(4).reversed().map(\.note)).joined(
      separator: "\n\n")
  }

  mutating func visit(_ time: Double, trees: [FruitTree], clear: Bool, sowing: Bool) {
    // Credit the hive only on return. The flight survives saving in mid-air.
    for i in flights.indices.reversed() {
      let trip = flights[i]
      guard time - trip.start >= trip.duration else { continue }
      flights.remove(at: i)
      beds[trip.patch].visits += 1
      let source = beds[trip.patch]
      if !ready && !stores.contains(where: { $0.place == source.place && $0.laid == source.laid }) {
        stores.append(source)
      }
      nectar = min(36, nectar + 1)
      if let tree = trip.blossom {
        let year = Int(time / 4800)
        if pollinationYear != year {
          pollinated.removeAll()
          pollinationYear = year
        }
        blossoms += 1
        pollinated[tree, default: 0] += 1
      }
    }
    guard clear, Int(time) % 9 == 0 else { return }
    let slot = Int(time) / 9
    let insect = slot % 4
    guard !flights.contains(where: { $0.insect == insect }) else { return }
    let reserved = sowing ? plot : nil
    let open = beds.indices.filter { $0 != reserved && beds[$0].bloom(at: time) > 0.36 }
    guard !open.isEmpty else { return }
    let patch = open[(slot + slot / 13) % open.count]
    let mature = trees.indices.filter { trees[$0].growth(at: time) > 0.54 }
    let blossom =
      time.truncatingRemainder(dividingBy: 4800) < 1160 && !mature.isEmpty && slot % 2 == 0
      ? mature[(slot / 2) % mature.count] : nil
    flights.append(Foraging(start: time, patch: patch, blossom: blossom, insect: insect))
  }

  mutating func gather(_ p: Person, day: Int) -> Honey {
    let source = stores
    let jar = Honey(
      day: day, collectedBy: p.name, flowers: Set(source.map(\.variety)).sorted(),
      gardeners: Set(source.compactMap(\.gardener)).sorted(),
      parcels: source.compactMap { $0.seeds?.serial })
    stores.removeAll()
    nectar = 0
    harvested = Array((harvested + [jar]).suffix(12))
    return jar
  }
}

extension World {
  public var canSow: Bool {
    guard let meadow, !meadow.packets.isEmpty, season == .spring || season == .summer else {
      return false
    }
    guard let idx = meadow.plot else { return false }
    if idx < meadow.beds.count {
      guard time - meadow.beds[idx].laid > 3600,
        !meadow.flights.contains(where: { $0.patch == idx })
      else { return false }
    }
    return !people.contains { $0.packet != nil }
  }
  mutating func tendMeadow(_ p: inout Person) -> Bool {
    if let packet = p.packet {
      if p.activity == "fetching wildflower seeds" {
        p.activity = "sowing wildflowers"
        p.destination = Meadow.plots[meadow!.plot! - 3]
        p.wait = 14
      } else {
        let variety = ["cornflowers", "poppies", "mallow", "buttercups"][(packet.serial - 1) % 4]
        let bed = FlowerBed(
          place: p.position, variety: variety, laid: time, gardener: p.name, seeds: packet)
        if let idx = meadow!.beds.firstIndex(where: { $0.place == p.position }) {
          meadow!.beds[idx] = bed
        } else {
          meadow!.beds.append(bed)
        }
        p.packet = nil
        p.activity = "patting down the soil"
        p.wait = 3
        p.remember("Sowed " + variety + " from " + packet.label + ".")
        log(p.name + " sowed " + variety + " along the bank.")
      }
      return true
    }
    guard p.job == "gardening", canSow, p.plan == nil || p.plan == "sowing wildflowers",
      p.basket == nil, p.honey == nil,
      ![
        "picking apples", "planting a tree", "watering the orchard", "grafting a tree",
        "joining the table",
      ].contains(p.activity)
    else { return false }
    p.packet = meadow!.packets.removeFirst()
    p.activity = "fetching wildflower seeds"
    p.plan = nil
    p.destination = Meadow.hive
    p.life?.intention = "Sowing a patch for the bees"
    p.wait = 4
    return true
  }
}
