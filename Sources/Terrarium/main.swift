import AppKit
import SceneKit
import Village

let preview = CommandLine.arguments.contains("--preview")
let saveURL = URL.applicationSupportDirectory.appending(path: "Terrarium/village.json")
final class PondView: SCNView {
  var pick: ((NSPoint) -> Void)?
  var drag: ((Double, Double) -> Void)?
  var zoom: ((Double) -> Void)?
  private var anchor: NSPoint?
  private var dragging = false
  override func mouseDown(with event: NSEvent) {
    window?.makeFirstResponder(self)
    anchor = event.locationInWindow
    dragging = false
  }
  override func mouseDragged(with event: NSEvent) {
    guard let anchor, bounds.height > 0 else { return }
    let point = event.locationInWindow
    let dx = point.x - anchor.x, dy = point.y - anchor.y
    guard dragging || hypot(dx, dy) >= 3 else { return }
    dragging = true
    drag?(dx / bounds.height, dy / bounds.height)
    self.anchor = point
  }
  override func mouseUp(with event: NSEvent) {
    if !dragging, let anchor { pick?(convert(anchor, from: nil)) }
    anchor = nil
  }
  override func scrollWheel(with event: NSEvent) {
    zoom?(event.scrollingDeltaY * (event.hasPreciseScrollingDeltas ? 0.006 : 0.12))
  }
  override func magnify(with event: NSEvent) {
    zoom?(log(max(0.1, 1 + event.magnification)))
  }
  var key: ((String) -> Void)?
  override func keyDown(with event: NSEvent) { key?(event.charactersIgnoringModifiers ?? "") }
}
final class App: NSObject, NSApplicationDelegate {
  lazy var land = Landscape(plantingSeed: world.landscapeSeed)
  let view = PondView(frame: NSRect(x: 0, y: 0, width: 1152, height: 648))
  var window: NSWindow!
  var world: World = {
    guard preview else { return World() }
    let args = Set(CommandLine.arguments)
    if args.contains("--bench") { return World(seed: 608) }
    if args.contains("--pennants") {
      return World(seed: args.contains("--paired") ? 37 : !args.isDisjoint(with: ["--embroidery", "--duck-thread"]) ? 28 : 1)
    }
    if !args.isDisjoint(with: ["--voyage", "--companions", "--lilies"]) { return World(seed: 1) }
    let inputs = CommandLine.arguments
    if let i = inputs.firstIndex(of: "--seed"), i + 1 < inputs.count,
      let seed = UInt64(inputs[i + 1]) { return World(seed: seed) }
    return World(seed: 403)
  }()
  var speed = 1.0
  private var director: PondDirector?
  private let dissolve = PondDissolve()

  private func takeControl() {
    guard director != nil else { return }
    director = nil
    dissolve.cancel()
    cinemaNotice?.removeFromSuperview()
    window.title = "Terrarium"
  }

