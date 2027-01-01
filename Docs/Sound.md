# Listening to Millpond

Start at the pond, then press **C** to follow a villager. Listen for the change underfoot as they cross a wooden deck. **D** takes you to the wheel, where the water swells as the gate opens. **J** takes you to construction, **L** to the landing and **Esc** back to the wide view.

**V** toggles mute. **−** and **+** adjust the village volume in five-point steps. Press **I** to see the level. The first launch starts at 45%. Terrarium remembers the volume and mute settings between launches. **Space** pauses the world and fades it to silence.

## How the mix works

Five stereo loops run on real time. The water gets louder near the wheel, breezes swell through the leaves, birds give way to insects at dusk and rain quiets both. Frost softens the water and foliage. The loops have different lengths so their details drift past one another.

SoundCues.swift watches the simulation for changes such as a new beam going up, a cork landing or an oar dipping. Fast-forward thins out events while keeping playback at its natural pitch. Soundscape.swift positions effects relative to the view's focus, with a pool of twelve voices. Audio has no effect on village decisions or saved state.

The original field-style ambience and paddle sounds were generated with OpenAI Sound. The stereo beds were trimmed, filtered, levelled and crossfaded into loops, then encoded as 24 kHz Apple Lossless. The five mono WAV clips are individual paddle and droplet cuts. Foley.swift synthesizes five variations of each effect locally at startup. For oars and splashes the mixer layers the cuts with those synthesized textures. All sounds ship with the app and work offline.

## Checking a build

Run these commands from the repository root.

```sh
./build.sh
.build/Terrarium.app/Contents/MacOS/Terrarium --check-output
.build/Terrarium.app/Contents/MacOS/Terrarium --soundcheck
open .build/Soundwalk.wav
```

The first check starts the Mac audio engine at zero gain. The second checks event rates at 12× and renders a stereo listening tour offline using the same mixer at 70%. It jumps between moments in one seeded town and checks the peak, required cues and silence after pausing. The console prints the start of each scene in seconds.
