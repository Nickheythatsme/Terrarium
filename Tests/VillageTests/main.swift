import Foundation
import Village

var w = World(seed: 2)
w.give("blue pigment")
for _ in 0..<72000 { w.tick(0.1) }
precondition(w.projects.count == 4)
precondition(w.projects.first?.roof == "386B89")
precondition(
  w.projects.allSatisfy { $0.completed != nil && $0.pieces == 16 && !$0.builders.isEmpty })
precondition(!w.people.contains { $0.carrying })
let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(w))
precondition(copy.journal == w.journal)

for seed in 1...12 {
  var town = World(seed: UInt64(seed))
  town.give("apple seeds")
  var delivered = 0
  for tick in 0..<36000 {
    let before = town.people.map(\.carrying)
    town.tick(0.1)
    let after = town.people.map(\.carrying)
    delivered += zip(before, after).filter { $0 && !$1 }.count
    for p in town.people where p.position.z > 1.1 {
      precondition(abs(p.position.x + 4) < 0.61)
    }
    if tick == 1627 {
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
    }
  }
  precondition(town.projects.first?.name == "Orchard Cottage")
  precondition(town.projects.count == 4 && town.projects.last?.completed != nil)
  precondition(delivered == 64)
  precondition(town.projects.allSatisfy { ($0.visits ?? 0) > 0 })
}
print("Simulation checks passed")
