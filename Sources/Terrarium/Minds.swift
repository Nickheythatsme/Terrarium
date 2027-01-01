import Foundation
import FoundationModels
import Village

struct Choice {
  let resident: String?
  let action: String
  let design: Design?
}
@available(macOS 26.0, *)
func deliberate(_ village: World, person: Person?) async throws -> Choice? {
  guard SystemLanguageModel.default.availability == .available else { return nil }
  let lights = person == nil && !village.lightAgenda.isEmpty
  let harvest = person == nil && !village.harvestAgenda.isEmpty
  let brief = person.flatMap { p in village.petition.flatMap { $0.author == p.name ? $0 : nil } }
  var choices =
    brief?.choices.map(\.rawValue)
    ?? (lights ? village.lightAgenda : harvest
      ? village.harvestAgenda : (person.map { village.options(for: $0) } ?? village.councilOptions))
  guard !choices.isEmpty else { return nil }
  func field(_ name: String, _ options: [String]) -> DynamicGenerationSchema.Property {
    .init(name: name, schema: .init(name: name.capitalized, anyOf: options))
  }
  // Settle the future of the bank before asking for any building details.
  if person == nil, !lights, !harvest, let bank = village.bankPetition {
    let ballot = try GenerationSchema(
      root: .init(name: "EastBank", properties: [field("petitioners", ["gardeners", "anglers"])]), dependencies: [])
    let question = """
      You are the Millpond council. Award the last stretch of shore to one pair of neighbours. Both groups will keep their current gardens and fishing pier.
      Gardeners \(bank.gardeners.joined(separator: " and ")) seek a reed bed for irises. They gardened \(bank.gardenVisits) times, with \(bank.gardenTies) shared moments between friends. Gift commitment: \(bank.seeds.map { "sown " + $0.label } ?? "none").
      Anglers \(bank.anglers.joined(separator: " and ")) seek a boathouse for a skiff. They fished \(bank.casts) times, with \(bank.fishingTies) shared moments between friends. Gift commitment: \(bank.pigment.map { "saved " + $0.label + " for the skiff" } ?? "none").
      Give special weight to a group that has already made a commitment with a visitor's gift. Also weigh their friendship. Choose the group whose plan you support.
      """
    let vote = try await LanguageModelSession().respond(to: question, schema: ballot).content
    let result: String
    switch try vote.value(String.self, forProperty: "petitioners") {
    case "gardeners": result = ReedReserve.action
    case "anglers": result = "Reed Boathouse"
    default: return nil
    }
    guard choices.contains(result) else { return nil }
    if result == ReedReserve.action { return Choice(resident: nil, action: result, design: nil) }
    choices = [result]
  }
  let context: String
  if let p = person, let brief {
    context = """
      You are \(p.name). You work at \(p.job), enjoy \(p.love), and favour \(p.taste).
      \(p.selfPortrait)
      \(brief.caseForChange)
      You remember \(p.memories.suffix(4)). Your neighbours use this building for \(village.projects.first{$0.name==brief.site}?.custom ?? "company").
      Choose a room for your neighbours upstairs and specify its appearance. Consider local craft traditions and weather.
      \(brief.choices.map{$0.rawValue + " for " + $0.pastime + ($0.glazed ? " behind glass":" in the open air")}.joined(separator:"\n"))
      """
  } else if let p = person {
    context = """
      You are \(p.name), a villager who works at \(p.job) but prefers \(p.love).
      \(p.selfPortrait)
      The person you could make something for is \(p.nextRecipient ?? "not yet known"). Choose a keepsake only when you want to pursue that ambition. Your energy, appetite and need for company are reflected in how you feel.
      \(village.acceptanceAction(p).map{"A friend has asked you to " + $0 + ". Choose it to accept, or choose your own activity to decline."} ?? "")
      \(village.companionAction(p).map{"You may " + $0 + ". Choose rowing for a quiet trip alone."} ?? "")
      \(village.acceptanceAction(p) != nil ? (village.crossing?.reason ?? "") : "")
      \(village.pennantTrip(p).map { "You could stitch a landing pennant for this memory: " + $0.story } ?? "")
      \(village.returnVisit(p).map { "Your pennant recalls this journey: " + $0.story + " The flowers have reopened. You may " + $0.returnAction + " to repay the kindness." } ?? "")
      \(choices.contains(ReedReserve.planting) ? "The village protected the east bank. You can bring iris roots from the brook to the shallows." : "")
      \(village.skimReason(p) ?? "")
      \(village.hullMemory(for: p) ?? "")
      \(village.roseIdeas(p).map { "You could " + $0.action + ". Your friend visited " + String($0.rose.visits) + " times." }.joined(separator: " "))
      \(village.warmRooms)
      \(village.supperContext(p) ?? "")
      \(village.eveningContext(p) ?? "")
      \(village.brookContext(p) ?? "")
      \(village.swallowContext(p) ?? "")
      \(village.shelfIdea(p).map { "You could spend your break " + NestShelf.action + " at the boathouse with hazel from the yard. " + $0.note } ?? "")
      \(village.benchContext(p) ?? "")
      \(village.reedReserve == nil ? village.lilyOuting.map { "The flowers are open now. You can " + $0 + " if the skiff is free and you know the route." } ?? "" : "")
      \(village.lightTheme.map { "The winter theme is to " + $0 + ". If you want to join in, choose a dedication based on its memory." } ?? "")
      \(village.lampChoices(p).map { $0.action + " — " + $0.memory }.joined(separator: "\n"))
      \(village.pendingThanks(p).map { "You noticed this light. " + $0.story + " If the maker is nearby you may " + $0.thanksAction + "." }.joined(separator: " "))
      Mill work: \(village.mill?.status ?? "quiet"). The bakery has flour for \(village.mill?.flour ?? 0) loaves. Help with wheat or flour when stocks run low.
      Your favourite bread is \(p.favouriteBread.rawValue). The bakery has \(village.bakery?.count ?? 0) loaves. If baking, consider what friends would like. Recent bakery news: \(village.bakery?.events.suffix(3) ?? []). Friends have told you: \(p.breadNotes)
      \(village.fishery?.inspiration(for: p.name).map { "A memory from the pier: " + $0.encounter.note } ?? "")
      \(village.recollection(for: p).map { "An entry about you in the village chronicle: " + $0 } ?? "")
      Recent experiences: \(p.memories.suffix(4)). Friends: \(p.friends).
      You have been \(p.activity). Decide how to spend your next break.
      """
  } else if lights {
    context = """
      You are the Millpond council. Choose what this winter’s lanterns should commemorate.
      Each maker may turn the memory of a friend, shared voyage or gift into a lamp.
      \(village.people.map { $0.name + " remembers " + ($0.life?.received.last?.story ?? "no gift") + " " + ($0.life?.lastOuting?.story ?? "") }.joined(separator: "\n"))
      """
  } else if harvest {
    context = """
      The orchard is bearing fruit. Choose how to share the harvest according to the villagers' friendships and habits.
      \(village.people.map{"\($0.name) enjoys \($0.love), and remembers \($0.memories.suffix(2))"}.joined(separator:"\n"))
      Consider the visitor's suggestion of \(village.orchard?.suggestion ?? "nothing specific"). The market has a canopy for rain.
      Prior gatherings: \(village.orchard?.records.suffix(2).map(\.recollection) ?? []).
      """
  } else {
    context = """
      You are a village council deciding what to build next. Consider the villagers' tastes and friendships.
      \(village.people.map{"\($0.name): \($0.job), likes \($0.love), prefers \($0.taste), friends \($0.friends)"}.joined(separator:"\n"))
      Here is what residents actually did. Prefer meeting a demonstrated need.
      \(village.available.map { $0+" — "+village.evidence($0) }.joined(separator:"\n"))
      \(village.bankPetition.map { "The council chose the boathouse. " + $0.gardeners.joined(separator: " and ") + " wanted irises. Flowering trim could keep some of their planting by the water." } ?? "")
      Gift available: \(village.inventory). Suggestion: \(village.proposal ?? "none").
      """
  }
  let chooseDoor = brief == nil && person == nil && !harvest && !lights
    && choices.contains { $0 != "Reed Boathouse" }
  let request = """
    \(context)
    \(chooseDoor ? "Choose a door to suit the residents. A stable door opens halfway to pass produce, a round arch welcomes guests, and panelled doors show off the joiner’s craft. Choose a chimney too. A beehive pot keeps out birds, a cowl shields against rain, and twin pots need a generous footprint for two fires. The boathouse has its own slip and no chimney." : "")
    Bee garden: \(village.meadow?.ready == true ? "Honey ready to collect":"Comb filling"). \(village.meadow?.packets.count ?? 0) packets of wildflower seeds awaiting sowing.
    Weather: \(village.weather.description). Seek shelter in heavy rain or snow when it makes sense.
    It is \(village.season.rawValue), year \(village.year+1). The bakery has \(village.orchard?.baskets.count ?? 0) baskets of apples.
    Village events: \(village.journal.suffix(5)).
    \(brief != nil ? "Choose an upstairs room, its trim, roof and footprint." : lights ? "Choose a lantern theme." : harvest ? "Choose a harvest gathering." : person==nil ? "Choose a project and a design that suits its users." : "Choose your next activity.")
    """
  var fields = [field("action", choices)]
  if brief != nil || (person == nil && !harvest && !lights) {
    fields.append(field("trim", ["carved", "flowering", "lanterns"]))
    fields.append(field("roof", ["slate", "moss", "clay"]))
    fields.append(field("footprint", ["compact", "generous"]))
  }
  if chooseDoor {
    fields.append(field("door", FrontPlan.Door.allCases.map(\.rawValue)))
    fields.append(field("chimney", Hearth.Style.allCases.filter { $0 != .original }.map(\.rawValue)))
  }
  let schema = try GenerationSchema(
    root: .init(name: "Decision", properties: fields), dependencies: [])
  let output = try await LanguageModelSession().respond(to: request, schema: schema).content
  let action = try output.value(String.self, forProperty: "action")
  guard choices.contains(action) else { return nil }
  var design: Design?
  if brief != nil || (person == nil && !harvest && !lights) {
    design = Design(
      tokens: try ["trim", "roof", "footprint"].map {
        try output.value(String.self, forProperty: $0)
      })
    guard let base = design else { return nil }
    if chooseDoor && action != "Reed Boathouse" {
      let token = try output.value(String.self, forProperty: "door")
      guard let door = FrontPlan.Door(rawValue: token) else { return nil }
      let pot = try output.value(String.self, forProperty: "chimney")
      guard let chimney = Hearth.Style(rawValue: pot) else { return nil }
      design = Design(eaves: base.eaves, roof: base.roof, span: base.span, door: door, chimney: chimney)
    }
  }
  return Choice(resident: person?.name, action: action, design: design)
}
@available(macOS 26.0, *)
func designGlass(_ request: GlassRequest, artist: Person) async throws -> LoftGlass.Pattern? {
  guard artist.name == request.artist, SystemLanguageModel.default.availability == .available
  else { return nil }
  let schema = try GenerationSchema(root: .init(name: "Glazing", properties: [
    .init(name: "motif", schema: .init(name: "Motif", anyOf: request.options.map(\.rawValue)))
  ]), dependencies: [])
  let prompt = """
    You are \(artist.name). You work at \(artist.job) and prefer \(artist.taste).
    \(artist.selfPortrait)
    \(request.context)
    Your recent memories: \(artist.memories.suffix(3)).
    Choose one motif for your friend.
    """
  let response = try await LanguageModelSession().respond(to: prompt, schema: schema).content
  return LoftGlass.Pattern(rawValue: try response.value(String.self, forProperty: "motif"))
}

