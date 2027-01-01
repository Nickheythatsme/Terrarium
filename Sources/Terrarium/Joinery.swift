import SceneKit

extension Node {
  func chimney(_ offset: Double) {
    let stack = add(offset, 2.49, -0.30)
    stack.name = "Chimney"
    stack.scale.y = 1.01 + 0.12 * sin(18 * offset)
    stack.box(0, 0.298, 0, 0.382, 1.06, 0.395, "746356")
    let brick = ["A78972", "B79275", "B59280", "988574", "CEAA8C"]
    for row in 0..<7 {
      let count = row == 5 ? 1 : 2
      let y = Double(row) * 0.159 - 0.147
      for i in 0..<count {
        let split = row % 2 == 0 ? 0.61 : 0.39
        let size = 0.444 * (count == 1 ? 1 : (i == 0 ? split : 1 - split))
        let block = stack.box(
          (i == 0 ? -1.0 : 1.0) * (0.222 - size / 2), y, 0, size - 0.004, 0.157, 0.44,
          brick[(row * 7 + i) % 5])
        let m = block.geometry?.firstMaterial
        m?.limewash()
        m?.emission.contents = color(brick[(row * 7 + i) % 5]).blended(
          withFraction: 0.55, of: .black)
        block.eulerAngles.y = 0.04 * sin(Double(row) * 2.7)
      }
    }
    let coping = stack.box(0, 0.956, 0, 0.534, 0.134, 0.54, "BBA28F")
    coping.geometry?.firstMaterial?.limewash()
    coping.geometry?.firstMaterial?.emission.contents = color("634A39")
    let pot = stack.add(
      0, 1.10, 0, SCNCone(topRadius: 0.082, bottomRadius: 0.111, height: 0.188), "AE5539")
    pot.geometry?.firstMaterial?.emission.contents = color("512D1D")
    stack.add(0, 1.181, 0, SCNTorus(ringRadius: 0.092, pipeRadius: 0.024), "C78356")
    stack.add(0, 1.195, 0, SCNCylinder(radius: 0.075, height: 0.008), "382923")
  }

