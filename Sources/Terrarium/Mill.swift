import SceneKit

// The mill's axle, spill, droplets and surface turbulence share one local frame.
enum Mill {
  static let x = -6.53, y = 1.072, z = 1.98, yaw = -0.36
  static func toPond(_ u: Double, _ v: Double, _ w: Double) -> SCNVector3 {
    SCNVector3(x + u * cos(yaw) + w * sin(yaw), y + v, z - u * sin(yaw) + w * cos(yaw))
  }
  static let impact = toPond(1.37, -1.302, 0)
}

extension Landscape {
  func installWheel() {
    let axle = root.add(Mill.x, Mill.y, Mill.z)
    axle.eulerAngles.y = Mill.yaw
    var rim = WheelMesh()
    let oak = ["815236", "86573B", "784A32", "86543A"]
    let iron = "443C39"
    axle.add(0, 0, -0.97, SCNCylinder(radius: 0.147, height: 2.03), "573424").eulerAngles.x =
      Double.pi / 2
    let millBase = axle.add(0, -Mill.y, -2.15)
    let masonry = Node()
    let blocks = ["796F60", "81766A", "94826F", "7B7869"]
    for row in 0..<8 {
      let n = 3 + row % 2
      let width = 1.68 / Double(n)
      for j in 0..<n {
        let block = masonry.box(
          (Double(j) + 0.5) * width - 0.84, Double(row) * 0.196 - 0.21, 0, width - 0.009, 0.186,
          1.04, blocks[(row * 3 + j) % 4])
        block.eulerAngles.y = 0.013 * sin(Double(row + j) * 3.45)
        block.geometry?.firstMaterial?.granite()
      }
    }
    millBase.addChildNode(masonry.flattenedClone())
    millBase.box(0, 1.29, 0, 1.8, 0.122, 1.13, "795032")
    millBase.box(0, 1.419, 0, 1.72, 0.168, 1.045, "76503D")
    millBase.climber(0.719, 0.547, height: 1.41)
    // A paired cheek and triangular struts carry the axle back to the stone sill.
    for side in [-1.0, 1] {
      axle.box(side * 0.36, 0, -1.18, 0.158, 0.2, 1.12, "5D402C")
      axle.box(side * 0.36, -0.325, -1.18, 0.148, 0.148, 1.06, "744933").eulerAngles.x = -0.53
    }
    axle.box(0, -0.19, -0.74, 1.05, 0.18, 0.22, "724A2B")
    rim.pin(0, 0, 0.268, 0.886, "744C34")
    rim.pin(0, 0.45, 0.21, 0.064, iron)
    rim.pin(0, 0.51, 0.153, 0.091, "90603D")
    rim.pin(0, 0.568, 0.079, 0.044, "433631")
    for i in 0..<24 {
      rim.angle = Double(i) * Double.pi / 12
      let timber = oak[i % 4]
      rim.board(1.199, 0, 0.081, 0.275, 0.754, timber, lean: 0.19)
      rim.board(1.329, 0, 0.091, 0.032, 0.767, "AA7A50")
      for s in [-1.0, 1] {
        rim.board(1.162, s * 0.353, 0.304, 0.205, 0.094, oak[(i + 1) % 4])
        rim.board(1.248, s * 0.395, 0.329, 0.024, 0.037, "B08056")
        rim.board(1.069, s * 0.397, 0.282, 0.029, 0.036, "4F301E")
        if i % 3 == 0 {
          rim.board(0.66, s * 0.248, 0.141, 0.936, 0.123, timber)
          rim.board(0.677, s * 0.311, 0.018, 0.763, 0.014, "A26E4C", offset: -0.042)
          rim.board(1.152, s * 0.413, 0.094, 0.183, 0.024, iron)
        }
      }
      for h in [1.118, 1.205] { rim.pin(h, 0.433, 0.021, 0.026, "B09A7B") }
    }
    let geometry = rim.geometry()
    if preview {
      precondition(geometry.elements.count == 1 && geometry.boundingSphere.radius > 1.32)
      print("Wheel triangles", geometry.elements[0].primitiveCount)
    }
    wheel.geometry = geometry
    axle.addChildNode(wheel)
  }

