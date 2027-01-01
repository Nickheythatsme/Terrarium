import Foundation

/// Frozen at the last land-use vote. Later visits and parcels must not
/// rewrite who spoke for the bank or what the council knew at the time.
public struct ReedReserve: Codable, Equatable {
  public let day: Int
  public let gardeners, anglers: [String]
  public let gardenVisits, casts, gardenTies, fishingTies: Int
  public let seeds: Parcel?
  public let sower, variety: String?
  public let pigment: Parcel?
  public var council = false
  public internal(set) var planter: String?
  public internal(set) var planted, flowered: Double?
  public static let action = "protect the east bank"
  public static let planting = "planting water irises"
  public static let collecting = "lifting iris roots"
  public var evidence: String {
    var text = "\(gardeners.joined(separator: " and ")) spent \(gardenVisits) sessions gardening and shared \(gardenTies) moments. They want a quiet reed bed east of the bridge."
    if let seeds, let sower, let variety {
      text += " \(sower) already raised \(variety) from your \(seeds.label)."
    }
    text += " \(anglers.joined(separator: " and ")) went fishing \(casts) times and shared \(fishingTies) moments."
    if let pigment { text += " The builders have some of your \(pigment.label) for a skiff." }
    return text
  }
  private var gardenSupport: Int { gardenTies + (seeds == nil ? 0 : 4) }
  var favoured: Bool {
    // A planted bed demonstrates care. Saved boat paint offsets that
    // advantage. A bare majority cannot close the shore to construction.
    gardenSupport >= fishingTies + 4 + (pigment == nil ? 0 : 4)
  }
  // Compare both results with identical evidence, changing only the paint.
  var paintSwingsVote: Bool {
    pigment != nil && !favoured && gardenSupport >= fishingTies + 4
  }
  public var decision: String {
    evidence + " The council kept the shallows free of pilings. The old fishing pier will stay in use."
  }
  public var plantingStory: String? {
    guard let planter, planted != nil else { return nil }
    return "\(planter) brought iris roots from the brook and tucked them among the reeds."
  }
  public func spread(at time: Double) -> Double {
    guard let planted else { return 0 }
    return min(1, max(0, (time - planted) / 155))
  }
}

extension World {
  public var bankPetition: ReedReserve? {
    guard projects.count == 3, projects.last?.completed != nil, reedReserve == nil,
      !projects.contains(where: { $0.isBoathouse }), pendingNet == nil else { return nil }
    let gardeners = supporters("Orchard Cottage"), anglers = supporters("Reed Boathouse")
    guard gardeners.count == 2, anglers.count == 2,
      gardeners.allSatisfy({ ($0.outings?["gardening"] ?? 0) > 0 }),
      let ties = gardeners[0].friends[gardeners[1].name], ties > 0 else { return nil }
    let bed = meadow?.beds.first { $0.seeds != nil && $0.gardener != nil }
    // A fresh tin goes on the new roof. In that case the commission
    // does not assign an earlier roof's leftovers to the hull.
    let paint = waitingParcels.contains { $0.item == "blue pigment" } ? nil
      : projects.compactMap { $0.commission?.parcel }.first { $0.item == "blue pigment" }
    return ReedReserve(day: day, gardeners: gardeners.map(\.name), anglers: anglers.map(\.name),
      gardenVisits: gardeners.reduce(0) { $0 + ($1.outings?["gardening"] ?? 0) },
      casts: anglers.reduce(0) { $0 + ($1.outings?["fishing"] ?? 0) },
      gardenTies: ties, fishingTies: anglers[0].friends[anglers[1].name] ?? 0,
      seeds: bed?.seeds, sower: bed?.gardener, variety: bed?.variety, pigment: paint)
  }

  public var councilOptions: [String] {
    available + (bankPetition == nil ? [] : [ReedReserve.action])
  }

  mutating func resolveBank() -> Bool {
    guard var request = bankPetition,
      proposal == ReedReserve.action || (proposal == nil && request.favoured) else { return false }
    request.council = proposal == ReedReserve.action
    reedReserve = request
    proposal = nil
    proposedDesign = nil
    distributeParcels()
    for i in people.indices where request.gardeners.contains(people[i].name) {
      people[i].remember("The council agreed to keep our reed bed beside the bridge.")
    }
    record("Pond", "A bank for the reeds", request.decision, request.gardeners, milestone: true)
    log("The council protected the east bank for reeds and irises.")
    return true
  }

  func canPlantIrises(_ p: Person) -> Bool {
    guard let bank = reedReserve, bank.planter == nil, bank.gardeners.contains(p.name),
      season == .spring || season == .summer, weather.drizzle < 0.35 else { return false }
    return true
  }

  mutating func plantIrises(_ p: inout Person) -> Bool {
    guard canPlantIrises(p), p.plan == ReedReserve.planting || p.plan == nil else { return false }
    reedReserve?.planter = p.name
    p.plan = nil
    p.activity = ReedReserve.collecting
    p.destination = Self.brookPoint
    p.life?.intention = "Lifting a clump of irises for the east bank"
    p.wait = 9
    return true
  }

  mutating func tendIrises(_ p: inout Person) -> Bool {
    guard reedReserve?.planter == p.name, reedReserve?.planted == nil else { return false }
    if p.activity == ReedReserve.collecting {
      p.activity = ReedReserve.planting
      p.destination = Point(7.16, 0.12)
      p.life?.intention = "Settling the roots in the shallows"
      p.wait = 14
    } else if p.activity == ReedReserve.planting {
      let now = time
      reedReserve?.planted = now
      let note = reedReserve!.plantingStory!
      p.remember(note)
      log(note)
      record("Pond", "The first planting", note, [p.name])
      p.activity = "washing muddy hands"
      p.wait = 5
    } else { return false }
    return true
  }

  mutating func checkIrises() {
    guard let bank = reedReserve, bank.flowered == nil, bank.spread(at: time) == 1,
      let planter = bank.planter, season == .spring || season == .summer,
      time.truncatingRemainder(dividingBy: 4800) > 320 else { return }
    let now = time
    reedReserve?.flowered = now
    record("Pond", "Water irises", "The irises \(planter) planted have opened beside the bridge.", [planter])
    log("The first irises opened among the reeds.")
  }
}

/// Keep the losing petition with the building. Only the deterministic
/// council can tell whether removing one parcel would change its choice.
public struct BankDebate: Codable, Equatable {
  public let petition: ReedReserve
  public let paintDecisive: Bool
  public let flowerBoxes: Bool

  init(petition: ReedReserve, local: Bool, trim: Design.Eaves?) {
    self.petition = petition
    paintDecisive = local && petition.paintSwingsVote
    flowerBoxes = paintDecisive || trim == .flowering
  }

  public var story: String {
    var text = "\(petition.gardeners.joined(separator: " and ")) asked to keep the shallows for reeds."
    if let seeds = petition.seeds, let sower = petition.sower, let variety = petition.variety {
      text += " \(sower) had already grown \(variety) from your \(seeds.label)."
    }
    text += " The council chose a sheltered landing for \(petition.anglers.joined(separator: " and "))."
    if paintDecisive, let paint = petition.pigment {
      text += " The little bit left from your \(paint.label) tipped the vote. Without it the bank would have stayed wild."
    }
    if flowerBoxes { text += " The builders promised the gardeners two oak boxes above the slip." }
    return text
  }
}
