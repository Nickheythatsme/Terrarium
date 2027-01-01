import SceneKit
import Village

extension App {
  func previewHearth() {
    let args = Set(CommandLine.arguments)
    let style: Hearth.Style = args.contains("--twin") ? .twin : args.contains("--cowl") ? .cowl : .beehive
    world = World(seed: world.landscapeSeed ?? 1)
    world.give("apple seeds")
    let fitting = args.contains("--masonry")
    for _ in 0..<65000 {
      world.tick(0.2)
      if args.contains("--firewood") {
        guard let k = world.people.firstIndex(where: {
          $0.kindling != nil && $0.basket == nil && $0.position.x > 3.85 && $0.position.x < 4.25
        }) else { continue }
        land.following = k
        land.draw(world)
        precondition(land.rigs[k].load.name == "apple wood" && !land.rigs[k].load.isHidden)
        print("On the bridge", world.people[k].name, world.people[k].kindling!)
        return
      }
      guard let i = world.projects.firstIndex(where: { $0.hearth?.style == style }),
        let stove = world.projects[i].hearth else { continue }
      if fitting {
        guard let step = world.projects[i].installation, step.slot == 11,
          step.progress(at: world.time) > 0.58 else { continue }
      } else {
        guard stove.heat(at: world.time) > 0.95 else { continue }
        if args.contains("--prunings") && stove.fires < 2 { continue }
      }
      world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
      world.resumeVisit()
      view.key?(String(i + 1))
      view.key?("8")
      view.key?("i")
      precondition(land.rooftop && land.pinnedBuild == i)
      land.draw(world)
      let site = land.sites[i]
      let stack = site.childNode(withName: "Chimney", recursively: true)!
      let rows = stack.childNodes.filter { $0.name == "Masonry" }
      precondition(rows.count == 10)
      if fitting {
        let built = rows.filter { !$0.isHidden }.count
        precondition((1...9).contains(built) && land.hearthSmoke[i] == nil)
        let ropes = stack.parent!.childNode(withName: "Mason hoist", recursively: false)!
        precondition(ropes.childNodes.filter { $0.name == "Stone sling" && !$0.isHidden }.count == 2)
        if args.contains("--overview") {
          view.key?("8")
          land.draw(world)
          precondition(!land.rooftop && land.pinnedBuild == i)
        }
      } else {
        let streams = land.hearthSmoke[i]!.wisps
        precondition(streams.count == (style == .twin ? 2 : 1))
        let snapshot = streams.flatMap { $0.map(\.opacity) }
        land.hearthSmoke[i]!.update(stove, time: world.time + 260, phase: 0)
        precondition(streams.allSatisfy { $0.allSatisfy(\.isHidden) })
        land.draw(world)
        precondition(snapshot == streams.flatMap { $0.map(\.opacity) })
        precondition(streams.allSatisfy { $0.contains { !$0.isHidden && $0.opacity > 0.04 } })
      }
      print(world.time, style, world.projects[i].hearthStory!)
      return
    }
    preconditionFailure("No matching hearth")
  }
  func inspectHearth() {
    let i = land.pinnedBuild!
    let stack = land.sites[i].childNode(withName: "Chimney", recursively: false)!
    let pixel = view.projectPoint(stack.convertPosition(SCNVector3(0, 0.68, 0), to: nil))
    inspect(NSPoint(x: pixel.x, y: pixel.y))
    precondition(selectedHearth && panel?.string.contains(world.projects[i].hearth!.firstFire!.fuel) == true)
    print("Picked chimney", world.projects[i].name)
  }
}
