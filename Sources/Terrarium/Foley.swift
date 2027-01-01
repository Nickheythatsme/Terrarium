import Foundation

/// Render a short mono sound once for the sample bank, never on the audio thread.
/// All times below are seconds. Randomness is independent of the village's seed.
enum Foley {
  static func samples(_ cue: SoundCue, variant: Int) -> [Float] {
    var take = Take(cue, variant)
    switch cue {
    case .wood:
      take.knock(0, 1, timber: true)
      take.dust(0.02, 0.12, 14, 0.062)
    case .stone:
      take.knock(0, 1, timber: false)
      let rebound = take.random(0.041, 0.085)
      take.knock(rebound, 0.24, timber: false)
      take.dust(0.006, 0.18, 23, 0.12)
    case .step, .board:
      // Heel, rolling pressure, then the toe scuff. The pier flexes underfoot.
      let toe = take.random(0.055, 0.091)
      take.grain(0, 0.005, 0.042, 76, 510, 0.87)
      take.grain(toe, 0.011, 0.03, 140, 990, 0.36)
      if cue == .board {
        take.mode(0, 129, 0.058, 0.39)
        take.mode(0.002, 308, 0.033, 0.28)
        take.mode(0.004, 777, 0.019, 0.17)
        take.mode(toe, 183, 0.036, 0.17)
        take.grain(0, 0.001, 0.009, 670, 4150, 0.49)
      } else {
        take.grain(0.008, 0.012, 0.048, 430, 2750, 0.24)
        take.dust(0.003, toe + 0.071, 48, 0.12)
      }
    case .cast:
      // The moving rod displaces air, followed by line running through the eyes.
      take.grain(0, 0.064, 0.043, 120, 790, 0.88)
      take.grain(0.033, 0.041, 0.047, 690, 2580, 0.47)
      take.grain(0.077, 0.023, 0.089, 1440, 4800, 0.18)
      take.dust(0.072, 0.078, 10, 0.043)
    case .splash:
      take.grain(0, 0.003, 0.06, 68, 640, 1.13)
      take.grain(0.007, 0.015, 0.073, 570, 4150, 0.61)
      take.grain(0.065, 0.046, 0.104, 255, 2420, 0.41)
      take.bubbles(0, 0.52, 78)
    case .oar:
      take.mode(0, 201, 0.038, 0.23)
      take.mode(0, 637, 0.016, 0.121)
      take.grain(0.019, 0.049, 0.14, 68, 478, 1.09)
      take.grain(0.057, 0.078, 0.11, 285, 1750, 0.48)
      take.grain(0.241, 0.064, 0.095, 810, 3600, 0.27)
      take.bubbles(0.033, 0.26, 29)
      take.bubbles(0.315, 0.42, 42)
    case .creak:
      // Stick-slip friction in a loaded wooden bearing. Uneven impulses
      // excite the same body while the load rises and falls.
      let duration = take.random(0.38, 0.76)
      take.grain(0, duration * 0.23, duration * 0.24, 100, 940, 0.27)
      var t = 0.0
      while t < duration {
        let load = sin(.pi * t / duration)
        let force = take.random(0.18, 0.57) * load
        take.mode(t, 168, 0.019, force)
        take.mode(t, 393 + 51 * load, 0.013, force * 0.49)
        take.grain(t, 0.0007, 0.003, 316, 2280, force * 0.63)
        t += take.random(0.009, 0.029) / (0.57 + load)
      }
    case .rustle, .gift:
      // Paper and dry leaves share a texture, but a parcel has a soft landing.
      let parcel = cue == .gift
      let span = parcel ? 0.4 : take.random(0.22, 0.49)
      for _ in 0..<26 {
        let onset = take.random(0, span)
        let body = take.random(410, 1540)
        let force = take.random(0.052, 0.21) * sin(.pi * onset / span)
        take.grain(onset, 0.007, 0.024, body, body * 3.4, force)
      }
      take.dust(0.017, span, 44, 0.064)
      if parcel {
        take.grain(0.112, 0.008, 0.054, 74, 607, 0.75)
        take.mode(0.112, 147, 0.029, 0.31)
        take.mode(0.113, 329, 0.018, 0.18)
        take.grain(0.114, 0.003, 0.016, 343, 2570, 0.4)
      }
    }
    return take.finish()
  }

