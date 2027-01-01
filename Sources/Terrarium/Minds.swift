import Foundation
import FoundationModels
import Village

struct Choice {
  let resident: String?
  let action: String
  let explanation: String
}
@available(macOS 26.0, *)
func deliberate(_ village: World, person: Person?) async throws -> Choice? {
  guard SystemLanguageModel.default.availability == .available else { return nil }
  let choices = person == nil ? village.available : village.options
  guard !choices.isEmpty else { return nil }
  let context: String
  if let p = person {
    context = """
      You are \(p.name), a villager who works at \(p.job) but prefers \(p.love).
      Recent experiences: \(p.memories.suffix(4)). Friends: \(p.friends).
      You have been \(p.activity). Decide how to spend your next break.
      """
  } else {
    context = """
      You are a village council deciding what to build next. Consider the villagers' tastes and friendships.
      \(village.people.map{"\($0.name): \($0.job), likes \($0.love), friends \($0.friends)"}.joined(separator:"\n"))
      Here is what residents actually did. Prefer meeting a demonstrated need.
      \(village.available.map { $0+" — "+village.evidence($0) }.joined(separator:"\n"))
      Gift available: \(village.gift ?? "none"). Suggestion: \(village.proposal ?? "none").
      """
  }
  let request = """
    \(context)
    Village events: \(village.journal.suffix(5)).
    Choose exactly one of these options: \(choices.joined(separator:", ")).
    Reply on one line in the format: exact option | one short sentence in first person explaining the choice.
    """
  let session = LanguageModelSession()
  let output = try await session.respond(to: request).content
  let parts = output.components(separatedBy: "|").map {
    $0.trimmingCharacters(in: .whitespacesAndNewlines)
  }
  guard parts.count == 2,
    let action = choices.first(where: { $0.lowercased() == parts[0].lowercased() }),
    !parts[1].isEmpty
  else { return nil }
  return Choice(resident: person?.name, action: action, explanation: String(parts[1].prefix(180)))
}
extension App {
  func consider() {
    guard #available(macOS 26.0, *), !thinking, world.time >= nextThought else { return }
    let council =
      !world.available.isEmpty && (world.projects.isEmpty || world.projects.last?.completed != nil)
      && world.proposal == nil && world.nextCouncil - world.time <= 32
    let person: Person? = council ? nil : world.people[turn % world.people.count]
    if person != nil { turn += 1 }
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
        if let name = choice.resident,
          let index = world.people.firstIndex(where: { $0.name == name })
        {
          world.people[index].plan = choice.action
        } else if world.available.contains(choice.action), snapshot.gift == world.gift,
          snapshot.proposal == world.proposal, world.projects.count == snapshot.projects.count
        {
          world.proposal = choice.action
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
