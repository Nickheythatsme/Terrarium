import SceneKit
import Village

extension App {
  func previewLinen() {
    world = World(seed: world.landscapeSeed ?? 1)
    let args = Set(CommandLine.arguments)
    for _ in 0..<48000 {
      world.tick(0.2)
      if world.grownTown && world.orchard != nil && world.orchard?.feast == nil { break }
    }
    world.give("blue pigment")
    world.give("blue pigment")
    for _ in 0..<144000 {
      world.tick(0.2)
      guard let meal = world.orchard?.feast, let cloth = meal.cloth else { continue }
      if args.contains("--needle") {
        guard let start = meal.stitchStart, world.time > start + 6, meal.hem == nil else { continue }
      } else {
        guard meal.hem != nil, meal.guests.count >= 2,
          !world.people.contains(where: { abs($0.position.x + 0.84) < 1.66 && abs($0.position.z) < 0.45 }),
          !args.contains("--reunion") || cloth.uses > 1 else { continue }
      }
      view.key?("7")
      precondition(land.viewMode == .harvest)
      print(meal.recollection)
      return
    }
    preconditionFailure("No embroidered harvest cloth")
  }

  func inspectLinen() {
    let meal = world.orchard!.feast!
    let target = SCNVector3(-0.84, meal.occasion == "Lantern picnic" ? 0.156 : 0.287, 0.412)
    let point = view.projectPoint(target)
    inspect(NSPoint(x: point.x, y: point.y))
    precondition(panel?.string.contains(meal.cloth!.story) == true)
    print("Picked embroidered tablecloth", meal.cloth!.story)
  }
}
