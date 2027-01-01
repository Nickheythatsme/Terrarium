/// Read the maker's mark from the fitted hull load. A blue roof alone
/// cannot tell us where a skiff was cut or who launched it.
public struct BowMark: Equatable {
  public let timber: Timber
  public let carrier, maker, tint: String
  public var cutter: String? { timber.cutter }
  public var leaves: Int { timber.stool.map { $0 + 1 } ?? 0 }

  public var story: String {
    let source: String
    if let cutter, let day = timber.day, leaves > 0 {
      source = "\(cutter) cut the wood from hazel \(leaves) on day \(day)."
    } else {
      source = "The wood came from the yard’s old stock."
    }
    let pattern = leaves == 0 ? "a plain crest" : leaves == 1 ? "one brass leaf" : "\(leaves) brass leaves"
    let work = carrier == maker
      ? "\(maker) carried the planks and set \(pattern) on the bow."
      : "\(carrier) carried the planks. \(maker) set \(pattern) on the bow."
    return source + " " + work
  }
}

extension Project {
  public var bowMark: BowMark? {
    guard isBoathouse, completed != nil,
      let load = deliveries?.first(where: { $0.slot == 15 }),
      load.material == "timber" || load.material == "blue hull planks",
      load.installedAt != nil, let maker = load.installedBy, let wood = load.timber,
      wood.stool.map({ (0..<4).contains($0) }) ?? true
    else { return nil }
    return BowMark(timber: wood, carrier: load.worker, maker: maker,
      tint: commission?.sponsorColour ?? roof)
  }
}
