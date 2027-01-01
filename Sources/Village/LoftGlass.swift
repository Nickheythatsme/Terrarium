import Foundation

/// A request stays open while the landing is being framed. A late model
/// response must never recolour glass already ordered from the yard.
public struct GlassRequest: Equatable {
  public let sponsor, artist, sponsorTint, friendTint: String
  public let day, shared: Int
  public let sign: TroutSign?
  public var fish: String? { sign?.name }
  public let pigment: Parcel?
  public var options: [LoftGlass.Pattern] { fish == nil ? [.sun, .star] : [.sun, .star, .trout] }
  public var context: String {
    var text = "\(sponsor) backed Reed Boathouse. You both fish and have spent time together \(shared == 1 ? "once" : "\(shared) times"). Design a round window above the slip using both your coat colours. A star guides rowers home at dusk. A sun recalls the dawn fishing run."
    if let fish { text += " A trout would honour \(fish), the fish \(sponsor) met at the pier." }
    if let pigment { text += " The village has reserved \(pigment.label) for the project." }
    return text
  }
}

public struct LoftGlass: Codable, Equatable {
  public enum Pattern: String, Codable, CaseIterable { case star, sun, trout }
  public let pattern: Pattern
  public let sponsor, artist, sponsorTint, friendTint: String
  public let day: Int
  public let sign: TroutSign?
  public var fish: String? { sign?.name }
  public let fromModel: Bool

  public var brief: String {
    let motif: String
    switch pattern {
    case .star: motif = "a star to guide the skiff home at dusk"
    case .sun: motif = "a rising sun for the early fishing runs"
    case .trout: motif = "a trout inspired by \(fish ?? "the catch")"
    }
    return "\(artist) chose \(motif). The panes match the coats of two fishing friends, \(artist) and \(sponsor)."
  }
}

extension Project {
  public var glassStory: String? {
    guard let plan = loftGlass, pieces >= 14,
      let drop = deliveries?.first(where: { $0.slot == 13 && $0.material == "glass" }),
      drop.installedAt != nil, let fitter = drop.installedBy else { return nil }
    let work = fitter == drop.worker
      ? "\(fitter) carried the glass to the landing and fitted it above the slip."
      : "\(drop.worker) carried the glass to the landing. \(fitter) fitted it above the slip."
    return plan.brief + " " + work
  }
}

extension World {
  public var glassRequest: GlassRequest? {
    guard let b = projects.last, b.isBoathouse, b.loftGlass == nil, b.pieces < 6,
      let c = b.commission, let artist = c.friend, c.shared > 0, artist != c.sponsor,
      let sponsorTint = c.sponsorColour, let friend = people.first(where: { $0.name == artist }),
      !(b.deliveries ?? []).contains(where: { $0.slot == 13 }),
      !people.contains(where: { $0.slot == 13 })
    else { return nil }
    return GlassRequest(sponsor: c.sponsor, artist: artist, sponsorTint: sponsorTint,
      friendTint: friend.coat, day: c.day, shared: c.shared, sign: c.sign,
      pigment: c.savedPaint ?? c.parcel)
  }

  @discardableResult
  public mutating func chooseGlass(_ request: GlassRequest, pattern: LoftGlass.Pattern, fromModel: Bool) -> Bool {
    guard request == glassRequest, request.options.contains(pattern),
      let i = people.firstIndex(where: { $0.name == request.artist }) else { return false }
    let plan = LoftGlass(pattern: pattern, sponsor: request.sponsor, artist: request.artist,
      sponsorTint: request.sponsorTint, friendTint: request.friendTint, day: day,
      sign: pattern == .trout ? request.sign : nil, fromModel: fromModel)
    projects[projects.count - 1].loftGlass = plan
    people[i].remember(plan.brief)
    record("Building", "A window for the landing", plan.brief, [plan.artist, plan.sponsor])
    return true
  }

  mutating func settleGlass() {
    guard let request = glassRequest else { return }
    let pattern: LoftGlass.Pattern
    if request.artist == "Kit" { pattern = .star }
    else if request.fish != nil && request.shared >= 3 { pattern = .trout }
    else { pattern = .sun }
    chooseGlass(request, pattern: pattern, fromModel: false)
  }
}
