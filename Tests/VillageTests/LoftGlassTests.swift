import Foundation
import Village

func testLoftGlass() throws {
  func reopened(_ world: World) throws -> World {
    var copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
    copy.resumeVisit()
    return copy
  }

  var town = World(seed: 1)
  town.give("blue pigment")
  for _ in 0..<48000 {
    town.tick(0.1)
    if town.glassRequest != nil { break }
  }
  guard let request = town.glassRequest, let site = town.projects.last,
    let commission = site.commission, let paint = commission.savedPaint
  else { preconditionFailure("Expected two friends to commission a loft window") }
  let index = town.projects.count - 1
  precondition(site.isBoathouse && site.loftGlass == nil && site.glassStory == nil)
  precondition(request.sponsor == "Kit" && request.artist == "Alden" && request.shared == 3)
  precondition(request.fish == "Pearl" && request.fish == commission.sign?.name)
  precondition(request.pigment == paint && paint.serial == 1 && request.context.contains(paint.label))
  precondition(request.sponsorTint == town.people.first { $0.name == request.sponsor }?.coat)
  precondition(request.friendTint == town.people.first { $0.name == request.artist }?.coat)
  town = try reopened(town)
  precondition(town.glassRequest == request)

  // The model can choose another motif, but it cannot change a settled order.
  for pattern in LoftGlass.Pattern.allCases {
    var branch = town
    precondition(branch.chooseGlass(request, pattern: pattern, fromModel: true))
    let plan = branch.projects[index].loftGlass!
    precondition(plan.pattern == pattern && plan.fromModel)
    precondition(plan.fish == (pattern == .trout ? request.fish : nil))
    precondition(branch.people.first { $0.name == plan.artist }!.memories.contains(plan.brief))
    branch = try reopened(branch)
    precondition(branch.glassRequest == nil && branch.projects[index].loftGlass == plan)
    precondition(!branch.chooseGlass(request, pattern: .sun, fromModel: true))
    for _ in 0..<15000 {
      branch.tick(0.1)
      if branch.projects[index].pieces >= 14 { break }
    }
    precondition(branch.projects[index].loftGlass == plan)
    precondition(branch.projects[index].glassStory?.contains(plan.brief) == true)
    precondition(branch.chronicleEntries.filter { $0.text == plan.brief }.count == 1)
  }

  var unsigned = town
  unsigned.projects[index].commission?.sign = nil
  let limited = unsigned.glassRequest!
  precondition(limited.fish == nil && limited.options == [.sun, .star])
  precondition(!unsigned.chooseGlass(request, pattern: .star, fromModel: true))
  precondition(!unsigned.chooseGlass(limited, pattern: .trout, fromModel: true))
  precondition(unsigned.glassRequest == limited && unsigned.projects[index].loftGlass == nil)
  for _ in 0..<15000 {
    unsigned.tick(0.1)
    if unsigned.projects[index].loftGlass != nil { break }
  }
  precondition(unsigned.projects[index].loftGlass?.pattern == .sun)

  // Let the original village decide without intervention. The plan can be
  // read immediately, but the book waits for the actual fitter to finish.
  var carrier: String?
  var fitting: Installation?
  var design: LoftGlass?
  for _ in 0..<15000 {
    town.tick(0.1)
    let build = town.projects[index]
    if let plan = build.loftGlass, design == nil {
      precondition(build.pieces == 5 && !plan.fromModel && plan.pattern == .trout)
      precondition(plan.sign == commission.sign && plan.sign?.pattern == 3)
      precondition(plan.fish == request.fish && plan.brief.contains("Pearl"))
      precondition(build.history.contains(plan.brief) && town.glassRequest == nil)
      precondition(!town.chooseGlass(request, pattern: .star, fromModel: true))
      design = plan
    }
    if carrier == nil, let worker = town.people.first(where: { $0.slot == 13 && $0.carrying }) {
      precondition(worker.load == "glass" && design != nil)
      carrier = worker.name
      town = try reopened(town)
      let saved = town.people.first { $0.name == worker.name }!
      precondition(saved.carrying && saved.slot == 13 && saved.position == worker.position)
      precondition(town.projects[index].loftGlass == design)
    }
    if fitting == nil, let job = build.installation, job.slot == 13 {
      precondition(build.pieces == 13 && build.work == "Fitting the stained glass")
      precondition(build.deliveries?.first { $0.slot == 13 }?.installedAt == nil)
      town = try reopened(town)
      precondition(town.projects[index].installation == job)
      precondition(town.projects[index].glassStory == nil)
      precondition(!town.landingStory.contains { $0.title == "Two colours in the loft" })
      fitting = job
    }
    if build.completed != nil { break }
  }
  let built = town.projects[index]
  guard built.completed != nil, let plan = design, let carrier, let job = fitting,
    let load = built.deliveries?.first(where: { $0.slot == 13 }), let fitted = load.installedAt,
    let story = built.glassStory, let chapter = town.landingStory.first(where: { $0.text == story })
  else { preconditionFailure("Incomplete glass delivery or missing chapter") }
  precondition(load.worker == carrier && load.installedBy == job.worker)
  precondition(fitted == job.started + job.duration && chapter.day == 1 + Int(fitted / 1200))
  precondition(story.contains(plan.brief) && story.contains(carrier) && story.contains(job.worker))
  precondition(built.history.contains(story) && town.chronicleEntries.filter { $0.text == story }.count == 1)

  for _ in 0..<100 { town.give("blue pigment") }
  town = try reopened(town)
  precondition(!town.chronicleEntries.contains { $0.text == story })
  precondition(town.projects[index].loftGlass == plan && town.projects[index].glassStory == story)
  precondition(town.landingStory.filter { $0 == chapter }.count == 1)
  // A completed pre-glass save must keep its original plain round window.
  town.projects[index].loftGlass = nil
  let legacy = try reopened(town)
  precondition(legacy.glassRequest == nil && legacy.projects[index].glassStory == nil)
  precondition(!legacy.landingStory.contains(chapter))
  print("Loft glass after reopening", story)
}
