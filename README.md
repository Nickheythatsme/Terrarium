# Terrarium

A quiet, autonomous mill village for macOS 14+. Build using a recent Swift toolchain and the macOS SDK.

```sh
./build.sh
open .build/Terrarium.app
```

Space pauses, F toggles fast time (12×), B sends blue pigment and A sends apple seeds for the next project. Q saves and quits. Local autosave lives in ~/Library/Application Support/Terrarium/village.json.

Run `swift run VillageTests` for headless simulation checks and `swift run Terrarium --preview` for a disposable render in .build/pond.png.

Press I for the village inspector. S suggests an orchard cottage. The macOS 26 SDK is needed to compile the Foundation Models integration. On supported systems with Apple Intelligence available, the council and individual villagers use the on-device model to choose from valid actions. Otherwise the simulation runs on local rules. Test model availability and response parsing with `swift run Terrarium --think`. Model explanations are diagnostic only.

[Visual direction](Docs/ArtDirection.md)
