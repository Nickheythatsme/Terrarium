# Terrarium

A quiet, autonomous mill village for macOS 14+. Build using a recent Swift toolchain and the macOS SDK.

```sh
./build.sh
open .build/Terrarium.app
```

Space pauses, F toggles fast time (12×), B sends blue pigment and A sends apple seeds for the next project. Q saves and quits. Local autosave lives in ~/Library/Application Support/Terrarium/village.json.

Run `swift run VillageTests` for headless simulation checks and `swift run Terrarium --preview` for a disposable render in .build/pond.png.

Press I for the village inspector. S suggests an orchard cottage. The macOS 26 SDK is needed to compile the Foundation Models integration. On supported systems with Apple Intelligence available, the council and individual villagers use the on-device model to choose from valid actions. Otherwise the simulation runs on local rules. Run `swift run Terrarium --think` to test structured council designs, personal decisions and the resulting 3D trim. This check requires an available model. The model picks from validated actions, roof finishes, trim and footprints. Village history comes from recorded events.

[Visual direction](Docs/ArtDirection.md)

Click a villager for recent memories or a new building to inspect deliveries, uses and alterations. Number keys 1–4 also reveal projects in order. Click empty space or press I to dismiss.

For a repeatable boathouse screenshot and in-engine picking checks, run `swift run Terrarium --preview --landing`. This disposable scenario requests the landing and gives blue pigment. Ordinary worlds choose their own first project. The default preview uses the local rules without gifts. Neither preview reads or updates your save.

Use `swift run Terrarium --preview --seconds 3850` for the developed village at dusk. The preview accepts 0–86400 elapsed seconds. Add `--timed` to measure the update loop and asynchronous Metal reflection refreshes. The reported tick interval is a CPU timer measurement, not a GPU frame rate.
