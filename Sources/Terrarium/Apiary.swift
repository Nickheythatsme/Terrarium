import SceneKit
import Village

final class Apiary {
  let node = Node()
  private var bees = [Node]()
  private var blossoms = [Node]()
  private var planted = [Double]()
  private let jar = Node()
  init() {
    let site = Meadow.hive
    let stand = node.add(site.x - 0.33, Ground.height(site.x, site.z), site.z - 0.06)
    for x in [-0.174, 0.174] {
      for z in [-0.132, 0.132] { stand.box(x, 0.125, z, 0.058, 0.25, 0.06, "745035") }
    }
    stand.box(0, 0.244, 0, 0.53, 0.067, 0.456, "A87749")
    for j in 0..<11 {
      let radius = 0.177 * sqrt(1 - pow(Double(j) / 10.5, 3))
      stand.add(
        0, 0.29 + Double(j) * 0.035, 0, SCNTorus(ringRadius: radius, pipeRadius: 0.025),
        j % 2 == 0 ? "D29E4B" : "C98C38")
    }
    stand.ball(0, 0.336, 0.185, 0.057, 0.039, 0.021, "38271C")
    stand.addChildNode(jar)
    jar.position = SCNVector3(0.234, 0.36, 0.157)
    jar.honeyJar()
    for _ in 0..<4 {
      let insect = node.add(0, 0, 0)
      bees.append(insect)
      for side in [-1.0, 1] {
        let wing = insect.ball(side * 0.033, 0.021, 0, 0.036, 0.009, 0.024, "FFF4D8")
        wing.geometry?.firstMaterial?.emission.contents = color("A0A499")
      }
      insect.ball(0, 0, 0, 0.024, 0.027, 0.046, "FBB529").geometry?.firstMaterial?.emission
        .contents = color("E58C14")
      insect.ball(0, 0, 0.031, 0.021, 0.02, 0.024, "40291B")
      insect.add(0, 0, -0.012, SCNCylinder(radius: 0.026, height: 0.012), "3B3024").eulerAngles.x =
        .pi / 2
    }
  }
  private func flowerBed(_ bed: FlowerBed) -> Node {
    let tint =
      [
        "daisies": "FFF4D5", "clover": "FE98AE", "vetch": "C2AEF4", "cornflowers": "7C9EFF",
        "poppies": "F95942", "buttercups": "FFD24D", "mallow": "EC87AD",
      ][bed.variety] ?? "FAECBA"
    let palette = [tint, "E9AA40", "809551", "4D7738"].map { hex in
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(hex)
      m.emission.contents = color(hex).blended(withFraction: 0.39, of: .black)
      return m
    }
    var petals = Array(repeating: PetalMesh(), count: 3)
    let stems = Node()
    for i in 0..<(bed.seeds == nil ? 14 : 25) {
      let a = Double(i) * 2.39996
      let radius = 0.085 * sqrt(Double(i))
      let x = radius * cos(a)
      let z = radius * sin(a) * 0.47
      let h = 0.367 + 0.194 * abs(sin(a * 2.73)) + 0.063 * cos(a * 1.44)
      stems.add(x, h * 0.5, z, SCNCylinder(radius: 0.006, height: h), "557A38").geometry?
        .firstMaterial = palette[3]
      for side in [-1.0, 1] {
        petals[2].ellipsoid(
          SIMD3<Float>(Float(x + side * 0.052), Float(h * 0.51), Float(z)),
          SIMD3<Float>(0.022, 0.092, 0.028),
          simd_quatf(angle: Float(-side * 0.73), axis: [0, 0, 1]))
      }
      let centre = SIMD3<Float>(Float(x), Float(h), Float(z))
      let face =
        simd_quatf(angle: Float(sin(a) * 1.08), axis: [0, 1, 0])
        * simd_quatf(angle: Float(-0.64 + 0.46 * cos(a)), axis: [1, 0, 0])
      for j in 0..<5 {
        let angle = Float(j) * Float.pi * 0.4
        let spin = face * simd_quatf(angle: angle, axis: [0, 0, 1])
        petals[0].ellipsoid(centre + spin.act([0.037, 0, 0]), [0.035, 0.024, 0.013], spin)
      }
      petals[1].ellipsoid(centre + face.act([0, 0, 0.019]), [0.021, 0.021, 0.014], face)
    }
    let batch = Node()
    batch.addChildNode(stems.flattenedClone())
    for j in petals.indices { batch.addChildNode(petals[j].node(palette[j])) }
    batch.position = SCNVector3(bed.place.x, Ground.height(bed.place.x, bed.place.z), bed.place.z)
    node.addChildNode(batch)
    return batch
  }

