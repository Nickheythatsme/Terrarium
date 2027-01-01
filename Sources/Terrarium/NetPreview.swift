import SceneKit
import Village

extension App {
  func previewNet() {
    let args = Set(CommandLine.arguments)
    world = World(seed: args.contains("--seed") ? (world.landscapeSeed ?? 12) : 12)
    world.give("blue pigment")
    for _ in 0..<(args.contains("--skim") ? 150000 : 35000) {
      world.tick(0.1)
      if args.contains("--request") {
        guard let i = world.people.firstIndex(where: {
          world.conversation(with: $0)?.net != nil
        }), let chat = world.conversation(with: world.people[i]),
          world.time - chat.started > (args.contains("--reply") ? 2.68 : 0.71)
        else { continue }
        precondition(world.pendingNet == nil)
        land.following = i
        print(chat.line(at: world.time))
        return
      }
      guard let i = world.projects.firstIndex(where: { $0.netPact != nil }) else { continue }
      let site = world.projects[i]
      if args.contains("--skim") {
        if args.contains("--runner") {
          guard let run = world.runner, run.shoot.flower(at: world.time) > 0.84 else { continue }
          view.key?("y")
          land.draw(world)
          let patch = land.lilies.root.childNode(withName: "New lily bed", recursively: false)!
          precondition(!patch.isHidden && !patch.childNodes.first!.isHidden)
          print(run.newGrowth)
          return
        } else if args.contains("--drying") {
          guard let run = site.lastSkim, world.time - run.returned >= 1.7 else { continue }
          print(run.story)
        } else {
          guard let trip = world.crossing, trip.netAboard, let launch = trip.launch else { continue }
          let elapsed = world.time - launch
          guard elapsed >= (args.contains("--folded") ? 35 : args.contains("--early") ? 20 : 28) else { continue }
          world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
          world.resumeVisit()
          if !args.contains("--wide") { view.key?("9") }
          land.draw(world)
          let rack = land.sites[i].childNode(withName: "Drying net", recursively: true)!
          let gear = land.sites[i].childNode(withName: "Skimming net", recursively: true)!
          let count = gear.childNodes.filter { $0.name?.hasPrefix("Caught leaf") == true && !$0.isHidden }.count
          precondition(rack.isHidden && !gear.isHidden && count == trip.leaves(at: world.time))
          print(trip.description, count, "leaves aboard", world.time)
          return
        }
      }
      if args.contains("--carrier") {
        guard let k = world.people.firstIndex(where: {
          $0.slot == 14 && $0.carrying && abs($0.position.x - Bridge.centre) < 0.1
        }) else { continue }
        land.following = k
        land.draw(world)
        precondition(land.rigs[k].load.childNode(withName: "Net corks", recursively: true) != nil)
        print(world.people[k].name, "is bringing the net")
        return
      }
      if args.contains("--rig-net") {
        guard let work = site.installation, work.slot == 14,
          work.progress(at: world.time) > 0.52 else { continue }
      } else if site.completed == nil { continue }
      world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
      world.resumeVisit()
      view.key?("9")
      precondition(land.netView && land.pinnedBuild == i)
      land.draw(world)
      let rack = land.sites[i].childNode(withName: "Drying net", recursively: true)!
      precondition(rack.childNode(withName: "Net float", recursively: false) != nil)
      print(site.netStory!)
      return
    }
    preconditionFailure("No fishing request at this seed")
  }

  func inspectNet() {
    let i = land.pinnedBuild!
    let cork = land.sites[i].childNode(withName: "Net float", recursively: true)!
    let pixel = view.projectPoint(cork.worldPosition)
    inspect(NSPoint(x: pixel.x, y: pixel.y))
    precondition(selectedNet && panel?.string.contains(world.projects[i].netStory!) == true)
    print("Picked the net")
  }
}
