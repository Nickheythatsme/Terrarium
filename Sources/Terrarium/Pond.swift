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
      float3 shopDoor;
      float3 shopWindow;
      float3 cottageDoor;
      float3 cottageWindow;
      float3 pathLamp;
      float3 bridgeLamp;
      #pragma body
      float3 w = (scn_frame.inverseViewTransform * float4(_surface.position,1.0)).xyz;
      float x=w.x, z=w.z, t=phase;
      float4 clip=scn_frame.projectionTransform*float4(_surface.position,1.0);
      float2 uv=0.5+clip.xy/clip.w*0.5;
      // Long swell with patches of wind shear. Preserve horizontal ridges
      // near the eye and filter the small capillary waves at a distance.
      float drift=sin(1.43*x+1.1*z+0.28*t)+0.47*cos(2.83*x-0.91*z-0.31*t);
      float capillary=1.0-smoothstep(0.020,0.071,fwidth(z));
      float swell=sin(24.0*z+1.6*drift+1.43*t);
      float ripple=sin(39.0*z+1.6*t+1.4*sin(3.8*x+z+0.5*t)+drift)
                   +0.46*sin(63*z+3*x-1.71*t);
      float choppy=sin(7*x+3*z+t)*sin(27*z-1.7*t)+0.41*sin(91*z+4*x+t)*capillary;
      float roughness=0.72+0.16*drift+0.39*rainfall;
      float slope=roughness*(0.52*swell+0.41*ripple+0.21*choppy);
      float2 d=float2(0.0011*choppy+0.001*ripple,0.020*slope+0.002*choppy);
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
      // A facet sees a vertical strip of the opposite bank. Sample a
      // tight core for the image and a wider fan for reflected lanterns.
      float2 axis=uv+d;
      float2 sheen=float2(0.0009*choppy,0.008+0.002*ripple);
      float3 mirror=pool.sample(linearSampler,axis).rgb*0.44;
      mirror+=pool.sample(linearSampler,axis-sheen).rgb*0.28;
      mirror+=pool.sample(linearSampler,axis+sheen).rgb*0.28;
      float nearWater=smoothstep(3.1,9.5,z);
      float3 col=mix(float3(0.001,0.014,0.027),float3(0.001,0.028,0.055),nearWater);
      // The offscreen mirror clears to black beyond the treeline. Reflect
      // open sky there, with a softer horizon in the lee of the banks.
      float openSky=1.0-smoothstep(0.003,0.042,dot(mirror,float3(0.2,0.7,0.1)));
      float skyLight=0.5+0.18*drift+0.16*swell+0.08*ripple;
      col+=float3(0.008,0.031,0.068)*openSky*skyLight;
      col*=1.0+0.05*ripple+sun*0.97;
      float warm=smoothstep(0.06,0.56,mirror.r-mirror.b);
      float falloff=1.0-0.87*nearWater;
      col+=mirror*mix(0.31,1.08,warm)*mix(float3(0.48,0.77,0.97),float3(1.0,0.92,0.63),warm)*falloff;
      float3 glow=float3(0.0);
      for(int k=0;k<6;k++) {
        float stretch=(float(k)-1.8)*0.036+0.054*slope+0.012*choppy;
        float2 tap=axis+float2(0.0024*sin(float(k)*2.4+choppy),stretch);
        float3 light=pool.sample(linearSampler,tap).rgb;
        float amber=smoothstep(0.18,0.62,light.r-light.b);
        glow+=light*amber*(1.0-2.2*abs(stretch));
      }
      col+=glow*float3(0.29,0.22,0.085)*falloff*(0.90+0.34*swell);
      col+=float3(0.009,0.026,0.043)*smoothstep(0.48,1.32,slope+0.33*choppy);
      // Small wave faces spread the low panes over a fan of angles.
      // Trace their half vectors in world space so a pan cannot drag the light.
      float3 viewRay=normalize(scn_frame.inverseViewTransform[3].xyz-w);
      float3 panes[6]={shopDoor,shopWindow,cottageDoor,cottageWindow,pathLamp,bridgeLamp};
      float energy[6]={0.77,0.84,0.31,0.7,0.58,0.43};
      float glint=0.0;
      float2 bearing=normalize(viewRay.xz+float2(0.0,0.0001));
      for(int j=0;j<6;j++) {
        float3 toLamp=panes[j]-w;
        float3 halfRay=viewRay+normalize(toLamp);
        float across=dot(halfRay.xz,float2(bearing.y,-bearing.x))-0.011*ripple-0.017*choppy;
        float along=dot(halfRay.xz,bearing)+0.039*slope;
        float width=j==1 ? 0.066 : 0.032;
        float2 tilt=float2(across/width,along/0.075);
        glint+=energy[j]*exp2(-dot(tilt,tilt))*smoothstep(0.0,1.6,-toLamp.z);
      }
      float facet=0.46+0.49*swell+0.33*ripple+0.17*choppy;
      col+=float3(1.0,0.414,0.072)*glint*(0.18+max(0.0,facet))*(1.0-0.89*sun)*(1.0-smoothstep(3.7,7.48,z));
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
  func lantern(_ x: Double, _ y: Double, _ z: Double, reflectionKey: String) {
    water.setValue(NSValue(scnVector3: SCNVector3(x, y, z)), forKey: reflectionKey)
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
      let bead = foam.ball(0, 0, 0, 0.010, 0.03, 0.010, "C9EDD8")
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
        n.scale.y = 0.027 + 0.094 * f
        n.opacity = 0.29 + 0.16 * x
      } else {
        n.position = SCNVector3(
          0.05 + x * f * 0.58, 0.024 + (0.45 + 0.43 * z) * f * (1 - f), z * (0.25 + f * 0.37))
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
