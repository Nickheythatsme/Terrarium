import SceneKit
import Village

extension Mill {
  // Skew the upstream end into the mill wall, leaving the outlet square
  // to the buckets. Apply the same transform to the water surface.
  static let skew = 0.82
  static func channelX(_ x: Double, _ z: Double) -> Double {
    x + skew * (z + 0.27)
  }
}

extension Node {
  // The wooden launder crosses the gap between the stone pier and the
  // buckets. Work in axle coordinates so the mouth follows the wheel.
  func headrace(gate: Node) {
    let frame = Node()
    var trough = WheelMesh()
    // Keep the inside of the cheek continuous up to the water line. Short
    // lengths of split oak above it can wear unevenly without opening holes.
    let joints = [-4.59, -3.84, -2.82, -1.78, -0.83, -0.39, -0.27]
    let cheeks = ["746250", "837062", "776052", "886E58", "796654", "867263"]
    for side in [-1.0, 1] {
      let x = 0.33 + side * 0.304
      for z in [-0.99, -0.69] {
        frame.box(x, 0.95, z, 0.126, 1.08, 0.139, "764D31")
        frame.box(x, 1.27, z, 0.136, 0.062, 0.151, "493B32")
      }
      frame.box(x, 0.94, -1.29, 0.107, 0.107, 1.09, "96633F").eulerAngles.x = 0.78
      trough.board(1.443, -2.43, 0.093, 0.085, 4.32, "564A41", offset: x)
      trough.board(1.527, -2.43, 0.061, 0.116, 4.32, "635248", offset: x)
      for i in cheeks.indices {
        let a = joints[i], b = joints[i + 1]
        let phase = Double(i) * 2.18 + side
        let top = 1.697 + 0.012 * sin(phase) + 0.009 * cos(phase * 3.3)
        let width = 0.067 + 0.006 * cos(phase)
        trough.board((top + 1.58) / 2, (a + b) / 2, width, top - 1.58, b - a - 0.003,
          cheeks[i], lean: 0.042 * sin(phase), offset: x)
        trough.board(top, (a + b) / 2, width + 0.012, 0.024, b - a - 0.008,
          i % 2 == 0 ? "9B8A6F" : "9C8062", lean: 0.061 * cos(phase), offset: x)
      }
      for z in joints.dropFirst().dropLast() {
        trough.board(1.565, z, 0.093, 0.292, 0.058, "474645", offset: x)
        for y in [1.506, 1.642] {
          frame.ball(x + side * 0.048, y + 0.0126 * (-0.27 - z), z, 0.014, 0.018, 0.018, "B69B76")
        }
      }
    }
    trough.board(1.458, -2.43, 0.624, 0.072, 4.32, "55443A", offset: 0.33)
    for z in [-3.82, -1.65, -0.87] {
      frame.box(0.33, 1.364 + 0.0126 * (-0.27 - z), z, 0.91, 0.087, 0.127, "794931")
    }
    // The gate slides between two iron guides above the sill. Even when
    // the stones are disengaged the bottom slot lets the wheel turn.
    let sill = Mill.channelX(0.33, -0.44)
    for side in [-1.0, 1] {
      let x = sill + side * 0.317
      box(x, 1.778, -0.44, 0.086, 0.61, 0.105, "805035")
      box(x, 1.82, -0.379, 0.053, 0.476, 0.021, "41352E")
      ball(x, 1.993, -0.361, 0.019, 0.019, 0.015, "DBA765")
      gate.box(side * 0.183, 0.11, 0.035, 0.033, 0.219, 0.025, "554333")
    }
    box(sill, 2.05, -0.44, 0.84, 0.081, 0.144, "A76C45")
    gate.box(0, 0.11, 0, 0.564, 0.22, 0.063, "AF6837")
    gate.box(0, 0.305, 0, 0.056, 0.48, 0.047, "745536")
    gate.box(0, 0.553, 0, 0.166, 0.041, 0.057, "CA9554")
    gate.position = SCNVector3(sill, Mill.closed, -0.44)
    addChildNode(gate)
    for child in frame.childNodes + gate.childNodes {
      guard let mat = child.geometry?.firstMaterial, let tint = mat.diffuse.contents as? NSColor
      else { continue }
      mat.emission.contents = tint.blended(withFraction: 0.75, of: .black)
    }
    let outlet = frame.flattenedClone()
    let timber = trough.geometry()
    // A wavering damp line and cool sky glints pick out the wet grain under
    // the splash lip. Lift the head by the same amount as the upstream film.
    timber.firstMaterial?.shaderModifiers = [
      .geometry: """
      #pragma body
      float3 p = _geometry.position.xyz;
      float ripple = sin(7.6*p.z + 21.3*p.x) + 0.4*cos(18.5*p.z);
      _geometry.position.y += 0.0126*(-0.27-p.z)+0.007*ripple*smoothstep(1.59,1.69,p.y);
      """,
      .surface: """
      #pragma body
      float2 p = _surface.diffuseTexcoord;
      float y = (scn_frame.inverseViewTransform*float4(_surface.position,1.0)).y;
      float curl = sin(7.2*p.y+11.0*p.x)+0.6*sin(16.1*p.y+4.2*p.x);
      float grain = sin(166.0*p.x+2.7*curl);
      float wet = 1.0-smoothstep(2.60,2.75,y+0.032*curl+0.021*grain);
      float sheen = smoothstep(0.71,1.0,grain)*wet;
      _surface.diffuse.rgb *= (0.96+0.13*grain+0.061*curl)*(1.0-0.35*wet);
      _surface.emission.rgb = 0.16*_surface.diffuse.rgb + (wet+sheen)*float3(0.003,0.007,0.011);
      """
    ]
    outlet.addChildNode(Node(geometry: timber))

    // Train the mill's ivy over the downstream face, clear of the sliding
    // gate and buckets. The stems follow the outside cheek.
    var tendrils = EdgeLeaves()
    for (z, length, bend) in [(-2.53, 0.52, 0.11), (-2.23, 0.36, -0.06),
                              (-1.87, 0.68, 0.14), (-1.62, 0.43, -0.11), (-1.42, 0.31, 0.06)] {
      tendrils.shoot(z, 0, length, bend, phase: z * 7.35)
    }
    let trellis = outlet.add(0.681, 1.71, 0)
    trellis.eulerAngles.y = .pi / 2
    let ivy = Node(geometry: tendrils.geometry("81934C"))
    ivy.eulerAngles.z = .pi
    trellis.addChildNode(ivy)
    var transform = matrix_identity_float4x4
    transform.columns.2.x = Float(Mill.skew)
    transform.columns.3.x = Float(Mill.channelX(0, 0))
    outlet.simdTransform = transform
    addChildNode(outlet)
  }
}

extension Mill {
  static let closed = 1.534
  static let travel = 0.153

  // Derive the lift from the actual delivery time so that pausing and
  // reloading mid-turn preserve both the gate and the increased flow.
  static func lift(_ world: World) -> Double {
    guard let start = world.mill?.hopper?.received else { return 0 }
    let elapsed = world.time - start
    let remaining = 2 * Double.pi / GrainMill.angularSpeed - elapsed
    return Ground.fade(min(elapsed, remaining) / 2)
  }
}
