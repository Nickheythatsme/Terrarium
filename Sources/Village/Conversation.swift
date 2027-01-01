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
  public internal(set) var dedication: WinterLamp?
  public internal(set) var sighting: BrookNote?
  public internal(set) var hull: HullMemory?
  public internal(set) var swallow: SwallowSighting?
  public internal(set) var plate: SupperPlate?
  public internal(set) var net: NetPact?
  public internal(set) var roseSite: String?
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
    // A roofer shares the site coordinate with neighbours at ground level,
    // but climbs the ladder and cannot stop for a conversation there.
    if let site = projects.last, let job = site.installation, site.supplies[job.slot] == "shingles",
      job.worker == people[i].name || job.worker == people[j].name { return }
    let a = people[i]
    let b = people[j]
    guard min(a.wait, b.wait) > Conversation.duration + 1, !a.carrying, !b.carrying else { return }
    // Either neighbour can have a reason to speak first. Leave the dedication
    // pending until both lines have played, including across a save.
    for (listener, maker) in [(a, b), (b, a)] {
      guard let lamp = pendingThanks(listener).first(where: { $0.maker == maker.name })
      else { continue }
      let words: (String, String)
      switch lamp.motif {
      case "wave":
        words = ("Thanks for the wave. I knew which trip you meant.",
                 "I tried to get the curl of the water behind the oars.")
      case "leaf":
        words = ("Thank you for my little glass leaf.",
                 "You made me something once. It was my turn.")
      default:
        words = ("I found my star. Thank you for remembering my colour.",
                 "I had your coat in mind when I chose the glass.")
      }
      let chat = Conversation(first: listener.name, second: maker.name, started: time,
        opening: words.0, reply: words.1, dedication: lamp, preferences: [])
      people[i].life?.conversation = chat
      people[j].life?.conversation = chat
      return
    }
    if let chat = netTalk(a, b) ?? brookTalk(a, b) {
      people[i].life?.conversation = chat
      people[j].life?.conversation = chat
      return
    }
    if let chat = supperTalk(a, b) ?? roseTalk(a, b) {
      people[i].life?.conversation = chat
      people[j].life?.conversation = chat
      return
    }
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
    } else if let chat = hullTalk(p, q) {
      people[i].life?.conversation = chat
      people[j].life?.conversation = chat
      return
    } else if let chat = swallowTalk(p, q) {
      people[i].life?.conversation = chat
      people[j].life?.conversation = chat
      return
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
      if let pact = chat.net {
        people[i].life?.conversation = nil
        if let j = people.indices.first(where: { $0 != i && people[$0].life?.conversation == chat }) {
          people[j].life?.conversation = nil
          pledgeNet(pact, i, j)
        }
        continue
      }
      if chat.roseSite != nil {
        people[i].life?.conversation = nil
        if let j = people.indices.first(where: { $0 != i && people[$0].life?.conversation == chat }) {
          people[j].life?.conversation = nil
          thankGardener(chat, i, j)
        }
        continue
      }
      if let plate = chat.plate {
        people[i].life?.conversation = nil
        if let j = people.indices.first(where: { $0 != i && people[$0].life?.conversation == chat }) {
          people[j].life?.conversation = nil
          hangPlate(plate, i, j)
        }
        continue
      }
      if let note = chat.swallow,
        let j = people.indices.first(where: { $0 != i && people[$0].life?.conversation == chat }) {
        people[i].life?.conversation = nil
        people[j].life?.conversation = nil
        if people[i].position.distance(people[j].position) < 1 {
          shareSwallow(chat, note, people[i].name == chat.second ? i : j)
        }
        continue
      }
      if let note = chat.hull,
        let j = people.indices.first(where: { $0 != i && people[$0].life?.conversation == chat }) {
        people[i].life?.conversation = nil
        people[j].life?.conversation = nil
        guard people[i].position.distance(people[j].position) < 1,
          let index = projects.firstIndex(where: { $0.isBoathouse }), projects[index].hullMemory == nil
        else { continue }
        projects[index].hullMemory = note
        for k in [i, j] { people[k].remember(note.story) }
        record("Pond", "The blue on the skiff", note.story, [note.sailor, note.carrier])
        continue
      }
      if let note = chat.sighting,
        let j = people.indices.first(where: { $0 != i && people[$0].life?.conversation == chat }) {
        people[i].life?.conversation = nil
        people[j].life?.conversation = nil
        guard people[i].position.distance(people[j].position) < 1 else { continue }
        let friend = people[i].name == chat.second ? i : j
        people[friend].life?.brookTip = note
        let story = chat.first + " told " + chat.second + " where to look for a blue dragonfly."
        people[friend].remember(story)
        record("Brook", "Word of a dragonfly", story + "\n“" + chat.reply + "”", [chat.first, chat.second])
        continue
      }
      if let lamp = chat.dedication,
        let j = people.indices.first(where: { $0 != i && people[$0].life?.conversation == chat }) {
        people[i].life?.conversation = nil
        people[j].life?.conversation = nil
        guard people[i].position.distance(people[j].position) < 1 else { continue }
        if winter?.year == lamp.year {
          if winter?.thanked == nil { winter?.thanked = [] }
          winter?.thanked?.append(lamp.maker)
        }
        let story = lamp.friend + " thanked " + lamp.maker + " for the " + lamp.motif + " lantern."
        for k in [i, j] { people[k].remember(story) }
        record("Friendship", "The " + lamp.motif + " lantern",
          story + "\n" + chat.first + " said, “" + chat.opening + "”\n" + chat.second + " replied, “" + chat.reply + "”",
          [chat.first, chat.second])
        log(story)
        continue
      }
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