  func update(_ world: World) {
    guard let meadow = world.meadow else { return }
    jar.isHidden = !meadow.ready
    let time = world.time
    for (i, bed) in meadow.beds.enumerated() {
      if i >= blossoms.count {
        blossoms.append(flowerBed(bed))
        planted.append(bed.laid)
      }
      if planted[i] != bed.laid {
        blossoms[i].removeFromParentNode()
        blossoms[i] = flowerBed(bed)
        planted[i] = bed.laid
      }
      let amount = bed.bloom(at: time)
      blossoms[i].scale = SCNVector3(0.74 + 0.26 * amount, amount, 0.74 + 0.26 * amount)
      blossoms[i].isHidden = amount < 0.06
      blossoms[i].eulerAngles.z = 0.054 * sin(2 * time + bed.place.x)
    }
    for bee in bees { bee.isHidden = true }
    for trip in meadow.flights {
      let bee = bees[trip.insect]
      bee.isHidden = false
      let elapsed = time - trip.start
      let home = SIMD3<Float>(Float(Meadow.hive.x - 0.33), 0.35, Float(Meadow.hive.z + 0.14))
      let patch = blossoms[trip.patch].simdPosition + SIMD3<Float>(0, 0.43, 0)
      var fruit = patch
      if let i = trip.blossom, let tree = world.orchard?.trees[i] {
        fruit = SIMD3<Float>(
          Float(tree.place.x),
          Float(Ground.height(tree.place.x, tree.place.z) + tree.growth(at: time) * 1.55),
          Float(tree.place.z + 0.32))
      }
      func arc(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ u: Double) -> SIMD3<Float> {
        let f = Float(Ground.fade(u))
        let bump = Float(sin(Double.pi * Double(f)))
        return a * (1 - f) + b * f + SIMD3<Float>(0, 0.88, 0.57) * bump
      }
      let end = trip.duration
      let pos: SIMD3<Float>
      if elapsed < 9 {
        pos = arc(home, patch, elapsed / 9)
      } else if elapsed < 15 {
        pos = patch
      } else if elapsed < end - 10 {
        pos = arc(patch, fruit, (elapsed - 15) / 7)
      } else {
        pos = arc(fruit, home, (elapsed - end + 10) / 10)
      }
      bee.simdPosition =
        pos
        + SIMD3<Float>(
          Float(sin(elapsed * 2.7) * 0.105), Float(sin(elapsed * 4.3) * 0.047),
          Float(cos(elapsed * 2.7) * 0.095))
      bee.eulerAngles.y = elapsed * 2.7
      for j in 0...1 { bee.childNodes[j].eulerAngles.z = (j == 0 ? 1.0 : -1.0) * sin(time * 42) }
    }
  }
}

extension Node {
  func honeyJar() {
    add(0, 0, 0, SCNCylinder(radius: 0.068, height: 0.138), "E78C1E").geometry?.firstMaterial?
      .emission.contents = color("8D4B0B")
    add(0, 0.073, 0, SCNCylinder(radius: 0.074, height: 0.034), "F0D4AB")
    add(0, 0.043, 0, SCNTorus(ringRadius: 0.068, pipeRadius: 0.007), "804325")
  }
}

// Batch the tiny ellipsoids explicitly. SceneKit can omit scaled spheres
// from flattened clones, leaving just the stems on some Metal devices.
struct PetalMesh {
  typealias V = SIMD3<Float>
  var points = [SCNVector3](), normals = [SCNVector3](), indices = [Int32]()
  mutating func ellipsoid(_ centre: V, _ radius: V, _ rotate: simd_quatf) {
    let base = Int32(points.count)
    for i in 0...4 {
      let v = Float(i) * Float.pi / 4
      for j in 0..<7 {
        let a = Float(j) * Float.pi * 2 / 7
        let dir = V(sin(v) * cos(a), cos(v), sin(v) * sin(a))
        points.append(SCNVector3(centre + rotate.act(radius * dir)))
        normals.append(SCNVector3(rotate.act(simd_normalize(dir / radius))))
        if i > 0 {
          let u = base + Int32(i * 7 + j)
          let w = base + Int32(i * 7 + (j + 1) % 7)
          indices += [u - 7, w - 7, u, w - 7, w, u]
        }
      }
    }
  }
  func node(_ material: SCNMaterial) -> Node {
    let geo = SCNGeometry(
      sources: [.init(vertices: points), .init(normals: normals)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    geo.firstMaterial = material
    return Node(geometry: geo)
  }
}
