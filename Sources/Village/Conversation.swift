import Foundation

public struct BreadMemory: Codable, Equatable {
  public let speaker, listener: String
  public let bread: Bread
  public let words: String
  public let day: Int
  public var story: String {
    "On day \(day), \(speaker) told \(listener), “\(words)”"
  }
}

public struct Conversation: Codable, Equatable {
  public let first, second: String
  public let started: Double
  public let opening, reply: String
  public let preferences: [BreadMemory]
  public static let duration = 4.0
  public func speaker(at time: Double) -> String {
    time - started < Self.duration / 2 ? first : second
  }
  public func line(at time: Double) -> String {
    speaker(at: time) == first ? opening : reply
  }
}

extension Person {
  public var breadNotes: String {
    let notes = life?.breadNotes ?? [:]
    return notes.keys.sorted().compactMap { notes[$0]?.story }.joined(separator: " ")
  }
}

extension World {
  public func conversation(with person: Person) -> Conversation? {
    guard let chat = person.life?.conversation, time >= chat.started,
      time < chat.started + Conversation.duration
    else { return nil }
    return chat
  }

  mutating func beginConversation(_ i: Int, _ j: Int) {
    let a = people[i]
    let b = people[j]
    guard min(a.wait, b.wait) > Conversation.duration + 1, !a.carrying, !b.carrying else { return }
    let encounters = a.friends[b.name, default: 0]
    let swap = encounters % 2 == 1
    let (p, q) = swap ? (b, a) : (a, b)
    let first: String
    let second: String
    var notes = [BreadMemory]()
    if p.life?.breadNotes?[q.name] == nil || q.life?.breadNotes?[p.name] == nil {
      func line(_ person: Person) -> String {
        switch person.name {
        case "Kit": return "Give me an oat loaf. It keeps all the way across the pond."
        case "Bram": return "Sourdough for me. I like the heel best."
        case "Alden": return "An oat loaf, still warm. A little butter if there's any."
        case "Elowen": return "A poppy roll. I always save the loose seeds."
        default: return "I like a braided loaf. You can pull it apart to share."
        }
      }
      first = line(p)
      second = line(q)
      for (speaker, listener) in [(p, q), (q, p)] {
        notes.append(
          BreadMemory(
            speaker: speaker.name, listener: listener.name, bread: speaker.favouriteBread,
            words: line(speaker), day: day))
      }
    } else if let loaf = p.lunchLoaf, p.activity == "lunch", loaf.baker == q.name {
      first = "Is this one of yours?"
      second =
        loaf.forFriend == p.name
        ? "It is. I hoped you'd get here before it went." : "Yes. How did it turn out?"
    } else if encounters % 3 != 0, let gift = p.life?.received.last(where: { $0.maker == q.name }) {
      first = "I still think about the \(gift.item) you made for me."
      second = "I picked the colour to match your coat."
    } else if let trip = p.life?.lastOuting,
      Set([trip.rower, trip.guest ?? ""]) == Set([p.name, q.name])
    {
      first = "Remember when we went out to \(trip.turningPoint)?"
      second = trip.lilies ?? "I could do with another afternoon on the water."
    } else if encounters % 3 == 0 {
      switch season {
      case .winter:
        first = "Do you think the pond will freeze?"
        second = "Watch the water by the wheel. It hardly ever sits still."
      case .autumn:
        first = "Know what I'll miss when winter comes?"
        second = "Sitting out here without a scarf?"
      case .summer:
        first = "Where would you go to get out of the sun?"
        second = "Down by the bridge. There's a breeze off the pond."
      case .spring:
        first = "Have you seen the first flowers yet?"
        second = "Let's look by the water. It's warmer down there."
      }
    } else {
      func pastime(_ person: Person) -> String {
        switch person.love {
        case "meeting": return "catching up with the neighbours"
        case "woodworking": return "carving something out of wood"
        default: return person.love
        }
      }
      first = "If I had a whole afternoon free, I'd spend it \(pastime(p))."
      second = q.love == p.love ? "I'd come too." : "I'd spend mine \(pastime(q))."
    }
    let chat = Conversation(
      first: p.name, second: q.name, started: time, opening: first, reply: second,
      preferences: notes)
    people[i].life?.conversation = chat
    people[j].life?.conversation = chat
  }

  // Resolve only after the reply. A saved conversation can resume mid-sentence.
  mutating func finishConversations() {
    for i in people.indices {
      guard let chat = people[i].life?.conversation, time >= chat.started + Conversation.duration
      else { continue }
      people[i].life?.conversation = nil
      guard let note = chat.preferences.first(where: { $0.listener == people[i].name }) else {
        continue
      }
      var known = people[i].life?.breadNotes ?? [:]
      if known[note.speaker] == nil {
        known[note.speaker] = note
        people[i].life?.breadNotes = known
        people[i].remember(note.story)
      }
    }
  }
}
