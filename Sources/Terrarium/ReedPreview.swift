import SceneKit
import Village

extension Node {
  func irisRoots() {
    let dirt = ball(0, -0.024, 0, 0.134, 0.066, 0.108, "6A4431")
    dirt.name = "Clump of roots"
    for i in 0..<9 {
      let a = 2.4 * Double(i)
      let fan = add(0.058 * cos(a), 0, 0.045 * sin(a))
      fan.eulerAngles.y = a
      fan.ball(0, -0.078, 0, 0.012, 0.064, 0.013, "C79958").eulerAngles.z = 0.28 * sin(a)
      let blade = fan.ball(0.025, 0.086, 0, 0.023, 0.109 + 0.043 * sin(a), 0.008,
        i % 3 == 0 ? "A2B550" : "728B35")
      blade.eulerAngles.z = -0.34
    }
  }
}

extension App {
  func previewReeds() {
    let args = Set(CommandLine.arguments)
    world = World(seed: args.contains("--seed") ? world.landscapeSeed ?? 1 : 1)
    if args.contains("--wildflowers") { world.give("wildflower seeds") }
    for _ in 0..<80000 {
      world.tick(0.1)
      guard let bank = world.reedReserve else { continue }
      if args.contains("--roots") {
        guard let i = world.people.firstIndex(where: {
          $0.activity == ReedReserve.planting && $0.position.distance($0.destination) > 1 && $0.position.z > -1
        }) else { continue }
        land.following = i
        land.draw(world)
        precondition(!land.rigs[i].load.isHidden && land.rigs[i].load.name == "iris roots")
        return
      }
      if args.contains("--before-planting") { precondition(bank.planted == nil) }
      else if args.contains("--sprouting") {
        guard (0.5...0.6).contains(bank.spread(at: world.time)) else { continue }
      } else if args.contains("--dormant") {
        guard bank.flowered != nil, world.weather.frost > 0.9 else { continue }
      } else {
        guard let opened = bank.flowered, world.time - opened > 30, world.season != .winter else { continue }
      }
      world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
      world.resumeVisit()
      precondition(world.reedReserve == bank && world.grownTown && world.available.isEmpty)
      if !args.contains("--wide") { view.key?("l") }
      land.draw(world)
      let reeds = land.root.childNode(withName: "Reed haven", recursively: true)!
      precondition(!reeds.isHidden && land.root.childNode(withName: "skiff", recursively: true) == nil)
      let flowers = reeds.childNode(withName: "Water irises", recursively: false)!
      precondition(flowers.isHidden == (bank.flowered == nil || world.season == .winter))
      if args.contains("--sprouting") {
        let shoots = reeds.childNode(withName: "Iris shoots", recursively: false)!
        precondition(!shoots.isHidden && shoots.scale.y < 0.7 && flowers.isHidden)
      }
      print(bank.decision, world.time)
      return
    }
    preconditionFailure("No protected bank in this village")
  }
}

extension App {
  func previewBankVote() {
    let carrying = CommandLine.arguments.contains("--cuttings")
    world = World(seed: 1)
    world.give("blue pigment")
    for _ in 0..<36000 {
      world.tick(0.1)
      guard let site = world.projects.last, let debate = site.bankDebate else { continue }
      precondition(debate.paintDecisive && site.isBoathouse && site.design?.eaves == .flowering)
      if carrying {
        guard let i = world.people.firstIndex(where: {
          $0.load == "rope and cuttings" && $0.carrying && abs($0.position.x - Bridge.centre) < 0.05
        }) else { continue }
        land.following = i
        land.draw(world)
        precondition(land.rigs[i].load.childNode(withName: "Rooted cuttings", recursively: true) != nil)
      } else {
        guard site.completed != nil else { continue }
        world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
        world.resumeVisit()
        precondition(world.landingStory.contains { $0.text == debate.story })
        view.key?("l")
        land.draw(world)
        let blooms = land.sites[3].childNode(withName: "Eave blossoms", recursively: true)
        precondition(blooms != nil && blooms?.isHidden == false)
      }
      print(world.time, debate.story)
      return
    }
    preconditionFailure("No gardener compromise at the landing")
  }
}
