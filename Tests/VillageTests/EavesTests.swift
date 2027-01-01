import Foundation
import Village

func testEaves() throws {
  let styles: [Design.Eaves] = [.carved, .lanterns, .flowering, .flowering]
  var ordinary = [String]()
  for (index, trim) in styles.enumerated() {
    let legacy = index == 3
    var town = World(seed: 403)
    town.proposal = "Reed Boathouse"
    let design = Design(eaves: trim, roof: .slate, span: .compact)
    town.proposedDesign = design
    for _ in 0..<460 { town.tick(0.1) }
    precondition(town.projects.first?.design == design)
    if legacy {
      // Recreate an earlier commission before anyone has reserved the mooring.
      let data = try JSONEncoder().encode(town.projects[0])
      var record = try JSONSerialization.jsonObject(with: data) as! [String: Any]
      precondition(record.removeValue(forKey: "flowerRope") as? Bool == true)
      let old = try JSONSerialization.data(withJSONObject: record)
      town.projects[0] = try JSONDecoder().decode(Project.self, from: old)
    }
    let expected = trim == .flowering && !legacy ? "rope and cuttings" : "rope"
    var supplies = town.projects[0].supplies
    precondition(supplies[12] == "timber" && supplies[13] == "glass" && supplies[14] == expected)
    supplies[14] = "rope"
    if ordinary.isEmpty { ordinary = supplies }
    precondition(ordinary == supplies)

    let depot = Point(-4, 1)
    var collected = false
    var carrier: String?
    var fitter: Installation?
    for _ in 0..<15000 {
      town.tick(0.1)
      if let p = town.people.first(where: { $0.slot == 14 }) {
        precondition(p.load == expected)
        if !p.carrying {
          precondition(p.destination == depot)
          collected = true
        } else if carrier == nil && p.position.distance(depot) > 2 && p.position.distance(p.destination) > 2 {
          carrier = p.name
          town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
          let saved = town.people.first { $0.name == p.name }!
          precondition(saved.slot == 14 && saved.load == expected && saved.carrying)
          precondition(saved.position == p.position && saved.route == p.route)
          precondition(town.projects[0].supplies[14] == expected)
        }
      }
      if let work = town.projects[0].installation, work.slot == 14 { fitter = work }
      if town.projects[0].completed != nil { break }
    }
    let site = town.projects[0]
    guard site.completed != nil, collected, let carrier, let fitter, let loads = site.deliveries
    else { preconditionFailure("Missing mooring for " + trim.rawValue) }
    let ordered = loads.sorted { $0.slot < $1.slot }
    precondition(ordered.map(\.material) == site.supplies)
    precondition(ordered[14].worker == carrier && ordered[14].installedBy == fitter.worker)
    precondition(ordered[14].installedAt == fitter.started + fitter.duration)
    if trim == .flowering {
      let chapter = town.landingStory.first { $0.title == "A garden above the slip" }
      precondition((chapter != nil) == !legacy)
      if let chapter {
        precondition(chapter.text.contains(carrier) && chapter.text.contains(fitter.worker))
      }
    }
  }

  var observed = Set<String>()
  for seed: UInt64 in [1, 2, 403, 777] {
    var town = World(seed: seed)
    for _ in 0..<32000 {
      town.tick(0.2)
      if town.projects.count == 4 { break }
    }
    for site in town.projects where site.name == "Lantern Workshop" || site.name == "Honeysuckle Lodge" {
      let sponsor = site.commission!.sponsor
      let trim: Design.Eaves
      switch sponsor {
      case "Alden": trim = .carved
      case "Bram", "Kit": trim = .lanterns
      case "Rose": trim = .flowering
      default: preconditionFailure("Unexpected sponsor " + sponsor)
      }
      precondition(site.design?.eaves == trim)
      observed.insert(site.name)
    }
  }
  precondition(observed.count == 2)
  print("Eaves verified for three designs, a legacy rope delivery and local commissions")
}