  func climber(_ x: Double, _ z: Double, height: Double) {
    let bush = add(x, 0, z)
    let greens = ["4A733D", "668449", "85954B", "385B37", "647F43"]
    let palette = greens.map { tint in
      let m = SCNMaterial()
      m.name = "canopy" + tint
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.62, of: .black)
      return m
    }
    let growth = Node()
    for k in 0..<48 {
      let f = Double(k) / 47
      let u = f * height
      let a = Double(k) * 2.39996
      let spread = 0.154 + 0.12 * sin(f * 9.8) + 0.23 * f * f
      let px = cos(a) * spread + 0.27 * pow(f, 6)
      let pz = 0.09 * sin(a) + 0.07
      let blade = growth.ball(px, u, pz, 0.063, 0.104, 0.042, greens[k % 5])
      blade.eulerAngles.z = sin(a) * 0.91
      blade.geometry?.firstMaterial = palette[k % 5]
      if k % 7 == 0 && k > 6 {
        let blossom = growth.ball(
          px, u, pz + 0.073, 0.053, 0.051, 0.036, k % 2 == 1 ? "FFA6A8" : "ECD7C3")
        blossom.geometry?.firstMaterial?.emission.contents = color("87413C")
      }
    }
    bush.addChildNode(growth.flattenedClone())
  }

  /// The old grain store projects beyond the wheel house.
  func millGable() {
    // A high stone plinth keeps the grain loft above the wheel spray.
    // The wing looks down the pond, with the return wall against the mill.
    let wing = add(-1.86, 0.40, 1.08)
    wing.eulerAngles.y = -0.235
    let dark = "664637"
    let stone = ["7F7363", "938776", "A69A82", "A79580"]
    let base = Node()
    base.box(0, 0.10, 0, 1.32, 2.20, 1.72, "544C40")
    let rock = stone.map { tint in
      let m = SCNMaterial()
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.72, of: .black)
      m.lightingModel = .lambert
      m.granite()
      return m
    }
    for i in 0..<12 {
      let count = 3 + i % 2
      let w = 1.46 / Double(count)
      let h = Double(i - 5) * 0.204 - 0.08
      for j in 0..<count {
        let x = (Double(j) + 0.5) * w - 0.73
        let k = Double(i * 11 + j * 7)
        let block = base.box(x, h, 0.84 + 0.013 * cos(k), w - 0.008, 0.195, 0.18, stone[0])
        block.geometry?.firstMaterial = rock[(i * 3 + j) % 4]
        block.eulerAngles.z = sin(k) * 0.026
      }
      for j in 0..<5 {
        base.box(0.674, h, Double(j) * 0.347 - 0.75, 0.17, 0.198, 0.336, stone[0])
          .geometry?.firstMaterial = rock[(i + j) % 4]
      }
    }
    wing.addChildNode(base.flattenedClone())
    for j in -5...5 {
      let x = Double(j) * 0.129
      let h = 1.06 + (0.74 - abs(x)) * 0.86
      wing.box(x, 1.12 + h / 2, 0.026, 0.125, h, 1.74, j % 2 == 0 ? "835D43" : "79553A")
    }
    for y in [1.133, 2.106] { wing.box(0, y, 0.928, 1.62, 0.127, 0.099, dark) }
    for side in [-1.0, 1] {
      wing.box(side * 0.678, 1.59, 0.95, 0.089, 1.01, 0.098, dark)
      let plane = wing.add(side * 0.445, 2.533, 0.01)
      plane.eulerAngles.z = -side * 0.70
      let layer = plane.add(0, 0, 0)
      layer.eulerAngles.y = side * Double.pi / 2
      layer.scale.z = 0.739
      layer.box(0, 0, 0, 2.27, 0.135, 1.73, "46586B")
      layer.tiles(width: 2.29, tint: "516D86")
      plane.box(0, 0, 1.173, 1.31, 0.132, 0.083, dark)
    }
    wing.ridge(2.38, 2.94, "516D86", alongZ: true)
    wing.box(0, 1.712, 0.934, 0.642, 0.724, 0.096, "503223")
    for x in [-0.126, 0.126] {
      for y in [1.576, 1.855] {
        let pane = wing.box(x, y, 0.996, 0.216, 0.245, 0.047, "FFD487")
        pane.geometry?.firstMaterial?.hearthGlass()
      }
    }
    wing.haze(0, 1.72, 1.092, 1.53, "FFAE5D", 0.286)
    wing.box(0, 1.343, 1.005, 0.78, 0.071, 0.22, "946544")
    // Trailing ivy spills over the ledge and down the damp corner.
    let greens = ["526631", "667D39", "839148", "647F43"]
    let ivy = Node()
    for strand in 0...8 {
      let x = Double(strand - 4) * 0.181
      let count = [7, 9, 5, 4, 6, 5, 9, 15, 11][strand]
      for j in 0..<count {
        let k = Double(j * 13 + strand * 7)
        let y = 1.26 - 0.078 * Double(j) + 0.037 * sin(k)
        let px = x + 0.059 * sin(k * 2.14) + 0.075 * sin(k * 0.45)
        let z = 1.052 + 0.055 * cos(k * 1.37)
        let leaf = ivy.ball(px, y, z, 0.074, 0.119, 0.035, greens[(strand + j * 3) % 4])
        leaf.eulerAngles.z = 0.93 * cos(k * 0.51)
        leaf.eulerAngles.x = 0.42 * sin(k)
      }
    }
    wing.addChildNode(ivy.flattenedClone())
  }
}

