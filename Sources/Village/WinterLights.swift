import Foundation

public struct WinterLamp: Codable, Equatable {
  public let maker, friend, colour, motif, memory: String
  public let year: Int
  public let point: Point
  public var thanksAction: String { "thank " + maker + " for the " + motif + " lantern" }
  public var story: String {
    "\(maker) hung a \(motif) lantern for \(friend), with glass the colour of \(friend)’s coat. "
      + memory
  }
  public var action: String { "make a \(motif) lantern for \(friend)" }
}

public struct LampWork: Codable {
  public enum Phase: String, Codable { case crafting, carrying, hanging }
  public let lamp: WinterLamp
  public var phase: Phase
}

struct WinterTradition: Codable {
  let year: Int
  let theme: String
  var lastWinter: [WinterLamp]
  var lamps = [WinterLamp]()
  var seen = [String]()
  var thanked: [String]?
}

extension World {
  // A friend can still talk about a light after the winter display comes down.
  public var noticedLights: [WinterLamp] {
    guard let winter else { return [] }
    return winter.lamps.filter { winter.seen.contains($0.maker) }
  }

  public var thankedLights: [WinterLamp] {
    noticedLights.filter { winter?.thanked?.contains($0.maker) == true }
  }

  public func pendingThanks(_ p: Person) -> [WinterLamp] {
    noticedLights.filter { $0.friend == p.name && winter?.thanked?.contains($0.maker) != true }
  }

  func thanksVisit(_ p: Person) -> WinterLamp? {
    guard let life = p.life else { return nil }
    return pendingThanks(p).first { lamp in
      guard let maker = people.first(where: { $0.name == lamp.maker }) else { return false }
      return time - (life.lastChat[maker.name] ?? -90) > 72
        && maker.position.distance(maker.destination) < 0.01 && abs(maker.position.z) < 0.95
        && maker.wait > p.position.distance(maker.position) / 0.92 + 15
        && !maker.carrying && maker.slot == nil && maker.cutting == nil && maker.upstairs == nil
        && maker.additionTask == nil && maker.lampWork == nil && maker.pennantWork == nil
        && maker.activity != "resting" && maker.activity != "eating pie" && maker.basket == nil
    }
  }

  public var winterLights: [WinterLamp] {
    guard season == .winter, winter?.year == year else { return [] }
    return winter?.lamps ?? []
  }

  public var lightTheme: String? { winter?.year == year ? winter?.theme : nil }
  public var lightAgenda: [String] {
    guard year >= 2, season == .winter, grownTown, lightTheme == nil,
      time.truncatingRemainder(dividingBy: 4800) < 4420
    else { return [] }
    var options = ["celebrate friendships"]
    if people.contains(where: { $0.life?.received.isEmpty == false }) {
      options.append("thank gift makers")
    }
    if people.contains(where: { $0.life?.lastOuting?.guest != nil }) {
      options.append("remember shared voyages")
    }
    return options
  }

  public mutating func chooseLights(_ theme: String) {
    guard lightAgenda.contains(theme) else { return }
    winter = WinterTradition(year: year, theme: theme, lastWinter: winter?.lamps ?? [])
    log("The workshop will use its coloured glass to " + theme + " this winter.")
  }

  // Let the council consider its theme before anyone starts work. Without
  // an available model, alternate among customs the village has grounds for.
  mutating func winterEvening() {
    guard season == .winter else { return }
    let choices = lightAgenda
    if !choices.isEmpty && time.truncatingRemainder(dividingBy: 4800) >= 3680 {
      let fresh = choices.filter { $0 != winter?.theme }
      chooseLights(fresh.last ?? choices[0])
    }
    // A dedication becomes a personal memory only on passing the actual light.
    for lamp in winterLights where winter?.seen.contains(lamp.maker) == false {
      guard let i = people.firstIndex(where: { $0.name == lamp.friend }),
        people[i].position.distance(lamp.point) < 1.19
      else { continue }
      winter?.seen.append(lamp.maker)
      people[i].remember(
        "I found a \(lamp.motif) lantern in my colours. \(lamp.maker) made it for me.")
      log(lamp.friend + " noticed " + lamp.maker + "’s lantern.")
    }
  }

