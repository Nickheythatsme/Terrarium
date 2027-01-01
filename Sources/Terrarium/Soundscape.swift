import AVFoundation
import Village

/// The renderer only supplies a listener position. Audio never changes a save or the village RNG.
final class Soundscape {
  private let engine = AVAudioEngine()
  private let stereo = AVAudioFormat(standardFormatWithSampleRate: 24000, channels: 2)!
  private let mono = AVAudioFormat(standardFormatWithSampleRate: 24000, channels: 1)!
  private var tracker = SoundTracker()
  private var beds: [String: AVAudioPlayerNode] = [:]
  private var samples: [SoundCue: [AVAudioPCMBuffer]] = [:]
  private var voices = [AVAudioPlayerNode]()
  private var busy = [Double]()
  private var variation = [SoundCue: Int]()
  private var elapsed = 0.0
  private var master: Float = 0
  private var listener = Point(0, 0)
  private var close = false
  private var observer: NSObjectProtocol?
  private var restart = false
  private(set) var counts = [SoundCue: Int]()
  private var giftPending = false
  func parcel() { giftPending = true }

  init(offline: Bool = false) throws {
    if !offline {
      let output = engine.outputNode.outputFormat(forBus: 0)
      guard output.sampleRate > 0, output.channelCount > 0 else {
        throw CocoaError(.featureUnsupported)
      }
    }
    let mixer = engine.mainMixerNode
    if offline {
      try engine.enableManualRenderingMode(.offline, format: stereo, maximumFrameCount: 1024)
    }
    func player(_ format: AVAudioFormat) -> AVAudioPlayerNode {
      let node = AVAudioPlayerNode()
      engine.attach(node)
      engine.connect(node, to: mixer, format: format)
      node.volume = 0
      return node
    }
    // Packaged app resources live under Contents/Resources. SwiftPM places
    // them in a separate bundle when running the executable from source.
    let assets = Bundle.main.bundleURL.pathExtension == "app" ? Bundle.main : Bundle.module
    func read(_ key: String, _ ext: String, _ format: AVAudioFormat) throws -> AVAudioPCMBuffer {
      guard let url = assets.url(forResource: key, withExtension: ext, subdirectory: "Sounds")
      else { throw CocoaError(.fileNoSuchFile) }
      let file = try AVAudioFile(forReading: url)
      guard file.processingFormat == format, file.length > 0,
        let audio = AVAudioPCMBuffer(
          pcmFormat: format, frameCapacity: AVAudioFrameCount(file.length))
      else { throw CocoaError(.fileReadCorruptFile) }
      try file.read(into: audio)
      return audio
    }
    for key in ["millwater", "leaves", "rain", "dusk", "birds"] {
      let audio = try read(key, "m4a", stereo)
      let bed = player(stereo)
      bed.scheduleBuffer(audio, at: nil, options: .loops)
      beds[key] = bed
    }
    var water = [[Float]]()
    for key in ["Paddle1", "Paddle2", "Drop1", "Drop2", "Drop3"] {
      let take = try read(key, "wav", mono)
      let data = UnsafeBufferPointer(start: take.floatChannelData![0], count: Int(take.frameLength))
      let gain = 0.57 / data.reduce(Float(0.0001)) { max($0, abs($1)) }
      water.append(data.map { $0 * gain })
    }
    for cue in SoundCue.allCases {
      samples[cue] = (0..<5).map { i in
        var wave = Foley.samples(cue, variant: i)
        if cue == .oar || cue == .splash {
          let recorded = water[cue == .oar ? [0, 1, 3, 0, 1][i] : [2, 4, 3, 2, 3][i]]
          let texture: Float = cue == .oar ? 0.15 : 0.25
          wave = wave.map { $0 * texture }
          if wave.count < recorded.count {
            wave += Array(repeating: 0, count: recorded.count - wave.count)
          }
          for j in recorded.indices { wave[j] += recorded[j] }
        }
        let size = AVAudioFrameCount(wave.count)
        let buffer = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: size)!
        buffer.frameLength = size
        buffer.floatChannelData![0].update(from: wave, count: wave.count)
        return buffer
      }
    }
    for _ in 0..<12 {
      voices.append(player(mono))
      busy.append(0)
    }
    mixer.outputVolume = 0
    engine.prepare()
    try engine.start()
    for bed in beds.values { bed.play() }
    if !offline {
      observer = NotificationCenter.default.addObserver(
        forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
      ) { [weak self] _ in self?.restart = true }
    }
  }

  deinit {
    if let observer { NotificationCenter.default.removeObserver(observer) }
    engine.stop()
  }

  private func play(_ event: SoundEvent) {
    guard let bank = samples[event.cue], let i = busy.firstIndex(where: { $0 <= elapsed }) else {
      return
    }
    let take = variation[event.cue, default: 0]
    variation[event.cue] = (take + 1) % bank.count
    let clip = bank[take]
    let player = voices[i]
    player.stop()
    let distance = listener.distance(event.point)
    let falloff = close ? 1 / (1 + 0.24 * distance) : 0.70 / (1 + 0.035 * distance)
    let x = (event.point.x - listener.x) / (close ? 3.7 : 10.5)
    player.pan = Float(max(-0.86, min(0.86, x)))
    player.volume = event.gain * Float(falloff) * (event.cue == .creak ? 0.42 : 0.59)
    player.scheduleBuffer(clip)
    player.play()
    busy[i] = elapsed + Double(clip.frameLength) / mono.sampleRate + 0.05
    counts[event.cue, default: 0] += 1
  }

  func update(
    _ world: World, focus: Point?, following: Int?, speed: Double, volume: Float,
    dt: Double
  ) {
    let step = min(0.25, max(0, dt))
    elapsed += step
    if restart {
      restart = false
      do {
        if !engine.isRunning { try engine.start() }
        for bed in beds.values where !bed.isPlaying { bed.play() }
      } catch { NSLog("Audio output unavailable: %@", error.localizedDescription) }
    }
    let target: Float = speed > 0 ? volume : 0
    master += (target - master) * Float(1 - exp(-step * (target > master ? 4 : 17)))
    if master < 0.0001 { master = 0 }
    engine.mainMixerNode.outputVolume = master
    close = focus != nil
    listener = focus ?? Point(0, 0)
    let sky = world.weather
    let day = min(1, max(0, 0.36 - 0.65 * sin(world.time * .pi / 600)))
    let mild = (1 - sky.frost) * (1 - min(1, sky.drizzle * 1.5))
    let mill = Point(Mill.x, Mill.z)
    let falls = Point(Ground.channel(-4.64), -4.64)
    let river = close && listener.distance(falls) < listener.distance(mill) ? falls : mill
    let distance = listener.distance(river)
    let sluice = river == mill ? Mill.lift(world) : 0
    let flow = 0.085 * sluice + (close ? 0.25 + 0.66 / (1 + 0.21 * distance) : 0.57)
    let swell = 0.5 + 0.26 * sin(elapsed * 0.29) + 0.23 * sin(elapsed * 0.077)
    func mix(_ key: String, _ gain: Double, _ pan: Double = 0) {
      guard let bed = beds[key] else { return }
      let ease = Float(1 - exp(-1.9 * step))
      bed.volume += (Float(gain) - bed.volume) * ease
      bed.pan += (Float(pan) - bed.pan) * ease
    }
    mix(
      "millwater", flow * (1 - 0.38 * sky.frost), max(-0.62, min(0.62, (river.x - listener.x) / 15))
    )
    mix("leaves", (0.22 + 0.24 * swell) * (1 - 0.42 * sky.frost))
    mix("rain", min(0.93, 1.35 * sky.drizzle))
    mix("birds", (0.06 + 0.48 * day) * mild * (0.73 + 0.27 * swell), 0.28)
    mix("dusk", 0.42 * (1 - day) * mild, 0.19)
    let cues = tracker.events(world, following: following, speed: speed)
    defer { giftPending = false }
    guard target > 0, engine.isRunning else { return }
    if giftPending { play(SoundEvent(cue: .gift, point: listener, gain: 0.35)) }
    for event in cues { play(event) }
  }
}