extension Node {
  /// Distances to projecting trim, measured in the facade's own coordinates.
  /// Only the receiving surfaces darken, so the shadows follow the wall in
  /// reflections without drawing any extra transparent layers.
  func shadeJoinery(_ width: Double, bakery: Bool) {
    for part in childNodes {
      guard let box = part.geometry as? SCNBox else { continue }
      if (abs(box.width - 0.29) < 0.0001 && abs(box.height - 0.30) < 0.0001)
        || (abs(box.width - 0.15) < 0.0001 && abs(box.height - 0.151) < 0.0001)
      {
        box.firstMaterial?.hearthGlass()
        continue
      }
      let wall = abs(box.length - 1.77) < 0.0001 && abs(box.height - 1.5) < 0.0001
      let planks = abs(box.width - 0.095) < 0.0001 && abs(box.height - 1.23) < 0.0001
      let shutter = abs(box.width - 0.18) < 0.0001 && abs(box.length - 0.066) < 0.0001
      guard wall || planks || (shutter && !bakery) else { continue }
      // Replace the box's timber grain only on the infill panels. Keep the
      // lime bloom and rising damp continuous across the two halves.
      if wall { box.firstMaterial?.limewash() }
      let wash = wall ? """
        float drift=sin(5.7*face.x+1.4*sin(4.3*face.y))*cos(7.9*face.y+patches*0.45);
        float wet=1.0-smoothstep(0.20,0.52,face.y+0.065*drift+0.038*patches);
        float3 chalk=mix(float3(1.07,1.14,1.33),float3(0.47,0.52,0.45),wet);
        float3 coat=chalk*(1.0+0.091*drift+0.055*patches);
        float2 pane=abs(face-float2(0.62,1.05))-float2(0.38,0.36);
        float2 glass=abs(face-float2(-0.552,1.16))-float2(0.17,0.17);
        // Sill and box screen the lower plaster. Let light creep around
        // the ends of the sill, with a sharper shadow just underneath.
        float2 offset=max(pane,float2(0.0));
        float apron=1.0-smoothstep(0.46,0.64,abs(face.x-0.62));
        float lip=apron*(1.0-smoothstep(0.48,0.65,face.y));
        float glow=exp(-4.7*dot(offset,offset))*(1.0-0.90*lip);
        float2 doorOffset=max(glass,float2(0.0));
        glow+=0.48*exp(-6.8*dot(doorOffset,doorOffset));
        glow*=smoothstep(0.8,0.873,face3.z);
        _surface.diffuse.rgb*=coat;
        _surface.emission.rgb=(_surface.emission.rgb+patina*(float3(0.075,0.059,0.044)
          +float3(0.235,0.092,0.019)*glow))*coat;
        """ : """
        // Door panels and shutters pick up warm light on the edge facing
        // the glazing. Let crossbars shade the same timber below them.
        bool doorPanel=face.x<0.0;
        float2 centre=doorPanel ? float2(-0.55,1.16) : float2(0.62,1.05);
        float2 halfPane=doorPanel ? float2(0.17) : float2(0.37,0.32);
        float2 gap=max(abs(face-centre)-halfPane,float2(0.0));
        float bounce=exp(-8.4*gap.x-6.2*gap.y);
        float split=abs(0.5-fract((face.x+0.8665)/0.105));
        float groove=doorPanel ? smoothstep(0.34,0.49,split) : 0.0;
        _surface.diffuse.rgb*=1.0-0.25*groove;
        _surface.emission.rgb+=float3(0.203,0.082,0.013)*bounce*(1.0-0.58*groove);
        """
      shade(part, span: width / 2, mask: """
        \(wash)
        float edgeDist=trimSpan-abs(face.x);
        float post=1.0-smoothstep(0.055,0.195,edgeDist);
        float beam=smoothstep(1.33,1.715,face.y);
        float2 opening=abs(face-float2(0.62,1.05))-float2(0.605,0.415);
        float windowEdge=length(max(opening,float2(0.0)));
        float2 entrance=abs(face-float2(-0.552,0.80))-float2(0.396,0.665);
        float jamb=length(max(entrance,float2(0.0)));
        float contact=1.0-smoothstep(0.0,0.117,min(windowEdge,jamb));
        float slat=abs(abs(face.x-0.62)-0.516);
        float bar=abs(face.y-1.06);
        float rail=min(bar,abs(bar-0.29));
        float crease=(1.0-smoothstep(0.013,0.071,rail))*(1.0-smoothstep(0.09,0.125,slat));
        float inset=abs(abs(face.x+0.552)-0.352);
        float reveal=1.0-smoothstep(0.041,0.134,inset);
        float detail=face3.z>0.94 ? max(crease,reveal) : contact;
        float occlusion=(0.29*post+0.38*beam+0.33*detail)*smoothstep(0.8,0.873,face3.z);
        """)
    }
  }