  func fishingPier() {
    let pier = root.add(0, 0, 0)
    pier.name = "Anglers pier"
    let wharf = Node()
    let woods = ["986D52", "B08560", "8B6751", "BC906A", "997962"]
    // Reuse the wheel's chamfered extrusion, with the long axis across the
    // jetty. The whole walk remains a single mesh with per-board colour.
    var boards = WheelMesh()
    var nails = PetalMesh()
    let flat = simd_quatf(angle: 0, axis: [0, 1, 0])
    // The exposed end has been re-decked with wider oak. Eight replacement
    // boards span the same length as twelve old ones, starting at z = 3.76.
    for i in 0..<27 {
      let k = Double(i)
      let oak = i >= 19
      let pitch = oak ? 0.24 : 0.16
      let x = -4 + 0.032 * sin(k * 1.81)
      let z = oak ? 3.88 + (k - 19) * pitch : 0.80 + k * pitch
      let width = (oak ? 1.53 : 1.47) + 0.077 * cos(k * 1.97)
      let y = 0.06 + 0.006 * sin(k * 2.84)
      boards.board(
        y, -x, pitch - 0.012 + 0.005 * cos(k * 2.28), 0.142, width, woods[(i * 3 + i / 7) % 5],
        lean: 0.042 * sin(k * 1.37), offset: z)
      for side in [-1.0, 1] {
        let pos = SIMD3<Float>(Float(x + side * 0.55), Float(y + 0.071), Float(z + 0.019 * sin(k)))
        nails.ellipsoid(pos, [0.017, 0.006, 0.017], flat)
      }
    }
    let deck = boards.geometry()
    deck.firstMaterial?.shaderModifiers = [
      .surface: """
      #pragma body
      float3 plank=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz;
      float board=24.0+(plank.z-3.76)/(plank.z<3.76 ? 0.16 : 0.24);
      float row=floor(board);
      float warp=sin(5.1*plank.x+row*17.62)+0.31*sin(plank.x*13.3+row);
      float grain=sin(plank.z*173.0+plank.y*146.0+2.1*warp);
      float wear=0.5+0.5*cos(plank.x*6.8+row*6.11+warp);
      float seam=abs(fract(board)-0.5);
      float edge=1.0-0.52*smoothstep(0.35,0.48,seam);
      float2 lampOffset=plank.xz-float2(-4.627,5.00);
      float pool=exp(-2.7*dot(lampOffset,lampOffset))*smoothstep(0.013,0.116,plank.y);
      float foot=smoothstep(0.10,0.246,length(lampOffset));
      float creel=smoothstep(0.116,0.237,length(plank.xz-float2(-4.12,5.16)));
      float tone=(0.86+0.135*grain+0.21*wear)*edge*(0.43+0.57*min(foot,creel));
      _surface.diffuse.rgb*=tone;
      _surface.emission.rgb=_surface.diffuse.rgb*0.069+tone*pool*float3(0.49,0.157,0.033);
      """
    ]
    let deckNode = Node(geometry: deck)
    deckNode.eulerAngles.y = -.pi / 2
    pier.addChildNode(deckNode)
    let iron = SCNMaterial()
    iron.diffuse.contents = color("543929")
    pier.addChildNode(nails.node(iron))

    func binding(_ radius: Double, _ cord: Double) -> SCNTorus {
      let hoop = SCNTorus(ringRadius: radius, pipeRadius: cord)
      hoop.ringSegmentCount = 18
      hoop.pipeSegmentCount = 5
      return hoop
    }
    for s in [-1.0, 1] {
      let x = -4 + s * 0.637
      wharf.box(x, -0.057, 3.20, 0.13, 0.179, 5.06, "5E4031")
      for z in [1.7, 3.3, 5.54] {
        let h = 0.417 + 0.061 * cos(z * 5 + s)
        let pile = SCNCylinder(radius: 0.098, height: 1.14)
        pile.radialSegmentCount = 13
        wharf.add(x, h - 0.57, z, pile, "795841")
        pile.firstMaterial?.shaderModifiers = [
          .surface: """
          #pragma body
          float3 wood=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz;
          float fibre=sin(wood.x*178.0+wood.z*223.0+sin(12.0*wood.y));
          float dry=smoothstep(-0.215,-0.083,wood.y+0.016*fibre);
          _surface.diffuse.rgb*=(0.88+0.18*fibre)*(0.40+0.60*dry);
          """
        ]
        wharf.add(x, h, z, SCNCylinder(radius: 0.091, height: 0.017), "C58F58")
        for j in 1...3 {
          wharf.add(
            x, h + 0.009, z, binding(0.023 * Double(j), 0.003), "946843")
          if s < 0 && z > 3.2 {
            wharf.add(
              x, h - 0.035 * Double(j) - 0.029, z, binding(0.10, 0.019),
              "BC9063")
          }
        }
      }
    }
    let edge = pier.add(-4.627, 0.125, 5.00)
    edge.add(0, 0.124, 0, SCNCylinder(radius: 0.158, height: 0.248), "5A3625")
    edge.add(0, 0.254, 0, SCNCylinder(radius: 0.189, height: 0.032), "A06D3E")
    // Brass cap, bail and thin corner straps around the lantern glass.
    let lamp = pier.add(-4.627, 0.546, 5.00)
    lamp.name = "Pier lantern"
    lamp.box(0, 0, 0, 0.153, 0.252, 0.153, "FFD487")
    for side in [-1.0, 1] {
      lamp.box(0, side * 0.137, 0, 0.213, 0.03, 0.213, "4D352C")
      lamp.box(0, side * 0.116, 0, 0.178, 0.012, 0.178, "CD8B45")
      for end in [-1.0, 1] {
        lamp.box(side * 0.077, 0, end * 0.077, 0.018, 0.255, 0.018, "68432E")
      }
    }
    let cap = SCNCone(topRadius: 0.052, bottomRadius: 0.142, height: 0.073)
    cap.radialSegmentCount = 8
    lamp.add(0, 0.188, 0, cap, "473635")
    lamp.add(0, 0.269, 0, binding(0.055, 0.009), "D69C5A").eulerAngles.x = .pi / 2
    pier.haze(-4.627, 0.546, 5.14, 1.53, "FF9639", 0.49)
    let light = SCNLight()
    light.type = .omni
    light.color = color("FFAD52")
    light.attenuationEndDistance = 2.5
    pier.add(-4.627, 0.546, 5.14).light = light
    lamps.append(light)
    // Keep the creel in front of the walker’s stopping point, clear of
    // both the lantern silhouette and the reflection of the millrace.
    let basket = pier.add(-4.12, 0.135, 5.16)
    basket.name = "Fishing creel"
    basket.eulerAngles.y = 0.94
    basket.add(0, 0.036, 0, SCNCylinder(radius: 0.138, height: 0.062), "35231B")
    for i in 0..<14 {
      let a = Double(i) * Double.pi / 7
      let slat = basket.box(0.154 * sin(a), 0.151, 0.154 * cos(a), 0.068, 0.302, 0.027, woods[i % 5])
      slat.eulerAngles.x = 0.092
      slat.eulerAngles.y = a
    }
    for h in [0.041, 0.233, 0.302] {
      basket.add(0, h, 0, binding(0.151 + 0.092 * h, 0.015), h == 0.302 ? "DEB37E" : "4E3930")
    }
    let bail = basket.add(0, 0.278, 0, binding(0.177, 0.012), "B58048")
    bail.eulerAngles.x = 1.47
    bail.scale.z = 1.22
    // A coiled mooring line tucked against the mill side of the walk.
    for i in 0..<5 {
      let k = Double(i)
      let coil = wharf.add(-4.512 + 0.007 * cos(k), 0.151 + 0.031 * k, 4.137 + 0.009 * sin(k),
        binding(0.124 + 0.012 * cos(2.6 * k), 0.018), i % 2 == 0 ? "B28452" : "CD9F69")
      coil.scale.z = 1.19
      coil.eulerAngles.x = 0.079 * sin(k)
    }
    pier.addChildNode(wharf.flattenedClone())
  }

