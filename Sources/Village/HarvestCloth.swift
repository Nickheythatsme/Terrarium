import Foundation

public struct HarvestCloth: Codable {
  public let dye: Parcel
  public let firstYear: Int
  public var uses = 1
  public var maker: String?
  public var motif: String?
  public var thread: String?
  public var inspiration: String?
  public var story: String {
    var text = "Your \(dye.label) coloured this cloth in year \(firstYear + 1)."
    if let maker, let motif, let inspiration {
      text += " \(maker) stitched \(motif == "apple" ? "an" : "a") \(motif) along the hem \(inspiration)."
    }
    if uses > 1 { text += " The neighbours have laid it out \(uses) times." }
    return text
  }
}

extension Gathering {
  public var hem: String? { cloth?.motif }
  public var thread: String? { cloth?.thread }
  public var clothStory: String {
    cloth?.story ?? (blue ? "Your blue pigment dyed the tablecloth." : "")
  }
  public func stitching(_ name: String) -> Bool {
    stitcher == name && cloth != nil && hem == nil
  }
}

extension Orchard {
  // Old saves counted unlabelled dye. Spend that stock before newer dated gifts.
  mutating func layCloth(for occasion: String, year: Int) -> (Bool, HarvestCloth?) {
    if pigmentParcels > 0 {
      pigmentParcels -= 1
      if pigmentParcels >= (dyes?.count ?? 0) { return (true, nil) }
      return (true, HarvestCloth(dye: dyes!.removeFirst(), firstYear: year))
    }
    guard var cloth = linen?[occasion] else { return (false, nil) }
    cloth.uses += 1
    return (true, cloth)
  }
}

extension World {
  mutating func finishHem() {
    guard let meal = orchard?.feast, var cloth = meal.cloth, cloth.maker == nil,
      let name = meal.stitcher, let start = meal.stitchStart, time >= start + 12,
      let i = people.firstIndex(where: { $0.name == name && $0.activity == "eating pie" })
    else { return }
    let guest = people[i]
    cloth.maker = name
    cloth.thread = guest.coat
    if (guest.job == "fishing" || guest.love == "fishing"),
      let sign = fishery?.inspiration(for: name) {
      cloth.motif = "wave"
      cloth.inspiration = "to remember \(sign.name) at the pier"
    } else if guest.job == "gardening" && meal.pollinatedApples > 0 {
      cloth.motif = "bee"
      cloth.inspiration = "for the \(meal.pollinatedApples) extra apples the bees helped grow"
    } else {
      cloth.motif = "apple"
      cloth.inspiration = "for \(meal.sources.formatted(.list(type: .and)))"
    }
    orchard!.feast!.cloth = cloth
    people[i].remember(cloth.story)
    record("Harvest", "A new hem for the " + meal.occasion.lowercased(), cloth.story, [name])
    log(name + " finished stitching the blue tablecloth.")
  }
}
