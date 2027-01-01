import Foundation
import Village

func testFrontPlans() throws {
  let encoder = JSONEncoder()
  let decoder = JSONDecoder()
  let legacy = try decoder.decode(
    Design.self, from: Data(#"{"eaves":"carved","roof":"slate","span":"compact"}"#.utf8))
  precondition(legacy.door == nil)
  precondition(Design(tokens: ["carved", "slate", "compact"]) == legacy)
  precondition(Design(tokens: ["carved", "slate", "compact", "round"]) == nil)

  func commission(_ title: String, door: FrontPlan.Door) -> World {
    var town = World(seed: 61)
    for i in town.people.indices {
      if town.people[i].name == "Elowen" { town.people[i].friends["Rose"] = 3 }
      if town.people[i].name == "Rose" { town.people[i].friends["Elowen"] = 3 }
    }
    town.proposal = title
    town.proposedDesign = Design(eaves: .carved, roof: .slate, span: .compact, door: door)
    town.nextCouncil = 0
    town.tick(0.1)
    precondition(town.projects.first?.name == title)
    return town
  }

  precondition(commission("Reed Boathouse", door: .round).projects[0].frontPlan == nil)
  for door in FrontPlan.Door.allCases {
    var town = commission("Orchard Cottage", door: door)
    let site = town.projects[0]
    guard let plan = site.frontPlan, let record = site.commission else {
      preconditionFailure("Missing cottage front plan or commission")
    }
    precondition(site.design?.door == door && plan.door == door)
    precondition(
      plan.sponsor == record.sponsor && plan.friend == record.friend && plan.friend != nil)
    for color in [plan.paint, plan.accent] {
      precondition(color.count == 6 && color.allSatisfy { $0.isHexDigit })
    }
    town = try decoder.decode(World.self, from: encoder.encode(town))
    precondition(town.projects[0].frontPlan == plan && town.projects[0].design == site.design)
    guard door == .round else { continue }

    var resumed = Set<Int>()
    for _ in 0..<15000 {
      town.tick(0.1)
      let project = town.projects[0]
      if let step = project.installation, [12, 13].contains(step.slot),
        resumed.insert(step.slot).inserted
      {
        town = try decoder.decode(World.self, from: encoder.encode(town))
        precondition(town.projects[0].installation == step && town.projects[0].frontPlan == plan)
      }
      if project.completed != nil { break }
    }
    precondition(resumed == [12, 13])
    let finished = try decoder.decode(Project.self, from: encoder.encode(town.projects[0]))
    precondition(finished.completed != nil && finished.frontPlan == plan)
    guard let loads = finished.deliveries, let wood = loads.first(where: { $0.slot == 12 }),
      let origin = wood.timber?.origin, let glass = loads.first(where: { $0.slot == 13 })
    else { preconditionFailure("Missing door timber or window glass") }
    precondition(wood.material == "timber" && wood.installedAt != nil)
    precondition(glass.material == "glass" && glass.installedAt != nil)
    // A name or timber source in the general delivery totals alone is insufficient.
    let lines = finished.history.components(separatedBy: .newlines)
    precondition(lines.contains { $0.contains(plan.door.rawValue) && $0.contains(origin) })
    precondition(lines.contains { $0.contains(plan.window.rawValue) && $0.contains(glass.worker) })
  }
}
