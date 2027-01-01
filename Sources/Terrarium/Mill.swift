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
    axle.name = "Mill machinery"
    axle.eulerAngles.y = Mill.yaw
    axle.headrace(gate: millGate)
    var rim = WheelMesh()
    let oak = ["815236", "86573B", "784A32", "86543A"]
    let iron = "443C39"
    axle.add(0, 0, -0.49, SCNCylinder(radius: 0.147, height: 1.05), "573424").eulerAngles.x =
      Double.pi / 2
    // A narrow bearing pier behind the wheel leaves the cart lane open
    // between the mill door and the wood yard.
    let millBase = axle.add(0, -Mill.y, -0.84)
    millBase.scale = SCNVector3(0.73, 1, 0.51)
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
    // The bearing seats directly in the stone pier.
    for side in [-1.0, 1] {
      axle.box(side * 0.272, 0, -0.574, 0.158, 0.2, 0.14, "5D402C")
    }
    axle.box(0, -0.19, -0.57, 0.84, 0.18, 0.14, "724A2B")
    rim.pin(0, 0, 0.266, 0.886, "644634")
    rim.pin(0, 0.45, 0.251, 0.064, iron)
    rim.pin(0, 0.481, 0.231, 0.036, "98694B")
    rim.pin(0, 0.54, 0.138, 0.098, "6B462F")
    rim.pin(0, 0.591, 0.111, 0.014, "996B4B")
    rim.pin(0, 0.603, 0.051, 0.025, "514B48")
    let felloes = ["946949", "976E4E", "895E44", "946448"]
    for i in 0..<24 {
      rim.angle = Double(i) * Double.pi / 12
      let timber = oak[i % 4]
      rim.board(1.170, 0, 0.078, 0.302, 0.704, timber, lean: 0.19)
      rim.board(1.315, 0, 0.092, 0.028, 0.708, "A37D58", offset: -0.027)
      if i % 3 == 0 {
        for s in [-1.0, 1] {
          rim.felloe(s * 0.369, tint: s > 0 ? felloes[(i / 3) % 4] : "5B402E")
          rim.board(0.651, s * 0.246, 0.155, 0.918, 0.131, s > 0 ? "916648" : "503729")
        }
        rim.board(0.619, 0.313, 0.015, 0.764, 0.012, "BA8D68", offset: -0.061)
        // Oak splice plates over the spoke ends with blackened, peened iron bolts.
        rim.board(1.103, 0.435, 0.161, 0.313, 0.044, "513827")
        rim.board(1.110, 0.456, 0.148, 0.302, 0.041, "A27755")
        for h in [1.056, 1.171] {
          rim.pin(h, 0.480, 0.032, 0.014, "372E29")
          rim.pin(h, 0.494, 0.022, 0.021, "535860")
          rim.pin(h, 0.506, 0.013, 0.005, "88929B")
        }
        rim.pin(0.194, 0.499, 0.012, 0.013, iron)
      } else {
        rim.pin(1.148, 0.436, 0.014, 0.012, iron)
      }
    }
    let geometry = rim.geometry(rotating: true)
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
        nails.ellipsoid(pos, [0.019, 0.008, 0.018], flat)
      }
    }
    let deck = boards.geometry()
    // The walk and its shadows share one surface. The end-facing board
    // carries the same grain around its bevel and down its exposed lip.
    pierDeck = deck.firstMaterial!
    pierDeck.shaderModifiers = [
      .surface: """
      #pragma arguments
      float3 resident0;
      float3 resident1;
      float3 resident2;
      float3 resident3;
      float3 resident4;
      #pragma body
      float3 plank=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz;
      float pitch=plank.z<3.76 ? 0.16 : 0.24;
      float board=19.0+(plank.z-3.76)/pitch;
      float row=floor(board);
      float along=plank.x+4.0-0.032*sin(row*1.81);
      float across=(fract(board)-0.5)*pitch;
      float height=plank.y-0.06-0.006*sin(row*2.84);
      float2 burl=float2((along-0.49*sin(row*2.3))*0.43,across-0.061*cos(row*1.3));
      float knot=exp(-390.0*dot(burl,burl))*smoothstep(0.025,0.062,height);
      float warp=sin(5.1*plank.x+row*17.62)+0.31*sin(plank.x*13.3+row);
      float fibre=across*139.0+height*121.0+2.2*warp+47.0*burl.y*knot+row;
      float grain=sin(fibre+0.93*sin(0.57*fibre+warp))+0.52*sin(2.13*fibre+warp);
      float patina=0.5+0.5*cos(along*6.8+row*6.11+warp);
      float crack=1.0-smoothstep(0.001,0.005,abs(across-0.038*sin(row*5.1)-0.004*warp));
      crack*=smoothstep(0.43,0.71,abs(along));
      float2 stud=float2(abs(along)-0.55,across-0.019*sin(row));
      float rust=exp(-640.0*dot(stud,stud))*smoothstep(0.034,0.06,height);
      float edge=1.0-0.45*smoothstep(0.36,0.50,abs(fract(board)-0.5))
        *smoothstep(0.052,0.070,height);
      float tone=(0.86+0.115*grain+0.21*patina-0.40*knot-0.32*crack)*edge;
      float2 lampOffset=plank.xz-float2(-4.627,5.00);
      float2 basket=plank.xz-float2(-4.12,5.16);
      float contact=0.36+0.64*min(smoothstep(0.12,0.248,length(lampOffset)),
        smoothstep(0.116,0.237,length(basket)));
      float2 pileDist=float2(abs(plank.x+4.0)-0.692,plank.z-5.59);
      contact*=0.43+0.57*smoothstep(0.12,0.264,length(pileDist));
      contact*=0.48+0.52*smoothstep(0.095,0.196,length(plank.xz-float2(-4.51,4.14)));
      float3 residents[5]={resident0,resident1,resident2,resident3,resident4};
      for(int i=0;i<5;i++){
        float3 delta=(plank-residents[i])*float3(2.8,4.0,3.92);
        contact*=1.0-0.79*exp(-1.92*dot(delta,delta));
      }
      float crossLight=basket.y-0.31*basket.x;
      float shade=exp(-20.0*crossLight*crossLight)
        *smoothstep(-0.06,0.14,basket.x)*(1.0-smoothstep(0.21,0.76,basket.x));
      float pool=exp(-2.25*dot(lampOffset,lampOffset))*smoothstep(0.013,0.116,plank.y);
      tone*=contact*(1.0-0.33*shade);
      _surface.diffuse.rgb*=tone*(1.0-rust*float3(0.30,0.55,0.64));
      _surface.emission.rgb=_surface.diffuse.rgb*0.067
        +tone*pool*(1.0-0.88*shade)*float3(0.70,0.269,0.054);
      """
    ]
    let deckNode = Node(geometry: deck)
    deckNode.eulerAngles.y = -.pi / 2
    pier.addChildNode(deckNode)
    let iron = SCNMaterial()
    iron.diffuse.contents = color("402F29")
    iron.specular.contents = color("957463")
    iron.shininess = 0.31
    pier.addChildNode(nails.node(iron))

    func binding(_ radius: Double, _ cord: Double) -> SCNTorus {
      let hoop = SCNTorus(ringRadius: radius, pipeRadius: cord)
      hoop.ringSegmentCount = 18
      hoop.pipeSegmentCount = 5
      return hoop
    }
    let line = SCNMaterial()
    line.lightingModel = .lambert
    line.diffuse.contents = color("D2A770")
    line.shaderModifiers = [
      .surface: """
      #pragma body
      float2 strand=_surface.diffuseTexcoord;
      float twist=sin(6.2831853*(strand.x*27.0+strand.y*3.0));
      _surface.diffuse.rgb*=0.80+0.19*twist-0.14*smoothstep(0.64,1.0,-twist);
      _surface.emission.rgb=_surface.diffuse.rgb*0.09;
      """
    ]
    var piles = PierPiles()
    for s in [-1.0, 1] {
      wharf.box(-4 + s * 0.637, -0.057, 3.20, 0.13, 0.179, 5.06, "5E4031")
      for z in [1.7, 3.3, 5.59] {
        let outer = z > 5
        let x = -4 + s * (outer ? 0.692 : 0.656)
        let h = (outer ? 0.487 : 0.399) + 0.057 * cos(z * 5 + s)
        let r = (outer ? 0.132 : 0.113) + 0.004 * sin(x + z)
        piles.trunk(x: x, z: z, height: h, radius: r)
        guard outer || (s < 0 && z > 3.2) else { continue }
        let turns = s < 0 ? 3 : 2
        for j in 0..<turns {
          let y = h - 0.091 - 0.038 * Double(j)
          let loop = wharf.add(x, y, z, binding(r + 0.012, 0.021))
          loop.geometry?.firstMaterial = line
          loop.eulerAngles.z = 0.046 * s
          loop.eulerAngles.x = -0.071 + 0.012 * Double(j)
        }
        // One diagonal turn cinches the wrap toward the bottom of each post.
        let tie = wharf.add(x, h - 0.119, z, binding(r + 0.039, 0.016))
        tie.geometry?.firstMaterial = line
        tie.eulerAngles.z = -0.25 * s
        tie.eulerAngles.x = 0.13
      }
    }
    pier.addChildNode(piles.node())
    let edge = pier.add(-4.627, 0.125, 5.00)
    let stand = edge.add(0, 0.124, 0, SCNCylinder(radius: 0.158, height: 0.248), "80482D")
    stand.geometry?.firstMaterial?.shaderModifiers = [
      .surface: """
      #pragma body
      float2 uv=_surface.diffuseTexcoord;
      float fibre=sin(uv.x*175.93+0.84*sin(uv.y*5.0+uv.x*17.0));
      float stave=0.78+0.18*fibre+0.13*cos(uv.x*37.699);
      _surface.diffuse.rgb*=stave;
      _surface.emission.rgb=stave*float3(0.10,0.033,0.007);
      """
    ]
    for h in [0.039, 0.206] {
      wharf.add(-4.627, 0.125+h, 5.00, binding(0.158, 0.011), "503A2E")
    }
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
    pier.haze(-4.627, 0.546, 5.14, 1.16, "FF9639", 0.36)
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
  /// curtain as the paddles turn underneath. The third UV band is the
  /// broken crown around the impact. All three surfaces share one draw.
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
        let lip = sqrt(1.344 * 1.344 - pow(max(0, 0.92 - 2.26 * fall), 2))
        let reach = lip + 0.026 * t
        let spray = Ground.fade((t - 0.92) / 0.08)
        for i in 0...columns {
          let across = Double(i) / Double(columns)
          let seed = Double(i) * 2.73 + 6 * t + front * 4
          let width = 0.277 - 0.041 * fall + 0.083 * spray
          let z = (2 * across - 1) * width + 0.014 * sin(seed) + 0.033 * front * sin(7 * t)
          let y = 0.92 - 2.26 * fall + 0.048 * sin(seed * 0.83) * (1 - t)
          let x =
            reach + (front - 0.5) * (0.05 + 0.035 * t + 0.12 * spray)
            + (0.011 + 0.024 * t) * sin(seed * 0.51) + 0.009 * cos(seed * 1.76)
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
    // Flatten the outgoing splash as it meets the pond. The near and far
    // sides of this ellipse line up with the ends of the paddles.
    let segments = 56
    for row in 0...8 {
      let f = Double(row) / 8
      for i in 0...segments {
        let u = Double(i) / Double(segments)
        let a = 2 * Double.pi * u
        let ridges = sin(11 * a) * cos(6 * a) + 0.31 * cos(23 * a)
        let radius = (0.09 + 0.58 * f) * (1 + 0.125 * ridges)
        let crest = (0.12 + 0.086 * ridges) * sin(pow(f, 0.66) * .pi)
        let x = 1.37 + cos(a) * radius * 0.91 + f * 0.08
        let z = sin(a) * (radius + 0.15)
        let y = -1.302 + crest + 0.056 * (1 - f) - 0.012 * f
        let index = Int32(points.count)
        points.append(SCNVector3(x, y, z))
        uv.append(CGPoint(x: u, y: 4 + f))
        if i > 0 && row > 0 {
          let above = index - Int32(segments + 1)
          triangles += [above - 1, index - 1, above, above, index - 1, index]
        }
      }
    }
    // Carry the water down the trough, let it fall onto the crown, then
    // fan it out over the advancing buckets until it meets the spill.
    for j in 0...40 {
      let d = Double(j - 18)
      for i in 0...columns {
        let u = Double(i) / Double(columns)
        let across = u - 0.5
        let x, y, z: Double
        if d <= 0 {
          z = -0.27 + d * 0.238
          x = Mill.channelX(0.33 + across * 0.54, z)
          y = 1.60 - d * 0.003
        } else if d <= 8 {
          let t = d / 8
          x = 0.33 + across * 0.54
          y = 1.60 - 0.286 * t * t
          z = -0.27 + 0.34 * t
        } else {
          let t = (d - 8) / 14
          let a = 0.25 + 0.74 * t + 0.20 * across * (1 - t)
          x = 1.353 * sin(a)
          y = 1.353 * cos(a)
          z = 0.07 * (1 - t) - across * 0.544 * min(1, 3 * t)
        }
        let k = Int32(points.count)
        points.append(SCNVector3(x, y + 0.012 * sin(22 * u + 0.86 * d), z))
        uv.append(CGPoint(x: u, y: 6 + Double(j) / 40))
        if j > 0 && i > 0 {
          let prev = k - Int32(columns + 1)
          triangles += [prev - 1, k - 1, prev, prev, k - 1, k]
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
      float sluice;
      #pragma transparent
      #pragma body
      float2 path = _surface.diffuseTexcoord;
      float3 foam = float3(0.59,0.74,0.96);
      if (path.y > 5.5) {
        float travel = path.y - 6.0;
        float phase = travel * 36.0 - clockTime * 7.1;
        float eddy = sin(phase + 1.4*sin(17.0*path.x + phase*0.21));
        float strand = cos(61.0*path.x + 1.9*eddy) * cos(phase*2.0);
        float glint = smoothstep(0.28,1.3,0.56*eddy + strand);
        float fall = smoothstep(0.42,0.54,travel);
        float alpha = (0.67-0.44*fall+0.42*glint)*(1.0-smoothstep(0.88,1.0,travel));
        alpha *= smoothstep(0.0,0.09,min(path.x,1.0-path.x));
        _output.color = float4(mix(float3(0.032,0.09,0.15),foam,0.16*fall+0.72*glint+0.11*sluice)*alpha,alpha);
      } else if (path.y > 3.5) {
        float f = path.y - 4.0;
        float a = 6.2831853*path.x;
        float phase = 13.0*f - 8.2*clockTime;
        float froth = sin(19.0*a + 0.75*sin(phase)) * cos(7.0*a + phase);
        float speckle = sin(41.0*a-1.3*phase) * sin(3.1*phase+7.0*a);
        float wash = 0.49 + 0.32*froth + 0.23*speckle + 0.09*cos(2.0*phase);
        float density = 1.0-smoothstep(0.16,0.96,f-0.21*sluice-0.27*froth-0.13*speckle);
        float alpha = density*(0.39+0.55*smoothstep(0.15,0.8,wash));
        _output.color = float4(foam*alpha*(0.53+0.49*wash),alpha);
      } else {
      float layer = step(1.5,path.y);
      float t = path.y - 2.0*layer;
      float beat = clockTime*4.08;
      float drift = t*8.0 - clockTime*5.7 + layer*3.2;
      float u = path.x + 0.019*sin(2.1*drift + path.x*21.0) + 0.023*sin(drift*0.72);
      float rib = sin(u*26.0 + 0.83*sin(drift*1.3) + layer*1.4);
      float strand = cos(u*92.0 + 1.32*drift + rib);
      float silk = cos(157.0*u + 0.84*drift)*sin(5.0*drift-13.0*u);
      float flash = sin(3.2*drift + 17.0*u) * cos(u*48.0 + drift);
      float lace = smoothstep(-0.32,0.86,rib*0.79 + strand*0.57 + 0.36*flash);
      float edge = smoothstep(0.0,0.16,min(path.x,1.0-path.x));
      float surge = 0.91 + 0.09*cos(beat - 4.0*t);
      float crest = smoothstep(0.91,0.997,t+0.027*flash+0.024*rib);
      float sheen = smoothstep(0.58,1.26,0.59*strand+0.61*rib+0.39*flash);
      float3 glass = mix(float3(0.046,0.091,0.168),float3(0.20,0.30,0.47),lace);
      // Twenty-four lips rotating clockwise at the mill's 0.17 radians per
      // second. Catch the sky as each one tips, then let the water break free.
      float height = 0.92-2.26*(0.42*t+0.58*t*t);
      float trough = cos(24.0*asin(height/1.344)+beat+0.21*flash);
      float lip = smoothstep(0.72,0.998,trough)*(1.0-smoothstep(0.44,0.61,t));
      float freefall = smoothstep(0.42,0.86,t);
      float filament = smoothstep(0.46,1.0,0.76*strand+0.51*silk+0.22*rib);
      float shine = min(1.0,0.31*sheen+0.49*filament+0.27*lip+0.64*crest+0.16*sluice);
      float weight = 0.053+0.15*lace+0.30*lip+0.20*filament
                   + freefall*(0.069+0.24*lace)+0.28*crest;
      float opacity = edge*smoothstep(0.0,0.14,t)*surge*min(0.95,weight*(1.0+0.64*sluice)+0.08*sluice);
      _output.color = float4(mix(glass,foam,shine)*opacity,opacity);
      }
      """
    ]
    spill = mat
  }
}
