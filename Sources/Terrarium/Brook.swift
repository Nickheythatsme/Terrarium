import SceneKit

extension Ground {
  static func shelf(_ z: Double) -> Double {
    -0.23 + 0.57 * fade((-z - 2.45) / 0.79) + 0.73 * fade((-z - 4.35) / 0.66) + 0.59
      * fade((-z - 6.81) / 0.91)
  }
  static func streamWidth(_ z: Double) -> Double {
    0.86 - 0.253 * fade((-z - 1.3) / 2.55) + 0.071 * sin(z * 3.23)
  }
}

extension Landscape {
  /// A continuous bed shares its centreline and depth with the terrain cut.
  func brook() {
    var vertices = [SCNVector3]()
    var indices = [Int32]()
    let banks = Node()
    let old = seed
    defer { seed = old }
    for j in 0...144 {
      let z = -1.12 - Double(j) * 0.063
      let height = Ground.shelf(z)
      for i in -8...8 {
        let f = Double(i) / 8
        let x = Ground.channel(z) + f * Ground.streamWidth(z) * 1.07
        vertices.append(SCNVector3(x, height + 0.014 + 0.012 * sin(x * 11 + z * 7), z))
        let n = Int32(vertices.count - 1)
        if i > -8 && j > 0 { indices += [n - 18, n - 17, n, n - 18, n, n - 1] }
      }
      if j % 3 == 0 {
        for s in [-1.0, 1] {
          let x = Ground.channel(z) + s * (Ground.streamWidth(z) + rand() * 0.19 - 0.05)
          let r = 0.14 + rand() * 0.23
          let rock = banks.ball(
            x, height + 0.016, z, r, r * 0.84, r * 1.38, rand() < 0.34 ? "586344" : "5C6760")
          rock.eulerAngles.z = rand() - 0.5
          rock.geometry?.firstMaterial?.granite()
        }
      }
    }
    let geo = SCNGeometry(
      sources: [.init(vertices: vertices)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let run = root.add(0, 0, 0, geo, "315771")
    run.categoryBitMask = 2
    run.castsShadow = false
    let mat = geo.firstMaterial!
    mat.lightingModel = .constant
    mat.isDoubleSided = true
    mat.shaderModifiers = [
      .fragment: """
      #pragma arguments
      float flow;
      #pragma body
      float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float r=sin(22.0*p.z-6.0*flow+sin(8*p.x+flow))+0.61*sin(53*p.z-14*flow+11*p.x);

      float drops=(1-smoothstep(0.13,0.61,abs(p.z+2.82)))+(1-smoothstep(0.15,0.53,abs(p.z+4.64)))+(1-smoothstep(0.1,0.68,abs(p.z+7.19)));
      float threads=sin(37*p.x+sin(12*p.z-flow*9)+1.3*sin(8*p.x+1.18*flow))+0.42*cos(126*p.x+2*r);
      float surf=0.042+0.039*r+0.31*drops*(0.64+0.23*threads+0.13*r+0.27*cos(13*p.x+3*p.z));
      _output.color.rgb=float3(0.012,0.043,0.075)+float3(0.32,0.48,0.65)*max(0.0,surf);
      """
    ]
    stream = mat
    root.addChildNode(banks.flattenedClone())
  }
}

extension SCNMaterial {
  func granite() {
    shaderModifiers = [
      .surface: """
      #pragma body
      float3 world=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
      float3 n=(scn_frame.inverseViewTransform*float4(_surface.normal,0)).xyz;
      float2 q=float2(world.x+0.48*world.z,world.y+0.79*world.z);
      float grain=fract(sin(dot(floor(q*165.0),float2(12.425,5.17)))*17143.17);
      float veins=sin(14*q.x+sin(18*q.y))*cos(23*q.y+sin(7*q.x))+0.62*cos(33*q.x+23*q.y);
      float moss=smoothstep(0.55,0.93,n.y+0.23*veins+0.41*(grain-0.55));
      float3 granite=_surface.diffuse.rgb*(0.91+0.34*grain+0.14*veins);
      _surface.diffuse.rgb=mix(granite,float3(0.14,0.184,0.046)*(0.63+grain+0.18*veins),moss);
      _surface.diffuse.rgb*=0.51+0.49*smoothstep(-0.23,0.04,world.y);
      """
    ]
  }
}
