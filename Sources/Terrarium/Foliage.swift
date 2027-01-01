import SceneKit

/// Folded leaves share a small number of meshes and one wind uniform per palette.
private struct Leaves {
  typealias V = SIMD3<Float>
  var positions = [SCNVector3]()
  var normals = [SCNVector3]()
  var triangles = [Int32]()
  mutating func blade(
    _ x: Double, _ y: Double, _ z: Double, _ a: Double, _ length: Double, _ width: Double,
    _ lift: Double
  ) {
    let base = V(Float(x), Float(y), Float(z))
    let outward = V(Float(cos(a)), 0, Float(sin(a)))
    let up = V(0, 1, 0)
    let reach = outward * Float(length)
    let wing = V(-outward.z, 0, outward.x) * Float(width)
    let middle = base + reach * 0.44 + up * Float(lift * 0.71)
    let apex = middle + up * Float(width * 0.43)
    let tip = base + reach + up * Float(lift)
    let first = Int32(positions.count)
    let n = simd_normalize(up - outward * Float(lift / length))
    let left = simd_normalize(n + simd_normalize(wing) * 0.42)
    let right = simd_normalize(n - simd_normalize(wing) * 0.42)
    for v in [base, middle + wing, apex, middle - wing, tip] { positions.append(SCNVector3(v)) }
    for v in [n, left, n, right, simd_normalize(n + outward * 0.28)] {
      normals.append(SCNVector3(v))
    }
    triangles += [0, 1, 2, 0, 2, 3, 2, 1, 4, 2, 4, 3].map { first + Int32($0) }
  }
  // A shallow dome with a broad shoulder and a drooping tip. Reuse the
  // same ring on every spray, bending it into the plane of each leaf.
  private static let rim: [(Float, Float)] = [
    (0, 0), (0.17, 0.64), (0.54, 1), (0.87, 0.73), (1, 0),
    (0.86, -0.73), (0.56, -1), (0.18, -0.61)
  ]

  mutating func oval(_ base: V, _ angle: Double, _ span: Double, _ lift: Double) {
    let outward = V(Float(cos(angle)), 0, Float(sin(angle)))
    let length = Float(span)
    let along = outward * length + V(0, Float(lift) - length * 0.35, 0)
    let across = V(-outward.z, 0, outward.x)
    let face = simd_normalize(simd_cross(across, along))
    let first = Int32(positions.count)
    positions.append(SCNVector3(base + along * 0.52 + face * (0.215 * length)))
    normals.append(SCNVector3(face))
    for (i, uv) in Self.rim.enumerated() {
      let (u, v) = uv
      let arch = 0.48 * u * (1 - u) - 0.047 * v
      let offset = across * (v * 0.38) + face * arch
      positions.append(SCNVector3(base + along * u + offset * length))
      let normal = face + across * (v * 0.51) + outward * (1.19 * u - 0.5)
      normals.append(SCNVector3(simd_normalize(normal)))
      triangles += [first, first + 1 + Int32(i), first + 1 + Int32((i + 1) % Self.rim.count)]
    }
  }

