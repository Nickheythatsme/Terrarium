import SceneKit
import Village

extension App {
  func previewLoft() {
    let args = Set(CommandLine.arguments)
    world = World(seed: world.landscapeSeed ?? 1)
    world.give("blue pigment")
    let carrier = args.contains("--carrier")
    let fitting = args.contains("--fitting")
    let later = args.contains("--gallery")
    for _ in 0..<160000 {
      world.tick(0.1)
      guard let i = world.projects.firstIndex(where: { $0.isBoathouse }),
        let plan = world.projects[i].loftGlass else { continue }
      let house = world.projects[i]
      if carrier {
        guard world.projects.last?.isBoathouse == true, let worker = world.people.firstIndex(where: {
          $0.slot == 13 && $0.carrying && abs($0.position.x - Bridge.centre) < 0.05
        }) else { continue }
        land.following = worker
      } else if fitting {
        guard let job = house.installation, job.slot == 13, job.progress(at: world.time) >= 0.43 else { continue }
      } else if later {
        guard house.addition?.finished != nil else { continue }
      } else if house.completed == nil { continue }
      world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
      world.resumeVisit()
      if !carrier {
        view.key?(String(i + 1))
        view.key?("g")
        view.key?("i")
        precondition(land.doorstep && land.pinnedBuild == i)
      }
      land.draw(world)
      if let worker = land.following {
        let parcel = land.rigs[worker].load
        precondition(!parcel.isHidden && parcel.childNode(withName: "Packed loft glass", recursively: true) != nil)
      } else {
        let pane = land.sites[i].childNode(withName: "Loft glazing", recursively: true)!
        if fitting {
          precondition(pane.position.y < 2.14 && pane.position.y > 0.69 && house.glassStory == nil)
        } else {
          precondition(world.landingStory.contains { $0.text == house.glassStory })
          let local = pane.convertPosition(SCNVector3Zero, to: land.sites[i])
          precondition(abs(local.y - (later ? 2.574 : 2.14)) < 0.001)
        }
      }
      print("Loft glass", world.time, plan.pattern, house.glassStory ?? plan.brief)
      return
    }
    preconditionFailure("No matching loft moment")
  }

  func inspectLoft() {
    let index = world.projects.firstIndex { $0.isBoathouse }!
    let glass = land.sites[index].childNode(withName: "Loft glazing", recursively: true)!
    let point = view.projectPoint(glass.worldPosition)
    inspect(NSPoint(x: point.x, y: point.y))
    precondition(selectedGlass && panel?.string.contains(world.projects[index].glassStory!) == true)
    print("Picked loft glass", world.projects[index].addition?.room.rawValue ?? "original frame")
  }
}
