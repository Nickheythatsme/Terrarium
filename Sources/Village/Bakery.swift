import Foundation

public enum Bread: String, Codable, CaseIterable {
  case roll = "poppy roll"
  case braid = "braided loaf"
  case oat = "oat loaf"
  case sour = "sourdough"
  var portion: String {
    self == .sour ? "a sourdough loaf" : (self == .oat ? "an " : "a ") + rawValue
  }
  public var request: String { "bake " + portion }
}

public struct Loaf: Codable, Equatable {
  public let kind: Bread
  public let baker: String?
  public let day: Int?
  public let starter: Parcel?
  public let forFriend: String?
  public var inspiration: BreadMemory?
  public var flour: FlourLot?
  public var bakedAt: Double?
  public func steam(at time: Double) -> Double {
    guard let bakedAt, time >= bakedAt else { return 0 }
    return min(1, max(0, (18 - (time - bakedAt)) / 5))
  }
  public var label: String {
    guard let baker, let day else { return kind.rawValue + " from the opening stock" }
    var story = "Day \(day) · \(baker) baked " + kind.portion
    if let forFriend { story += " with " + forFriend + " in mind" }
    if let starter { story += " using your " + starter.label }
    if let flour { story += ". " + flour.story.dropLast() }
    if let inspiration { story += ". " + inspiration.story }
    return story
  }
}

public struct Bakehouse: Codable {
  public static let capacity = 12
  public var shelves: [Loaf?] = (0..<capacity).map {
    Loaf(
      kind: [Bread.roll, .oat, .braid][$0 % 3], baker: nil, day: nil, starter: nil, forFriend: nil)
  }
  public var starters = [Parcel]()
  public var baked = 0
  public var lastBake: Double?
  public func ovenHeat(at time: Double) -> Double {
    guard let lastBake, time >= lastBake else { return 0 }
    let u = min(1, (time - lastBake) / 84)
    return 1 - u * u * (3 - 2 * u)
  }
  public var served = 0
  public var sourdoughs = 0
  public var firstSourdough: Loaf?
  public var firstShare: String?
  public var rememberedLunch: String?
  public var events = [String]()
  public var count: Int { shelves.compactMap { $0 }.count }
  public var menu: [Bread] { Bread.allCases.filter { $0 != .sour || !starters.isEmpty } }
  public init() {}
  public var ledger: String {
    var lines = ["\(count) on display · \(baked) baked · \(served) served"]
    if !starters.isEmpty {
      lines.append(
        "Living starters · " + starters.map(\.label).joined(separator: ", ")
          + "\n\(sourdoughs) sourdough loaves baked")
    }
    if let firstSourdough { lines.append("First sourdough\n" + firstSourdough.label) }
    if let firstShare, firstShare != rememberedLunch { lines.append(firstShare) }
    if let rememberedLunch { lines.append("A favourite remembered\n" + rememberedLunch) }
    lines.append("On the shelves")
    for bread in menu {
      let n = shelves.filter { $0?.kind == bread }.count
      if n > 0 { lines.append(bread.rawValue.capitalized + " · " + String(n)) }
    }
    if count == 0 { lines.append("Empty until the next bake") }
    return (lines + ["Recent visits"] + events.reversed()).joined(separator: "\n\n")
  }
  mutating func note(_ text: String) { events = Array((events + [text]).suffix(10)) }
}

extension Person {
  public var favouriteBread: Bread {
    switch name {
    case "Kit", "Alden": return .oat
    case "Elowen": return .roll
    case "Bram": return .sour
    default: return .braid
    }
  }
}