extension App {
  func consider() {
    guard #available(macOS 26.0, *), !thinking else { return }
    let pending =
      world.crossing?.invited != nil && world.crossing?.accepted == nil
      && world.crossing?.askedAt != consideredInvitation
    if !pending, let request = world.glassRequest, request != consideredGlass,
      let artist = world.people.first(where: { $0.name == request.artist }) {
      consideredGlass = request
      thinking = true
      Task { @MainActor [self] in
        defer { thinking = false }
        do {
          if let motif = try await designGlass(request, artist: artist),
            world.chooseGlass(request, pattern: motif, fromModel: true) {
            modelStatus = "On-device model"
          }
        } catch { NSLog("%@", error.localizedDescription) }
      }
      return
    }
    guard world.time >= nextThought || pending else { return }
    let council =
      !world.lightAgenda.isEmpty || !world.harvestAgenda.isEmpty
      || !world.available.isEmpty
        && (world.projects.isEmpty || world.projects.last?.completed != nil)
        && world.proposal == nil && world.nextCouncil - world.time <= 32
    let designer = world.people.first { $0.name == world.petition?.author }
    let guest = world.people.first { world.acceptanceAction($0) != nil }
    let person: Person? =
      council ? nil : designer ?? guest ?? world.people[turn % world.people.count]
    if person != nil { turn += 1 }
    if pending { consideredInvitation = world.crossing?.askedAt }
    thinking = true
    nextThought = world.time + 48
    if !council, world.proposal == nil, world.nextCouncil > world.time + 32 {
      nextThought = min(nextThought, world.nextCouncil - 30)
    }
    Task { @MainActor [self, snapshot = world] in
      defer { thinking = false }
      do {
        guard let choice = try await deliberate(snapshot, person: person) else {
          modelStatus = "Routine decisions"
          return
        }
        if let request = snapshot.petition, choice.resident == request.author {
          guard let room = Room(rawValue: choice.action), let design = choice.design,
            world.accept(request, room: room, design: design, fromModel: true)
          else { return }
        } else if let name = choice.resident,
          let index = world.people.firstIndex(where: { $0.name == name })
        {
          if let old = snapshot.people.first(where: { $0.name == name }),
            snapshot.acceptanceAction(old) != nil
          {
            guard snapshot.crossing?.askedAt == world.crossing?.askedAt,
              world.acceptanceAction(world.people[index]) != nil
            else { return }
          }
          guard world.options(for: world.people[index]).contains(choice.action) else { return }
          world.people[index].plan = choice.action
        } else if world.lightAgenda.contains(choice.action), snapshot.year == world.year {
          world.chooseLights(choice.action)
        } else if world.harvestAgenda.contains(choice.action), snapshot.year == world.year {
          world.chooseOccasion(choice.action)
        } else if world.councilOptions.contains(choice.action),
          world.nextCouncil == snapshot.nextCouncil,
          snapshot.bankPetition == world.bankPetition,
          snapshot.waitingParcels == world.waitingParcels,
          snapshot.pendingNet == world.pendingNet,
          snapshot.proposal == world.proposal, world.projects.count == snapshot.projects.count
        {
          world.proposal = choice.action
          world.proposedDesign = choice.design
        } else {
          return
        }
        modelStatus = "On-device model"
        world.log("\(choice.resident ?? "Council") · \(choice.action)")
      } catch {
        modelStatus = "Routine decisions"
        NSLog("%@", error.localizedDescription)
      }
    }
  }
}