  private struct Take {
    static let rate = 24000.0
    var state: UInt64
    var scale = 1.0
    var data: [Float] = []

    init(_ cue: SoundCue, _ variant: Int) {
      state = UInt64(truncatingIfNeeded: variant)
      for byte in cue.rawValue.utf8 { state = (state ^ UInt64(byte)) &* 1_099_511_628_211 }
      scale = random(0.88, 1.13)
    }

    mutating func random(_ lo: Double, _ hi: Double) -> Double {
      state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return lo + Double(state >> 32) * ((hi - lo) / 4294967296.0)
    }

    mutating func frames(_ start: Double, _ duration: Double) -> Range<Int> {
      let first = Int(start * Self.rate)
      let end = first + Int(duration * Self.rate)
      if data.count < end { data.append(contentsOf: repeatElement(0, count: end - data.count)) }
      return first..<end
    }

    /// A damped vibration with a slight pitch spread between impacts.
    mutating func mode(_ start: Double, _ hz: Double, _ decay: Double, _ level: Double) {
      let omega = 2 * Double.pi * hz * scale * random(0.966, 1.034) / Self.rate
      let fall = exp(-1 / (decay * Self.rate))
      let a = 2 * cos(omega) * fall
      let b = fall * fall
      var y = 0.0
      var prev = -sin(omega) * level
      for i in frames(start, decay * 7) {
        data[i] += Float(y)
        let next = a * y - b * prev
        prev = y
        y = next
      }
    }

    /// A burst of band-limited noise with a rounded attack and exponential tail.
    mutating func grain(
      _ start: Double, _ attack: Double, _ decay: Double, _ low: Double,
      _ high: Double, _ level: Double
    ) {
      let slow = 1 - exp(-2 * .pi * low * scale / Self.rate)
      let fast = 1 - exp(-2 * .pi * high * scale / Self.rate)
      let fall = exp(-1 / (decay * Self.rate))
      let rise = 1 / (attack * Self.rate)
      var broad = 0.0
      var base = 0.0
      var gain = 0.0
      var tail = level
      for i in frames(start, attack + decay * 6.5) {
        let white = random(-1, 1)
        broad += fast * (white - broad)
        base += slow * (white - base)
        data[i] += Float((broad - base) * gain * tail)
        if gain < 1 { gain = min(1, gain + rise) } else { tail *= fall }
      }
    }

    mutating func knock(_ start: Double, _ level: Double, timber: Bool) {
      grain(start, 0.001, 0.01, 491, 4350, level)
      grain(start, 0.002, 0.052, 80, 540, level * 0.68)
      let modes = timber ? [176, 412, 943, 1538, 2531] : [311, 709, 1355, 2217, 3759]
      for (i, hz) in modes.enumerated() {
        let m = 1.0 + Double(i) * 0.62
        mode(start, Double(hz), (timber ? 0.049 : 0.064) / m, level * (timber ? 0.42 : 0.28) / m)
      }
    }

    mutating func dust(_ start: Double, _ duration: Double, _ count: Int, _ level: Double) {
      for _ in 0..<count {
        let t = random(0, 1)
        let amount = random(0.2, 1) * level * (1 - t * 0.86)
        let tail = random(0.001, 0.008)
        grain(start + t * duration, 0.0003, tail, 964, 5320, amount)
      }
    }

    mutating func bubbles(_ start: Double, _ duration: Double, _ count: Int) {
      for _ in 0..<count {
        let t = random(0, 1)
        let size = random(0, 1)
        let omega = 2 * Double.pi * (300 + 2560 * size * size) * scale / Self.rate
        let decay = random(0.009, 0.024) / (1 + size)
        let fall = exp(-1 / (decay * Self.rate))
        var amplitude = random(0.029, 0.139) * (1 - t * 0.83)
        var phase = 0.0
        for i in frames(start + duration * t * t, 6 * decay) {
          data[i] += Float(sin(phase) * amplitude)
          phase += omega * (1 + phase * 0.0011)
          amplitude *= fall
        }
      }
    }

    func finish() -> [Float] {
      let peak = data.reduce(Float(0.00001)) { max($0, abs($1)) }
      let gain: Float = 0.65 / peak
      var output = data
      for i in output.indices {
        let edge = min(Float(i) / 12, Float(output.count - i - 1) / 192)
        output[i] *= gain * min(1, edge)
      }
      return output
    }
  }
}
