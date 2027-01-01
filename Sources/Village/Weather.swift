import Foundation

public struct Weather {
  public let drizzle, snowfall, frost, russet: Double
  public var description: String {
    if snowfall > 0.12 { return "Snowfall" }
    if drizzle > 0.12 { return "Passing rain" }
    if frost > 0.5 { return "Frost" }
    return "Clear"
  }
}

extension World {
  public var weather: Weather {
    func ease(_ x: Double) -> Double {
      let a = max(0, min(1, x))
      return a * a * (3 - 2 * a)
    }
    let clock = time.truncatingRemainder(dividingBy: 4800)
    let frost = ease((clock - 3600) / 154) * (1 - ease((clock - 4580) / 220))
    let russet = ease((clock - 2130) / 310) * (1 - ease((clock - 3450) / 334))
    let slot = Int(time / 300)
    let local = time.truncatingRemainder(dividingBy: 300)
    let luck = Double((slot * 37 + 13) % 97) / 97
    var rain = 0.0
    var snow = 0.0
    if season == .winter {
      snow = ease(local / 30) * ease((300 - local) / 36) * (0.5 + luck * 0.5)
    } else if luck < 0.41 && slot > 0 {
      rain = ease((local - 45) / 20) * ease((190 + luck * 115 - local) / 32) * (0.40 + luck)
    }
    return Weather(drizzle: rain, snowfall: snow, frost: frost, russet: russet)
  }
}
