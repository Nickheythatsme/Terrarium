import SceneKit

extension Landscape {
  func pond() {
    let surface = root.box(0, -0.58, 14, 90, 0.7, 36, "38717B")
    surface.categoryBitMask = 2
    let water = surface.geometry!.firstMaterial!
    water.shaderModifiers = [
      .fragment: """
      #pragma arguments
      texture2d<float> pool;
      float phase;
      float sun;
      float3 boat;
      float strength;
      float blade;
      #pragma body
      float3 w = (scn_frame.inverseViewTransform * float4(_surface.position,1.0)).xyz;
      float x=w.x, z=w.z, t=phase;
      float4 clip=scn_frame.projectionTransform*float4(_surface.position,1.0);
      float2 uv=0.5+clip.xy/clip.w*0.5;
      float ripple=sin(21*z+1.6*t+1.5*sin(7*x+z+0.5*t)+sin(4*x+t)+sin(3*z))+0.54*sin(43*z+4*x-t)+0.34*sin(72*z-5*x+2*t);
      float choppy=sin(13*x+3*z+t)*sin(26*z-1.7*t)+0.4*sin(83*z+5*x+t);
      float2 d=float2(0.004*choppy+0.003*ripple,0.011*ripple+0.007*choppy);
      constexpr sampler linearSampler(coord::normalized, address::clamp_to_edge, filter::linear);
      float3 mirror=pool.sample(linearSampler,uv+d).rgb;
      float3 col=float3(0.003,0.026,0.046)*(1.0+0.21*ripple+sun*1.8);
      float warm=smoothstep(0.07,0.39,mirror.r-mirror.b);
      float3 gleam=pool.sample(linearSampler,uv+d*1.4+float2(0,0.07*choppy)).rgb;
      float lamp=smoothstep(0.13,0.59,gleam.r-gleam.b);
      col+=mirror*mix(0.21,0.97,warm)*(1.0-0.87*smoothstep(4.0,10.0,z));
      col+=gleam*lamp*0.38;
      col+=float3(0.021,0.052,0.072)*smoothstep(1.35,2.4,ripple+0.55*choppy);
      if(strength>0.01) {
        float2 fwd=float2(sin(boat.z),cos(boat.z));
        float2 offset=w.xz-boat.xy;
        float aft=-dot(offset,fwd);
        float side=abs(dot(offset,float2(fwd.y,-fwd.x)));
        float crest=side-0.37-0.34*aft+0.034*ripple;
        float wake=(1.0-smoothstep(0.0,0.12,abs(crest)))*smoothstep(-0.86,0.0,aft)*(1.0-smoothstep(0.1,2.84,aft));
        float ring=length(float2(side-1.35,aft+0.05));
        float phaseRing=fract(blade/6.283185+0.045);
        float drops=(1.0-smoothstep(0.01,0.052,abs(ring-0.72*phaseRing+0.017*ripple)))*(1.0-phaseRing);
        col+=strength*(0.82+0.16*choppy)*(0.36*wake+0.69*drops)*float3(0.38,0.57,0.60);
      }
      _output.color.rgb=col;
      """
    ]
    water.setValue(reflection.texture, forKey: "pool")
    self.water = water
  }
  func bridge() {
    for i in 0...24 {
      let a = Double(i) * Double.pi / 24
      let segment = root.add(4.6 + 1.51 * cos(a), -0.28 + 1.12 * sin(a), 0)
      segment.eulerAngles.z = atan2(1.12 * cos(a), -1.51 * sin(a))
      segment.box(0, -0.05, 0, 0.215, 0.26, 1.08, i % 3 == 0 ? "978875" : "BCAF95")
      for z in [-0.55, 0.55] { segment.box(0, -0.24, z, 0.21, 0.27, 0.16, "B9AA8D") }
    }
  }
  func lantern(_ x: Double, _ y: Double, _ z: Double) {
    root.haze(x, y, z + 0.14, 1.6, "FF9538", 0.36)
    root.box(x, y, z, 0.16, 0.28, 0.16, "FFD487")
    for h in [-0.16, 0.16] { root.box(x, y + h, z, 0.22, 0.06, 0.22, "452F24") }
    for side in [-1.0, 1] {
      root.box(x + 0.081 * side, y, z + 0.089, 0.019, 0.28, 0.018, "6D462B")
    }
    root.add(x, y + 0.245, z, SCNTorus(ringRadius: 0.068, pipeRadius: 0.014), "AB784B").eulerAngles
      .x = .pi / 2
    let n = root.add(x, y, z + 0.14)
    n.light = SCNLight()
    n.light?.type = .omni
    n.light?.color = color("FFAD52")
    n.light?.attenuationEndDistance = 2.5
    lamps.append(n.light!)
  }
}

extension Landscape {
  func millrace() {
    let foam = root.add(-4.97, -0.21, 1.99)
    for i in 0..<4 {
      let wave = foam.add(0, 0, 0, SCNTorus(ringRadius: 0.8, pipeRadius: 0.008), "D2E8ED")
      wave.castsShadow = false
      wave.categoryBitMask = 2
      waves.append(wave)
      wave.name = "wave-\(i)"
    }
    for i in 0..<90 {
      let bead = foam.ball(0, 0, 0, 0.019, 0.03, 0.019, "C9EDD8")
      bead.categoryBitMask = 2
      bead.geometry?.firstMaterial?.emission.contents = color(i % 3 == 0 ? "9FC6D1" : "638994")
      bead.castsShadow = false
      spray.append(bead)
    }
    for _ in 0..<23 {
      let lamp = root.haze(0, 0, 0, 0.17, "FFEF85", 0.55)
      fireflies.append(lamp)
    }
  }
  func animatePond(_ t: Double, _ daylight: Double) {
    for (i, n) in waves.enumerated() {
      let f = (t * 0.44 + Double(i) / 4).truncatingRemainder(dividingBy: 1)
      n.scale = SCNVector3(0.4 + f * 1.21, 1, 0.2 + f * 1.08)
      n.opacity = 0.51 * (1 - f)
    }
    for (i, n) in spray.enumerated() {
      let k = Double(i)
      let f = (t * 1.78 + k * 0.618).truncatingRemainder(dividingBy: 1)
      let x = sin(k * 7.73)
      let z = cos(k * 14.34)
      if i < 40 {
        let h = 0.32 + 0.57 * abs(x)
        n.position = SCNVector3(0.03 + x * 0.08 + 0.077 * f, h * (1 - f * f), z * 0.29)
        n.scale.y = 0.05 + 0.17 * f
        n.opacity = 0.29 + 0.16 * x
      } else {
        n.position = SCNVector3(
          0.05 + x * f * 0.45, 0.024 + (0.45 + 0.43 * z) * f * (1 - f), z * (0.24 + f * 0.28))
        n.scale.y = 0.018 + 0.036 * (1 - f)
        n.opacity = 0.87 * (1 - f)
      }
    }
    for (i, n) in fireflies.enumerated() {
      let k = Double(i)
      n.position = SCNVector3(
        8.9 * sin(k * 1.55) + 0.37 * sin(t * 0.41 + k), 0.61 + 0.42 * cos(k * 4.1 + t * 0.57),
        0.7 + 1.2 * sin(k * 2.77 + t * 0.24))
      n.opacity = pow(max(0, sin(t * 1.23 + k * 2.76)), 6) * (1 - daylight) * 0.95
    }
  }
}
