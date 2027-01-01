import SceneKit
import Village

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
      float4 pondClock;
      float3 boat;
      float strength;
      float3 impact;
      float3 shopDoor;
      float3 shopWindow;
      float3 cottageDoor;
      float3 cottageWindow;
      float3 pathLamp;
      float3 bridgeLamp;
      float4 skim;
      float4 duck0;
      float4 duck1;
      float3 feeding;
      float4 troutRise0;
      float4 troutRise1;
      float4 troutRise2;
      float4 troutRise3;
      float4 troutRise4;
      float4 castWave0;
      float4 castWave1;
      float4 castWave2;
      float4 castWave3;
      float4 castWave4;
      #pragma body
      float3 w = (scn_frame.inverseViewTransform * float4(_surface.position,1.0)).xyz;
      float x=w.x, z=w.z, t=pondClock.x;
      float sun=pondClock.y, rainfall=pondClock.z, blade=pondClock.w;
      float4 clip=scn_frame.projectionTransform*float4(_surface.position,1.0);
      float2 uv=0.5+clip.xy/clip.w*0.5;
      // Long swell with patches of wind shear. Preserve horizontal ridges
      // near the eye and filter the small capillary waves at a distance.
      float drift=sin(1.43*x+1.1*z+0.28*t)+0.47*cos(2.83*x-0.91*z-0.31*t);
      float capillary=1.0-smoothstep(0.020,0.071,fwidth(z));
      // Wind comes off the wooded bank in uneven patches. Short cross
      // waves break the long crests up into little moving strokes.
      float gust=0.52*cos(4.6*x-1.61*z+0.39*t)+0.48*sin(6.17*x+2.55*z-0.47*t);
      // Refraction through a slower cross swell bends successive wave
      // fronts differently. Keep its speed low enough to read at 30 Hz.
      float eddy=sin(3.57*x-6.97*z+0.52*t+drift);
      float packet=cos(4.33*x+10.27*z-0.63*t+gust);
      // Long crests catch a whole pane at once. Smaller packets interrupt
      // the crest at the ends, leaving flat strokes across the reflection.
      float swell=sin(24.0*z+0.81*drift+1.28*t+0.53*gust+0.50*eddy);
      float crossWave=sin(49.8*z+7.2*x-2.1*t+2.0*gust+drift)
          *cos(5.8*x+1.21*z+0.43*t);
      float ripple=sin(39.0*z+1.6*t+0.92*sin(3.1*x+z+0.5*t)+0.67*drift+0.84*packet)
                   +0.38*sin(63*z+3*x-1.71*t+gust)+0.29*crossWave;
      float choppy=sin(7*x+3*z+t)*sin(27*z-1.7*t)+0.41*sin(91*z+4*x+t)*capillary;
      // A sheltered stretch below the bakery holds longer, quieter reflections.
      float breeze=smoothstep(0.45,6.6,z);
      float roughness=0.29+0.12*breeze+0.055*drift+0.057*eddy+0.44*rainfall;
      float slope=roughness*(0.51*swell+0.35*ripple+0.16*choppy+0.23*crossWave);
      float2 d=float2(0.0009*choppy+0.00091*ripple,0.030*slope+0.0012*choppy);
      constexpr sampler linearSampler(coord::normalized, address::clamp_to_edge, filter::linear);
      float2 millDelta=w.xz-impact.xz;
      float millRadius=length(millDelta);
      float radial=millRadius+0.013*choppy;
      float surge=sin(radial*29.0-t*5.7+0.3*ripple);
      float localWave=surge*(1.0-smoothstep(0.24,1.62,millRadius));
      d+=millDelta*localWave*0.029;
      // Each cork sends out a group of crests. The leading and trailing
      // facets bend the reflected image in opposite directions.
      float4 casts[5]={castWave0,castWave1,castWave2,castWave3,castWave4};
      float4 rises[5]={troutRise0,troutRise1,troutRise2,troutRise3,troutRise4};
      float crestLight=0.0;
      float pixelWidth=clamp(fwidth(z),0.003,0.045);
      // Short diverging wakes from each breast. Slowing to dabble trades
      // the two crests for circles where the bill touches the surface.
      float4 birds[2]={duck0,duck1};
      float shadow=1.0;
      for(int i=0;i<2;i++){
        float4 bird=birds[i];
        float2 delta=w.xz-bird.xy;
        if(dot(delta,delta)>1.5) continue;
        float2 dir=float2(sin(bird.z),cos(bird.z));
        float aft=-dot(delta,dir);
        float lateral=dot(delta,float2(dir.y,-dir.x));
        float2 footprint=float2(aft/0.275,lateral/0.144);
        shadow*=1.0-0.78*exp2(-dot(footprint,footprint));
        float curl=0.04*sin(14.0*aft-3.14*t+float(i))*smoothstep(0.0,0.9,aft);
        float wave=abs(lateral)-0.125-0.28*aft-0.097*aft*aft+0.011*ripple+curl;
        float lip=1.0-smoothstep(0.0,0.027+pixelWidth,abs(wave));
        float echo=1.0-smoothstep(0.0,0.018+pixelWidth,abs(wave-0.098));
        float wake=(lip+0.45*echo)*smoothstep(-0.16,0.04,aft)*(1.0-smoothstep(0.08,1.02,aft))*bird.w;
        float radius=length(delta-dir*0.18);
        float band=(radius-0.075-0.49*fract(t*0.79+float(i)*0.5))/(0.016+0.42*pixelWidth);
        float ring=feeding[i]*exp2(-band*band)*(1.0-smoothstep(0.22,0.54,radius));
        crestLight+=(wake+ring)*(0.94+0.29*choppy+0.21*packet+0.18*swell);
        d+=float2(0.006*sign(lateral),0.019)*(wake+ring);
      }
      for(int i=0;i<5;i++) {
        float4 fish=rises[i];
        if(fish.w>0.0){
          float2 rel=w.xz-fish.xy;
          float2 nose=float2(sin(fish.z),cos(fish.z));
          float aft=-dot(rel,nose);
          float lateral=dot(rel,float2(nose.y,-nose.x));
          float edge=abs(lateral)-0.047-0.41*aft+0.011*choppy;
          float wake=fish.w*smoothstep(-0.105,0.015,aft)*(1.0-smoothstep(0.02,0.43,aft));
          float lip=wake*(1.0-smoothstep(0.0,0.025+pixelWidth,abs(edge)));
          crestLight+=lip*(0.76+0.23*ripple);
          d+=0.021*lip*float2(sign(lateral)*0.2,1.0);
        }
        float4 eventWave=casts[i];
        float2 delta=w.xz-eventWave.xy;
        float rr=dot(delta,delta);
        if(eventWave.w<=0.0 || rr>0.72) continue;
        float r=sqrt(rr)+0.006*ripple+0.004*gust;
        for(int j=0;j<3;j++) {
          float since=eventWave.z-float(j)*0.49;
          if(since<0.0) continue;
          float age=fmod(since,2.45);
          float band=(r-0.069-0.276*age)/(0.009+0.37*pixelWidth);
          float amplitude=eventWave.w*smoothstep(0.0,0.19,age)*(1.0-smoothstep(0.55,2.4,age));
          float pulse=amplitude*exp2(-band*band);
          d+=delta*(pulse*band*0.027/max(0.09,r));
          crestLight+=pulse*(0.62+0.26*choppy+0.23*swell);
        }
      }
      if(skim.w>0.0) {
        float2 offset=w.xz-skim.xy;
        float band=(length(offset)-0.035-0.32*skim.z+0.004*choppy)/(0.013+pixelWidth*0.4);
        float rim=exp2(-band*band)*(1.0-smoothstep(0.21,1.4,skim.z));
        crestLight+=rim*(0.81+0.15*swell);
        d+=offset*0.038*rim*band;
      }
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
      float2 sheen=float2(0.0009*choppy,0.004+0.001*ripple);
      float3 mirror=pool.sample(linearSampler,axis).rgb*0.54;
      mirror+=pool.sample(linearSampler,axis-sheen).rgb*0.23;
      mirror+=pool.sample(linearSampler,axis+sheen).rgb*0.23;
      float nearWater=smoothstep(3.1,9.5,z);
      float3 col=mix(float3(0.001,0.011,0.022),float3(0.002,0.023,0.036),nearWater);
      // The offscreen mirror clears to black beyond the treeline. Reflect
      // open sky there, with a softer horizon in the lee of the banks.
      float openSky=1.0-smoothstep(0.003,0.042,dot(mirror,float3(0.2,0.7,0.1)));
      float skyLight=0.38+0.113*drift+0.038*eddy+0.14*slope+0.04*crossWave;
      col+=float3(0.012,0.047,0.107)*openSky*max(0.05,skyLight);
      col*=1.0+0.054*packet+sun*0.97;
      // Red roof tiles stay in the cool mirror. Only luminous panes
      // with both red and gold in them scatter into long amber trails.
      float warm=smoothstep(0.085,0.46,mirror.r-mirror.b)*smoothstep(0.065,0.24,mirror.g);
      float falloff=1.0-0.54*nearWater;
      col+=mirror*mix(0.51,0.84,warm)*mix(float3(0.45,0.73,1.0),float3(1.0,0.76,0.43),warm)*falloff;
      float3 glow=float3(0.0);
      for(int k=0;k<6;k++) {
        float stretch=(float(k)-2.1)*0.023+0.019*slope+0.003*choppy;
        float2 tap=axis+float2(0.0017*sin(float(k)*2.4+choppy),stretch);
        float3 light=pool.sample(linearSampler,tap).rgb;
        float amber=smoothstep(0.23,0.7,light.r-light.b)*smoothstep(0.105,0.29,light.g);
        glow+=light*amber*(1.0-2.2*abs(stretch));
      }
      col+=glow*float3(0.145,0.083,0.031)*falloff*max(0.0,0.71+0.26*swell+0.096*crossWave);
      col+=float3(0.012,0.038,0.067)*smoothstep(0.47,1.24,slope+0.29*choppy+0.22*packet);
      // Small wave faces spread the low panes over a fan of angles.
      // Trace their half vectors in world space so a pan cannot drag the light.
      float3 viewRay=normalize(scn_frame.inverseViewTransform[3].xyz-w);
      float3 panes[6]={shopDoor,shopWindow,cottageDoor,cottageWindow,pathLamp,bridgeLamp};
      float energy[6]={1.18,1.27,0.35,0.74,0.95,0.49};
      float glint=0.0;
      float2 bearing=normalize(viewRay.xz+float2(0.0,0.0001));
      for(int j=0;j<6;j++) {
        float3 toLamp=panes[j]-w;
        float3 halfRay=viewRay+normalize(toLamp);
        float across=dot(halfRay.xz,float2(bearing.y,-bearing.x))-0.006*ripple-0.005*choppy;
        float along=dot(halfRay.xz,bearing)+0.042*slope;
        float width=j==1 ? 0.039 : 0.022;
        float2 tilt=float2(across/width,along/0.106);
        glint+=energy[j]*exp2(-dot(tilt,tilt))*smoothstep(0.0,1.6,-toLamp.z);
      }
      // A diffuse amber underglow joins the broken glints along each trail.
      // Let the trailing edge of a crest go dark before the next catches.
      float facet=0.41+0.43*swell+0.32*ripple+0.093*choppy+0.074*crossWave+0.083*packet;
      col+=float3(1.0,0.335,0.054)*glint*(0.071+max(0.0,facet)*0.98)*(1.0-0.89*sun)*(1.0-smoothstep(4.0,8.17,z));
      // A shallow standing wave hugs each end pile. Reflections of the
      // low brass lamp break on these ripples below the end of the dock.
      if(abs(x+4.0)<1.68 && z>4.72 && z<7.62) {
        float2 post=float2(abs(x+4.0)-0.692,z-5.59);
        float radius=length(post)+0.014*choppy;
        float crest=sin(47.0*radius+1.3*swell-2.42*t);
        float rim=smoothstep(0.58,1.0,crest)*(1.0-smoothstep(0.135,0.62,radius));
        col+=rim*float3(0.021,0.046,0.053)*(1.0+0.37*gust);
        float3 halfLamp=viewRay+normalize(float3(-4.627,0.546,5.00)-w);
        float2 lean=float2(dot(halfLamp.xz,float2(bearing.y,-bearing.x))+0.029*ripple,
                           dot(halfLamp.xz,bearing)+0.068*slope);
        float sparkle=exp2(-dot(lean*float2(17.0,8.0),lean*float2(17.0,8.0)));
        col+=sparkle*float3(1.0,0.39,0.076)*(0.15+max(0.0,facet))*(1.0-0.85*sun)
             *smoothstep(5.5,5.96,z)*(1.0-smoothstep(7.0,7.62,z));
      }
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
        // The narrow waterline pinches in where the stem rises.
        float line=side-0.16+0.24*aft*aft+0.008*ripple;
        float bowFoam=(1.0-smoothstep(0.01,0.054+pixelWidth,abs(line)))
          *smoothstep(-0.89,-0.64,aft)*(1.0-smoothstep(-0.26,0.66,aft));
        col+=strength*bowFoam*(0.68+0.19*choppy+0.12*ripple)*float3(0.29,0.42,0.45);
        float crest=side-0.37-0.34*aft+0.034*ripple;
        float wake=(1.0-smoothstep(0.0,0.12,abs(crest)))*smoothstep(-0.86,0.0,aft)*(1.0-smoothstep(0.1,2.84,aft));
        float ring=length(float2(side-1.35,aft+0.05));
        float phaseRing=fract(blade/6.283185+0.045);
        float drops=(1.0-smoothstep(0.01,0.052,abs(ring-0.72*phaseRing+0.017*ripple)))*(1.0-phaseRing);
        col+=strength*(0.82+0.16*choppy)*(0.36*wake+0.69*drops)*float3(0.38,0.57,0.60);
      }
      col+=float3(0.111,0.226,0.287)*crestLight;
      float2 bankUV=(w.xz+float2(12,4))/float2(24,16);
      float contact=bankShade.sample(linearSampler,bankUV).r;
      col*=shadow*(1.0-0.62*contact);
      float2 underPier=abs(w.xz-float2(-4.0,4.70))-float2(0.7,1.02);
      col*=0.42+0.58*smoothstep(0.0,0.45,length(max(float2(0),underPier)));
      _output.color.rgb=col+rainLight*float3(0.104,0.165,0.20);
      """
    ]
    water.setValue(NSValue(scnVector4: SCNVector4Zero), forKey: "skim")
    water.setValue(NSValue(scnVector3: Mill.impact), forKey: "impact")
    water.setValue(reflection.texture, forKey: "pool")
    self.water = water
    for bird in ducks { root.addChildNode(bird.root) }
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
    for i in 0..<24 {
      let lamp = root.haze(0, 0, 0, 0.26, i.isMultiple(of: 2) ? "FFE876" : "CBFD80", 0)
      lamp.constraints = [SCNBillboardConstraint()]
      let core = lamp.haze(0, 0, 0, 0.069, "FFFFBE", 1)
      core.renderingOrder = 9
      fireflies.append(lamp)
    }
  }
  func animatePond(_ t: Double, _ insects: [Firefly]) {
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
    for n in fireflies { n.isHidden = true }
    for insect in insects where insect.glow > 0.005 {
      let n = fireflies[2 * insect.pair + (insect.answering ? 1 : 0)]
      n.isHidden = false
      n.position = SCNVector3(insect.point.x, insect.height, insect.point.z)
      n.opacity = insect.glow
      n.scale = SCNVector3(0.65 + 0.35 * insect.glow, 0.65 + 0.35 * insect.glow, 1)
    }
  }
}
