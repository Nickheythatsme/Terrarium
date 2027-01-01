import AppKit
import SceneKit
import Village

let preview = CommandLine.arguments.contains("--preview")
let saveURL = URL.applicationSupportDirectory.appending(path: "Terrarium/village.json")
final class PondView: SCNView {
  var key: ((String) -> Void)?
  override func keyDown(with event: NSEvent) { key?(event.charactersIgnoringModifiers ?? "") }
}
final class App: NSObject, NSApplicationDelegate {
  let land = Landscape()
  let view = PondView(frame: NSRect(x: 0, y: 0, width: 1152, height: 648))
  var window: NSWindow!
  var world = preview ? World(seed: 403) : World()
  var speed = 1.0
  var last = ProcessInfo.processInfo.systemUptime
  var saved = 0.0
  var thinking = false
  var nextThought = 0.0
  var turn = 0
  var modelStatus = "Routine decisions"
  var panel: NSTextView?
  var lastUpdate = 0.0
  func togglePanel() {
    if let panel {
      panel.removeFromSuperview()
      self.panel = nil
      return
    }
    let text = NSTextView(frame: NSRect(x: 18, y: 18, width: 358, height: view.bounds.height - 64))
    text.autoresizingMask = [.height]
    text.isEditable = false
    text.isSelectable = false
    text.textContainerInset = NSSize(width: 16, height: 12)
    text.backgroundColor = NSColor.black.withAlphaComponent(0.78)
    text.textColor = .white
    text.font = NSFont.systemFont(ofSize: 14)
    text.wantsLayer = true
    text.layer?.cornerRadius = 14
    view.addSubview(text)
    self.panel = text
    updatePanel()
  }
  func updatePanel() {
    guard let panel else { return }
    let residents = world.people.map { p in
      "\(p.name)  ·  \(p.activity)\n\(p.job.capitalized)  /  loves \(p.love)"
    }
    let sites = world.projects.map { "\($0.name)  ·  \($0.pieces)/16\n\($0.story)" }
    panel.string =
      (["MILLPOND     Day \(world.day)    ×\(Int(speed))\n\(modelStatus)"] + residents
      + sites.suffix(1) + Array(world.journal.suffix(2)) + [
        "I  Close    F  Speed    Space  Pause\nA  Seeds    B  Pigment    S  Suggest a cottage"
      ]).joined(separator: "\n\n")
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    if !preview, let data = try? Data(contentsOf: saveURL) {
      do { world = try JSONDecoder().decode(World.self, from: data) } catch {
        NSAlert(error: error).runModal()
        exit(1)
      }
    }
    view.scene = land.scene
    view.pointOfView = land.camera
    view.antialiasingMode = .multisampling4X
    view.preferredFramesPerSecond = 30
    view.isPlaying = true
    view.key = { [weak self] key in
      guard let self else { return }
      switch key {
      case " ": speed = speed == 0 ? 1 : 0
      case "f": speed = speed == 1 ? 12 : 1
      case "b": world.give("blue pigment")
      case "a": world.give("apple seeds")
      case "i": togglePanel()
      case "s":
        world.proposal = "Orchard Cottage"
        world.log("You suggested an orchard cottage.")
      case "q": NSApp.terminate(nil)
      default: break
      }
    }
    window = NSWindow(
      contentRect: view.frame,
      styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
      backing: .buffered, defer: false)
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    window.contentView = view
    window.center()
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(view)
    if preview {
      for _ in 0..<2000 { world.tick(0.1) }
      land.draw(world)
      DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [self] in
        let data = NSBitmapImageRep(data: view.snapshot().tiffRepresentation!)!.representation(
          using: .png, properties: [:])!
        try! data.write(to: URL(fileURLWithPath: ".build/pond.png"))
        NSApp.terminate(nil)
      }
      return
    }
    NSApp.activate(ignoringOtherApps: true)
    last = ProcessInfo.processInfo.systemUptime
    Timer.scheduledTimer(withTimeInterval: 1 / 30, repeats: true) { [self] _ in
      let now = ProcessInfo.processInfo.systemUptime
      var dt = min(0.25, now - last) * speed
      last = now
      while dt > 0 {
        let t = min(0.05, dt)
        world.tick(t)
        dt -= t
      }
      land.draw(world)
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
    guard !preview else { return }
    do {
      try FileManager.default.createDirectory(
        at: saveURL.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(world).write(to: saveURL, options: .atomic)
    } catch { NSLog("Save failed: %@", error.localizedDescription) }
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  func applicationWillTerminate(_ notification: Notification) { save() }
}
if CommandLine.arguments.contains("--think"), #available(macOS 26.0, *) {
  Task {
    let w = World(seed: 12)
    do {
      for p in [nil, w.people.first] {
        guard let result = try await deliberate(w, person: p) else { exit(2) }
        print(result)
      }
      exit(0)
    } catch {
      print(error)
      exit(1)
    }
  }
  dispatchMain()
}
let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
