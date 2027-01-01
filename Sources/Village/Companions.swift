import Foundation

extension World {
  func invitationTarget(_ host: Person) -> Person? {
    guard year > 0, canRow(host), let house = projects.first(where: { $0.isBoathouse }),
      (house.sailings ?? 0) > 0
    else { return nil }
    // Favour a gift we can repay and friends still learning. Give the
    // most recent passenger a turn ashore when there is someone else.
    func weight(_ p: Person) -> Int {
      let encounters = host.friends[p.name, default: 0]
      let gift = host.life?.received.contains { $0.maker == p.name } == true
      let novice = (p.life?.lessons ?? 0) < 2
      let repeatGuest = host.life?.lastOuting?.guest == p.name
      return min(12, encounters) + (gift ? 7 : 0) + (novice ? 5 : 0) - (repeatGuest ? 14 : 0)
    }
    return people.filter { canInvite(host, $0) }.max { weight($0) < weight($1) }
  }

  func canInvite(_ host: Person, _ p: Person) -> Bool {
    p.name != host.name && host.friends[p.name, default: 0] >= 2 && p.cutting == nil
      && p.slot == nil && p.roseWork == nil && !p.carrying
      && p.basket == nil && p.packet == nil && p.honey == nil && p.life?.promise == nil
      && p.pennantWork == nil && p.additionTask == nil && p.shelfTask == nil && p.upstairs == nil && p.wait < 29
  }

  public func companionAction(_ p: Person) -> String? {
    invitationTarget(p).map { "invite " + $0.name + " to row" }
  }

  func invitationReason(_ p: Person, _ guest: Person) -> String {
    if let item = p.life?.received.last(where: { $0.maker == guest.name }) {
      return guest.name + " made a " + item.item + " for " + p.name + " on day " + String(item.day)
        + "."
    }
    return "They had spent time together " + String(p.friends[guest.name, default: 0])
      + " times before the invitation."
  }

  public func acceptanceAction(_ p: Person) -> String? {
    guard let trip = crossing, trip.invited == p.name, trip.accepted == nil else { return nil }
    return "join " + trip.rower + " at " + trip.stop
  }

  mutating func answerInvitation(_ p: inout Person, unavailable: Bool) -> Bool {
    guard let action = acceptanceAction(p), let trip = crossing else { return false }
    let sociable = p.social || p.name == "Kit" || (p.life?.company ?? 0) > 0.42
    let curious = (p.life?.lessons ?? 0) < 2 && (p.name != "Alden" || p.closeFriend == trip.rower)
    if unavailable || (p.plan != action && (p.plan != nil || !(sociable || curious))) {
      p.remember("Passed on " + trip.rower + "’s invitation to " + trip.stop + ".")
      crossing!.invited = nil
      crossing!.reason = nil
      return false
    }
    crossing!.accepted = true
    p.destination = trip.guestJetty
    p.wait = 1
    p.plan = nil
    p.activity = "joining " + trip.rower + " at the skiff"
    p.life?.intention = "Going to " + trip.stop + " with " + trip.rower
    return true
  }

  /// Commit both seats after all walking has advanced. No frame or save
  /// can contain one rider at the pier and the other out on the pond.
  mutating func advanceSharedTrip() {
    guard var trip = crossing, let invited = trip.invited,
      let host = people.firstIndex(where: { $0.name == trip.rower }),
      let guest = people.firstIndex(where: { $0.name == invited })
    else {
      crossing = nil
      return
    }
    if trip.launch == nil {
      if weather.drizzle >= 0.24 || season == .winter {
        for i in trip.companion == nil ? [host] : [host, guest] {
          people[i].remember("The weather kept us from reaching " + trip.stop + ".")
          people[i].activity = "leaving the landing"
          people[i].wait = 1
        }
        crossing = nil
        return
      }
      if trip.companion == nil {
        if time - (trip.askedAt ?? time) > 38 {
          people[host].remember("Couldn’t wait any longer for " + invited + ".")
          crossing!.invited = nil
          crossing!.reason = nil
        }
        return
      }
      for i in [host, guest]
      where people[i].position.distance(people[i].destination) > 0.001 || people[i].wait > 0 {
        return
      }
      trip.launch = time
      trip.conditions = weather.description
      crossing = trip
      people[host].activity = "rowing"
      people[guest].activity = "riding in the skiff"
      for i in [host, guest] {
        people[i].route = nil
        people[i].life?.settled = 0
      }
    }
    let left = trip.duration - (time - trip.launch!)
    if left > 0 {
      people[host].position = trip.pose(at: time).seat
      people[guest].position = trip.passenger(at: time)
      for i in [host, guest] { people[i].wait = left }
      return
    }
    let passage = Passage(
      rower: trip.rower, day: day, turningPoint: trip.stop, weather: trip.conditions ?? "Calm",
      runnerSeen: floweringRunner(on: trip), guest: invited, invitation: trip.reason, blooms: trip.observedBlooms, mallards: trip.mallards)
    recordPassage(passage)
    if trip.returningFavour == true { rememberReturn(passage) }
    for (i, j) in [(host, guest), (guest, host)] {
      let other = people[j].name
      people[i].life?.lastOuting = passage
      people[i].friends[other, default: 0] += 1
      people[i].life?.lastChat[other] = time
      people[i].life?.company = 0
      people[i].remember(passage.story)
      people[i].position = people[i].destination
      people[i].activity = i == host ? "tying up the skiff" : "stepping ashore"
      people[i].wait = 4
    }
    let count = (people[guest].life?.lessons ?? 0) + 1
    people[guest].life?.lessons = count
    if count == 2 {
      people[guest].remember("I know the route from the landing now. I can take the oars.")
      record("Friendship", invited + " can take the oars", "After two trips with friends, " + invited + " knows the routes across the pond.", [invited, trip.rower], milestone: true)
      log(invited + " learned the pond routes after two trips with friends.")
    }
    crossing = nil
    nextPassage = time + 108
  }

  mutating func recordPassage(_ passage: Passage) {
    guard let i = projects.firstIndex(where: { $0.isBoathouse }) else { return }
    var site = projects[i]
    site.passages = Array(((site.passages ?? []) + [passage]).suffix(8))
    site.sailings = (site.sailings ?? 0) + 1
    if site.sailings == 1 {
      site.firstPassage = passage
      record("Pond", "The skiff’s first voyage", passage.story, [passage.rower], milestone: true)
      log(passage.rower + " took the first trip out to " + passage.turningPoint + ".")
    }
    if passage.guest != nil {
      if site.firstShared == nil { site.firstShared = passage }
      log(passage.story)
    }
    projects[i] = site
  }
}
