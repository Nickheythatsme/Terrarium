import Foundation

/// Keep the two witnesses with the boat, even after the short sailing log rolls over.
public struct HullMemory: Codable, Equatable {
  public let day: Int
  public let sailor, carrier, roof: String
  public let parcel: Parcel
  public let voyage: Passage
  public var question: String {
    "Where did we get that blue for the skiff?"
  }
  public var answer: String {
    "I brought the planks. We used what was left from \(roof)."
  }
  public var story: String {
    "\(sailor) had been out to \(voyage.turningPoint). When they met, \(carrier) told \(sailor) the blue on the hull came from the pigment left over at \(roof)."
  }
}

extension World {
  public func hullMemory(for person: Person) -> String? {
    guard let note = projects.first(where: { $0.isBoathouse })?.hullMemory,
      note.sailor == person.name || note.carrier == person.name else { return nil }
    if let mark = projects.first(where: { $0.isBoathouse })?.bowMark {
      return note.story + " " + mark.story
    }
    return note.story
  }

  func hullTalk(_ a: Person, _ b: Person) -> Conversation? {
    guard let site = projects.first(where: { $0.isBoathouse }), site.completed != nil,
      site.hullMemory == nil, let paint = site.commission?.savedPaint,
      let source = site.commission?.paintSource,
      let delivery = site.deliveries?.first(where: { $0.material == "blue hull planks" }),
      delivery.worker == a.name || delivery.worker == b.name else { return nil }
    let sailor = delivery.worker == a.name ? b.name : a.name
    let voyages = [site.firstPassage, site.firstShared].compactMap { $0 } + (site.passages ?? [])
    guard let trip = voyages.last(where: { $0.rower == sailor || $0.guest == sailor }) else { return nil }
    let note = HullMemory(day: day, sailor: sailor, carrier: delivery.worker, roof: source,
      parcel: paint, voyage: trip)
    return Conversation(first: sailor, second: delivery.worker, started: time,
      opening: note.question, reply: note.answer, hull: note, preferences: [])
  }
}
