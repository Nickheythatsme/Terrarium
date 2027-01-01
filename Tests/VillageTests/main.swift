import Foundation
import Village
        var w=World(seed:2)
        w.give("blue pigment")
        for _ in 0..<72000 {w.tick(0.1)}
        precondition(w.projects.count==4)
        precondition(w.projects.first?.roof == "386B89")
        precondition(w.projects.allSatisfy{$0.completed != nil && $0.pieces==16 && !$0.builders.isEmpty})
        precondition(!w.people.contains{$0.carrying})
        let copy=try JSONDecoder().decode(World.self,from:JSONEncoder().encode(w))
        precondition(copy.journal == w.journal)
