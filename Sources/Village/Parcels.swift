import Foundation

public struct Parcel: Codable, Equatable {
  public let item: String
  public let day: Int?
  public let serial: Int
  public var label: String {
    guard let day else { return item }
    return item + " from day " + String(day) + " (parcel " + String(serial) + ")"
  }
}

/// Snapshot the evidence before later habits, friendships or journal edits
/// can change the story of why a particular building took shape.
public struct Commission: Codable {
  public let day: Int
  public let sponsor: String
  public let preference: String
  public let source: String
  public let parcel: Parcel?
  public let savedPaint: Parcel?
  public let paintSource: String?
  public let sessions: Int
  public let interest: String
  public let friend: String?
  public let shared: Int
  public var sign: TroutSign?
  public var sponsorColour: String?
  public var account: String {
    var words = "Day \(day) · \(source)\n\(sponsor) prefers \(preference)."
    if sessions > 0 {
      words +=
        " By then, \(sponsor) had spent \(sessions) \(sessions==1 ? "session":"sessions") \(interest)."
    }
    if let friend, shared > 0 {
      words += " \(sponsor) and \(friend) had shared \(shared) \(shared==1 ? "moment":"moments")."
    }
    if let parcel {
      words +=
        "\nYour \(parcel.label) was set aside for the "
        + (parcel.item == "apple seeds" ? "orchard." : "roof.")
    }
    return words
  }
}

extension World {
  public var waitingParcels: [Parcel] {
    parcels ?? gift.map { [Parcel(item: $0, day: nil, serial: 0)] } ?? []
  }
  public var inventory: String {
    let stock = waitingParcels.map(\.label)
    return stock.isEmpty ? "none" : stock.joined(separator: ", ")
  }
  public mutating func give(_ item: String) {
    guard ["apple seeds", "blue pigment", "wildflower seeds", "sourdough starter"].contains(item)
    else { return }
    let next = (parcelNumber ?? 0) + 1
    parcelNumber = next
    let parcel = Parcel(item: item, day: day, serial: next)
    record("Gift", "A parcel from you", "Parcel \(next) brought \(item) to Millpond.")
    if item == "sourdough starter" {
      if bakery == nil { bakery = Bakehouse() }
      bakery!.starters.append(parcel)
      log("A jar of starter arrived at the bakery.")
      return
    }
    if item == "wildflower seeds" {
      if meadow == nil { meadow = Meadow() }
      meadow!.packets.append(parcel)
      log("Wildflower seeds arrived for the bee garden.")
      return
    }
    parcels = waitingParcels + [parcel]
    log("Parcel \(next) arrived containing \(item).")
    distributeParcels()
  }
  mutating func distributeParcels() {
    var pending = waitingParcels
    if orchard != nil {
      let allPlanned = available.isEmpty
      for parcel in pending {
        if parcel.item == "apple seeds" {
          orchard!.seedParcels += 1
        } else if allPlanned {
          orchard!.pigmentParcels += 1
          if orchard!.dyes == nil { orchard!.dyes = [] }
          orchard!.dyes!.append(parcel)
        }
      }
      pending.removeAll { $0.item == "apple seeds" || allPlanned }
    }
    parcels = pending
    gift = pending.first?.item
  }
  mutating func commission(_ title: String, owner: Person) -> Commission {
    var pending = waitingParcels
    let wantsSeeds = title == "Orchard Cottage" && pending.contains { $0.item == "apple seeds" }
    let index = pending.firstIndex { $0.item == (wantsSeeds ? "apple seeds" : "blue pigment") }
    let parcel = index.map { pending.remove(at: $0) }
    parcels = pending
    gift = pending.first?.item
    let prior = projects.first {
      $0.commission?.parcel?.item == "blue pigment" && $0.completed != nil
    }
    let saved = title == "Reed Boathouse" && parcel == nil ? prior?.commission?.parcel : nil
    let friend = supporters(title).first {
      $0.name != owner.name && owner.friends[$0.name, default: 0] > 0
    }
    let origin =
      proposal == title && proposedDesign != nil
      ? "Council design"
      : proposal == title ? "Suggested project" : "Chosen from local activity and friendships"
    return Commission(
      day: day, sponsor: owner.name, preference: owner.taste, source: origin, parcel: parcel,
      savedPaint: saved, paintSource: saved == nil ? nil : prior?.name,
      sessions: owner.outings?[interest(title)] ?? 0, interest: interest(title),
      friend: friend?.name, shared: friend.map { owner.friends[$0.name, default: 0] } ?? 0,
      sign: title == "Reed Boathouse" ? fishery?.inspiration(for: owner.name) : nil,
      sponsorColour: owner.coat)
  }
}
