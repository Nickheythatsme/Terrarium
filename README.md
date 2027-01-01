# Terrarium

A quiet, autonomous mill village for macOS 14+. Build using a recent Swift toolchain and the macOS SDK.

```sh
./build.sh
open .build/Terrarium.app
```

Space pauses, F toggles fast time (12×), B sends blue pigment and A sends apple seeds for the next project. Q saves and quits. Local autosave lives in ~/Library/Application Support/Terrarium/village.json.

Run `swift run VillageTests` for headless simulation checks and `swift run Terrarium --preview` for a disposable render in .build/pond.png.