  public func lampChoices(_ p: Person) -> [WinterLamp] {
    guard season == .winter, let theme = lightTheme,
      time.truncatingRemainder(dividingBy: 4800) < 4600,
      !winterLights.contains(where: { $0.maker == p.name }),
      p.lampWork == nil, p.slot == nil, !p.carrying, p.pennantWork == nil,
      p.additionTask == nil, p.upstairs == nil, p.cutting == nil, p.life?.promise == nil,
      p.basket == nil, p.packet == nil, p.honey == nil, p.cast == nil,
      mill?.worker != p.name, let index = people.firstIndex(where: { $0.name == p.name })
    else { return [] }
    let pegs = [-3.02, -1.89, -0.33, 1.08, 2.48]
    guard pegs.indices.contains(index) else { return [] }
    let point = Point(pegs[index], 0.81)
    var options = [WinterLamp]()
    func offer(_ name: String, _ shape: String, _ memory: String) {
      guard name != p.name, let friend = people.first(where: { $0.name == name }),
        p.friends[name, default: 0] >= 2
      else { return }
      options.append(
        WinterLamp(
          maker: p.name, friend: name, colour: friend.coat,
          motif: shape, memory: memory, year: year, point: point))
    }
    if let name = p.closeFriend {
      offer(
        name, "star",
        "By then the two had shared \(p.friends[name, default: 0]) moments around Millpond.")
    }
    if let gift = p.life?.received.last {
      offer(
        gift.maker, "leaf", "\(gift.maker) made a \(gift.item) for \(p.name) on day \(gift.day).")
    }
    if let voyage = p.life?.lastOuting, let passenger = voyage.guest {
      offer(
        voyage.rower == p.name ? passenger : voyage.rower, "wave",
        "They rowed to \(voyage.turningPoint) on day \(voyage.day).")
    }
    let preferred =
      theme == "thank gift makers" ? "leaf" : theme == "remember shared voyages" ? "wave" : "star"
    if let favourite = options.firstIndex(where: { $0.motif == preferred }) {
      options.swapAt(0, favourite)
    }
    return options
  }

  public func lampAction(_ p: Person) -> String? { lampChoices(p).first?.action }

  mutating func startLamp(_ p: inout Person) -> Bool {
    guard
      let site = projects.first(where: { $0.name == "Lantern Workshop" && $0.completed != nil }),
      let life = p.life, life.energy > 0.27, life.appetite < 0.76
    else { return false }
    let choices = lampChoices(p)
    // A previous dedication nudges a maker toward a different neighbour.
    // Kit favours a story from the water. A model can choose any supported design.
    let prior = winter?.lastWinter.first { $0.maker == p.name }
    let fresh = choices.filter { $0.friend != prior?.friend }
    let shortlist = fresh.isEmpty ? choices : fresh
    let preferred = p.job == "fishing" ? "wave" : p.job == "gardening" ? "leaf" : ""
    let favourite = shortlist.first { $0.motif == preferred } ?? shortlist.first
    guard
      let lamp = choices.first(where: { $0.action == p.plan }) ?? (p.plan == nil ? favourite : nil)
    else { return false }
    // Reserve either bench for the approach as well as the glazing itself.
    let busy = people.filter { $0.lampWork?.phase == .crafting }
    let stations = [-0.55, 0.55].map { Point(site.site.x + $0, site.site.z + 1.37) }
    guard
      let place = stations.first(where: { spot in
        !busy.contains(where: { $0.destination.distance(spot) < 0.48 })
      })
    else { return false }
    p.plan = nil
    p.lampWork = LampWork(lamp: lamp, phase: .crafting)
    p.activity = "fitting coloured glass"
    p.life?.intention = "Making a " + lamp.motif + " lantern for " + lamp.friend
    p.destination = place
    p.wait = 22
    return true
  }

  mutating func advanceLamp(_ p: inout Person) {
    guard let work = p.lampWork else { return }
    let lamp = work.lamp
    switch work.phase {
    case .crafting:
      p.lampWork?.phase = .carrying
      p.activity = "carrying a winter lantern"
      p.load = "winter lantern"
      p.carrying = true
      p.destination = Point(lamp.point.x - 0.15, lamp.point.z - 0.25)
      p.wait = 0.5
    case .carrying:
      p.lampWork?.phase = .hanging
      p.carrying = false
      p.load = nil
      p.activity = "hanging a winter lantern"
      p.wait = 5
    case .hanging:
      p.lampWork = nil
      p.wait = 6
      p.activity = "watching the water"
      guard season == .winter, lamp.year == year, winter?.year == year else { return }
      winter?.lamps.append(lamp)
      p.remember(lamp.story)
      p.life?.intention = "Looking for " + lamp.friend + " by the water"
      record("Winter", "A light for " + lamp.friend, lamp.story, [p.name])
      log(lamp.story)
    }
  }
}
