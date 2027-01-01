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
  func brook(_ banks: inout Waterline) {
    var vertices = [SCNVector3]()
    var indices = [Int32]()
    var uv = [CGPoint]()
    let old = seed
    defer { seed = old }
    for j in 0...144 {
      let z = -1.12 - Double(j) * 0.063
      let height = Ground.shelf(z)
      for i in -8...8 {
        let f = Double(i) / 8
        let x = Ground.channel(z) + f * Ground.streamWidth(z) * 1.07
        let bend = 0.09 * sin(z * 0.73 + f * 3.8) + 0.039 * cos(11 * f + z)
        let sheet = Ground.shelf(z + bend * (1 - abs(f)))
        vertices.append(SCNVector3(x, sheet + 0.014 + 0.012 * sin(x * 11 + z * 7), z))
        uv.append(CGPoint(x: f, y: z + bend * (1 - abs(f))))
        let n = Int32(vertices.count - 1)
        if i > -8 && j > 0 { indices += [n - 18, n - 17, n, n - 18, n, n - 1] }
      }
      if j % 3 == 0 {
        for s in [-1.0, 1] {
          let width = Ground.streamWidth(z)
          let x = Ground.channel(z) + s * (width + 0.18 + 0.14 * sin(z * 3.6 + s))
          let r = 0.18 + 0.24 * rand()
          banks.add(x, height - 0.077, z, r, moss: true, random: rand)
          if rand() < 0.64 {
            banks.add(x - s * 0.23, height - 0.04, z + 0.13, 0.08 + 0.105 * rand(),
                      moss: rand() < 0.43, random: rand)
          }
        }
      }
    }
    precondition(uv.count == vertices.count)
    let geo = SCNGeometry(
      sources: [.init(vertices: vertices), .init(textureCoordinates: uv)],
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
      // Flow in stream coordinates, so bright filaments follow the bends.
      float u=_surface.diffuseTexcoord.x;
      p.z=_surface.diffuseTexcoord.y;
      float edge=abs(u);
      float current=flow+0.43*sin(1.7*flow-2.8*edge);
      float r=sin(21.0*p.z-6.0*flow+1.48*sin(6*u+current))+0.61*sin(47*p.z-14*flow+7*u);
      float turbulence=sin(71.0*p.z-21.0*flow+3.0*r)*cos(55.0*u+4.0*r);
      float drops=(1-smoothstep(0.13,0.61,abs(p.z+2.82)))+(1-smoothstep(0.15,0.53,abs(p.z+4.64)))+(1-smoothstep(0.1,0.68,abs(p.z+7.19)));
      float threads=sin(32*u+sin(9*p.z-4*flow)+1.3*sin(8*u+1.18*flow))+0.42*cos(77*u+2*r);
      float foot=min(abs(p.z+2.45),min(abs(p.z+4.35),abs(p.z+6.81)));
      float impact=abs(foot+0.047*r+0.029*threads);
      float foam=(1.0-smoothstep(0.0,0.25,impact))*smoothstep(0.05,1.32,r+threads+0.64+0.46*turbulence);
      float fall=drops*(0.56+0.21*threads+0.12*r+0.16*cos(13*u+3*p.z));
      float shade=1.0-0.72*smoothstep(0.47,1.03,edge+0.04*r);
      float3 pool=mix(float3(0.009,0.043,0.077),float3(0.055,0.153,0.249),smoothstep(1.9,8.0,-p.z));
      float sparkle=smoothstep(0.58,1.76,r+0.36*sin(6*u+current));
      _output.color.rgb=shade*(pool+float3(0.37,0.62,0.79)*(0.059*sparkle+0.36*foam+0.36*max(0.0,fall+0.13*drops*turbulence)));
      """
    ]
    stream = mat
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