  /// A shallow film follows the tips of the wheel, separating into a lacy
  /// curtain as the paddles turn underneath. Both surfaces share one draw.
  func spillway() {
    let flow = root.add(Mill.x, Mill.y, Mill.z)
    flow.eulerAngles.y = Mill.yaw
    var points = [SCNVector3]()
    var uv = [CGPoint]()
    var triangles = [Int32]()
    let columns = 18
    for layer in 0...1 {
      let front = Double(layer)
      for j in 0...32 {
        // Equal flight-time intervals give a natural acceleration in the fall.
        let t = Double(j) / 32
        let fall = 0.42 * t + 0.58 * t * t
        let reach = 0.91 + 0.46 * (1 - pow(1 - t, 2.68)) + 0.034 * sin(.pi * t)
        let spray = Ground.fade((t - 0.92) / 0.08)
        for i in 0...columns {
          let across = Double(i) / Double(columns)
          let seed = Double(i) * 2.73 + 6 * t + front * 4
          let width = 0.35 - 0.087 * fall + 0.072 * spray
          let z = (2 * across - 1) * width + 0.014 * sin(seed) + 0.033 * front * sin(7 * t)
          let y = 0.92 - 2.26 * fall + 0.048 * sin(seed * 0.83) * (1 - t)
          let x =
            reach + (front - 0.5) * (0.079 + 0.12 * spray)
            + (0.016 + 0.025 * t) * sin(seed * 0.51) + 0.013 * cos(seed * 1.76)
          let index = Int32(points.count)
          points.append(SCNVector3(x, y, z))
          uv.append(CGPoint(x: across, y: t + 2 * front))
          if i > 0 && j > 0 {
            let above = index - Int32(columns + 1)
            triangles += [above - 1, index - 1, above, above, index - 1, index]
          }
        }
      }
    }
    let sheets = SCNGeometry(
      sources: [.init(vertices: points), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: triangles, primitiveType: .triangles)])
    let stream = flow.add(0, 0, 0, sheets, "C8E6EC")
    stream.categoryBitMask = 2
    stream.castsShadow = false
    let mat = sheets.firstMaterial!
    mat.isDoubleSided = true
    mat.lightingModel = .constant
    mat.blendMode = .alpha
    mat.writesToDepthBuffer = false
    mat.shaderModifiers = [
      .fragment: """
      #pragma arguments
      float clockTime;
      #pragma transparent
      #pragma body
      float2 path = _surface.diffuseTexcoord;
      float layer = step(1.5,path.y);
      float t = path.y - 2.0*layer;
      float beat = clockTime*4.08;
      float drift = t*8.0 - clockTime*5.7 + layer*3.2;
      float u = path.x + 0.019*sin(2.1*drift + path.x*21.0) + 0.023*sin(drift*0.72);
      float rib = sin(u*26.0 + 0.83*sin(drift*1.3) + layer*1.4);
      float strand = cos(u*77.0 + 1.32*drift + rib);
      float flash = sin(3.2*drift + 17.0*u) * cos(u*48.0 + drift);
      float lace = smoothstep(-0.32,0.86,rib*0.79 + strand*0.57 + 0.36*flash);
      float edge = smoothstep(0.0,0.16,min(path.x,1.0-path.x));
      float surge = 0.91 + 0.09*cos(beat - 4.0*t);
      float crest = smoothstep(0.91,0.997,t+0.027*flash+0.024*rib);
      float sheen = smoothstep(0.58,1.26,0.59*strand+0.61*rib+0.39*flash);
      float3 glass = mix(float3(0.041,0.105,0.161),float3(0.17,0.33,0.45),lace);
      float3 foam = float3(0.50,0.70,0.83);

      float opacity = edge*smoothstep(0.0,0.24,t)*surge*(0.14+0.47*lace+0.26*crest);
      _output.color = float4(mix(glass,foam,0.68*sheen+0.31*crest)*opacity,opacity);
      """
    ]
    spill = mat
  }
}
