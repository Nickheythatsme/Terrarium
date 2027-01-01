import Foundation
import Village

func testLinen() throws {
  func reopen(_ town: World) throws -> World {
    var copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
    copy.resumeVisit()
    return copy
  }

  var town = World(seed: 1)
  for _ in 0..<48000 {
    town.tick(0.2)
    if town.grownTown && town.orchard != nil && town.orchard?.feast == nil { break }
  }
  precondition(town.grownTown && town.orchard != nil && town.orchard?.feast == nil)
  // A pre-tracking save has a count but no serials. Its oldest parcel
  // must never be identified as the new gift or consume it on reload.
  var legacy = town
  legacy.orchard!.pigmentParcels = 1
  legacy = try reopen(legacy)
  legacy.give("blue pigment")
  for _ in 0..<48000 {
    legacy.tick(0.2)
    if legacy.orchard?.feast != nil { break }
  }
  precondition(legacy.orchard?.feast?.blue == true && legacy.orchard?.feast?.cloth == nil)
  precondition(legacy.orchard?.dyes?.first?.serial == 1 && legacy.orchard?.pigmentParcels == 1)

  town.give("blue pigment")
  town.give("blue pigment")
  town = try reopen(town)
  let dyes = town.orchard!.dyes!
  precondition(dyes.map(\.serial) == [1, 2] && town.orchard!.pigmentParcels == 2)
  precondition(town.waitingParcels.isEmpty)

  // The council cannot repeat the previous occasion. Even if the third
  // gathering uses plain linen, the fourth must return to one of the first two.
  var originals = [String: HarvestCloth]()
  var firstSeat: Double?
  var opened: Double?
  for _ in 0..<144000 {
    town.tick(0.2)
    guard let meal = town.orchard?.feast else { continue }
    if opened != meal.start {
      opened = meal.start
      firstSeat = nil
      if let prior = originals[meal.occasion] {
        town = try reopen(town)
        let returned = town.orchard!.feast!.cloth!
        precondition(meal.blue && returned.uses == 2 && returned.dye == prior.dye)
        precondition(returned.maker == prior.maker && returned.motif == prior.motif)
        precondition(returned.thread == prior.thread && town.orchard!.pigmentParcels == 0)
        let earlier = town.orchard!.records.first { $0.cloth?.dye == prior.dye }
        precondition(earlier?.cloth?.uses == 1 && earlier?.cloth?.maker == prior.maker)
        print("Reopened", meal.occasion, "with", returned.maker!, returned.motif!, returned.dye.label)
        return
      }
      if originals.count == dyes.count {
        precondition(!meal.blue && meal.cloth == nil)
        continue
      }
      precondition(meal.blue && meal.cloth?.dye == dyes[originals.count])
      precondition(meal.cloth?.uses == 1 && meal.cloth?.maker == nil)
      precondition(town.orchard!.pigmentParcels == 1 - originals.count)
      precondition((town.orchard!.dyes ?? []) == Array(dyes.dropFirst(originals.count + 1)))
    }
    guard let cloth = meal.cloth, originals[meal.occasion] == nil else { continue }
    guard let guest = meal.guests.first(where: { $0 != meal.baker }) else {
      precondition(cloth.maker == nil)
      continue
    }
    if firstSeat == nil {
      firstSeat = town.time
      precondition(cloth.maker == nil && meal.stitcher == guest)
      var director = PondDirector()
      precondition(director.advance(in: town, elapsed: 15) == .harvest)
      town = try reopen(town)
      precondition(town.orchard?.feast?.cloth?.dye == cloth.dye)
    }
    guard let maker = cloth.maker else { continue }
    precondition(town.time - firstSeat! >= 11.99 && maker == guest)
    precondition(["apple", "bee", "wave"].contains(cloth.motif!))
    precondition(cloth.thread == town.people.first { $0.name == maker }?.coat)
    originals[meal.occasion] = cloth
  }
  preconditionFailure("No embroidered cloth returned to its harvest gathering")
}
