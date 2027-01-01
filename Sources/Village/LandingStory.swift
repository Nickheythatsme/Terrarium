import Foundation

public struct LandingChapter: Equatable {
  public let day: Int
  public let title, text: String
}

extension World {
  /// Reconstruct the landing from the snapshots that outlive the rolling logs.
  /// A later parcel, friendship or catch cannot change the founding story.
  public var landingStory: [LandingChapter] {
    if let bank = reedReserve {
      var entries = [LandingChapter(day: bank.day, title: "A bank for the reeds", text: bank.decision)]
      if let t = bank.planted, let text = bank.plantingStory {
        entries.append(LandingChapter(day: 1 + Int(t / 1200), title: "The first planting", text: text))
      }
      if let t = bank.flowered, let name = bank.planter {
        entries.append(LandingChapter(day: 1 + Int(t / 1200), title: "Water irises",
          text: "The first irises opened where " + name + " planted them beside the bridge."))
      }
      return entries
    }
    guard let site = projects.first(where: { $0.isBoathouse }) else { return [] }
    var chapters = [LandingChapter]()
    func add(_ day: Int, _ title: String, _ text: String) {
      chapters.append(LandingChapter(day: day, title: title, text: text))
    }

    if let vote = site.bankDebate {
      add(vote.petition.day, "Two plans for the bank", vote.story)
    }
    if let pact = site.netPact {
      add(pact.day, "Two voices at the pier", pact.exchange)
      if let plan = site.commission, pact.displaced != nil || !pact.deferred.isEmpty {
        add(plan.day, "The vote", pact.vote.trimmingCharacters(in: .whitespacesAndNewlines))
      }
      if site.pieces >= 15, let rope = site.deliveries?.first(where: { $0.slot == 14 }),
        let time = rope.installedAt, let maker = rope.installedBy {
        add(1 + Int(time / 1200), "Under the west eaves",
          pact.installation(rope.worker, maker))
      }
    }
    if let run = site.firstSkim { add(run.day, "The first autumn sweep", run.story) }
    if let run = runner { add(1 + Int(run.spring / 1200), "A new lily bed", run.newGrowth) }
    if let run = site.lastSkim, run != site.firstSkim { add(run.day, "Back among the lilies", run.story) }
    if let plan = site.commission {
      let saved = plan.savedPaint
      if let gift = saved ?? plan.parcel, gift.item == "blue pigment" {
        let pigment = gift.day == nil ? "Your blue pigment" : "The blue pigment in your parcel \(gift.serial)"
        if let source = plan.paintSource, saved != nil {
          add(gift.day ?? plan.day, "A little blue left over",
              "\(pigment) came to Millpond. It coloured the roof of \(source), with enough left at the timber yard for a skiff.")
        } else if saved == nil {
          let use = site.pieces >= 12 ? "coloured" : "was set aside for"
          add(gift.day ?? plan.day, "Blue over the water",
              "\(pigment) came to Millpond. It \(use) the roof of Reed Boathouse.")
        }
      }

      if let sign = plan.sign {
        add(1 + Int(sign.encounter.time / 1200), "A trout called \(sign.name)", sign.encounter.note)
      }
      let title: String
      switch plan.source {
      case "Chosen from local activity and friendships": title = "A place for the nets"
      case "Suggested project": title = "A suggestion takes shape"
      case "Council design": title = "The council’s design"
      default: title = "Plans for the landing"
      }
      var choice = "\(plan.sponsor) backed Reed Boathouse so the fishing crews could keep their nets under cover."
      if plan.sessions > 0 {
        let times = plan.sessions == 1 ? "once" : "\(plan.sessions) times"
        choice += " By then, \(plan.sponsor) had been \(plan.interest) \(times)."
      }
      if let friend = plan.friend, plan.shared > 0 {
        choice += " \(friend) shared that interest. The two had spent time together."
      }
      if let sign = plan.sign {
        choice += site.pieces >= 13
          ? " Look above the slip for \(sign.name), carved from the shutter offcuts."
          : " \(plan.sponsor) wanted a carving of \(sign.name) above the slip."
      }
      add(plan.day, title, choice)
    }

    if let design = site.design {
      let slot: Int
      let title, task: String
      switch design.eaves {
      case .carved:
        slot = 12
        title = "Fish in the fretwork"
        task = "fitted the carved brackets beside the shutters"
      case .lanterns:
        slot = 13
        title = "Lights for the landing"
        task = "hung two lanterns to guide the skiff home"
      case .flowering:
        slot = 14
        title = "A garden above the slip"
        task = "planted the cuttings in two oak boxes"
      }
      if let load = site.deliveries?.first(where: { $0.slot == slot }),
        let fitted = load.installedAt, let maker = load.installedBy,
        design.eaves != .flowering || load.material == "rope and cuttings"
      {
        let account = maker == load.worker
          ? "\(maker) brought the \(load.material) and \(task)."
          : "\(load.worker) brought the \(load.material). \(maker) \(task)."
        add(1 + Int(fitted / 1200), title, account)
      }
    }
    if let glass = site.glassStory,
      let fitted = site.deliveries?.first(where: { $0.slot == 13 })?.installedAt
    {
      add(1 + Int(fitted / 1200), "Two colours in the loft", glass)
    }
    let hull = site.deliveries?.first { $0.slot == site.supplies.count - 1 }
    if let load = hull {
      let wood = load.material == "blue hull planks" ? "blue hull planks" : "timber for the skiff"
      var delivery = "\(load.worker) brought the \(wood) to the landing."
      if load.material == "blue hull planks", let paint = site.commission?.savedPaint,
        let roof = site.commission?.paintSource
      {
        delivery += " The planks took their colour from the \(paint.item) left over from \(roof)."
      }
      add(load.day, "Wood for the skiff", delivery)
    }
    if let opening = site.completed {
      if let mark = site.bowMark {
        add(opening, "The mark on the bow", mark.story)
      }
      let launch = hull?.installedBy.map { "\($0) launched the skiff." } ?? "The skiff was ready."
      add(opening, "Reed Boathouse opens", launch)
    }

    if let birds = site.mallards {
      let company = birds.guest.map { " with " + $0 } ?? ""
      add(birds.day, "A pause below the bakery",
        "\(birds.rower) lifted the oars and drifted\(company) past two mallards in the shallows.")
    }
    for flag in site.pennants ?? [] where flag.duckEmbroidery {
      guard let raised = flag.raised, let birds = flag.passage.mallards else { continue }
      let hem = flag.passage.turningPoint == "the lily beds" ? "forked" : "pointed"
      add(raised, "\(flag.maker)’s mallard",
        "On day \(birds.day), \(flag.maker) saw two mallards on a trip to \(flag.passage.turningPoint) with \(birds.rower). Look for green thread on a \(hem) pennant edged in the colour of \(birds.rower)’s coat.")
    }
    if let first = site.firstPassage {
      let passenger = first.guest.map { " with \($0)" } ?? ""
      var story = "\(first.rower) rowed\(passenger) to \(first.turningPoint) and back."
      if let lilies = first.lilies { story += " " + lilies }
      add(first.day, "The first voyage", story)
    }
    let returns = (site.pennants ?? []).compactMap { flag in
      flag.returnTrip.map { (flag, $0) }
    }
    if let (flag, trip) = returns.min(by: { $0.1.day < $1.1.day }) {
      let friend = flag.passage.rower
      var story = "\(friend) once took \(flag.maker) to the lily beds. This time \(flag.maker) rowed \(friend) back."
      if let lilies = trip.lilies { story += " " + lilies }
      story += " Look for the crossed oars above \(flag.maker)’s pennant."
      add(trip.day, "Crossed oars", story)
    }
    if let note = site.hullMemory {
      add(note.day, "The blue on the skiff",
        "\(note.sailor) asked, “\(note.question)”\n\(note.carrier) replied, “\(note.answer)”")
    }
    if chapters.isEmpty { add(day, "At the landing today", site.work) }
    return chapters.sorted { $0.day < $1.day }
  }
}
