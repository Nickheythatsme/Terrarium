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
      texture2d<float> bankShade;
      float phase;
      float sun;
      float3 boat;
      float strength;
      float blade;
      float3 impact;
      float rainfall;
      #pragma body
      float3 w = (scn_frame.inverseViewTransform * float4(_surface.position,1.0)).xyz;
      float x=w.x, z=w.z, t=phase;
      float4 clip=scn_frame.projectionTransform*float4(_surface.position,1.0);
      float2 uv=0.5+clip.xy/clip.w*0.5;
      float ripple=sin(21*z+1.6*t+1.5*sin(7*x+z+0.5*t)+sin(4*x+t)+sin(3*z))+0.54*sin(43*z+4*x-t)+0.34*sin(72*z-5*x+2*t);
      float choppy=sin(13*x+3*z+t)*sin(26*z-1.7*t)+0.4*sin(83*z+5*x+t);
      // Broad wind ripples run across the pond. Their slopes spread bright
      // windows into broken columns without shifting the bank sideways.
      float swell=sin(31.0*z+1.26*sin(4.4*x+z-0.42*t)+1.19*t);
      float slope=0.54*swell+0.32*ripple+0.14*choppy;
      float2 d=float2(0.0026*choppy+0.0017*ripple,0.024*slope+0.0045*choppy);
      constexpr sampler linearSampler(coord::normalized, address::clamp_to_edge, filter::linear);
      float2 millDelta=w.xz-impact.xz;
      float millRadius=length(millDelta);
      float radial=millRadius+0.013*choppy;
      float surge=sin(radial*29.0-t*5.7+0.3*ripple);
      float localWave=surge*(1.0-smoothstep(0.24,1.62,millRadius));
      d+=millDelta*localWave*0.029;
      // Stagger impacts in world space so they stay put when the camera follows a resident.
      float rainLight=0.0;
      if(rainfall>0.002) {
        for(int layer=0;layer<2;layer++) {
          float2 tile=w.xz*(1.22+0.37*float(layer))+float(layer)*float2(43.73,22.67);
          float2 cell=floor(tile);
          float key=fract(sin(dot(cell,float2(47.39,9.71)))*21127.1);
          float clock=t*(0.69+0.46*key)+key*17.0;
          float age=fract(clock);
          float2 jitter=fract(sin(cell.yx*9.71+cell*4.39+floor(clock))*13931.7)-0.5;
          float2 dp=fract(tile)-0.5-0.51*jitter;
          float r=length(dp);
          float band=r-0.217*sqrt(age);
          float edge=1.0-smoothstep(0.003,0.016+0.008*float(layer),abs(band));
          float ring=smoothstep(0.21,0.63,key)*edge*(1.0-age)*smoothstep(0.0,0.04,age)*rainfall;
          rainLight+=ring;
          d+=dp*ring*0.084;
        }
      }
      // A shallow wave facet stretches a narrow band of reflected scenery.
      float2 sheen=float2(0.0007*choppy,0.009+0.002*ripple);
      float3 mirror=pool.sample(linearSampler,uv+d).rgb*0.50;
      mirror+=pool.sample(linearSampler,uv+d-sheen).rgb*0.25;
      mirror+=pool.sample(linearSampler,uv+d+sheen).rgb*0.25;
      float3 col=float3(0.002,0.019,0.035)*(1.0+0.12*ripple+sun*1.55);
      float warm=smoothstep(0.12,0.64,mirror.r-mirror.b);
      float falloff=1.0-0.78*smoothstep(3.5,9.0,z);
      col+=mirror*mix(0.36,0.94,warm)*mix(float3(0.62,0.94,1.0),float3(1.0),warm)*falloff;
      // Sample the reflected scene itself so a lamp's streak follows the
      // camera, and changes when a new house opens beside the water.
      float2 glintUV=uv+float2(d.x*1.7,0.102*choppy);
      float3 gleam=pool.sample(linearSampler,glintUV).rgb;
      float3 trail=pool.sample(linearSampler,uv+float2(d.x,0.096+0.097*slope)).rgb;
      float3 glow=gleam*smoothstep(0.24,0.75,gleam.r-gleam.b)*0.52;
      glow+=trail*smoothstep(0.26,0.71,trail.r-trail.b)*(0.43+0.24*swell);
      col+=glow*float3(1.14,0.84,0.42)*falloff;
      col+=float3(0.013,0.032,0.046)*smoothstep(0.67,1.55,slope+0.35*choppy);
      if(millRadius < 1.65) {
        float2 nozzle=float2(dot(millDelta,float2(\(cos(Mill.yaw)),\(-sin(Mill.yaw)))),dot(millDelta,float2(\(sin(Mill.yaw)),\(cos(Mill.yaw)))));
        float dist=length(nozzle*float2(1.5,0.81));
        float foamNoise=sin(69.0*x+2.4*t+choppy)*cos(87.0*z+0.9*t)+0.35*sin(154.0*z-7.8*t);
        float foam=(1.0-smoothstep(0.12,0.61,dist+0.073*ripple+0.09*foamNoise));
        float ring=smoothstep(0.62,0.99,localWave+0.15*foamNoise);
        col+=float3(0.25,0.42,0.55)*(foam*(0.86+0.38*foamNoise)+0.16*ring);
      }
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
      float2 bankUV=(w.xz+float2(12,4))/float2(24,16);
      float contact=bankShade.sample(linearSampler,bankUV).r;
      col*=1.0-0.62*contact;
      float2 underPier=abs(w.xz-float2(-4.0,3.20))-float2(0.7,2.50);
      col*=0.42+0.58*smoothstep(0.0,0.45,length(max(float2(0),underPier)));
      _output.color.rgb=col+rainLight*float3(0.104,0.165,0.20);
      """
    ]
    water.setValue(NSValue(scnVector3: Mill.impact), forKey: "impact")
    water.setValue(reflection.texture, forKey: "pool")
    self.water = water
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
    let foam = root.add(Mill.impact.x, -0.21, Mill.impact.z)
    foam.eulerAngles.y = Mill.yaw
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