  func mesh(_ tint: String, crown: Bool = false) -> SCNGeometry {
    let geometry = SCNGeometry(
      sources: [SCNGeometrySource(vertices: positions), SCNGeometrySource(normals: normals)],
      elements: [SCNGeometryElement(indices: triangles, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.lightingModel = .lambert
    m.isDoubleSided = true
    m.name = "canopy" + tint
    m.diffuse.contents = color(tint)
    m.emission.contents = color(tint).blended(withFraction: 0.7, of: .black)
    m.shaderModifiers = [
      .geometry: """
      #pragma arguments
      float breeze;
      #pragma body
      float3 pt=_geometry.position.xyz;
      float flow=sin(1.31*breeze+pt.x*1.6+pt.z*0.64)+0.48*sin(3.4*breeze-pt.x*3.1);
      _geometry.position.x+=0.021*flow*min(1.0,abs(pt.y*2.0));
      _geometry.position.y+=0.008*flow;
      """
    ]
    if crown {
      // Pockets of sun follow groups of branches, including in the reflection.
      // Tint the seasonal palette instead of replacing the autumn or snow colour.
      m.shaderModifiers?[.surface] = """
      #pragma body
      float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float2 q=p.xy+float2(0.31,-0.43)*p.z;
      float dapple=sin(4.7*q.x+1.3*sin(3.2*q.y))*cos(5.6*q.y+0.72*sin(9.2*q.x));
      float sunPatch=smoothstep(-0.14,0.81,dapple+0.21*sin(21.7*q.x-19.4*q.y));
      _surface.diffuse.rgb*=mix(float3(0.76,0.86,0.94),float3(1.61,1.32,0.93),sunPatch);
      """
    }
    geometry.materials = [m]
    return geometry
  }
}

extension Landscape {
  func foliage(_ line: inout Waterline, plantingSeed: UInt64?) {
    let tones = [
      "395941", "628345", "8D9F4F", "35634D", "83A661", "4B7050", "75894E", "223E39", "223F3D",
      "2B534A", "416753", "527762", "69865E",
    ]
    var batches = tones.map { _ in Leaves() }
    func tuft(_ x: Double, _ y: Double, _ z: Double, _ scale: Double, _ reeds: Bool = false) {
      for j in 0..<(reeds ? 10 : 22) {
        let a = rand() * 2 * Double.pi
        let d = rand() * scale
        let dx = cos(a) * d
        let dz = sin(a) * d
        let rise = reeds ? (0.36 + rand()) * scale : (0.20 + rand() * 0.22) * scale
        let l = (0.26 + rand() * 0.55) * scale
        let tint = (Int(rand() * 4) + j % 3) % tones.count
        batches[tint].blade(
          x + dx * 0.58, y - d * 0.28, z + dz * 0.58, a, l, scale * (reeds ? 0.064 : 0.21), rise)
      }
    }
    var daisies = [(Double, Double, Double)]()
    for side in [-1.0, 1] {
      for _ in 0..<190 {
        let x = side * (3.03 + rand() * 3.45)
        let z = 7.38 + rand() * 3.04
        let radius = hypot(abs(x) - 6.04, z - 10.43)
        if radius > 3.14 { continue }
        let y = 0.55 - 0.23 * radius
        let saved = seed
        line.add(x, y - 0.22, z, 0.41, moss: true, random: rand)
        seed = saved
        tuft(x, y, z, rand() * 0.22 + 0.16, rand() < 0.5)
        if rand() < 0.13 {
          daisies.append((x, y, z))
        }
      }
    }
    // A rocky spit follows the line of the near bank. Keep its tip clear
    // of the float, and leave the eastern water open for the skiff’s oars.
    let spitSeed = seed
    for (x, z, size) in [
      (-6.24, 6.19, 0.54), (-5.66, 6.52, 0.62), (-5.25, 6.99, 0.49),
      (-4.92, 7.25, 0.41), (-4.67, 7.59, 0.51), (-4.23, 7.78, 0.34),
      (-3.84, 7.94, 0.29), (-3.59, 8.22, 0.24)
    ] {
      line.add(x, -0.17, z, size, moss: true, random: rand)
      for _ in 0..<9 {
        let px = x + (rand() - 0.5) * size * 1.36
        let pz = z + size * (0.11 + rand() * 0.83)
        let y = -0.16 + size * (0.36 + 0.24 * rand())
        line.add(px, y - 0.23, pz, 0.23 + rand() * 0.13, moss: true, random: rand)
        tuft(px, y, pz, size * (0.43 + 0.46 * rand()), rand() < 0.35)
        if rand() < 0.18 { daisies.append((px, y, pz)) }
      }
    }
    seed = spitSeed
    for _ in 0..<145 {
      let sample = rand() * 21 - 10.5
      let x = Ground.plantingX(sample)
      if abs(sample - 4.6) < 1.48 || abs(x + 6.3) < 1.27 || abs(x + 4) < 0.61 { continue }
      let z = Ground.shore(x) - 0.4
      tuft(x, Ground.height(x, z) + 0.09, z, rand() * 0.22 + 0.14, true)
      if rand() < 0.28 {
        for i in 0..<6 {
          bankFlowers.ball(
            x + 0.052 * sin(Double(i) * 1.9), 0.15 + Double(i) * 0.06, z, 0.043, 0.065, 0.04,
            "BA9FCE")
        }
      }
    }
    let grove = Node()
    var framing = false
    let bark = SCNMaterial()
    bark.diffuse.contents = color("40403D")
    bark.lightingModel = .lambert
    bark.grain()
    typealias P = SIMD3<Float>
    func branch(_ start: P, _ end: P, _ r: Double, _ tip: Double) {
      let axis = end - start
      let limb = SCNCone(topRadius: tip, bottomRadius: r, height: CGFloat(simd_length(axis)) * 1.07)
      limb.radialSegmentCount = 8
      limb.firstMaterial = bark
      let n = Node(geometry: limb)
      n.simdPosition = (start + end) * 0.5
      n.simdOrientation = simd_quatf(from: P(0, 1, 0), to: simd_normalize(axis))
      (framing ? foregroundBranches : grove).addChildNode(n)
    }
    // Each bough holds small fans of leaves on its outer, sunlit face.
    let cores = ["1F3E3C", "294D40", "304F45"].map { tint in
      let m = SCNMaterial()
      m.name = "canopy" + tint
      m.diffuse.contents = color(tint)
      m.lightingModel = .lambert
      // Flattened crowns share world-space variation across boughs. Break up
      // their outline and stipple the shadowed interior between sprays.
      m.shaderModifiers = [
        .geometry: """
        #pragma body
        float3 p=_geometry.position.xyz;
        float3 curl=sin(8.7*p.yzx+3.2*sin(5.1*p.zxy));
        _geometry.position.xyz+=0.086*curl+0.057*sin(21.0*p.zxy);
        """,
        .surface: """
        #pragma body
        float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
        float2 q=p.xy+float2(0.53,-0.37)*p.z;
        float2 a=17.0*q+1.6*sin(8.4*q.yx);
        float2 b=43.0*q+0.74*sin(21.0*q.yx);
        float patch=sin(a.x)*cos(a.y)+0.64*sin(b.x)*sin(b.y);
        _surface.diffuse.rgb*=0.86+0.31*patch+0.21*smoothstep(0.48,0.63,patch);
        """,
      ]
      return m
    }
    func fan(_ at: P, _ size: Double, near: Bool = false) {
      let x = Double(at.x)
      let y = Double(at.y)
      let z = Double(at.z)
      let core = grove.ball(x, y, z, size * 0.79, size * 0.61, size * 0.75, "304F45")
      core.geometry?.firstMaterial = cores[Int(rand() * 3)]
      let tone = Int(rand() * 2)
      for i in 0..<(near ? 85 : 43) {
        let a = Double(i) * 2.39996
        let v = rand() * 1.78 - 0.83
        let d = sqrt(1 - v * v) * (0.77 + rand() * 0.23)
        let dx = cos(a) * d
        let dz = sin(a) * d
        let tint = 8 + min(4, max(0, Int(1.15 + v * 1.96 + rand() * 1.4) + tone))
        let length = size * (0.28 + rand() * 0.29)
        let angle = a + rand() - 0.5
        let lift = size * (v * 0.26 - 0.19 + rand() * 0.23 + 0.08 * sin(a * 6.3))
        let bx = x + dx * size * 0.71
        let by = y + v * size * 0.59
        let bz = z + dz * size * 0.71
        // Paired lateral leaves catch different light from the long central leaflet.
        // All pond cameras look up-valley. Retain the silhouette on far
        // boughs, spending the extra triangles on visible faces.
        let pairs = near || (dz > 0.05 && z > -8.6) ? 1 : 0
        // Spend the extra vertices on the visible canopy above the roofs.
        // The backs of sprays and distant scrub keep the four-triangle fold.
        let detailed = dz > -0.19 && z > -10.8 && abs(x) < 12 && by > 1.72 && by < 6.7
        for j in -pairs...pairs {
          let side = Double(j)
          let span = length * (j == 0 ? 0.89 : 0.62)
          let shade = min(12, max(8, tint + j))
          let pitch = lift * (j == 0 ? 1.08 : 0.65) + side * span * 0.17
          if detailed {
            let stem = P(Float(bx), Float(by), Float(bz))
            batches[shade].oval(stem, angle + side * 0.81, span * 0.93, pitch)
          } else {
            batches[shade].blade(
              bx, by, bz, angle + side * 0.79, span, span * (near ? 0.4 : 0.36), pitch)
          }
        }
      }
    }
    func oak(_ x: Double, _ z: Double, _ h: Double, _ w: Double, lean: Double = 0) {
      let base = P(Float(x), -0.41, Float(z))
      let top = base + P(Float(rand() * 0.5 - 0.25 + lean), Float(h), 0)
      let fork = base + (top - base) * 0.49 + P(Float(rand() * 0.43 - 0.215), 0, 0)
      branch(base, fork, w * 0.195, w * 0.125)
      branch(fork, top, w * 0.138, w * 0.052)
      for i in 0..<6 {
        let a = Double(i) * 2.39996 + 0.43
        let dir = P(Float(cos(a)), 0, Float(sin(a)))
        let reach = Float(w * (0.55 + rand() * 0.59))
        let end = top + dir * reach + P(0, Float(w * (0.59 - rand() * 1.08)), 0)
        let elbow = fork + (end - fork) * 0.54 + dir * 0.23
        branch(fork, elbow, w * 0.104, w * 0.064)
        branch(elbow, end, w * 0.067, w * 0.024)
        fan(end, w * (0.48 + rand() * 0.27))
        fan(end + P(Float(rand() - 0.5), Float(w * 0.34), Float(rand() - 0.5)), w * 0.43)
      }
      fan(top + P(0, Float(w) * 0.69, 0), w * 0.84)
    }
    let canopySeed = seed
    if let plantingSeed { seed = plantingSeed ^ 0x9E3779B97F4A7C15 }
    for i in 0..<45 {
      let x = Double(i % 15) * 2.29 - 15.7 + rand()
      // Keep mature crowns behind the building plots, including the roof overhangs.
      let setback = abs(x - 0.66) < 4.2 ? 2.4 : abs(x - 8.77) < 3.4 ? 1.22 : 0
      let z = -7.42 - Double(i / 15) * 2.29 - rand() - setback
      let hill = x < -1.8 || x > 10.3
      // Let the brook cut a sightline through the broadleaf canopy to the high firs.
      let valley = exp(-pow((x - 6.2) / 4.4, 2))
      let h = 1.9 + rand() * (hill ? 3.69 : 1.42)
      // Let the crowns overhang the water but root the trees on dry land.
      let bank = Ground.channel(z)
      let edge = Ground.streamWidth(z) + 0.83
      let trunk = abs(x - bank) < edge ? bank + (x < bank ? -edge : edge) : x
      oak(trunk, z, h * (1 - 0.58 * valley), (0.97 + rand() * 0.74) * (1 - 0.35 * valley))
    }
    // Stagger the forks above the cottages. The eastern oak reaches back
    // over the clearing, keeping its roots outside the building plots.
    oak(-6.74, -6.85, 5.19, 1.33, lean: 0.58)
    oak(-2.1, -9.74, 5.92, 1.62, lean: 0.73)
    oak(12.75, -5.74, 4.45, 1.52, lean: -1.55)
    // A young oak fills the opening below the tall branches behind the mill.
    // Isolate its draws so the planting of every existing tree stays stable.
    let millSeed = seed
    oak(-8.52, -7.63, 3.52, 1.03)
    seed = millSeed
    // Low oak scrub between the workbench and the wooded spur.
    let scrubSeed = seed
    for i in 0..<20 {
      let z = Double(i) * 0.55 - 7.5
      let x = 12.2 + rand() * 0.74
      let height = 0.43 + 0.27 * cos(1.62 * z)
      fan(P(Float(x), Float(height), Float(z)), 0.69 + 0.32 * rand())
      if i % 3 == 0 { oak(x + 1.24, z, 1.7 + rand() * 1.1, 1.13) }
    }
    seed = scrubSeed
    // The camera boughs must never grow across the waterwheel or landing.
    if plantingSeed != nil { seed = canopySeed }
    framing = true
    for side in [-1.0, 1] {
      let crown: P
      if side > 0 {
        let base = P(10.62, -0.63, 3.72)
        let bend = base + P(-0.52, 3.36, 0.16)
        crown = bend + P(-1.26, 1.36, 0.22)
        branch(base, bend, 0.63, 0.35)
        branch(bend, crown, 0.37, 0.19)
      } else {
        // Grow from the near alder's upright limb, above the mill flue.
        crown = P(-7.15, 4.32, 4.1) + Self.alderOffset
        branch(P(-7.02, 3.73, 4.25) + Self.alderOffset, crown, 0.16, 0.11)
      }
      for i in 0..<7 {
        let span = side < 0 ? 2.78 : 1.16
        let tip =
          crown
          + P(
            Float(-side * (0.32 + span * rand())), Float((side < 0 ? 0.42 : 0.06) + rand() * 1.36),
            Float(rand() * 2 - 1))
        branch(crown, tip, 0.14, 0.047)
        for j in 0..<8 {
          fan(
            tip + P(Float(rand() - 0.5), Float(rand() * 0.66), Float(rand() - 0.5)),
            (side < 0 ? 0.31 : 0.36) + Double((i + j) % 4) * 0.108, near: true)
        }
      }
    }
    // Roots sit on a raised stony bank, clear of the skiff's outer oar.
    let rootSeed = seed
    for x in [-8.96, 10.62] {
      line.add(x, -0.11, 3.72, 0.93, moss: true, random: rand)
      for j in 0..<15 {
        let a = Double(j) * 2.39996
        let px = x + cos(a) * (0.74 + 0.21 * rand())
        let pz = 3.72 + sin(a) * 0.76
        line.add(px, -0.18, pz, 0.35 + 0.21 * rand(), moss: true, random: rand)
        tuft(px, 0.08, pz, 0.39 + 0.17 * rand(), j % 2 == 0)
      }
    }
    seed = rootSeed
    framing = false
    foregroundBranches = foregroundBranches.flattenedClone()
    root.addChildNode(foregroundBranches)
    let oldSeed = seed
    for (x, z, h, w) in [
      (9.9, -11.3, 3.3, 1.12), (11.3, -11.6, 4.12, 1.48), (0.4, -12.8, 4.53, 1.41),
    ] { oak(x, z, h, w) }
    // Understorey clings to the rising bank, above the wheat fence.
    for i in 0..<31 {
      let x = 6.96 + Double(i) * 0.143 + 0.18 * rand()
      let z = -6.8 - rand() * 1.68
      let y = Ground.height(x, z)
      let size = 0.32 + 0.22 * sin(3.7 * x) + 0.27 * rand()
      fan(P(Float(x), Float(y + 0.29 * size), Float(z)), size)
      for _ in 0..<4 {
        let bx = x + 0.47 * (rand() - 0.5)
        let bz = z + 0.4 + rand()
        tuft(bx, Ground.height(bx, bz), bz, 0.21 + 0.18 * rand())
      }
    }
    // Tufts tuck between the exposed ledges of the falls. Bind each clump
    // to the sampled shelf so the leaves cannot hover over a cascade.
    let brookSeed = seed
    for i in 0..<73 {
      let z = -1.85 - Double(i) * 0.106
      for side in [-1.0, 1.0] {
        let edge = Ground.streamWidth(z)
        let offset = edge + 0.14 + 0.23 * rand()
        let x = Ground.channel(z) + side * offset
        let y = max(Ground.height(x, z), Ground.shelf(z) + 0.025)
        tuft(x, y, z, 0.14 + 0.19 * rand(), rand() < 0.44)
        if i % 4 == 1 {
          let reach = 0.18 + 0.19 * rand()
          let bushX = x + side * (side > 0 && z > -4.25 ? 0.61 : 0.17)
          let bushY = Ground.height(bushX, z)
          fan(P(Float(bushX), Float(bushY + 0.51 * reach), Float(z)), reach)
        }
      }
    }
    // Tie the low crowns to the sides of the headwater gorge. Keep a
    // narrow opening uphill where the last step spills into view.
    for j in 0..<36 {
      let side = j % 2 == 0 ? 1.0 : -1.0
      let z = -8.16 - 3.02 * rand()
      let x = Ground.channel(z) + side * (0.81 + 1.19 * rand())
      let width = 0.36 + 0.37 * rand()
      let y = Ground.shelf(z) + 0.1 + 0.94 * (abs(x - Ground.channel(z)) - 0.81)
      fan(P(Float(x), Float(y), Float(z)), width)
    }
    seed = brookSeed
    // A shaw of hazel and grass borders the wheat. Leave the workshop
    // terrace and the walk up from the bridge clear for future deliveries.
    if let plantingSeed { seed = plantingSeed ^ 0xC9409C517AC70FC5 }
    for j in 0..<16 {
      let z = -3.28 - Double(j) * 0.21
      let x = 6.42 + 0.21 * rand()
      let h = Ground.height(x, z)
      // Leave room to stand between the hedge and the lower rushes.
      let r = (0.33 + 0.29 * rand()) * (j < 6 ? 0.36 : 1)
      fan(P(Float(x), Float(h + r * 0.43), Float(z)), r)
    }
    for _ in 0..<172 {
      let x = 6.24 + rand() * 5.05
      let z = -2.64 - rand() * 0.42
      tuft(x, Ground.height(x, z), z, 0.19 + 0.23 * rand())
    }
    seed = oldSeed
    for i in 0..<70 {
      let x = Float(i) * 0.32 - 11
      if x > 4.33 && x < 6.16 { continue }
      let front = abs(x - 0.66) < 3.1 ? -8.6 : abs(x - 8.77) < 2.96 ? -6.74 : -5.38
      fan(P(x, Float(0.42 + rand() * 0.39), Float(front - rand() * 1.6)), 0.64 + rand() * 0.46)
    }
    for j in 0..<270 {
      let x = 6.56 + rand() * 4.87
      let z = -2.31 - rand() * 0.59
      let h = Ground.height(x, z)
      tuft(x, h + 0.024, z, 0.15 + rand() * 0.29, j % 3 == 0)
    }
    for j in 0..<5 {
      let x = 6.78 + Double(j) * 0.836
      let z = -2.46
      let h = Ground.height(x, z)
      let post = grove.box(x, h + 0.17, z, 0.107, 0.55, 0.093, "8B6343")
      post.eulerAngles.z = 0.137 * sin(x * 7.3)
      if j < 4 {
        let next = Ground.height(x + 0.836, z)
        for dy in [0.12, 0.32] {
          let rail = grove.box(x + 0.418, (h + next) * 0.5 + dy, z, 0.889, 0.071, 0.062, "A87848")
          rail.eulerAngles.z = atan2(next - h, 0.836)
        }
      }
    }
    // Flower heads are pooled by colour. Vary their lean and the
    // spacing of the whorls along each spike.
    let savedSeed = seed
    let flowers = Node()
    let hues = ["FFEDC8", "EAAC45", "AA83BE", "B29BD9", "9377B3", "6B8845"].map { tint in
      let mat = SCNMaterial()
      mat.diffuse.contents = color(tint)
      mat.emission.contents = color(tint).blended(withFraction: 0.72, of: .black)
      mat.lightingModel = .lambert
      return mat
    }
    func petal(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ c: Int) {
      let part = flowers.ball(x, y, z, w, h, w, "FFFFFF")
      part.geometry?.firstMaterial = hues[c]
    }
    func daisy(_ x: Double, _ y: Double, _ z: Double, _ angle: Double, _ r: Double) {
      let head = Node()
      head.position = SCNVector3(x, y, z)
      head.eulerAngles.x = 0.48 + 0.44 * sin(2.3 * angle)
      head.eulerAngles.y = 0.54 * cos(angle)
      for j in 0..<8 {
        let a = Double(j) * .pi / 4 + angle
        let petal = head.ball(
          0.59 * r * cos(a), 0.59 * r * sin(a), 0, r * 0.51, r * 0.236, r * 0.13, "FFFFFF")
        petal.eulerAngles.z = a
        petal.geometry?.firstMaterial = hues[0]
      }
      head.ball(0, 0, r * 0.11, r * 0.37, r * 0.37, r * 0.23, "FFFFFF").geometry?.firstMaterial =
        hues[1]
      // Bake the head tilt into each petal before flattening the whole bed.
      for part in head.childNodes {
        part.simdTransform = head.simdTransform * part.simdTransform
        flowers.addChildNode(part)
      }
    }
    for (x, y, z) in daisies {
      let a = x * 17 + z * 3.41
      let h = 0.29 + 0.078 * sin(a)
      let lean = 0.099 * cos(a)
      let stem = flowers.ball(
        x + lean * 0.5, y + h * 0.5 - 0.07, z, 0.009, hypot(h + 0.14, lean) * 0.5, 0.009, "FFFFFF")
      stem.eulerAngles.z = -atan2(lean, h + 0.14)
      stem.geometry?.firstMaterial = hues[5]
      daisy(x + lean, y + h, z, a, 0.062 + 0.015 * cos(a))
    }
    for (x, y, z, spikes) in [
      (-7.31, 0.05, 2.97, false), (-6.89, 0.02, 3.61, false), (-5.01, 0.04, 1.1, true),
      (-2.65, 0.13, 1.15, false), (-1.86, 0.02, 1.46, true), (-0.77, 0.027, 1.22, false),
      (1.03, 0.025, 1.14, false), (2.54, 0.154, 1.27, false), (3.11, 0.016, 1.33, true),
      (6.24, 0.047, 1.16, true), (6.89, 0.065, 1.47, true),
      (-5.12, 0.18, 8.38, false), (-4.41, 0.04, 8.66, false), (-3.96, 0.02, 8.97, true),
      (4.78, 0.15, 8.55, false), (4.13, 0.096, 8.94, false),
    ] {
      for _ in 0..<8 {
        tuft(
          x + rand() * 0.39 - 0.19, y - 0.039, z + rand() * 0.29 - 0.09, 0.24 + rand() * 0.21, true)
      }
      for _ in 0..<(spikes ? 5 : 10) {
        let a = rand() * 6.28
        let dx = cos(a) * rand() * 0.28
        let dz = sin(a) * rand() * 0.19
        let h = (0.19 + rand() * 0.23) * (spikes ? 1.42 : 1)
        let stem = flowers.ball(
          x + dx * 0.72, y + h * 0.46, z + dz, 0.008, h * 0.59, 0.008, "639044")
        stem.eulerAngles.z = -atan(dx * 0.56 / h)
        stem.geometry?.firstMaterial = hues[5]
        if spikes {
          for j in 0..<11 {
            let f = Double(j) / 10
            let r = 0.034 - 0.017 * f
            petal(
              x + dx * (0.78 + f * 0.22) + r * cos(Double(j) * 2.4), y + h * (0.62 + 0.42 * f),
              z + dz + r * sin(Double(j) * 2.4), r, r * 1.45, 2 + j % 3)
          }
        } else {
          daisy(x + dx, y + h, z + dz, a, 0.047 + 0.01 * cos(a))
        }
      }
    }
    bankFlowers.addChildNode(flowers.flattenedClone())
    seed = savedSeed
    root.addChildNode(grove.flattenedClone())
    for (i, batch) in batches.enumerated() where !batch.positions.isEmpty {
      let node = Node(geometry: batch.mesh(tones[i], crown: i >= 8))
      node.castsShadow = false
      leaves.append(node.geometry!.firstMaterial!)
      root.addChildNode(node)
    }
  }
}

/// Train roses around the corner posts, then batch all gardens in world space.
/// Each spray uses its own house orientation and follows the bank's flowering season.
struct Ramblers {
  private var foliage = Array(repeating: Leaves(), count: 4)
  private var petals = Array(repeating: PetalMesh(), count: 3)

  mutating func train(on house: Node, at x: Double, phase: Double) {
    let side = x < 0 ? 1.0 : -1.0
    for branch in 0..<4 {
      let seed = Double(branch) * 1.73 + phase
      for i in 0..<23 {
        let t = Double(i) / 22
        let u = seed + t * 7
        let h = 0.18 + (1.35 + 0.38 * cos(seed)) * t + 0.1 * sin(u)
        let bend = 0.115 * sin(u) + 0.15 * cos(seed) + side * pow(t, 5) * 0.45
        let p = house.convertPosition(SCNVector3(x + bend, h, 1.13 + 0.08 * sin(u * 2)), to: nil)
        for j in 0...4 {
          let a = Double(j) * 1.2566 + 2.39996 * Double(i)
          let length = 0.112 + 0.042 * sin(a * 4.5 + u)
          foliage[(i + j + branch) % 4].blade(
            p.x, p.y, p.z, a, length, length * 0.42, 0.08 * cos(a + u) - 0.049)
        }
        guard i > 5 && (i + branch * 2) % 7 == 0 else { continue }
        let bud = SIMD3<Float>(Float(p.x), Float(p.y), Float(p.z + 0.136))
        for j in 0..<7 {
          let a = Float(j) * 2.39996 + Float(seed)
          let r: Float = j < 5 ? 0.037 : 0.016
          let offset = SIMD3<Float>(r * cos(a), r * sin(a), 0.04 - r)
          petals[j < 5 ? branch % 2 : 2].ellipsoid(
            bud + offset, SIMD3<Float>(0.029, 0.037, 0.021), simd_quatf(angle: a, axis: [0, 0, 1]))
        }
      }
    }
  }

  func install(in scene: Landscape) {
    for (layer, tint) in zip(foliage, ["476335", "789347", "364D30", "5A773D"]) {
      let geo = layer.mesh(tint)
      scene.leaves.append(geo.firstMaterial!)
      scene.root.addChildNode(Node(geometry: geo))
    }
    for (layer, tint) in zip(petals, ["D65A57", "EE9084", "FFBC83"]) {
      let material = SCNMaterial()
      material.diffuse.contents = color(tint)
      material.emission.contents = color(tint).blended(withFraction: 0.48, of: .black)
      scene.roseBlooms.addChildNode(layer.node(material))
    }
    scene.root.addChildNode(scene.roseBlooms)
  }
}