  private func toggleCinema() {
    let start = director == nil
    takeControl()
    closeChronicle()
    if panel != nil { togglePanel() }
    selectedPerson = nil
    selectedSite = nil
    selectedPier = false
    selectedMill = false
    selectedBakery = false
    selectedHive = false
    land.following = nil
    land.viewMode = .pond
    if start {
      director = PondDirector()
      window.title = "Terrarium · Cinematic"
    }
    let label = NSTextField(labelWithString: start ? "Cinematic   ·   Z to exit" : "Pond view")
    label.font = .systemFont(ofSize: 13, weight: .medium)
    label.textColor = .white
    label.alignment = .center
    label.wantsLayer = true
    label.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor
    label.layer?.cornerRadius = 8
    label.frame = NSRect(x: view.bounds.midX - 85, y: 28, width: 170, height: 22)
    label.autoresizingMask = [.minXMargin, .maxXMargin, .maxYMargin]
    cinemaNotice?.removeFromSuperview()
    cinemaNotice = label
    view.addSubview(label)
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak label] in label?.removeFromSuperview() }
  }
  private weak var cinemaNotice: NSTextField?

  private func direct(_ elapsed: Double) {
    guard speed > 0, let previous = director?.shot,
      let shot = director?.advance(in: world, elapsed: elapsed), shot != previous else { return }
    dissolve.begin(in: view)
    land.following = nil
    switch shot {
    case .pond: land.viewMode = .pond
    case .building(let i):
      land.watchBuild = true
      land.pinnedBuild = i
    case .resident(let i): land.following = i
    case .skiff: land.viewMode = .skiff
    case .mallards: land.viewMode = .mallards
    case .brook: land.viewMode = .brook
    case .harvest: land.viewMode = .harvest
    case .bakery: land.viewMode = .bakery
    case .mill: land.viewMode = .mill
    case .nest: land.viewMode = .nest
    case .bench: land.viewMode = .bench
    case .lilies: land.viewMode = .lilies
    }
  }

  private var sounds: Soundscape?
  private var soundLevel = UserDefaults.standard.object(forKey: "SoundLevel") as? Int ?? 45
  private var muted = UserDefaults.standard.bool(forKey: "Muted")
  private var soundLabel: String {
    sounds == nil ? "Audio unavailable" : muted || soundLevel == 0 ? "Muted" : "Sound \(soundLevel)%"
  }
  var last = ProcessInfo.processInfo.systemUptime
  var saved = 0.0
  private var store: VillageStore?
  private var saveError: String?
  private let subtitle = Overheard()
  private func updateSubtitle() {
    let chat = land.following.flatMap { world.conversation(with: world.people[$0]) }
    subtitle.show(panel == nil && chronicle == nil && speed <= 1 ? chat : nil, at: world.time, in: view)
  }
  private var chronicle: ChronicleView?

  private func closeChronicle() {
    chronicle?.removeFromSuperview()
    chronicle = nil
  }

  private func toggleChronicle(landing: Bool = false) {
    if let current = chronicle {
      closeChronicle()
      if current.landing == landing { return }
    }
    if panel != nil { togglePanel() }
    let frame = NSRect(x: landing ? 18 : view.bounds.width - 406, y: 18, width: 388,
                       height: max(145, view.bounds.height - 64))
    let book = ChronicleView(frame: frame, world: world, landing: landing)
    view.addSubview(book)
    chronicle = book
    window.makeFirstResponder(view)
  }
  var thinking = false
  var nextThought = 0.0
  var consideredInvitation: Double?
  var consideredGlass: GlassRequest?
  var turn = 0
  var modelStatus = "Routine decisions"
  var panel: NSTextView?
  var scroll: NSScrollView?
  var selectedHive = false
  var selectedPier = false
  var selectedMill = false
  private var selectedLoaf: (slot: Int, bread: Loaf)?
  var selectedBakery = false {
    didSet { selectedLoaf = nil }
  }
  var selectedPennant: String?
  var selectedBench = false
  var selectedMeal: Gathering?
  var selectedNet = false
  var selectedHearth = false
  var selectedGlass = false
  var selectedSkiff = false
  var selectedSite: Int? {
    didSet { selectedNet = false; selectedHearth = false; selectedMeal = nil; selectedGlass = false; selectedPennant = nil; selectedBench = false; selectedSkiff = false }
  }
  var selectedPerson: Int?
  func inspect(_ point: NSPoint) {
    closeChronicle()
    selectedPier = false
    selectedMill = false
    selectedBakery = false
    selectedHive = false
    selectedSite = nil
    selectedPerson = nil
    for hit in view.hitTest(point, options: [.searchMode: SCNHitTestSearchMode.all.rawValue]) {
      // Transparent edges of lantern and steam sprites can cover other buildings.
      if hit.node.name == "ambient glow" { continue }
      var node: Node? = hit.node
      while let current = node {
        if current.parent === land.winterBank.root {
          selectedPerson = world.people.firstIndex { $0.name == current.name }
          break
        }
        if current.parent === land.workshop.node {
          if current.name == "Alden", !world.benchGifts.isEmpty {
            selectedSite = world.projects.firstIndex { $0.isBoathouse }
            selectedBench = true
          } else {
            selectedPerson = world.people.firstIndex { $0.name == current.name }
          }
          break
        }
        if current.name == "Reed haven" {
          toggleChronicle(landing: true)
          return
        }
        if current.name == "Anglers pier" {
          selectedPier = true
          break
        }
        if current.name == "Mill machinery" || current === land.wheat.node || current === land.millHome {
          selectedPier = false
          selectedMill = true
          break
        }
        if current.parent === land.bakeShop.shelf, let i = land.bakeShop.slot(of: current),
          let bread = world.bakery?.shelves[i] {
          selectedBakery = true
          selectedLoaf = (i, bread)
          break
        }
        if current === land.bakeShop.home {
          selectedBakery = true
          break
        }
        if current === land.apiary.node {
          selectedHive = true
          break
        }
        if current.name == "Drying net", let index = world.projects.firstIndex(where: { $0.netPact != nil }) {
          selectedSite = index
          selectedNet = true
          break
        }
        if current.name == "Chimney", let site = current.parent,
          let index = land.sites.firstIndex(of: site), world.projects[index].hearth != nil {
          selectedSite = index
          selectedHearth = true
          break
        }
        if current.name == "harvest cloth" {
          selectedSite = world.projects.firstIndex { $0.name == "Orchard Cottage" }
          selectedMeal = world.orchard?.feast
          break
        }
        if current === land.harvest.node {
          selectedSite = world.projects.firstIndex { $0.name == "Orchard Cottage" }
          break
        }
        if current.name == "Loft glazing", let index = world.projects.firstIndex(where: { $0.glassStory != nil }) {
          selectedSite = index
          selectedGlass = true
          break
        }
        if current.name == "skiff", let index = world.projects.firstIndex(where: { $0.isBoathouse && $0.completed != nil }) {
          selectedSite = index
          selectedSkiff = true
          break
        }
        if current.parent?.name == "Landing line", let maker = current.name,
          let i = world.projects.firstIndex(where: {
            $0.pennants?.contains(where: { $0.maker == maker }) == true
          })
        {
          selectedSite = i
          selectedPennant = maker
          break
        }
        if let index = land.sites.firstIndex(of: current) {
          selectedSite = index
          break
        }
        if let index = land.actors.firstIndex(of: current) {
          selectedPerson = index
          break
        }
        node = current.parent
      }
      if selectedPier || selectedMill || selectedBakery || selectedHive || selectedSite != nil
        || selectedPerson != nil
      {
        break
      }
    }
    if selectedPier || selectedMill || selectedBakery || selectedHive || selectedSite != nil
      || selectedPerson != nil
    {
      if panel == nil { togglePanel() }
      scroll?.frame.origin.x = point.x < view.bounds.midX ? max(12, view.bounds.width - 376) : 18
      scroll?.autoresizingMask = point.x < view.bounds.midX ? [.height, .minXMargin] : [.height]
      updatePanel()
      panel?.scrollToBeginningOfDocument(nil)
    } else if panel != nil {
      togglePanel()
    }
  }
  var lastUpdate = 0.0
  func togglePanel() {
    closeChronicle()
    if panel != nil {
      scroll?.removeFromSuperview()
      scroll = nil
      selectedPier = false
      selectedMill = false
      selectedBakery = false
      selectedHive = false
      selectedSite = nil
      selectedPerson = nil
      self.panel = nil
      return
    }
    let holder = NSScrollView(
      frame: NSRect(x: 18, y: 18, width: 358, height: view.bounds.height - 64))
    holder.autoresizingMask = [.height]
    holder.hasVerticalScroller = true
    holder.autohidesScrollers = true
    holder.drawsBackground = false
    holder.wantsLayer = true
    holder.layer?.cornerRadius = 14
    holder.layer?.masksToBounds = true
    holder.layer?.backgroundColor = color("1E201D").withAlphaComponent(0.96).cgColor
    holder.layer?.borderWidth = 1
    holder.layer?.borderColor = color("EDC384").withAlphaComponent(0.29).cgColor
    let text = NSTextView(frame: holder.bounds)
    text.isVerticallyResizable = true
    text.autoresizingMask = [.width]
    text.textContainer?.widthTracksTextView = true
    holder.documentView = text
    scroll = holder
    text.isEditable = false
    text.isSelectable = false
    text.textContainerInset = NSSize(width: 18, height: 18)
    text.backgroundColor = color("1E201D").withAlphaComponent(0.96)
    text.textColor = .white
    text.font = NSFont.systemFont(ofSize: 14)
    text.wantsLayer = true
    text.layer?.cornerRadius = 14
    view.addSubview(holder)
    self.panel = text
    updatePanel()
  }
  func updatePanel() {
    guard let panel else { return }
    if var meal = selectedMeal {
      if let latest = world.orchard?.feast, latest.start == meal.start {
        meal = latest
        selectedMeal = latest
      }
      let stitch = meal.hem == nil ? meal.stitcher.map { "\($0) is stitching the hem.\n\n" } ?? "" : ""
      let origin = meal.cloth.map { $0.story + "\n\n" } ?? ""
      let story = meal.cloth == nil ? meal.recollection : meal.mealStory
      panel.displayRecord("MILLPOND    /    At the table\n\n" + stitch + origin + story + "\n\nI  Close")
      return
    }
    if selectedPier {
      let book = (world.fishery ?? Fishery()).history
      let text = "MILLPOND    /    Fishing book\n\n" + book + "\n\nI  Close"
      panel.displayRecord(text)
      return
    }
    if selectedMill, let mill = world.mill {
      let text = "MILLPOND    /    The watermill\n\n" + mill.history + "\n\nI  Close"
      panel.displayRecord(text)
      return
    }
    if selectedBakery, let shop = world.bakery {
      var picked = ""
      if let (i, bread) = selectedLoaf {
        let status = shop.shelves[i] == bread ? (bread.steam(at: world.time) > 0 ? "Still warm" : "On display") : "Served"
        picked = bread.kind.rawValue.capitalized + " · " + status + "\n"
          + bread.label + (bread.label.hasSuffix(".") ? "" : ".") + "\n\n"
      }
      let warm = shop.shelves.compactMap { $0 }.filter { $0.steam(at: world.time) > 0 }
      let fresh = warm.map { ($0.baker ?? "Millpond") + "’s " + $0.kind.rawValue }
      let oven = fresh.isEmpty ? "" : "Fresh from the oven · " + fresh.joined(separator: ", ") + "\n\n"
      let text =
        "MILLPOND    /    The bakery\n\n" + picked
        + "Flour for \(world.mill?.flour ?? 0) loaves · M  Mill book\n\n" + oven + shop.ledger
        + "\n\nR  Send sourdough starter    I  Close"
      panel.displayRecord(text)
      return
    }
    if selectedHive, let garden = world.meadow {
      let text =
        "MILLPOND    /    The bee garden\n\n" + garden.almanac
        + "\n\nW  Send wildflower seeds    I  Close"
      panel.displayRecord(text)
      return
    }
    if let index = selectedSite {
      let site = world.projects[index]
      if selectedNet, let story = site.netStory {
        let state: String
        if let trip = world.crossing, trip.netAboard {
          state = trip.rower + " has the net aboard."
        } else if let run = site.lastSkim {
          state = run.story + (site.wetness(at: world.time) > 0 ? " The knots are still wet." : "")
        } else { state = "" }
        panel.displayRecord("REED BOATHOUSE\nThe drying net\n\n" + story + "\n" + state + "\n\n9  West wall    T  Landing book    I  Close")
        return
      }
      if selectedHearth, let hearth = site.hearth, let story = site.hearthStory {
        let heat = hearth.heat(at: world.time)
        let state = heat <= 0 ? "Cold hearth" : heat > 0.45 ? "Fire burning" : "Low fire"
        panel.displayRecord(site.name.uppercased() + "\n" + state + "\n\n" + story +
          "\n\n8  Roof view    I  Close")
        return
      }
      if selectedGlass, let pane = site.loftGlass, let story = site.glassStory {
        var lines = ["REED BOATHOUSE\n\(pane.artist)’s window", story]
        if let job = site.addition, job.loads.count >= 3 {
          let timber = job.loads[2]
          lines.append("Day \(timber.day) · \(timber.worker) brought the timber for the \(job.room.rawValue) frame. The friends’ glass now hangs from its front beam.")
        }
        if let fish = pane.fish, let sign = site.commission?.sign, sign.name == fish {
          lines.append(sign.encounter.note)
        }
        if let plan = site.commission, let paint = plan.savedPaint ?? plan.parcel {
          let use = plan.savedPaint == nil ? "roof" : "skiff"
          lines.append("Your \(paint.label) was set aside for the \(use). The two glass colours came from the friends’ coats.")
        }
        lines.append("G  Window view    T  Landing book    I  Close")
        panel.displayRecord(lines.joined(separator: "\n\n"))
        return
      }
      if selectedSkiff {
        var lines = ["REED BOATHOUSE\nThe skiff", world.crossing?.description ?? "Tied up at the slip"]
        if let trip = world.crossing, trip.netAboard {
          lines.append("Fallen leaves in the net · " + String(trip.leaves(at: world.time)))
        }
        if let mark = site.bowMark {
          lines.append(mark.story)
          if let plan = site.commission, plan.sponsorColour != nil {
            lines.append("The inset matches " + plan.sponsor + "’s coat.")
          }
        }
        if let paint = site.commission?.savedPaint, let source = site.commission?.paintSource {
          lines.append("Your " + paint.label + " coloured the roof of " + source + ". The builders saved enough for these planks.")
        }
        if let note = site.mallards { lines.append(note.story) }
        if let note = site.hullMemory { lines.append(note.story) }
        if let last = site.passages?.last { lines.append("Last voyage\n" + last.story) }
        lines.append("X  Skiff view    T  Read the story    I  Close")
        let text = lines.joined(separator: "\n\n")
        panel.displayRecord(text)
        return
      }
      if selectedBench {
        let inlays = world.benchGifts.map(\.story)
        let visits = (world.benchVisits ?? []).reversed().filter {
          guard let friend = $0.companion else { return true }
          return $0.visitor < friend
        }.prefix(8).map(\.story)
        let text = (["BROOKSIDE    /    Alden’s bench", "Each diamond matches a friend’s coat."]
          + inlays + ["Recent visits"] + (visits.isEmpty ? ["Waiting for the first visitor."] : visits)
          + ["N  Bench view    I  Close"]).joined(separator: "\n\n")
        panel.displayRecord(text)
        return
      }
      if let maker = selectedPennant, let flag = site.pennants?.first(where: { $0.maker == maker })
      {
        let shape = flag.passage.turningPoint == "the lily beds" ? "swallowtail" : "pointed"
        let colour = site.commission?.savedPaint.map {
          "They sailed in the skiff stained with your " + $0.label + "."
        }
        let words = [
          "THE LANDING   /   " + maker + "’s pennant", flag.story,
          "The " + shape + " cut marks the route to " + flag.passage.turningPoint
            + ". The centre matches " + maker + "’s coat, the border " + flag.passage.rower + "’s.",
          colour, "I  Close",
        ].compactMap { $0 }.joined(separator: "\n\n")
        panel.displayRecord(words)
        return
      }
      let projects = world.people.flatMap { $0.life?.made ?? [] }.filter { $0.place == site.name }
        .sorted { $0.day < $1.day }.map(\.story)
      let garden = site.name == "Orchard Cottage" ? (world.orchard?.history ?? "") : ""
      let description =
        "MILLPOND    /    Building history" + String(repeating: "\n", count: 2) + (site.isBoathouse ? "T  Read the boathouse story\n" + (site.netPact != nil ? "9  Drying net\n" : "") + "\n" : "") + site.history
        + (projects.isEmpty ? "" : "\n\n" + projects.joined(separator: "\n"))
        + (garden.isEmpty ? "" : "\n\nHARVEST BOOK\n\n" + garden)
        + "\n\nI  Close"
      panel.displayRecord(description)
      return
    }
    if let index = selectedPerson {
      let p = world.people[index]
      let exchange =
        world.conversation(with: p).map {
          [$0.speaker(at: world.time) + "  “" + $0.line(at: world.time) + "”"]
        } ?? []
      let friends = p.friends.keys.sorted().map { name in
        let preference = p.life?.breadNotes?[name].map { " · " + $0.bread.rawValue } ?? ""
        return "\(name) · \(p.friends[name]!) shared moments" + preference
      }
      let dedication = world.winterLights.filter { $0.maker == p.name }.map { lamp in
        let response = world.thankedLights.contains(lamp) ? " " + lamp.friend + " has thanked " + lamp.maker + " in person."
          : world.noticedLights.contains(lamp) ? " " + lamp.friend + " has seen the light." : ""
        return lamp.story + response
      }
      let description =
        ([
          p.name, p.job.capitalized + "  /  loves " + p.love,
        ] + dedication + exchange + [
          p.selfPortrait,
          "Favourite bread · " + p.favouriteBread.rawValue,
          "Now " + p.activity + (p.lunchLoaf.map { " · " + $0.kind.rawValue } ?? ""),
        ]
        + friends
        + Array(p.memories.suffix(5)) + ["I  Close"]).joined(separator: "\n\n")
      panel.displayRecord(description)
      return
    }
    let residents = world.people.map { p in
      "\(p.name)  ·  \(p.activity)\n\(p.job.capitalized)  /  loves \(p.love)"
    }
    let sites = world.projects.map { "\($0.name)  ·  \($0.pieces)/16\n\($0.story)" }
    let summary =
      "MILLPOND  /  " + world.season.rawValue.capitalized + " · Year " + String(world.year + 1)
    let detail = world.weather.description + "  ·  ×" + String(Int(speed)) + "  ·  " + modelStatus
    let voyage =
      world.crossing.map {
        [$0.description]
      } ?? []
    let building =
      world.petition.map { [$0.caseForChange] } ?? world.renovation?.addition.map {
        [$0.room.rawValue.capitalized + " · " + $0.progress]
      } ?? []
    var stock = world.waitingParcels.isEmpty ? [] : ["In store · " + world.inventory]
    if let yard = world.coppice {
      let mature = yard.stools.filter { $0.growth(at: world.time) >= 1 }.count
      stock.append("Timber yard · \(yard.stock.count) lengths available · \(mature) mature hazels")
    }
    let orchard = world.orchard.map { [$0.mostRecent] } ?? []
    let hints =
      "\(soundLabel)    V  Mute    − / +  Volume\nI  Close    F  Speed    Space  Pause\nA  Seeds    B  Pigment    S  Suggest\nH  Hive    W  Wildflowers\nR  Sourdough starter    M  Mill    P  Fishing book\nO  Orchard book    7  Harvest table    8  Roof\nZ  Cinematic    5  Mallards\nJ  Building site    C  Follow    L  Landing    Esc  Pond view"
    let bank = world.reedReserve == nil ? "T  Boathouse story" : "T  Reed bank history    L  Visit the reeds"
    let info =
      ([summary, detail, "K  Village chronicle    " + bank] + building + voyage + stock + orchard + residents + sites.suffix(1)
      + world.journal.suffix(3) + [hints])
      .joined(separator: "\n\n")
    panel.displayRecord(info)
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    if !preview {
      // Pre-lock versions can still be running from another copy of the app.
      let copies = NSRunningApplication.runningApplications(withBundleIdentifier: "com.nickgrout.Terrarium")
      if let running = copies.first(where: {
        $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated
      }) {
        running.activate(options: [])
        NSApp.terminate(nil)
        return
      }
      do {
        let session = try VillageStore(url: saveURL)
        if let previous = try session.load() {
          world = previous
          world.resumeVisit()
        }
        store = session
      } catch {
        NSAlert(error: error).runModal()
        NSApp.terminate(nil)
        return
      }
    }
    if world.mill == nil { world.mill = GrainMill(year: world.year) }
    if world.bakery == nil { world.bakery = Bakehouse() }
    view.scene = land.scene
    view.pointOfView = land.camera
    view.antialiasingMode = .multisampling4X
    view.preferredFramesPerSecond = 30
    view.isPlaying = true
    view.pick = { [weak self] point in
      self?.takeControl()
      self?.inspect(point)
    }
    view.drag = { [weak self] x, y in
      self?.takeControl()
      self?.land.navigation.pan(dx: x, dy: y)
    }
    view.zoom = { [weak self] change in
      self?.takeControl()
      self?.land.navigation.magnify(by: change)
    }
    view.key = { [weak self] key in
      guard let self else { return }
      if key == "z" || key == "Z" { toggleCinema(); return }
      if ["0", "t", "T", "k", "K", "i", "p", "m", "h", "c", "u", "y", "n", "g", "j",
          "d", "e", "x", "l", "\u{1b}", "1", "2", "3", "4", "5", "6", "7", "8", "9", "o"].contains(key) {
        takeControl()
      }
      let before = world.parcelNumber
      defer {
        if world.parcelNumber != before { sounds?.parcel() }
      }
      if key == "t" || key == "T" { toggleChronicle(landing: true); return }
      if key == "k" || key == "K" { toggleChronicle(); return }
      if key == "\u{1b}" && chronicle != nil { closeChronicle(); return }
      switch key {
      case "v", "V", "-", "_", "=", "+":
        if key.lowercased() == "v" {
          if soundLevel == 0 { soundLevel = 45; muted = false }
          else { muted.toggle() }
        } else {
          soundLevel = max(0, min(100, soundLevel + (key == "-" || key == "_" ? -5 : 5)))
          muted = false
        }
        if !preview {
          UserDefaults.standard.set(soundLevel, forKey: "SoundLevel")
          UserDefaults.standard.set(muted, forKey: "Muted")
        }
        updatePanel()
      case "0": land.navigation.reset()
      case " ": speed = speed == 0 ? 1 : 0
      case "f": speed = speed == 1 ? 12 : 1
      case "b": world.give("blue pigment")
      case "a": world.give("apple seeds")
      case "i": togglePanel()
      case "w": world.give("wildflower seeds")
      case "p":
        selectedPier = true
        selectedMill = false
        selectedBakery = false
        selectedHive = false
        selectedPerson = nil
        selectedSite = nil
        if panel == nil { togglePanel() }
        updatePanel()
        panel?.scrollToBeginningOfDocument(nil)
      case "m":
        selectedPier = false
        selectedMill = true
        selectedBakery = false
        selectedHive = false
        selectedPerson = nil
        selectedSite = nil
        if panel == nil { togglePanel() }
        updatePanel()
        panel?.scrollToBeginningOfDocument(nil)
      case "r":
        selectedPier = false
        selectedMill = false
        world.give("sourdough starter")
        selectedHive = false
        selectedSite = nil
        selectedPerson = nil
        selectedBakery = true
        if panel == nil { togglePanel() }
        updatePanel()
        panel?.scrollToBeginningOfDocument(nil)
      case "h":
        selectedPier = false
        selectedMill = false
        selectedBakery = false
        selectedHive = true
        selectedSite = nil
        selectedPerson = nil
        if panel == nil { togglePanel() }
        updatePanel()
        panel?.scrollToBeginningOfDocument(nil)
      case "c":
        selectedPier = false
        selectedMill = false
        selectedBakery = false
        selectedHive = false
        if let last = land.following {
          land.following = last + 1 < world.people.count ? last + 1 : nil
        } else {
          land.following = selectedPerson ?? 0
        }
        selectedPerson = land.following
        selectedSite = nil
        updatePanel()
      case "9":
        if world.crossing?.netAboard == true {
          land.following = nil
          land.viewMode = .skiff
        } else if land.netView {
          land.netView = false
        } else if let i = world.projects.firstIndex(where: { $0.netPact != nil && $0.pieces >= 14 }) {
          land.following = nil
          land.watchBuild = true
          land.pinnedBuild = i
          land.netView = true
        }
      case "8":
        if land.rooftop {
          land.rooftop = false
        } else if let i = (panel == nil ? land.pinnedBuild : selectedSite)
          ?? world.projects.firstIndex(where: { ($0.hearth?.heat(at: self.world.time) ?? 0) > 0 })
          ?? world.projects.lastIndex(where: { $0.hearth != nil }),
          world.projects.indices.contains(i), world.projects[i].hearth != nil {
          land.following = nil
          land.watchBuild = true
          land.pinnedBuild = i
          land.rooftop = true
        }
      case "7":
        if world.orchard?.feast == nil {
          view.key?("o")
        } else {
          land.following = nil
          land.viewMode = land.viewMode == .harvest ? .pond : .harvest
        }
      case "6":
        land.following = nil
        land.viewMode = land.viewMode == .bakery ? .pond : .bakery
      case "5":
        land.following = nil
        land.viewMode = land.viewMode == .mallards ? .pond : .mallards
      case "u":
        land.following = nil
        land.viewMode = land.viewMode == .brook ? .pond : .brook
      case "y":
        land.following = nil
        land.viewMode = land.viewMode == .lilies ? .pond : .lilies
      case "n":
        if !world.benchGifts.isEmpty {
          land.following = nil
          land.viewMode = land.viewMode == .bench ? .pond : .bench
        }
      case "g":
        if land.doorstep {
          land.doorstep = false
        } else if let i = (panel == nil ? land.buildingIndex(in: world) : selectedSite),
          world.projects.indices.contains(i), !world.projects[i].isBoathouse || world.projects[i].loftGlass != nil
        {
          land.following = nil
          land.watchBuild = true
          land.pinnedBuild = i
          land.doorstep = true
        }
      case "j":
        if !world.projects.isEmpty {
          land.following = nil
          if land.watchBuild {
            land.watchBuild = false
          } else {
            land.watchBuild = true
            if panel != nil { land.pinnedBuild = selectedSite }
          }
        }
      case "d":
        land.following = nil
        land.viewMode = land.viewMode == .mill ? .pond : .mill
      case "e":
        if world.projects.contains(where: { $0.shelf != nil }) || world.people.contains(where: { $0.shelfTask?.phase == .fitting }) {
          land.following = nil
          land.viewMode = land.viewMode == .nest ? .pond : .nest
        }
      case "x":
        if world.projects.contains(where: { $0.isBoathouse && $0.completed != nil }) {
          land.following = nil
          land.viewMode = land.viewMode == .skiff ? .pond : .skiff
        }
      case "l":
        if world.reedReserve != nil || world.projects.contains(where: { $0.isBoathouse }) {
          land.following = nil
          land.watchLanding.toggle()
        }
      case "\u{1b}":
        land.watchLanding = false
        land.watchBuild = false
        selectedPier = false
        selectedMill = false
        selectedBakery = false
        selectedHive = false
        land.following = nil
        selectedPerson = nil
        updatePanel()
      case "1", "2", "3", "4":
        selectedPier = false
        selectedMill = false
        selectedBakery = false
        selectedHive = false
        if let number = Int(key), world.projects.count >= number {
          selectedPerson = nil
          selectedSite = number - 1
          if land.watchBuild {
            land.pinnedBuild = selectedSite
            if world.projects[number - 1].isBoathouse { land.rooftop = false }
            else { land.netView = false }
          }
          if panel == nil { togglePanel() }
          updatePanel()
        }
      case "s": world.suggest()
      case "o":
        selectedPier = false
        selectedMill = false
        selectedBakery = false
        selectedHive = false
        selectedPerson = nil
        selectedSite = world.projects.firstIndex { $0.name == "Orchard Cottage" }
        if panel == nil { togglePanel() }
        updatePanel()
        panel?.scrollToBeginningOfDocument(nil)
      case "q": NSApp.terminate(nil)
      default: break
      }
    }
    window = NSWindow(
      contentRect: view.frame,
      styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
      backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    window.contentView = view
    subtitle.isHidden = true
    view.addSubview(subtitle)
    window.center()
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(view)
    if preview {
      let bench = CommandLine.arguments.contains("--bench")
      let raising = CommandLine.arguments.contains("--raising-frame")
      if CommandLine.arguments.contains("--roofing") {
        // Check real in-order and out-of-order arrivals against the geometry.
        world.give("apple seeds")
        var checks = Set<Int>()
        for _ in 0..<20000 {
          world.tick(0.1)
          guard let project = world.projects.first, project.name == "Orchard Cottage" else {
            continue
          }
          let stage = project.pieces
          guard stage >= 8, checks.insert(stage).inserted else { continue }
          land.draw(world)
          let cottage = land.sites[0]
          let nook = cottage.childNode(withName: "Dormer", recursively: false)
          precondition((nook != nil) == (stage >= 11))
          precondition(
            (cottage.childNode(withName: "Ridge", recursively: false) != nil) == (stage >= 11))
          precondition(
            (nook?.childNode(withName: "Glazing", recursively: false) != nil) == (stage >= 14))
          if stage >= 14 { break }
        }
        precondition(
          checks.contains(where: { $0 < 11 }) && checks.contains(where: { $0 >= 11 && $0 < 14 })
            && checks.contains(where: { $0 >= 14 }))
        print("Roof stages", checks.sorted())
      }
      let bees =
        CommandLine.arguments.contains("--honey") && !CommandLine.arguments.contains("--voyage")
        && !CommandLine.arguments.contains("--landing")
      if bees {
        world.give("wildflower seeds")
        world.give("apple seeds")
      }
      let companions = CommandLine.arguments.contains("--companions")
      let lilies = CommandLine.arguments.contains("--lilies")
      let voyage = CommandLine.arguments.contains("--voyage") || companions || lilies
      let pennants = CommandLine.arguments.contains("--pennants")
      let paired = pennants && CommandLine.arguments.contains("--paired")
      let duckThread = pennants && CommandLine.arguments.contains("--duck-thread")
      let embroidery = pennants && CommandLine.arguments.contains("--embroidery")
      if voyage || pennants {
        world.give("blue pigment")
      }
      let trim = CommandLine.arguments.firstIndex(of: "--eaves").flatMap { flag in
        flag + 1 < CommandLine.arguments.count ? Design.Eaves(rawValue: CommandLine.arguments[flag + 1]) : nil
      }
      if let trim {
        let args = Set(CommandLine.arguments)
        world.proposal = args.contains("--cottage") ? "Orchard Cottage"
          : args.contains("--workshop") ? "Lantern Workshop"
          : args.contains("--lodge") ? "Honeysuckle Lodge" : "Reed Boathouse"
        world.proposedDesign = Design(eaves: trim,
          roof: args.contains("--clay") ? .clay : args.contains("--moss") ? .moss : .slate,
          span: args.contains("--generous") ? .generous : .compact,
          door: FrontPlan.Door.allCases.first { args.contains("--" + $0.rawValue) })
      }
      let boat = !voyage && CommandLine.arguments.contains("--landing")
      if CommandLine.arguments.contains("--landing-pan") {
        // Exercise the same draw path as an active session, including pause
        // and resuming from a save once the boathouse has been proposed.
        world = World(seed: 1)
        world.give("blue pigment")
        world.tick(0.2)
        land.draw(world)
        let start = land.camera.position.x
        for _ in 0..<60000 {
          world.tick(0.2)
          if world.projects.contains(where: { $0.isBoathouse }) { break }
        }
        precondition(world.projects.contains(where: { $0.isBoathouse }))
        land.draw(world)
        precondition(land.camera.position.x == start)
        var last = start
        for _ in 1...12 {
          for _ in 0..<20 { world.tick(0.2) }
          land.draw(world)
          let x = land.camera.position.x
          precondition(x > last && x - last < 0.47)
          precondition(abs(x - land.reflection.eye.position.x) < 0.001)
          land.draw(world)
          precondition(land.camera.position.x == x)
          last = x
        }
        let saved = try! JSONEncoder().encode(world)
        let reopened = Landscape(plantingSeed: world.landscapeSeed)
        reopened.draw(try! JSONDecoder().decode(World.self, from: saved))
        precondition(abs(reopened.camera.position.x - last) < 0.001)
        print("Landing framed after an autonomous proposal", world.time, last)
      }
      if boat {
        world.proposal = "Reed Boathouse"
        world.give("blue pigment")
      }
      let delivering = CommandLine.arguments.contains("--flour")
      let harvestWheat = delivering || CommandLine.arguments.contains("--mill")
      let starter = CommandLine.arguments.contains("--bakery")
      if starter {
        view.key?("r")
        precondition(selectedBakery && world.bakery?.starters.first?.serial == 1)
        togglePanel()
      }
      let awaitFeast = bees && !CommandLine.arguments.contains("--seconds")
        && !CommandLine.arguments.contains("--slices")
      var ticks = voyage || awaitFeast ? 0 : boat ? 4800 : 2000
      if let i = CommandLine.arguments.firstIndex(of: "--seconds"),
        i + 1 < CommandLine.arguments.count,
        let seconds = Int(CommandLine.arguments[i + 1]), (0...86400).contains(seconds)
      {
        ticks = seconds * 10
      }
      if let trim {
        var checked = Set<Int>()
        let carrying = CommandLine.arguments.contains("--cuttings")
        for _ in 0..<16000 {
          world.tick(0.1)
          guard let site = world.projects.first else { continue }
          if carrying, let i = world.people.firstIndex(where: {
            $0.load == "rope and cuttings" && $0.carrying && abs($0.position.x - Bridge.centre) < 0.05
          }) {
            land.following = i
            land.draw(world)
            precondition(land.rigs[i].load.childNode(withName: "Rooted cuttings", recursively: true) != nil)
            break
          }
          guard site.pieces >= 11 && checked.insert(site.pieces).inserted else { continue }
          land.draw(world)
          let fitted = site.pieces + (site.installation == nil ? 0 : 1)
          if !site.isBoathouse {
            precondition(site.frontPlan != nil)
            for prefix in ["Door", "Window"] {
              for (stage, suffix) in [(13, " joinery"), (14, " glazing")] {
                let parts = land.sites[0].childNodes { node, _ in node.name == prefix + suffix }
                precondition(parts.count == (fitted >= stage ? 1 : 0))
              }
            }
          }
          let detail = land.sites[0].childNode(withName: trim.rawValue, recursively: false)
          precondition((detail != nil) == (fitted >= 13))
          if let detail {
            let lamps = detail.childNodes.filter { $0.name == "Eave lantern" }
            let flowers = detail.childNode(withName: "Eave blossoms", recursively: true)
            precondition(lamps.count == (trim == .lanterns && fitted >= 14 ? 2 : 0))
            precondition((flowers != nil) == (trim == .flowering && fitted >= (site.isBoathouse ? 15 : 16)))
          }
          if site.completed != nil { break }
        }
        if carrying { precondition(land.following != nil) }
        else {
          precondition(checked == Set(11...16))
          let spring = CommandLine.arguments.contains("--next-spring")
          if CommandLine.arguments.contains("--frost") || spring {
            while world.time < 3900 { world.tick(0.2) }
            land.draw(world)
            let building = land.sites[0]
            if trim == .flowering {
              precondition(building.childNode(withName: "Eave blossoms", recursively: true)?.isHidden == true)
              precondition(building.childNode(withName: "Eave foliage", recursively: true)?.isHidden == true)
            }
            if !world.projects[0].isBoathouse {
              precondition(building.childNode(withName: "Sill planting", recursively: true)?.isHidden == true)
            }
          }
          if spring {
            while world.time < 5070 { world.tick(0.2) }
            land.draw(world)
            if trim == .flowering {
              precondition(land.sites[0].childNode(withName: "Eave blossoms", recursively: true)?.isHidden == false)
            }
          }
          if !CommandLine.arguments.contains("--wide") {
            if world.projects[0].isBoathouse {
              view.key?("l")
            } else {
              view.key?("1")
              view.key?("j")
              view.key?("i")
              precondition(land.watchBuild && land.pinnedBuild == 0 && panel == nil)
              if world.projects.count > 1 {
                view.key?("2")
                land.draw(world)
                precondition(land.buildingIndex(in: world) == 1)
                view.key?("1")
                view.key?("i")
                precondition(land.buildingIndex(in: world) == 0 && panel == nil)
              }
            }
          }
        }
        if CommandLine.arguments.contains("--plates") {
          precondition(world.projects[0].name == "Honeysuckle Lodge")
          let reunion = CommandLine.arguments.contains("--reunion")
          for _ in 0..<144000 {
            world.tick(0.2)
            if (world.projects[0].plates?.count ?? 0) >= 3,
              !reunion || world.projects[0].plates?.last?.reunions.isEmpty == false,
              !world.people.contains(where: { $0.position.distance(world.projects[0].site) < 2.1 }) { break }
          }
          let plates = world.projects[0].plates ?? []
          print("Lodge", world.time, plates.map { $0.story })
          precondition(plates.count >= 3 && (!reunion || plates.last?.reunions.isEmpty == false))
          land.draw(world)
          for plate in plates.suffix(3) {
            precondition(land.sites[0].childNode(withName: plate.story, recursively: true) != nil)
          }
        }
        if CommandLine.arguments.contains("--front") {
          view.key?("g")
          land.draw(world)
          precondition(land.doorstep && land.pinnedBuild == 0)
          view.key?("g")
          land.draw(world)
          let siteAngle: CGFloat = world.projects[0].name == "Orchard Cottage" ? 24 : 20
          precondition(!land.doorstep && land.camera.camera!.fieldOfView == siteAngle)
          view.key?("g")
          land.draw(world)
          view.key?("\u{1b}")
          land.draw(world)
          precondition(!land.watchBuild && land.camera.camera!.fieldOfView > 40)
          view.key?("1")
          view.key?("g")
          view.key?("i")
          land.draw(world)
          view.zoom?(log(2))
          land.draw(world)
          precondition(land.camera.camera!.fieldOfView < 28)
          view.key?("0")
          land.draw(world)
          precondition(land.camera.camera!.fieldOfView == 28)
        }
        print("Trim", trim.rawValue, checked.sorted(), world.time)
      } else if bench {
        let alone = CommandLine.arguments.contains("--alone")
        let talking = CommandLine.arguments.contains("--bench-talk")
        let time = CommandLine.arguments.contains("--sitting") ? 1.22 : talking ? 8.2 : 11.3
        var reached = false
        for _ in 0..<144000 {
          world.tick(0.2)
          let arrivals = world.people.compactMap { $0.life?.benchSeat?.arrived }
          guard arrivals.count == (alone ? 1 : 2), world.time - arrivals.max()! >= time,
            world.people.filter({ $0.life?.benchSeat != nil }).allSatisfy({ $0.wait > 2 })
          else { continue }
          reached = true
          break
        }
        precondition(reached)
        world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
        print("Brook", world.time, world.benchGifts.last!.story, world.benchVisits?.last?.story ?? "")
        if talking {
          let chat = world.people.compactMap { world.conversation(with: $0) }.first!
          precondition(chat.speaker(at: world.time) == "Alden" && chat.reply.contains("hazel"))
          print(chat.opening, chat.reply)
        }
        if !CommandLine.arguments.contains("--wide") { view.key?("n") }
      } else if raising {
        let cottage = CommandLine.arguments.contains("--cottage")
        if cottage { world.give("apple seeds") }
        else if CommandLine.arguments.contains("--workshop") { world.proposal = "Lantern Workshop" }
        else if CommandLine.arguments.contains("--lodge") { world.proposal = "Honeysuckle Lodge" }
        else { world.proposal = "Reed Boathouse" }
        let house = cottage || CommandLine.arguments.contains("--workshop") || CommandLine.arguments.contains("--lodge")
        let tiles = CommandLine.arguments.contains("--tiles")
        let moment = CommandLine.arguments.contains("--ascending") ? 0.21
          : CommandLine.arguments.contains("--descending") ? 0.82 : 0.47
        let wanted = tiles ? (house ? 11 : 12)
          : CommandLine.arguments.contains("--rafters") ? 7
          : CommandLine.arguments.contains("--all-stages") ? 16 : 4
        var visited = Set<Int>()
        let allStages = CommandLine.arguments.contains("--all-stages")
        var tracker = SoundTracker()
        var taps = 0
        for _ in 0..<18000 {
          world.tick(0.05)
          guard let job = world.projects.first?.installation else { continue }
          let f = job.progress(at: world.time)
          if visited.insert(job.slot).inserted {
            land.draw(world)
            precondition(land.raising?.work == job)
            precondition(land.sites[0].childNode(withName: "Builders yard", recursively: false) != nil)
          }
          if allStages && world.projects[0].supplies[job.slot] == "shingles" {
            land.draw(world)
            let site = world.projects[0]
            let cues = tracker.events(world, following: nil, speed: 1)
            if cues.contains(where: { $0.cue == .wood && $0.point == site.site }) {
              taps += 1
            }
          }
          if job.slot + 1 == wanted && f >= moment {
            let data = try! JSONEncoder().encode(world)
            let restored = try! JSONDecoder().decode(World.self, from: data)
            if tiles {
              let i = world.people.firstIndex { $0.name == job.worker }!
              func pose(_ state: World) -> [SIMD3<Float>] {
                land.draw(state)
                let actor = land.rigs[i]
                let hammer = land.sites[0].childNode(withName: "Slater's hammer", recursively: true)!
                precondition(hammer.isHidden == (moment != 0.47))
                return (actor.boots + actor.palms + [hammer]).map { $0.simdWorldPosition }
              }
              let before = pose(world)
              let after = pose(restored)
              for (a, b) in zip(before, after) { precondition(simd_distance(a,b) < 0.001) }
            }
            world = restored
            break
          }
        }
        if allStages && wanted == 16 {
          precondition(taps == 2 * Shingling.count(world.projects[0]))
          print("Roof hammer strikes", taps)
        }
        precondition(visited.count == wanted)
        print("On site", world.projects[0].work, world.time, visited.sorted())
        if CommandLine.arguments.contains("--worker"), let job = world.projects.first?.installation {
          land.following = world.people.firstIndex { $0.name == job.worker }
        } else if !CommandLine.arguments.contains("--wide") { view.key?("j") }
      } else {
        for _ in 0..<ticks { world.tick(0.1) }
      }
      if awaitFeast {
        // Construction and orchard work can shift the harvest by several minutes.
        for _ in 0..<48000 {
          world.tick(0.1)
          if let meal = world.orchard?.feast, meal.honey != nil, world.time - meal.start >= 5 { break }
        }
      }
      if lilies {
        if ticks == 0 {
          var reached = false
          for _ in 0..<144000 {
            world.tick(0.2)
            guard let trip = world.crossing, let start = trip.launch, !trip.farBank,
              abs(world.time - start - trip.duration / 2) < 0.11, let sighting = trip.observedBlooms
            else { continue }
            print("At the beds", world.time, trip.rower, sighting)
            reached = true
            break
          }
          precondition(reached)
        }
        if !CommandLine.arguments.contains("--wide") { view.key?("y") }
      } else if voyage && !companions && ticks == 0 {
        for _ in 0..<60000 {
          world.tick(0.1)
          if let launch = world.crossing?.launch, world.time - launch >= 14 { break }
        }
      }
      let paintTalk = CommandLine.arguments.contains("--paint-talk")
      if paintTalk {
        let reply = CommandLine.arguments.contains("--reply")
        var found = false
        for _ in 0..<160000 {
          world.tick(0.1)
          if let i = world.people.firstIndex(where: { person in
            guard let chat = world.conversation(with: person), chat.hull != nil else { return false }
            return chat.speaker(at: world.time) == person.name && (person.name == chat.second) == reply
          }) {
            let chat = world.conversation(with: world.people[i])!
            for _ in 0..<7 { world.tick(0.1) }
            print("Hull conversation", world.time, chat.first, chat.second, chat.line(at: world.time))
            if !CommandLine.arguments.contains("--wide") { land.following = i }
            found = true
            break
          }
        }
        precondition(found)
      }
      if CommandLine.arguments.contains("--tracks") {
        for _ in 0..<60000 {
          world.tick(0.1)
          guard let mark = world.pierTrack?.recent.last, world.time - mark.time < 0.2,
            mark.direction > 0, mark.point.z > 3.3,
            let i = world.people.firstIndex(where: { $0.name == mark.walker }) else { continue }
          let track = world.pierTrack
          world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
          world.resumeVisit()
          precondition(world.pierTrack == track)
          print("Checked steps to the pier after reopening", mark.walker)
          land.following = i
          break
        }
        precondition(land.following != nil)
      }
      let fishing = CommandLine.arguments.contains("--fishing")
      if fishing {
        let recognition = CommandLine.arguments.contains("--returning")
        let wide = CommandLine.arguments.contains("--wide")
        let rising = CommandLine.arguments.contains("--rise")
        let target = rising ? 0.60 : CommandLine.arguments.contains("--waiting") ? 0.38 : 0.826
        var found = false
        for _ in 0..<180000 {
          world.tick(0.1)
          guard let pond = world.fishery else { continue }
          for (i, person) in world.people.enumerated() {
            guard let cast = person.cast, let id = cast.fish, cast.phase(at: world.time) >= target,
              cast.phase(at: world.time) < target + 0.016 else { continue }
            if recognition && !(pond.records.contains { $0.fish == id && $0.angler == person.name && $0.recognized }) { continue }
            print("Pier", world.time, person.name, pond.trout[id].name, cast.phase(at: world.time))
            if cast.credited { print(pond.records.last!.note) }
            if !wide { land.following = i }
            found = true
            break
          }
          if found { break }
        }
        precondition(found)
      }
      if CommandLine.arguments.contains("--slices") {
        var seen = Set<Int>()
        for _ in 0..<60000 {
          world.tick(0.1)
          guard let orchard = world.orchard else { continue }
          if seen.insert(orchard.appleCount).inserted { land.draw(world) }
          if let meal = orchard.feast, !meal.guests.isEmpty, meal.remaining > 0 {
            print(meal.recollection, meal.remaining, "unserved")
            land.following = world.people.firstIndex { $0.name == meal.guests[0] }
            break
          }
        }
        precondition(land.following != nil && seen.contains(where: { $0 > 0 }))
      }
      if CommandLine.arguments.contains("--coppice") {
        for _ in 0..<24000 {
          world.tick(0.1)
          if let actor = world.people.firstIndex(where: {
            $0.cutting != nil && $0.carrying && $0.position.x < -9
          }) {
            land.following = actor
            let index = world.people[actor].cutting!
            precondition(world.coppice!.stools[index].growth(at: world.time) < 0.02)
            print("Hazel", index + 1, world.people[actor].name, world.time)
            break
          }
        }
        precondition(land.following != nil)
      }
      let pairedSave = URL(fileURLWithPath: ".build/paired-preview.json")
      let previewStore = paired ? try! VillageStore(url: pairedSave) : nil
      let previousLanding = try! previewStore?.load()
      if paired && CommandLine.arguments.contains("--resume-paired") {
        world = previousLanding!
        world.resumeVisit()
        print("Reopened landing", world.time)
      } else if pennants {
        let stitching = CommandLine.arguments.contains("--stitching")
        let carrying = CommandLine.arguments.contains("--worker")
        let raising = CommandLine.arguments.contains("--raising")
        let wanted = CommandLine.arguments.contains("--collection") ? 3 : 1
        for _ in 0..<270000 {
          world.tick(0.1)
          let flags = world.projects.first(where: { $0.isBoathouse })?.pennants ?? []
          if paired {
            if flags.contains(where: { $0.returnTrip != nil }) {
              try! previewStore!.save(world)
              print("Crossed oars", flags.compactMap(\.returnTrip).map(\.story))
              break
            }
            continue
          }
          if (stitching || carrying || raising) && flags.count + 1 >= wanted {
            if let i = world.people.firstIndex(where: { p in
              if stitching { return p.pennantWork?.phase == .sewing && p.wait < 9 }
              if carrying {
                return p.pennantWork?.phase == .carrying && abs(p.position.x - Bridge.centre) < 0.04
              }
              return p.pennantWork?.phase == .rigging && p.wait < 3
            }) {
              land.following = i
              print("Pennant", world.time, world.people[i].activity, world.people[i].name)
              break
            }
          } else if flags.count >= wanted && (!duckThread || flags.last?.duckEmbroidery == true)
            && (!embroidery || flags.last?.passage.lilies != nil) {
            if !CommandLine.arguments.contains("--wide") {
              land.following = world.people.firstIndex(where: { $0.name == flags.last?.maker })
            }
            print("Pennants", world.time, flags.map(\.story))
            break
          }
        }
      }
      let sighting = CommandLine.arguments.contains("--sighting")
      let tip = CommandLine.arguments.contains("--tip")
      if sighting {
        world = World(seed: 2)
        world.give("blue pigment")
        for _ in 0..<150000 {
          world.tick(0.2)
          guard let note = world.brookNotes.last, note.time == world.time,
            !CommandLine.arguments.contains("--guided") || note.guide != nil else { continue }
          land.following = world.people.firstIndex { $0.name == note.observer }
          print(note.story)
          break
        }
        precondition(land.following != nil)
      }
      let thanks = CommandLine.arguments.contains("--thanks")
      if tip || thanks || CommandLine.arguments.contains("--chat") {
        if tip || thanks { world = World(seed: 2); world.give("blue pigment") }
        for _ in 0..<(tip || thanks ? 120000 : 30000) {
          world.tick(tip || thanks ? 0.2 : 0.1)
          guard
            let actor = world.people.firstIndex(where: { p in
              guard let chat = world.conversation(with: p) else { return false }
              if tip { return chat.first == p.name && chat.sighting != nil }
              if thanks { return chat.first == p.name && chat.dedication != nil }
              return chat.first == p.name && !chat.preferences.isEmpty && abs(p.position.z) < 0.86
            }), let chat = world.conversation(with: world.people[actor])
          else { continue }
          let reply = CommandLine.arguments.contains("--reply")
          for _ in 0..<(reply ? 28 : 8) { world.tick(0.1) }
          precondition(chat.speaker(at: world.time) == (reply ? chat.second : chat.first))
          land.following = actor
          print("Conversation", chat.started, chat.first, chat.opening, chat.second, chat.reply)
          break
        }
        precondition(land.following != nil)
      }
      if CommandLine.arguments.contains("--passing") || CommandLine.arguments.contains("--approach") {
        let (crossing, walker) = CommandLine.arguments.contains("--approach")
          ? Villager.verifyApproach() : Villager.verifyPassing()
        world = crossing
        if !CommandLine.arguments.contains("--wide") { land.following = walker }
      }
      if CommandLine.arguments.contains("--beam") {
        for _ in 0..<12000 {
          world.tick(0.1)
          if let index = world.people.firstIndex(where: {
            $0.carrying && $0.load == "timber" && abs($0.position.z) < 0.001
              && abs($0.position.x - Bridge.centre) < 0.28
          }) {
            land.following = index
            print("Beam crossing", world.people[index].name, world.time)
            break
          }
        }
        precondition(land.following != nil)
      }
      if harvestWheat {
        if !CommandLine.arguments.contains("--seconds") {
          var verified = false
          for _ in 0..<38000 {
            world.tick(0.1)
            if !delivering && !verified && world.mill?.task == .haul,
              let index = world.people.firstIndex(where: { $0.name == world.mill?.worker }),
              world.people[index].position.x > Bridge.centre,
              abs(world.people[index].position.z) < 0.001
            {
              Villager.verifyCrossing(world, index)
              verified = true
            }
            if world.mill?.task == (delivering ? .deliver : .haul),
              let carrier = world.people.first(where: { $0.name == world.mill?.worker }),
              abs(carrier.position.x - (delivering ? -3.5 : 4.6)) < 0.05
            {
              break
            }
          }
          precondition(world.mill?.task == (delivering ? .deliver : .haul))
          precondition(delivering || verified)
        }
        if CommandLine.arguments.contains("--worker") {
          land.following = world.people.firstIndex { $0.name == world.mill?.worker }
        }
        print("Mill frame", world.time, world.mill!.history)
      }
      let traceLoaf = starter && CommandLine.arguments.contains("--trace-loaf")
      if traceLoaf {
        for _ in 0..<170000 {
          if world.bakery!.shelves.contains(where: { $0?.flour?.sower != nil && $0?.starter != nil }) { break }
          world.tick(0.1)
        }
      } else if starter && !CommandLine.arguments.contains("--seconds") {
        for _ in 0..<60000 {
          if world.bakery?.firstSourdough != nil { break }
          world.tick(0.1)
        }
        precondition(world.bakery?.firstSourdough?.starter?.serial == 1)
      }
      if companions {
        if !CommandLine.arguments.contains("--seconds") {
          for _ in 0..<160000 {
            world.tick(0.1)
            if let trip = world.crossing, trip.companion != nil, let start = trip.launch,
              world.time - start >= trip.duration * 0.34
            {
              break
            }
          }
        }
        guard let trip = world.crossing, let guest = trip.companion, trip.launch != nil else {
          fatalError("No shared trip in this frame")
        }
        print("Shared trip", world.time, trip.rower, guest, trip.reason ?? "")
      }
      if CommandLine.arguments.contains("--rooms") {
        if !CommandLine.arguments.contains("--seconds") {
          for _ in 0..<150000 {
            world.tick(0.1)
            if world.rooms.count == 4
              && world.people.contains(where: { $0.upstairs?.ascent(at: world.time) == 1 })
            {
              break
            }
          }
          precondition(world.rooms.count == 4)
        }
        print("Room preview", world.time)
        for project in world.projects {
          if let job = project.addition {
            print(job.room.rawValue, job.petition.author, job.progress)
          }
        }
        for person in world.people {
          if let stay = person.upstairs {
            print(person.name, stay.site, stay.ascent(at: world.time))
          }
        }
      }
      let lights = CommandLine.arguments.contains("--winter-lights")
      if lights {
        var captured = false
        let args = Set(CommandLine.arguments)
        for _ in 0..<160000 {
          world.tick(0.1)
          guard world.year >= 2 && world.season == .winter else { continue }
          if !args.isDisjoint(with: ["--craft", "--carry", "--hang"]) {
            guard let actor = world.people.firstIndex(where: { p in
              guard let work = p.lampWork else { return false }
              if args.contains("--craft") { return work.phase == .crafting && p.wait < 12 }
              if args.contains("--carry") { return work.phase == .carrying && abs(p.position.x - Bridge.centre) < 0.04 }
              return work.phase == .hanging && p.wait < 1.3
            }) else { continue }
            print("Winter worker", world.people[actor].name, world.people[actor].activity)
            if !args.contains("--wide") { land.following = actor }
          } else if world.winterLights.count < 5 { continue }
          captured = true
          break
        }
        precondition(captured)
        print("Winter lights", world.time, world.lightTheme ?? "", world.winterLights.map(\.story))
      }
      if let i = CommandLine.arguments.firstIndex(of: "--follow"),
        i + 1 < CommandLine.arguments.count
      {
        land.following = world.people.firstIndex { $0.name == CommandLine.arguments[i + 1] }
      }
      if bees {
        print(world.meadow?.almanac ?? "No hive")
        if awaitFeast { precondition(world.orchard?.feast?.honey?.parcels == [1]) }
      }
      if boat { print(world.projects.first?.history ?? "No site") }
      if voyage {
        print(world.projects.first { $0.isBoathouse }?.history ?? "Not yet built")
        print("Boat", world.crossing?.rower ?? "moored", world.boatPose?.point as Any)
      }
      if CommandLine.arguments.contains("--nest") {
        let args = Set(CommandLine.arguments)
        world = World(seed: world.landscapeSeed ?? 403)
        world.give("blue pigment")
        var found = false
        for _ in 0..<240000 {
          world.tick(0.1)
          if args.contains("--boards") {
            guard let i = world.people.firstIndex(where: { $0.shelfTask?.phase == .carrying && abs($0.position.x - Bridge.centre) < 0.1 }) else { continue }
            land.following = i
          } else if args.contains("--braces") {
            guard world.people.contains(where: { $0.shelfTask?.phase == .fitting && $0.wait < 7 }) else { continue }
            view.key?("e"); precondition(land.viewMode == .nest)
          } else {
            guard let site = world.projects.first(where: { $0.shelf != nil }), let shelf = site.shelf,
              let visit = world.swallowVisit, visit.shelf,
              args.contains("--mud") ? (shelf.stage == 3 && visit.elapsed > 8 && visit.elapsed < 9) :
                (shelf.stage == 5 && visit.elapsed > 13 && visit.elapsed < 14)
            else { continue }
            print(shelf.history)
            if !args.contains("--wide") { view.key?("e"); precondition(land.viewMode == .nest) }
          }
          print("Nest preview", world.time)
          found = true
          break
        }
        precondition(found)
      }
      if CommandLine.arguments.contains("--swallow-talk") {
        var heard = false
        for _ in 0..<96000 {
          world.tick(0.1)
          guard let i = world.people.firstIndex(where: { world.conversation(with: $0)?.swallow != nil }),
            let chat = world.conversation(with: world.people[i]) else { continue }
          land.following = i
          for _ in 0..<(CommandLine.arguments.contains("--reply") ? 27 : 7) { world.tick(0.1) }
          print(chat.first, chat.opening, chat.second, chat.reply)
          heard = true
          break
        }
        precondition(heard)
      }
      if CommandLine.arguments.contains("--swallow") {
        Swallow.checkVisit()
        let skim = CommandLine.arguments.contains("--skim")
        let falls = CommandLine.arguments.contains("--brook")
        var found = false
        for _ in 0..<96000 {
          world.tick(0.1)
          guard let visit = world.swallowVisit else { continue }
          if falls || skim {
            let moment = falls ? 1.94 : 5.04
            guard abs(visit.elapsed - moment) <= 0.051 else { continue }
          } else {
            guard let sighting = world.fishery?.swallows?.last, sighting.time == world.time,
              let i = world.people.firstIndex(where: { $0.name == sighting.observer })
            else { continue }
            precondition(visit.perched && world.people[i].memories.contains(sighting.note))
            print(sighting.note)
            if !CommandLine.arguments.contains("--wide") { land.following = i }
          }
          let saved = try! JSONEncoder().encode(world)
          let restored = try! JSONDecoder().decode(World.self, from: saved)
          precondition(restored.swallowVisit == visit && restored.fishery?.swallows == world.fishery?.swallows)
          print("Swallow", world.time, visit.elapsed)
          found = true
          break
        }
        precondition(found)
      }
      if CommandLine.arguments.contains("--fireflies") {
        world = World(seed: 403)
        world.give("wildflower seeds")
        let call = CommandLine.arguments.contains("--call")
        var witnessed = false
        for _ in 0..<30000 {
          world.tick(0.1)
          guard let i = world.people.firstIndex(where: { $0.life?.fireflyVisit?.firstFlash != nil }),
            let visit = world.people[i].life?.fireflyVisit,
            let light = world.fireflies.first(where: { $0.patch == visit.patch && $0.answering != call }),
            light.glow > (call ? 0.69 : 0.55)
          else { continue }
          if !call && world.people[i].life?.evening == nil { continue }
          let copy = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
          precondition(copy.fireflies == world.fireflies)
          world = copy
          if !CommandLine.arguments.contains("--wide") { land.following = i }
          land.draw(world)
          let sprite = land.fireflies[light.pair * 2 + (call ? 0 : 1)]
          precondition(!sprite.isHidden && abs(sprite.position.x - light.point.x) < 0.001)
          print("Evening", world.time, light.glow, world.people[i].name, world.people[i].life?.evening?.story ?? "First flash")
          witnessed = true
          break
        }
        precondition(witnessed)
      }
      let upstream = CommandLine.arguments.contains("--brook")
      if upstream {
        land.darters.checkSeasons(in: world)
        view.key?("u")
        precondition(land.viewMode == .brook && land.following == nil)
      }
      let rosePreview = CommandLine.arguments.contains("--roses")
      if rosePreview {
        let args = Set(CommandLine.arguments)
        let name = args.contains("--lodge") ? "Honeysuckle Lodge"
          : args.contains("--workshop") ? "Lantern Workshop" : "Orchard Cottage"
        var found = false
        for _ in 0..<160000 {
          world.tick(0.2)
          if args.contains("--rosetalk") {
            guard let i = world.people.firstIndex(where: { world.conversation(with: $0)?.roseSite != nil }) else { continue }
            land.following = i
            print(world.conversation(with: world.people[i])!.opening)
            found = true
            break
          }
          if args.contains("--carrier") {
            guard let i = world.people.firstIndex(where: { $0.load == "rose cutting" && $0.roseWork?.site == name && $0.position.x < 2 }) else { continue }
            land.following = i
            found = true
            break
          }
          guard let i = world.projects.firstIndex(where: { $0.name == name }), let rose = world.projects[i].rose else { continue }
          if args.contains("--cutting") {
            guard rose.stage == 1, world.time - rose.planted > 45 else { continue }
          } else if args.contains("--trellis") {
            guard rose.stage == 2, world.time - rose.staked! > 45 else { continue }
          } else if args.contains("--bare") {
            guard rose.stage == 3, world.season == .winter else { continue }
          } else {
            guard rose.flowering(at: world.time), !args.contains("--noticed") || rose.noticed != nil else { continue }
          }
          print(rose.story)
          world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
          view.key?(String(i + 1))
          precondition(panel?.string.contains(rose.story) == true)
          if !args.contains("--wide") { view.key?(args.contains("--front") ? "g" : "j") }
          view.key?("i")
          land.draw(world)
          let vine = land.sites[i].childNode(withName: "House rose", recursively: false)!
          precondition((vine.childNode(withName: "Rose petals", recursively: false) != nil) == rose.flowering(at: world.time))
          precondition((vine.childNode(withName: "Rose leaves", recursively: false) == nil) == (world.season == .winter))
          found = true
          break
        }
        precondition(found, "No matching rose visit")
      }
      let glazing = CommandLine.arguments.contains("--loft-glass")
      let glassCard = glazing && CommandLine.arguments.contains("--glass-card")
      if glazing { previewLoft() }
      let linenCard = CommandLine.arguments.contains("--linen-card")
      if linenCard || CommandLine.arguments.contains("--linen") { previewLinen() }
      let hearthCard = CommandLine.arguments.contains("--hearth-card")
      if hearthCard || CommandLine.arguments.contains("--hearth") { previewHearth() }
      if CommandLine.arguments.contains("--reeds") { previewReeds() }
      if CommandLine.arguments.contains("--bank-vote") { previewBankVote() }
      let netCard = CommandLine.arguments.contains("--net-card")
      if netCard || CommandLine.arguments.contains("--net-pact") || CommandLine.arguments.contains("--skim") { previewNet() }
      let lintel = CommandLine.arguments.contains("--lintel")
      if lintel { view.key?("l") }
      land.aspect = view.bounds.width / max(1, view.bounds.height)
      land.draw(world)
      let grinding = CommandLine.arguments.contains("--grinding")
      if grinding {
        for _ in 0..<38000 {
          if let start = world.mill?.hopper?.received, world.time - start > 4 { break }
          world.tick(0.1)
        }
        precondition(Mill.lift(world) == 1)
        let data = try! JSONEncoder().encode(world)
        world = try! JSONDecoder().decode(World.self, from: data)
        precondition(Mill.lift(world) == 1)
        let lot = world.mill!.hopper!
        var finished = world
        for _ in 0..<400 {
          finished.tick(0.1)
          if finished.mill?.hopper == nil { break }
        }
        precondition(finished.mill!.sacks.contains { $0.received == lot.received })
        precondition(Mill.lift(finished) == 0)
        print("Grinding", lot.reaper, lot.strip + 1, "turn", finished.time - lot.received!)
      }
      if grinding || CommandLine.arguments.contains("--wheel") {
        view.key?("d")
        land.draw(world)
        precondition(land.viewMode == .mill)
        precondition(abs(land.millGate.position.y - Mill.closed - Mill.travel * Mill.lift(world)) < 0.001)
        precondition(abs(land.camera.position.y + land.reflection.eye.position.y + 0.46) < 0.001)
      }
      if CommandLine.arguments.contains("--navigate") {
        let original = land.camera.position
        let angle = land.camera.camera!.fieldOfView
        view.zoom?(log(2))
        view.drag?(0.42, -0.03)
        land.draw(world)
        let offset = land.camera.position
        precondition(offset.x < original.x && land.camera.camera!.fieldOfView < angle)
        precondition(abs(land.reflection.eye.position.y + offset.y + 0.46) < 0.001)
        land.draw(world)
        precondition(abs(land.camera.position.x - offset.x) < 0.001)
        view.key?("0")
        land.draw(world)
        precondition(abs(land.camera.position.x - original.x) < 0.001 && land.camera.camera!.fieldOfView == angle)
        view.zoom?(log(2))
        view.drag?(0.42, -0.03)
        land.draw(world)
      }
      if lights {
        let mounts = land.winterBank.root
        for light in world.winterLights {
          let hook = mounts.childNode(withName: light.maker, recursively: false)!
          precondition(hook.childNode(withName: "Winter glass", recursively: true) != nil)
        }
        if let i = land.following, world.people[i].lampWork != nil {
          precondition(!land.rigs[i].heldLamp.isHidden && land.rigs[i].load.isHidden)
        }
      }
      if lilies {
        let patches = land.lilies.root.childNodes.filter { $0.name == "Lily bed" }
        precondition(patches.count == LilyBed.beds.count)
        for (i, patch) in patches.enumerated() {
          let bed = LilyBed.beds[i]
          let blossom = patch.childNodes.first!
          precondition(patch.isHidden == (bed.growth(at: world.time) < 0.01))
          if !patch.isHidden {
            precondition(blossom.isHidden == (bed.flower(at: world.time) < 0.015))
            precondition(abs(blossom.scale.x - 0.18 - bed.flower(at: world.time)) < 0.001)
          }
        }
      }
      if starter && (traceLoaf || CommandLine.arguments.contains("--counter")) {
        world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
        view.key?("6")
        land.draw(world)
        precondition(land.viewMode == .bakery)
        let counter = land.camera.position
        let field = land.camera.camera!.fieldOfView
        view.zoom?(0.43)
        view.drag?(0.08, 0.03)
        land.draw(world)
        precondition(land.camera.camera!.fieldOfView < field && land.camera.position.x != counter.x)
        view.key?("0")
        land.draw(world)
        precondition(abs(land.camera.position.x - counter.x) < 0.001 && land.camera.camera!.fieldOfView == field)
        if !CommandLine.arguments.contains("--seconds") {
          precondition(world.bakery!.shelves.contains { ($0?.steam(at: world.time) ?? 0) > 0 })
        }
      }
      if CommandLine.arguments.contains("--shutters") {
        let restored = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
        let storm = max(restored.weather.drizzle, restored.weather.snowfall)
        precondition(storm == max(world.weather.drizzle, world.weather.snowfall))
        var pairs = 0
        land.root.enumerateChildNodes { node, _ in
          guard let sash = node as? Casement else { return }
          sash.verifyWeather(storm)
          pairs += 1
        }
        precondition(pairs >= 10)
        print(world.weather.description, storm, pairs, "casements")
        land.foregroundBranches.isHidden = true
        let eye = SCNVector3(7.36, 3.67, 0.45)
        let aim = SCNVector3(2.76, 1.39, -2.85)
        land.camera.position = eye
        land.camera.look(at: aim)
        land.camera.camera?.fieldOfView = 34
        land.reflection.eye.position = SCNVector3(eye.x, -0.46 - eye.y, eye.z)
        land.reflection.eye.look(at: SCNVector3(aim.x, -0.46 - aim.y, aim.z))
        land.reflection.eye.camera?.fieldOfView = 34
      }
      if pennants {
        let i = world.projects.firstIndex(where: { $0.isBoathouse })!
        let flags = world.projects[i].pennants ?? []
        let children =
          land.sites[i].childNode(withName: "Landing line", recursively: false)?.childNodes
          .compactMap(\.name) ?? []
        var expected = flags.map(\.maker)
        if let person = world.people.first(where: { $0.pennantWork?.phase == .rigging }) {
          expected.append(person.name)
        }
        precondition(children == expected)
        let line = land.sites[i].childNode(withName: "Landing line", recursively: false)
        for flag in flags {
          let cloth = line!.childNode(withName: flag.maker, recursively: false)!
          let flower = cloth.childNode(withName: "Lily embroidery", recursively: false)
          let oars = cloth.childNode(withName: "Paired oars", recursively: false)
          precondition((oars != nil) == (flag.returnTrip != nil))
          let duck = cloth.childNode(withName: "Mallard embroidery", recursively: false)
          precondition((duck != nil) == flag.duckEmbroidery)
          precondition((flower != nil) == (!flag.duckEmbroidery && !flag.passage.lilyColours.isEmpty))
        }
        if (embroidery || paired || duckThread) && !CommandLine.arguments.contains("--wide") {
          if paired { precondition(flags.first?.returnTrip != nil) }
          else if duckThread { precondition(flags.last?.duckEmbroidery == true) }
          else { precondition(flags.last?.passage.lilyColours == ["ivory", "rose"]) }
          let aim = line!.convertPosition(SCNVector3(paired || duckThread ? -0.57 : -0.85, -0.20, 0), to: nil)
          land.camera.position = SCNVector3(aim.x + 0.23, aim.y - 0.15, aim.z + (paired || duckThread ? 2.55 : 1.8))
          land.camera.look(at: aim)
          land.camera.camera?.fieldOfView = 30
        }
        if let actor = land.following, let task = world.people[actor].pennantWork {
          let rig = land.rigs[actor]
          switch task.phase {
          case .sewing: precondition(!rig.sewing.isHidden && rig.load.isHidden)
          case .carrying:
            precondition(
              !rig.load.isHidden && rig.load.name == "pennant" && rig.load.childNodes.count == 5)
          case .rigging:
            precondition(rig.load.isHidden && children.last == world.people[actor].name)
          }
        } else {
          precondition(!children.isEmpty)
        }
      }
      if harvestWheat, let mill = world.mill, let cargo = mill.cargo,
        let actor = world.people.firstIndex(where: { $0.name == mill.worker })
      {
        let carried = land.rigs[actor].load
        precondition(
          carried.name == cargo && !carried.isHidden
            && carried.boundingSphere.radius > (cargo == "sheaf" ? 0.29 : 0.15))
        print("Carrying", cargo, carried.boundingSphere.radius)
      }
      if CommandLine.arguments.contains("--rooms") {
        for (i, site) in world.projects.enumerated() {
          guard let job = site.addition else { continue }
          let room = land.sites[i].childNode(withName: job.room.rawValue, recursively: false)!
          precondition(room.childNodes.map { $0.name! } == Array(job.steps.prefix(job.loads.count)))
        }
        for (i, p) in world.people.enumerated() where p.upstairs?.ascent(at: world.time) == 1 {
          let id = world.projects.firstIndex { $0.name == p.upstairs!.site }!
          let point = land.sites[id].convertPosition(land.actors[i].worldPosition, from: nil)
          precondition(abs(point.y - 1.82) < 0.001 && abs(point.x) < 0.001)
        }
      }
      if companions, let trip = world.crossing {
        let rower = land.actors[world.people.firstIndex { $0.name == trip.rower }!]
        let passenger = land.actors[world.people.firstIndex { $0.name == trip.companion }!]
        let gap = simd_distance(rower.simdWorldPosition, passenger.simdWorldPosition)
        precondition(abs(gap - 0.85) < 0.01)
        print("Separate benches", gap)
      }
      if voyage && !companions && ticks == 0 && !paintTalk {
        let slot = world.projects.firstIndex { $0.isBoathouse }!
        let hull = land.sites[slot].childNode(withName: "skiff", recursively: false)!
        precondition(
          world.crossing?.launch != nil && world.projects[slot].commission?.savedPaint != nil)
        precondition(hull.childNode(withName: "dyed strake", recursively: true) != nil)
        precondition(abs(hull.worldPosition.x - world.boatPose!.point.x) < 0.002)
        guard let mark = world.projects[slot].bowMark else { preconditionFailure("Unmarked skiff") }
        precondition(hull.childNode(withName: "Bow mark", recursively: false) != nil)
        precondition(hull.childNode(withName: "Skiff lantern", recursively: false) != nil)
        print("Bow", mark.story)
        if CommandLine.arguments.contains("--bow") {
          view.key?("x")
          land.draw(world)
          precondition(land.viewMode == .skiff)
          let start = land.camera.position
          for _ in 0..<5 { world.tick(0.1) }
          land.draw(world)
          precondition(abs(land.camera.position.x - start.x) > 0.01)
          precondition(abs(land.camera.position.y + land.reflection.eye.position.y + 0.46) < 0.001)
          view.zoom?(log(2))
          land.draw(world)
          precondition(land.camera.camera!.fieldOfView < 15)
          view.key?("x")
          land.draw(world)
          precondition(land.viewMode == .pond && land.navigation.zoom == 1)
          if CommandLine.arguments.contains("--moored") {
            while world.crossing != nil { world.tick(0.1) }
          }
          view.key?("x")
          if CommandLine.arguments.contains("--inlay") { view.zoom?(log(1.85)) }
          land.draw(world)
        }
      }
      let landingBook = CommandLine.arguments.contains("--story")
      let reading = landingBook || CommandLine.arguments.contains("--chronicle")
      if landingBook {
        view.key?("k")
        view.key?("t")
        let book = chronicle!
        precondition(book.landing && window.firstResponder === view)
        let chapters = world.landingStory
        precondition(chapters.allSatisfy { book.page.string.contains($0.text) })
        precondition(!chapters.isEmpty || book.page.string.contains("empty bank"))
        if CommandLine.arguments.contains("--last-page") {
          book.page.scrollToEndOfDocument(nil)
        }
        print("Landing book", chapters.map { $0.title })
      } else if reading {
        view.key?("k")
        let book = chronicle!
        precondition(window.firstResponder === view)
        precondition(world.chronicleEntries.allSatisfy { book.page.string.contains($0.title) })
        if world.lastVisit != nil { precondition(book.page.string.contains("Reopened here")) }
      }
      if CommandLine.arguments.contains("--coasting") {
        for _ in 0..<72000 {
          world.tick(0.1)
          if world.liftedOars == 1 { break }
        }
        let note = world.projects.first(where: { $0.isBoathouse })!.mallards!
        precondition(world.liftedOars == 1)
        print(note.story)
        land.draw(world)
        let boat = land.root.childNode(withName: "skiff", recursively: true)!
        for name in ["port", "starboard"] {
          let pivot = boat.childNode(withName: name, recursively: false)!
          let blade = pivot.convertPosition(SCNVector3(name == "port" ? -1.18 : 1.18, 0, 0), to: nil)
          precondition(blade.y > 0.15)
        }
      }
      if CommandLine.arguments.contains("--mallards") {
        if CommandLine.arguments.contains("--dabble") {
          for _ in 0..<240 where world.mallard(0).dabble < 0.97 { world.tick(0.1) }
          precondition(world.mallard(0).dabble >= 0.97)
        }
        view.key?("5")
        land.draw(world)
        precondition(land.viewMode == .mallards && land.following == nil)
        precondition(abs(land.camera.position.y + land.reflection.eye.position.y + 0.46) < 0.001)
        for (i, duck) in land.ducks.enumerated() {
          let actual = duck.root.worldPosition
          let pose = world.mallard(i)
          precondition(hypot(actual.x - pose.point.x, actual.z - pose.point.z) < 0.001)
          print("Millpond duck", i, pose)
        }
        view.zoom?(log(1.5))
        land.draw(world)
        view.key?("5")
        land.draw(world)
        precondition(land.viewMode == .pond && land.navigation.zoom == 1)
        if !CommandLine.arguments.contains("--wide") { view.key?("5"); land.draw(world) }
      }
      let cinema = CommandLine.arguments.contains("--cinema")
      if cinema {
        view.key?("z")
        view.key?(" ")
        direct(16)
        precondition(director?.shot == .pond)
        view.key?(" ")
        view.zoom?(log(2))
        precondition(director == nil && land.navigation.zoom == 2)
        view.key?("z")
        view.drag?(0.01, 0)
        precondition(director == nil && land.navigation.x > 0)
        view.key?("z")
        view.key?("6")
        precondition(director == nil && land.viewMode == .bakery)
        view.key?("z")
        view.key?("u")
        precondition(director == nil && land.viewMode == .brook)
        view.key?("z")
        land.draw(world)
        for _ in 0..<180 {
          for _ in 0..<10 { world.tick(0.1) }
          direct(1)
          if director?.shot != .pond { break }
        }
        precondition(director!.shot != .pond)
        print("First cinematic detail", director!.shot, world.time)
        land.draw(world)
      }
      let timed = CommandLine.arguments.contains("--timed")
      var samples = [Double]()
      var updates = [Double]()
      if timed {
        last = ProcessInfo.processInfo.systemUptime
        Timer.scheduledTimer(withTimeInterval: 1 / 30, repeats: true) { [self] timer in
          let now = ProcessInfo.processInfo.systemUptime
          samples.append((now - last) * 1000)
          world.tick(min(now - last, 0.1))
          last = now
          land.draw(world)
          updates.append((ProcessInfo.processInfo.systemUptime - now) * 1000)
          if samples.count >= 180 { timer.invalidate() }
        }
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + (timed ? 7 : cinema ? 2.2 : 1)) { [self] in
        if timed {
          print(
            "Ticks", samples.count, "median interval", samples.sorted()[samples.count / 2],
            "p95 update ms", updates.sorted()[updates.count * 95 / 100], "reflections",
            land.reflection.displayed)
          if land.following == nil && land.viewMode == .pond {
            precondition(
              land.reflection.displayed < 35, "Stationary pond camera refreshing too frequently")
          }
          precondition(land.reflection.failed == 0 && land.reflection.displayed > 3)
        }
        updateSubtitle()
        if thanks || tip || (paintTalk && !reading && land.following != nil) { precondition(!subtitle.isHidden) }
        if cinema {
          precondition(!view.subviews.contains { $0 is NSImageView })
          precondition(land.following != nil || land.viewMode != .pond)
        }
        let scene = view.snapshot()
        var snapshot = scene
        let showSkiff = CommandLine.arguments.contains("--logbook")
        if land.viewMode == .skiff, !reading, !timed {
          let slot = world.projects.firstIndex { $0.isBoathouse }!
          let hull = land.sites[slot].childNode(withName: "skiff", recursively: false)!
          let point = view.projectPoint(hull.convertPosition(SCNVector3(0, 0.465, 1.34), to: nil))
          inspect(NSPoint(x: point.x, y: point.y))
          precondition(selectedSkiff && panel?.string.contains(world.projects[slot].bowMark!.story) == true)
          if let paint = world.projects[slot].commission?.savedPaint {
            precondition(panel?.string.contains(paint.label) == true)
          }
          if !showSkiff { togglePanel() }
        }
        if traceLoaf {
          let slot = world.bakery!.shelves.firstIndex { $0?.flour?.sower != nil && $0?.starter != nil }!
          let pixel = view.projectPoint(land.bakeShop.loafCentre(slot))
          inspect(NSPoint(x: pixel.x, y: pixel.y))
          precondition(selectedLoaf?.slot == slot && panel?.string.contains(selectedLoaf!.bread.label) == true)
          print("Traced loaf", selectedLoaf!.bread.label)
        }
        if netCard { inspectNet() }
        if hearthCard { inspectHearth() }
        if glassCard { inspectLoft() }
        if linenCard { inspectLinen() }
        let overlay: NSView? = (showSkiff || traceLoaf || glassCard || linenCard || hearthCard || netCard) ? scroll : (subtitle.isHidden ? nil : subtitle)
        if let book = reading ? (chronicle as NSView?) : overlay {
          book.layoutSubtreeIfNeeded()
          let rep = book.bitmapImageRepForCachingDisplay(in: book.bounds)!
          book.cacheDisplay(in: book.bounds, to: rep)
          let combined = NSImage(size: view.bounds.size)
          combined.lockFocus()
          scene.draw(in: view.bounds)
          rep.draw(in: book.frame, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
          combined.unlockFocus()
          snapshot = combined
          if reading { view.key?(landingBook ? "t" : "k") }
          precondition(chronicle == nil)
        }
        let frame = NSBitmapImageRep(data: snapshot.tiffRepresentation!)!
        // SceneKit can finish a frame with a magenta fallback after a Metal compile error.
        var failures = 0
        for y in stride(from: 0, to: frame.pixelsHigh, by: 12) {
          for x in stride(from: 0, to: frame.pixelsWide, by: 12) {
            if let c = frame.colorAt(x: x, y: y)?.usingColorSpace(.sRGB),
              c.redComponent > 0.94 && c.greenComponent < 0.32 && c.blueComponent > 0.94
            { failures += 1 }
          }
        }
        precondition(failures < 3, "Check the SceneKit log for shader failures")
        let data = frame.representation(using: .png, properties: [:])!
        try! data.write(to: URL(fileURLWithPath: ".build/pond.png"))
        if cinema {
          for _ in 0..<25 where director?.shot != .pond { direct(1) }
          precondition(director?.shot == .pond && land.viewMode == .pond && land.following == nil)
          view.key?("\u{1b}")
          precondition(director == nil)
        }
        if lights && world.winterLights.count == 5 && land.following == nil {
          for light in world.winterLights {
            let hook = land.winterBank.root.childNode(withName: light.maker, recursively: false)!
            let pane = hook.childNode(withName: "Winter glass", recursively: true)!
            let spot = view.projectPoint(pane.worldPosition)
            inspect(NSPoint(x: spot.x, y: spot.y))
            precondition(panel?.string.contains(light.story) == true, light.maker)
            togglePanel()
          }
          print("Read all five dedications")
        }
        if bench && land.viewMode == .bench {
          for name in ["Bench finial", "Bench crest"] {
            let knob = land.workshop.node.childNode(withName: name, recursively: true)!
            let point = view.projectPoint(knob.worldPosition)
            inspect(NSPoint(x: point.x, y: point.y))
            if selectedBench { break }
          }
          precondition(selectedBench && panel?.string.contains(world.benchGifts.last!.story) == true)
          print("Picked the bench and verified its dedication")
          togglePanel()
          if CommandLine.arguments.contains("--bench-talk") {
            let speaker = world.people.firstIndex { $0.name == "Alden" }!
            let face = view.projectPoint(land.rigs[speaker].head.worldPosition)
            inspect(NSPoint(x: face.x, y: face.y))
            precondition(selectedPerson == speaker && panel?.string.contains("hazel number") == true)
            togglePanel()
          }
          view.key?("n")
          land.draw(world)
          precondition(land.viewMode == .pond)
        }
        if lintel {
          let i = world.projects.firstIndex { $0.isBoathouse }!
          let sign = land.sites[i].childNode(withName: "Trout sign", recursively: false)!
          let point = view.projectPoint(sign.worldPosition)
          inspect(NSPoint(x: point.x, y: point.y))
          precondition(selectedSite == i && panel?.string.contains(world.projects[i].commission!.sign!.encounter.note) == true)
          print("Picked the carved trout and verified the sponsor's encounter.")
          togglePanel()
        }
        if fishing {
          if CommandLine.arguments.contains("--rise") {
            precondition(land.rigs.contains { !$0.rod.isHidden && $0.tackle.rise.w > 0.9 })
            print("Trout surfacing before the bite")
          }
          for prop in ["Pier lantern", "Fishing creel"] {
            let fixture = land.root.childNode(withName: prop, recursively: true)!
            let point = view.projectPoint(fixture.worldPosition)
            precondition(fixture.parent?.name == "Anglers pier" && !fixture.childNodes.isEmpty)
            if land.following == nil { precondition(view.bounds.contains(NSPoint(x: point.x, y: point.y))) }
          }
          // An angler or their raised cane can occlude the centre board.
          for x in [-4.0, -3.61, -4.37] {
            let point = view.projectPoint(SCNVector3(x, 0.133, 4.24))
            let pixel = NSPoint(x: point.x, y: point.y)
            guard view.bounds.contains(pixel) else { continue }
            inspect(pixel)
            if selectedPier { break }
          }
          precondition(selectedPier && panel?.string.contains(world.fishery!.history) == true)
          print("Picked fishing pier and checked ledger")
          togglePanel()
        }
        if harvestWheat && land.following == nil {
          let spot = view.projectPoint(land.wheel.worldPosition)
          inspect(NSPoint(x: spot.x, y: spot.y))
          precondition(selectedMill && panel?.string.contains(world.mill!.status) == true)
          print("Picked wheel")
          togglePanel()
        }
        if starter, let shop = world.bakery, land.following == nil {
          land.bakeShop.checkDisplay(shop, time: world.time)
          if traceLoaf, let (slot, original) = selectedLoaf {
            let snapshot = world
            for _ in 0..<30000 {
              world.tick(0.2)
              if world.bakery!.shelves[slot] != original && world.bakery!.shelves[slot] != nil { break }
            }
            updatePanel()
            precondition(world.bakery!.shelves[slot] != nil && world.bakery!.shelves[slot] != original)
            precondition(panel?.string.contains("· Served") == true && panel?.string.contains(original.label) == true)
            print("Kept the original story after serving and restocking")
            world = snapshot
          }
          let spot = view.projectPoint(
            land.bakeShop.shelf.convertPosition(SCNVector3(0.49, land.viewMode == .bakery ? 1.08 : 2.46, 1.47), to: nil))
          inspect(NSPoint(x: spot.x, y: spot.y))
          precondition(
            selectedBakery && panel?.string.contains("sourdough starter from day 1") == true)
          let fresh = shop.shelves.contains { ($0?.steam(at: world.time) ?? 0) > 0 }
          precondition(panel?.string.contains("Fresh from the oven") == fresh)
          print("Picked bakery", world.time, shop.ledger)
          if land.viewMode == .bakery {
            togglePanel()
            for i in shop.shelves.indices {
              guard let bread = shop.shelves[i] else { continue }
              let pixel = view.projectPoint(land.bakeShop.loafCentre(i))
              inspect(NSPoint(x: pixel.x, y: pixel.y))
              precondition(selectedLoaf?.slot == i && panel?.string.contains(bread.label) == true)
              togglePanel()
            }
            view.key?("6")
            precondition(land.viewMode == .pond)
          }
        }
        if !timed, CommandLine.arguments.contains("--chat") || CommandLine.arguments.contains("--swallow-talk") || CommandLine.arguments.contains("--request"),
          let i = land.following, let talk = world.conversation(with: world.people[i]) {
          land.checkExchange(talk, world: world, in: view)
        }
        if tip || thanks || CommandLine.arguments.contains("--chat"), let i = land.following,
          let chat = world.conversation(with: world.people[i])
        {
          selectedPerson = i
          togglePanel()
          precondition(panel?.string.contains(chat.line(at: world.time)) == true)
          print("Inspector", chat.speaker(at: world.time), chat.line(at: world.time))
          togglePanel()
        }
        if awaitFeast && land.following == nil && !timed {
          let spot = view.projectPoint(SCNVector3(Meadow.hive.x - 0.33, 0.44, Meadow.hive.z))
          inspect(NSPoint(x: spot.x, y: spot.y))
          precondition(selectedHive && panel?.string.contains("Bram collected honey") == true)
          print("Picked hive and verified the honey record.")
        }
        if pennants, !world.people.contains(where: { $0.pennantWork != nil }),
          let site = world.projects.firstIndex(where: { $0.isBoathouse }),
          let flags = world.projects[site].pennants
        {
          for flag in flags {
            let cloth = land.sites[site].childNode(withName: "Landing line", recursively: false)!
              .childNode(withName: flag.maker, recursively: false)!
            let projected = view.projectPoint(
              cloth.convertPosition(SCNVector3(0, -0.12, 0), to: nil))
            inspect(NSPoint(x: projected.x, y: projected.y))
            precondition(
              selectedPennant == flag.maker && panel?.string.contains(flag.story) == true)
            if let gift = world.projects[site].commission?.savedPaint {
              precondition(panel?.string.contains(gift.label) == true)
            }
            print("Picked pennant", flag.maker)
            togglePanel()
          }
        }
        if boat, let site = world.projects.first, site.pieces >= 14, land.following == nil {
          let pick = view.projectPoint(SCNVector3(site.site.x, 2.14, site.site.z + 1.13))
          inspect(NSPoint(x: pick.x, y: pick.y))
          precondition(selectedSite == 0 && panel?.string.contains(site.name) == true)
          print("Picked boathouse from rendered scene.")
          togglePanel()
          let person = land.actors[0].position
          let portrait = view.projectPoint(SCNVector3(person.x, person.y + 0.65, person.z))
          inspect(NSPoint(x: portrait.x, y: portrait.y))
          precondition(selectedPerson == 0 && panel?.string.hasPrefix(world.people[0].name) == true)
          print("Picked resident from rendered scene.")
        }
        if sighting {
          let note = world.brookNotes.last!
          precondition(!land.darters.blue.isHidden && world.darter(0).flight > 0.5)
          let point = view.projectPoint(land.darters.blue.worldPosition)
          precondition(view.bounds.contains(NSPoint(x: point.x, y: point.y)))
          selectedPerson = world.people.firstIndex { $0.name == note.observer }
          togglePanel()
          precondition(panel?.string.contains(note.story) == true)
          togglePanel()
        }
        if land.viewMode == .mill {
          view.key?("d")
          land.draw(world)
          precondition(land.viewMode == .pond && !land.foregroundBranches.isHidden)
          precondition(land.navigation.zoom == 1)
          print("Returned to the pond from the mill")
        }
        if upstream {
          view.key?("u")
          land.draw(world)
          precondition(land.viewMode == .pond && !land.foregroundBranches.isHidden)
          print("Returned to the pond from the brook")
        }
        NSApp.terminate(nil)
      }
      return
    }
    do { sounds = try Soundscape() }
    catch { NSLog("Could not start village sounds: %@", error.localizedDescription) }
    NSApp.activate(ignoringOtherApps: true)
    last = ProcessInfo.processInfo.systemUptime
    Timer.scheduledTimer(withTimeInterval: 1 / 30, repeats: true) { [self] _ in
      let now = ProcessInfo.processInfo.systemUptime
      let frameTime = min(0.25, now - last)
      var dt = frameTime * speed
      last = now
      while dt > 0 {
        let t = min(0.05, dt)
        world.tick(t)
        dt -= t
      }
      land.aspect = view.bounds.width / max(1, view.bounds.height)
      direct(frameTime)
      land.draw(world)
      updateSubtitle()
      let focus: Point?
      switch land.viewMode {
      case .pond: focus = land.following.map { world.people[$0].position }
      case .harvest: focus = Point(-0.84, 0.08)
      case .bakery: focus = Point(-0.88, -2.24)
      case .mill: focus = Point(Mill.x, Mill.z)
      case .brook: focus = Point(Ground.channel(-4.64), -4.64)
      case .bench: focus = World.benchPoint
      case .mallards: focus = world.mallard(0).point
      case .lilies: focus = LilyBed.beds[0].centre
      case .building: focus = land.buildingIndex(in: world).map { world.projects[$0].site }
      case .nest: focus = world.projects.first(where: { $0.isBoathouse })?.shelfPost
      case .skiff: focus = world.boatPose?.point ?? Point(8, 2.04)
      case .landing: focus = Point(8, 1)
      }
      sounds?.update(world, focus: focus, following: land.following, speed: speed,
                     volume: muted ? 0 : Float(soundLevel) / 100, dt: frameTime)
      if speed > 0 { consider() }
      if now - lastUpdate > 0.5 {
        updatePanel()
        lastUpdate = now
      }
      if now - saved > 15 {
        save()
        saved = now
      }
    }
  }
  func save() {
    guard let store else { return }
    do {
      try store.save(world)
      saveError = nil
    } catch {
      let message = error.localizedDescription
      guard saveError != message else { return }
      saveError = message
      speed = 0
      let alert = NSAlert(error: error)
      alert.messageText = "Millpond paused because the village couldn’t be saved"
      alert.informativeText = message
      alert.beginSheetModal(for: window)
    }
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    guard let store else { return .terminateNow }
    do { try store.save(world) } catch {
      let alert = NSAlert()
      alert.messageText = "Quit without saving the latest changes?"
      alert.informativeText = error.localizedDescription
      alert.addButton(withTitle: "Keep Open")
      alert.addButton(withTitle: "Quit Without Saving")
      if alert.runModal() == .alertFirstButtonReturn {
        window.makeKeyAndOrderFront(nil)
        return .terminateCancel
      }
    }
    return .terminateNow
  }
}
if CommandLine.arguments.contains("--think"), #available(macOS 26.0, *) {
  Task {
    var w = World(seed: 12)
    do {
      var landing = World(seed: 1)
      landing.give("blue pigment")
      for _ in 0..<48000 {
        landing.tick(0.1)
        if landing.glassRequest != nil { break }
      }
      guard let request = landing.glassRequest,
        let artist = landing.people.first(where: { $0.name == request.artist }),
        let pattern = try await designGlass(request, artist: artist),
        landing.chooseGlass(request, pattern: pattern, fromModel: true)
      else { exit(16) }
      for _ in 0..<18000 {
        landing.tick(0.1)
        if landing.projects.last?.glassStory != nil { break }
      }
      guard let story = landing.projects.last?.glassStory, landing.projects.last?.loftGlass?.fromModel == true,
        landing.landingStory.contains(where: { $0.text == story }) else { exit(17) }
      print("On-device glazing", pattern, story)
      for p in [nil, w.people.first] {
        guard let result = try await deliberate(w, person: p) else { exit(2) }
        print(result)
        if p == nil {
          w.proposal = result.action
          w.proposedDesign = result.design
        } else {
          w.people[0].plan = result.action
          w.tick(0.05)
          precondition(w.people[0].activity == result.action)
        }
      }
      for _ in 0..<6000 { w.tick(0.1) }
      guard let site = w.projects.first, let design = site.design, site.completed != nil else {
        exit(3)
      }
      let scene = Landscape(plantingSeed: w.landscapeSeed)
      scene.draw(w)
      precondition(
        scene.sites[0].childNode(withName: design.eaves.rawValue, recursively: false) != nil)
      precondition(site.roof == design.tint)
      if !site.isBoathouse {
        precondition(design.door != nil && site.frontPlan?.door == design.door)
        precondition(design.chimney != nil && site.hearth?.inherited == false)
        precondition(scene.hearthSmoke[0]?.wisps.count == (site.hearth?.style == .twin ? 2 : 1))
      }
      print("Verified scene graph for", site.name, design.eaves.rawValue, site.width)
      for _ in 0..<48000 {
        w.tick(0.2)
        if !w.harvestAgenda.isEmpty { break }
      }
      guard !w.harvestAgenda.isEmpty, let meal = try await deliberate(w, person: nil) else {
        exit(4)
      }
      w.chooseOccasion(meal.action)
      precondition(w.orchard?.choice == meal.action)
      print("Council harvest choice", meal.action)
      for _ in 0..<58000 {
        if w.petition != nil { break }
        w.tick(0.2)
      }
      guard let request = w.petition,
        let architect = w.people.first(where: { $0.name == request.author }),
        let selection = try await deliberate(w, person: architect), let design = selection.design,
        let room = Room(rawValue: selection.action),
        w.accept(request, room: room, design: design, fromModel: true)
      else { exit(5) }
      for _ in 0..<4000 { w.tick(0.2) }
      scene.draw(w)
      let index = w.projects.firstIndex { $0.name == request.site }!
      precondition(
        w.projects[index].addition?.finished != nil
          && scene.sites[index].childNode(withName: room.rawValue, recursively: false) != nil)
      print("Verified", architect.name, room.rawValue, design.tint)
      var outing = World(seed: 1)
      outing.give("blue pigment")
      for _ in 0..<150000 {
        outing.tick(0.1)
        if outing.crossing?.invited != nil && outing.crossing?.accepted == nil
          && outing.petition == nil
        {
          break
        }
      }
      guard let guest = outing.people.first(where: { outing.acceptanceAction($0) != nil }),
        let reply = try await deliberate(outing, person: guest),
        outing.options(for: guest).contains(reply.action)
      else { exit(6) }
      print("Invitation for", guest.name, "· model chose", reply.action)
      for _ in 0..<60000 {
        if outing.projects.contains(where: { $0.hullMemory != nil }) { break }
        outing.tick(0.1)
      }
      guard let witness = outing.people.first(where: { outing.hullMemory(for: $0) != nil }),
        let thought = try await deliberate(outing, person: witness),
        outing.options(for: witness).contains(thought.action) else { exit(11) }
      print("After remembering the hull paint", witness.name, "chose", thought.action)
      var brook = World(seed: 2)
      brook.give("blue pigment")
      var heard = false
      for _ in 0..<64000 {
        brook.tick(0.2)
        guard let walker = brook.people.first(where: {
          $0.life?.brookTip?.year == brook.year && $0.name != brook.petition?.author
            && brook.options(for: $0).contains(World.brookAction)
        }), let tip = walker.life?.brookTip else { continue }
        guard brook.brookContext(walker)?.contains(tip.observer) == true,
          let thought = try await deliberate(brook, person: walker),
          brook.options(for: walker).contains(thought.action) else { exit(9) }
        print("After a tip from", tip.observer, walker.name, "chose", thought.action)
        heard = true
        break
      }
      guard heard else { exit(10) }
      var pier = World(seed: 2)
      for _ in 0..<6000 {
        pier.tick(0.1)
        if pier.fishery?.swallows?.last?.listener != nil { break }
      }
      guard let listener = pier.people.first(where: { pier.swallowContext($0) != nil }),
        pier.options(for: listener).contains("fishing"),
        let thought = try await deliberate(pier, person: listener),
        pier.options(for: listener).contains(thought.action) else { exit(13) }
      print("After hearing about the swallow", listener.name, "chose", thought.action)
      var snowy = World(seed: 2)
      snowy.give("blue pigment")
      for _ in 0..<74000 {
        snowy.tick(0.2)
        if !snowy.lightAgenda.isEmpty { break }
      }
      guard !snowy.lightAgenda.isEmpty, let theme = try await deliberate(snowy, person: nil),
        snowy.lightAgenda.contains(theme.action), theme.design == nil else { exit(7) }
      snowy.chooseLights(theme.action)
      guard let artisan = snowy.people.first(where: {
        $0.name != snowy.petition?.author && snowy.lampAction($0) != nil
      }), let response = try await deliberate(snowy, person: artisan),
        snowy.options(for: artisan).contains(response.action) else { exit(8) }
      print("Winter council", theme.action, "·", artisan.name, "chose", response.action)
      exit(0)
    } catch {
      print(error)
      exit(1)
    }
  }
  dispatchMain()
}
if CommandLine.arguments.contains("--check-output") {
  let mix = try Soundscape()
  mix.update(World(seed: 1), focus: nil, following: nil, speed: 1, volume: 0, dt: 1/30)
  withExtendedLifetime(mix) { Thread.sleep(forTimeInterval: 0.25) }
  print("Started audio output at zero gain")
  exit(0)
}
if CommandLine.arguments.contains("--soundcheck") {
  try Soundscape.check()
  exit(0)
}
let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
