import Foundation

extension Pennant {
  public var returnAction: String { "take " + passage.rower + " back to the lily beds" }

  public var returnReason: String {
    let memory =
      duckEmbroidery ? "The stitched mallard recalls the moment the oars fell quiet."
      : passage.lilyColours.isEmpty
      ? "They missed the flowers then."
      : "The petals on the pennant recall that trip."
    return
      "\(passage.rower) took \(maker) here on day \(passage.day). \(memory) This time \(maker) offered to row."
  }
}

extension World {
  // A guest can reciprocate even after the original trip has left the log.
  // Only offer once per growing season, including refusals and missed boats.
  public func returnVisit(_ p: Person) -> Pennant? {
    guard year > 0, canRow(p), lilyOuting != nil,
      let flag = projects.first(where: { $0.isBoathouse })?.pennants?.first(where: {
        $0.maker == p.name
      }),
      let raised = flag.raised, (raised - 1) / 4 < year,
      flag.passage.turningPoint == "the lily beds", flag.returnTrip == nil,
      flag.offeredYear != year,
      people.contains(where: { $0.name == flag.passage.rower && canInvite(p, $0) })
    else { return nil }
    return flag
  }

  mutating func inviteBack(_ p: inout Person) -> Bool {
    guard let flag = returnVisit(p),
      p.plan == flag.returnAction
        || (p.plan == nil
          && (p.social || p.closeFriend == flag.passage.rower
            || (p.life?.company ?? 0) > 0.32 || !flag.passage.lilyColours.isEmpty)),
      let i = projects.firstIndex(where: { $0.isBoathouse }),
      let j = projects[i].pennants?.firstIndex(where: { $0.maker == p.name })
    else { return false }
    projects[i].pennants![j].offeredYear = year
    let jetty = Point(8 - projects[i].width * 0.41, 2.38)
    crossing = Crossing(
      rower: p.name, jetty: jetty, farBank: false, invited: flag.passage.rower,
      askedAt: time, reason: flag.returnReason, returningFavour: true)
    p.destination = jetty
    p.wait = 2
    p.activity = "walking to the skiff"
    p.life?.intention = "My turn to " + flag.returnAction
    p.remember(flag.returnReason)
    p.plan = nil
    return true
  }

  mutating func rememberReturn(_ passage: Passage) {
    guard let i = projects.firstIndex(where: { $0.isBoathouse }),
      let j = projects[i].pennants?.firstIndex(where: {
        $0.maker == passage.rower && $0.passage.rower == passage.guest && $0.returnTrip == nil
      })
    else { return }
    projects[i].pennants![j].returnTrip = passage
    recordReturn(projects[i].pennants![j])
    log("A pair of crossed oars marks " + passage.rower + "’s pennant at the landing.")
  }
}