extension World {
  // Only take bread on arrival. A saved meal already in progress keeps
  // its loaf even if a baker subsequently refills the same shelf.
  mutating func serveLunch(_ p: inout Person) {
    guard p.activity == "lunch", p.lunchStarted != true else { return }
    p.lunchStarted = true
    guard var shop = bakery else { return }
    let choices = shop.shelves.indices.filter { shop.shelves[$0] != nil }
    func rank(_ i: Int) -> Int {
      let loaf = shop.shelves[i]!
      return (loaf.forFriend == p.name ? 8 : 0) + (loaf.kind == p.favouriteBread ? 4 : 0)
        + (loaf.kind == .sour ? 2 : 0) + (loaf.baker == p.closeFriend && loaf.baker != nil ? 1 : 0)
    }
    guard let index = choices.max(by: { rank($0) < rank($1) }), let loaf = shop.shelves[index]
    else {
      shop.note("Day \(day) · \(p.name) had soup while the shelves were empty.")
      bakery = shop
      return
    }
    p.lunchLoaf = loaf
    shop.served += 1
    shop.shelves[index] = nil
    let maker = loaf.baker.map { " from " + $0 } ?? ""
    let story = "Day \(day) · \(p.name) chose " + loaf.kind.portion + maker + "."
    let shared = loaf.label + (loaf.inspiration == nil ? ".\n" : "\n") + story
    if mill?.firstSharedStarter == nil, loaf.starter != nil, loaf.flour?.sower != nil {
      mill?.firstSharedStarter = shared
    }
    shop.note(story)
    if let baker = loaf.baker, baker != p.name {
      p.remember("Had " + baker + "’s " + loaf.kind.rawValue + " for lunch.")
      if let i = people.firstIndex(where: { $0.name == baker }), loaf.forFriend == p.name {
        people[i].remember(p.name + " came for the " + loaf.kind.rawValue + " I made for them.")
        if shop.rememberedLunch == nil, loaf.inspiration != nil {
          shop.rememberedLunch = shared
          record("Bakery", "A favourite remembered", shared, [baker, p.name], milestone: true)
          log(shared)
        }
        if shop.firstShare == nil { shop.firstShare = shared }
      }
    }
    bakery = shop
  }

  mutating func finishBread(_ p: inout Person) {
    guard p.activity == "baking", var shop = bakery else { return }
    defer { p.recipe = nil }
    let hungry = people.filter { person in
      person.name != p.name && p.friends[person.name, default: 0] > 0
        && !shop.shelves.contains(where: { $0?.forFriend == person.name })
    }
    .max { ($0.life?.appetite ?? 0) < ($1.life?.appetite ?? 0) }
    var made = [Loaf]()
    for slot in shop.shelves.indices.filter({ shop.shelves[$0] == nil }).prefix(
      p.job == "baking" ? 4 : 2)
    {
      let friend = made.isEmpty ? hungry : nil
      let recipe: Bread
      var inspiration: BreadMemory?
      if let chosen = p.recipe, shop.menu.contains(chosen) {
        recipe = chosen
      } else if !shop.starters.isEmpty
        && (shop.sourdoughs < shop.starters.count || shop.baked % 3 == 0)
      {
        recipe = .sour
      } else if let friend, let note = p.life?.breadNotes?[friend.name],
        shop.menu.contains(note.bread)
      {
        recipe = note.bread
        inspiration = note
      } else {
        recipe = shop.menu[shop.baked % shop.menu.count]
      }
      let starter = recipe == .sour ? shop.starters[shop.sourdoughs % shop.starters.count] : nil
      guard mill?.stores.isEmpty == false else { break }
      let loaf = Loaf(
        kind: recipe, baker: p.name, day: day, starter: starter, forFriend: friend?.name,
        inspiration: inspiration, flour: mill!.takePortion(), bakedAt: time)
      if loaf.flour != nil && mill?.firstLoaf == nil {
        mill?.firstLoaf = loaf
        log(loaf.label)
      }
      shop.shelves[slot] = loaf
      shop.baked += 1
      if starter != nil {
        shop.sourdoughs += 1
        if shop.firstSourdough == nil {
          shop.firstSourdough = loaf
          log(loaf.label + (loaf.inspiration == nil ? "." : ""))
        }
      }
      made.append(loaf)
    }
    if let first = made.first {
      shop.lastBake = time
      shop.note(first.label + (first.inspiration == nil ? "." : ""))
      p.remember(
        "Baked " + String(made.count) + " for the shop"
          + (first.forFriend.map { ", thinking of " + $0 } ?? "") + ".")
      bakery = shop
    }
  }
}