  func shadeBakeryGable() {
    // Trowel sweeps and flaked edges on the two panels of the old bakehouse.
    // Apply them to the reflected oven light too, keeping the warm pool intact.
    let chalk = """
      float2 coatXY=face+0.013*float2(patches,sin(face.x*21.0));
      float sweep=sin(16.0*coatXY.y+2.1*sin(6.5*coatXY.x))
        *cos(13.0*coatXY.x-0.7*sin(17.0*coatXY.y));
      float fleck=sin(46.0*coatXY.y+cos(54.0*coatXY.x))*sin(51.0*coatXY.x);
      float wear=0.54*sweep+0.33*patches+0.22*fleck+0.09*(speckle-0.5);
      float exposed=smoothstep(0.44,0.62,wear+0.29*min(1.0,occlusion*2.1));
      float3 washColor=mix(float3(1.09,1.13,1.21),float3(0.75,0.63,0.52),exposed)
        *(1.0+0.112*sweep+0.062*fleck);
      _surface.diffuse.rgb*=washColor;
      _surface.emission.rgb*=washColor;
      """

    for part in childNodes {
      if let plaster = part.childNodes.first(where: {
        guard let panel = $0.geometry as? SCNShape else { return false }
        return abs(panel.extrusionDepth - 1.118) < 0.0001
      }) {
        part.shade(plaster, span: 0.752, mask: """
          float u=abs(face.x);
          float eave=1.181-0.809*u-face.y;
          float rake=1.0-smoothstep(0.06,0.295,eave);
          float upright=1.0-smoothstep(0.052,0.177,abs(u-trimSpan));
          float brace=abs((u-0.531)*0.629+(face.y-0.507)*0.777);
          float joint=(1.0-smoothstep(0.036,0.136,brace))*smoothstep(0.17,0.318,u);
          float arch=length(float2(u,max(0.0,face.y-0.115)));
          float amber=(1.0-smoothstep(0.29,0.73,arch))*smoothstep(0.51,0.55,face3.z);
          _surface.emission.rgb+=patina*float3(0.136,0.059,0.014)*amber;
          float sash=(1.0-smoothstep(0.328,0.463,arch))*smoothstep(-0.30,-0.203,face.y);
          float sill=1.0-smoothstep(0.028,0.125,abs(face.y+0.366));
          float center=(1.0-smoothstep(0.035,0.132,u))*smoothstep(0.40,0.53,face.y);
          float occlusion=(0.41*rake+0.35*max(max(upright,joint),max(sill,center))+0.38*sash)
            *smoothstep(0.51,0.55,face3.z);
          // Two thin rain tracks descend from the ends of the wooden sill.
          float drip=abs(u-0.367+0.006*sin(37.0*face.y));
          occlusion+=0.19*(1.0-smoothstep(0.005,0.031,drip))*(1.0-smoothstep(-0.27,-0.20,face.y));
          \(chalk)
          """)
      }
      guard let box = part.geometry as? SCNBox else { continue }
      if abs(box.width - 1.48) < 0.0001 && abs(box.height - 0.979) < 0.0001 {
        shade(part, span: 0.74, mask: """
          float2 rim=float2(trimSpan,0.4895)-abs(face-float2(0.59,1.108));
          float shelfDistance=min(abs(face.y-0.661),min(abs(face.y-0.965),abs(face.y-1.268)));
          float bars=min(abs(face.x-0.237),abs(face.x-0.95));
          float occlusion=0.27*(1.0-smoothstep(0.0,0.104,min(rim.x,rim.y)))
            +0.18*(1.0-smoothstep(0.024,0.106,shelfDistance))
            +0.14*(1.0-smoothstep(0.011,0.059,bars));
          """)
      } else if abs(box.width - 0.554) < 0.0001 && abs(box.height - 1.485) < 0.0001 {
        shade(part, span: 0.277, mask: """
          float jamb=trimSpan-abs(face.x+1.218);
          float2 fromLamp=face-float2(-1.111,1.30);
          float pool=1.0/(1.0+6.6*dot(fromLamp,fromLamp));
          float hood=1.0-0.45*smoothstep(0.13,0.31,fromLamp.y);
          _surface.emission.rgb+=patina*float3(0.53,0.238,0.054)*pool*hood;
          float occlusion=0.28*(1.0-smoothstep(0.0,0.135,jamb))+0.42*smoothstep(1.25,1.69,face.y);
          occlusion+=0.33*(1.0-smoothstep(0.19,0.46,face.y+0.05*patches));
          \(chalk)
          """)
      }
    }
  }

  private func shade(_ part: Node, span: Double, mask: String) {
    guard let material = part.geometry?.firstMaterial else { return }
    let previous = material.shaderModifiers?[.surface] ?? "#pragma body"
    let inverse = simdWorldTransform.inverse
    material.shaderModifiers = [
      .surface: """
      #pragma arguments
      float3 trimOrigin;
      float3 trimAxisX;
      float3 trimAxisY;
      float3 trimAxisZ;
      float trimSpan;
      \(previous)
      float3 localDelta=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz-trimOrigin;
      float3 face3=float3(dot(localDelta,trimAxisX),dot(localDelta,trimAxisY),dot(localDelta,trimAxisZ));
      float2 face=face3.xy;
      \(mask)
      float falloff=1.0-min(0.57,occlusion);
      _surface.diffuse.rgb*=falloff;
      _surface.emission.rgb*=falloff;
      """
    ]
    material.setValue(NSValue(scnVector3: worldPosition), forKey: "trimOrigin")
    for (index, key) in ["trimAxisX", "trimAxisY", "trimAxisZ"].enumerated() {
      let axis = SCNVector3(SIMD3<Float>(inverse[0][index], inverse[1][index], inverse[2][index]))
      material.setValue(NSValue(scnVector3: axis), forKey: key)
    }
    material.setValue(Float(span), forKey: "trimSpan")
  }
}

extension Node {
  func shadeEndWall(_ wall: Node, glazed: Bool) {
    shade(
      wall, span: glazed ? 1 : 0,
      mask: """
        float2 d=abs(face3.zy-float2(0.0,1.054));
        float shadow=length(max(d-float2(0.425,0.465),float2(0.0)));
        float corners=smoothstep(0.68,0.87,d.x);
        float occlusion=0.22*corners+0.25*smoothstep(1.39,1.72,face.y)
          +0.25*(1.0-smoothstep(0.18,0.5,face.y))
          +trimSpan*0.28*(1.0-smoothstep(0.0,0.135,shadow));
        """)
  }
}