extension Soundscape {
  /// Replay real moments from one town at 1×, using the live mixer without opening an audio device.
  static func check() throws {
    var accelerated = SoundTracker()
    var fast = World(seed: 42)
    var lastFrame = -100
    var observed = Set<SoundCue>()
    var regular = SoundTracker()
    for frame in 0..<4000 {
      for _ in 0..<8 {
        fast.tick(0.05)
        for cue in regular.events(fast, following: 0, speed: 1) { observed.insert(cue.cue) }
      }
      let events = accelerated.events(fast, following: nil, speed: 12)
      precondition(events.count <= 1)
      if !events.isEmpty {
        precondition(frame - lastFrame >= 25)
        lastFrame = frame
      }
    }
    precondition(lastFrame > 0 && observed.contains(.wood) && observed.contains(.step))
    precondition(accelerated.events(fast, following: 0, speed: 0).isEmpty)
    print("Checked fast-forward and pause. Events", observed.map(\.rawValue).sorted())
    let mix = try Soundscape(offline: true)
    let url = URL(fileURLWithPath: ".build/Soundwalk.wav")
    var settings = mix.stereo.settings
    settings[AVLinearPCMIsNonInterleaved] = false
    let file = try AVAudioFile(forWriting: url, settings: settings)
    let buffer = AVAudioPCMBuffer(pcmFormat: mix.stereo, frameCapacity: 800)!
    var town = World(seed: 403)
    town.proposal = "Reed Boathouse"
    var maximum: Float = 0
    var silent: Float = 0
    var seconds = 0
    func seek(_ predicate: (World) -> Bool) {
      for _ in 0..<120000 {
        if predicate(town) { return }
        town.tick(0.05)
      }
      preconditionFailure("No matching sound scene")
    }
    func hear(
      _ duration: Int, _ name: String, follow: Int? = nil,
      focus: Point? = nil, paused: Bool = false
    ) throws {
      print(seconds, name, "day", town.day, town.weather.description, town.time)
      let dt = 1.0 / 30
      var energy = 0.0
      for index in 0..<(30 * duration) {
        if !paused { town.tick(dt) }
        mix.update(
          town, focus: follow.map { town.people[$0].position } ?? focus,
          following: follow, speed: paused ? 0 : 1, volume: 0.7, dt: dt)
        guard try mix.engine.renderOffline(800, to: buffer) == .success else {
          throw CocoaError(.fileWriteUnknown)
        }
        for channel in 0...1 {
          let data = buffer.floatChannelData![channel]
          for frame in 0..<Int(buffer.frameLength) {
            let amplitude = abs(data[frame])
            precondition(amplitude.isFinite)
            maximum = max(maximum, amplitude)
            if paused && index >= 25 { silent = max(silent, amplitude) }
            energy += Double(amplitude * amplitude)
          }
        }
        try file.write(from: buffer)
      }
      precondition(paused || energy > 0.001)
      seconds += duration
    }
    try hear(7, "The mill", focus: Point(-6, 2))
    mix.parcel()
    town.give("blue pigment")
    try hear(6, "Walking", follow: 0)
    seek { $0.projects.first?.installation?.slot == 3 }
    try hear(8, "Raising the arcade", focus: town.projects[0].site)
    seek { w in w.people.contains { $0.cast?.fish != nil && $0.cast!.phase(at: w.time) < 0.02 } }
    let angler = town.people.firstIndex { $0.cast?.fish != nil }!
    try hear(Int(ceil(town.people[angler].wait)) + 1, "Fishing", follow: angler)
    seek { $0.boatPose?.rowing == true && $0.boatPose!.point.z > 3.5 }
    try hear(9, "Oars", focus: Point(6, 4))
    seek { $0.weather.drizzle > 0.5 }
    try hear(8, "Rain")
    try hear(1, "Pause", paused: true)
    print("Peak", maximum, "paused", silent, mix.counts)
    precondition(maximum < 0.98 && silent < 0.00001)
    for cue in [SoundCue.wood, .splash, .oar, .creak, .gift] {
      precondition(mix.counts[cue, default: 0] > 0)
    }
  }
}
