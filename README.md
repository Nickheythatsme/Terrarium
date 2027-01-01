# Terrarium

A quiet, autonomous mill village for macOS 14+. Build using a recent Swift toolchain and the macOS SDK.

Press **V** to mute or **− / +** to change the volume. [Listen to the village and test the sound mix](Docs/Sound.md).

```sh
./build.sh
open .build/Terrarium.app
```

New villages keep a planting seed for the valley woodland, brook stones and hedgerow. This seed stays fixed as villagers make decisions. Earlier saves use the original layout. Compare two fresh villages with `swift run Terrarium --preview --seconds 0 --seed 92` and `--seed 60`. Story previews such as `--paired` use their own seeds.

Space pauses, F toggles fast time (12×), B sends blue pigment and A sends apple seeds for the next project. Q saves and quits. Local autosave lives in ~/Library/Application Support/Terrarium/village.json.

Press **K** to open the village chronicle. Read about the first boat trip, the timber behind a keepsake or the friends who shared a harvest. A marker separates events recorded since reopening. The page stays put while the village runs. Press K again to close it and reopen for new stories. The chronicle keeps up to 96 entries, retaining founding milestones as shorter stories roll off. Older saves can recover recorded openings, pennants and keepsakes. Residents using the on-device model can recall their most recent entry.

Press **T** for the illustrated story of Reed Boathouse. The drawing follows construction and the book grows as the village changes. Read who backed the building, which trout inspired the carving, where your pigment went and who took the first voyage. When someone who has sailed in the skiff meets the carrier of the blue planks, the two may talk about the roof the paint came from. They both remember it once the reply is finished. The book keeps their words even after the chronicle moves on. T or Esc closes it. K switches to the village chronicle.

### A different future for the east bank

If the boathouse is the last project left and the anglers have no standing pledge, two gardeners who have met and worked in the gardens can ask to keep the shallows. The council hears about their friendships, fishing trips, planted gifts and any saved pigment. The on-device model can choose either outcome. Without a model, stronger ties between gardeners favour the reed bed. Wildflower seeds count once planted, and blue pigment set aside for a boat favours the builders.

Protection lasts for the life of that village. The old pier stays open for fishing. There is no skiff. The three buildings can still grow upstairs rooms, and harvest gatherings and winter lights continue. Watch for a gardener carrying roots from the brook in fair weather. Press **L** to look at the bank and **T** or click the reeds to see who made the case and when the irises opened.

Try `swift run Terrarium --preview --reeds`. Add `--roots`, `--sprouting` or `--dormant` to catch another stage. Add `--wildflowers --seed 4 --story` to read the record of a planted gift.

When the anglers win a contested bank, the **T** book keeps both plans. The on-device model first chooses between the two groups. If it chooses the anglers, it then designs their boathouse and can give the gardeners flower boxes. The local council promises the boxes when leftover pigment tips a close vote. The book only credits paint with changing the outcome when the same local vote would have protected the bank without it.

Try `swift run Terrarium --preview --bank-vote` for a village that received a single tin of pigment and no building suggestion. Add `--cuttings` to follow the delivery across the bridge or `--story` to read the vote after reopening. The boxes wait for the actual delivery before they bloom.

### The skiff

Once the skiff is launched, press **X** to follow the bow. Drag or zoom to see the lantern and the brass leaves. Press X again or Esc to return to the pond. Click the skiff to read its logbook, including the current outing, the last completed trip and the origin of the boards. Press I to close it.

Count the leaves to find the hazel stool the wood came from, numbered 1–4. Old yard stock earns a plain crest. The inset takes its colour from the sponsor’s coat. Even when leftover pigment supplies the blue, the carrier has to reserve a length of wood and fetch it from the yard. Older skiffs without a timber record retain an unmarked bow.

Try `swift run Terrarium --preview --voyage --story` for a village that received pigment and chose the landing independently. To see the villagers talk, use `--preview --voyage --paint-talk` and add `--reply` for the answer. Use `--preview --voyage --seconds 3150 --story --last-page` to read the exchange later. Compare with `--preview --landing --story` for a suggested landing with fresh roof paint.

Run `swift run Terrarium --preview --pennants --paired --chronicle` and then repeat with `--resume-paired --wide` to see a return voyage after relaunch. The preview uses its own store in .build.

The app keeps the prior good save in `village.previous.json` beside `village.json`. An unreadable village is left in place. To recover manually, close Terrarium, preserve both files elsewhere and copy the previous file over the damaged one. Current builds lock the village while it is open and check for outside changes before saving. Quit older builds before switching versions as they do not honour the lock.

Run `swift run VillageTests` for headless simulation checks and `swift run Terrarium --preview` for a disposable render in .build/pond.png.

Press I for the village inspector. S suggests an orchard cottage. The macOS 26 SDK is needed to compile the Foundation Models integration. On supported systems with Apple Intelligence available, the council and individual villagers use the on-device model to choose from valid actions. Otherwise the simulation runs on local rules. Run `swift run Terrarium --think` to test structured council designs, personal decisions and the resulting 3D trim. This check requires an available model. The model picks from validated actions, roof finishes, trim and footprints. Village history comes from recorded events.

[Visual direction](Docs/ArtDirection.md)

Click a villager for recent memories or a new building to inspect deliveries, uses and alterations. Number keys 1–4 also reveal projects in order. Click empty space or press I to dismiss.

Drag the scene to pan. Scroll or pinch to zoom between 1× and 5×. Zoom centres on the middle of the window. The farther in you go, the farther you can pan. Press 0 to restore the current framing, including while following a villager. Esc takes you back to the wide pond. Camera adjustments last until you change shots. Run `swift run Terrarium --preview --navigate` to check zoom, reflection alignment, pan and reset.

Press **Z** for cinematic mode. After 15 seconds at the pond, the camera looks for something happening in the village. You might catch a pair of friends talking, a builder fitting shingles or a swallow visiting its shelf. Each detail lasts 12–22 seconds. The camera spends at least 24 seconds back at the pond between visits and waits 80 seconds before picking the same subject again. Pausing also pauses the shot timer. Fast-forward keeps the same camera pace.

Click, drag, zoom, open a book or use a camera shortcut to take control. Z again or Esc returns to the wide pond. Each launch starts in manual mode. Reduce Motion in macOS skips the dissolve. Try `swift run Terrarium --preview --cinema` to check manual overrides and capture the first detail the director chooses.

Press J to watch the latest building site. The camera follows the next project when work begins there. To keep watching one building, open its inspector with 1–4 and press J. Press I to hide the text. Number keys change buildings while you watch. Press J again or Esc to return to the pond.

Select a cottage, workshop or lodge with 1–4 and press G for a close look at the front door. Press I to hide the inspector. You can still pan and zoom. G returns to the building overview and Esc returns to the pond. Press L for the whole landing. Once a friend designs glass for the boathouse, select its building number and press G to watch the lift or look closely at the finished pane.

### Two colours in the loft

When two fishing friends back Reed Boathouse, the sponsor’s companion designs the window above the slip. The on-device model can choose a star or a sun. A trout is possible only if the sponsor remembers a real encounter at the pier. The glass carries that individual fish’s markings. Without a timely model choice, the friend settles on a design when the beams go up. Kit likes a guiding star. Alden favours a remembered trout after several shared moments and a sun otherwise. Without a fishing companion the original plain window remains.

Follow the carrier across the bridge with C. Watch for the wood crate, the pulley at the ridge and the moment the pane slips into place. Click the finished window to read who designed it, who brought it and who fitted it. T opens the landing book. The two coat colours stay with the pane when builders hang it from the front beam of a later sail loft or lantern lookout. Older completed buildings keep their existing windows.

Try `swift run Terrarium --preview --loft-glass --seed 1 --glass-card` for Pearl. Replace `--glass-card` with `--carrier` or `--fitting` for the journey and lift. Add `--gallery` to the original command to see the same glass after the expansion. Seeds 5 and 28 show the sun and star. Each preview gives blue pigment and leaves the building decision to the village.

### Doors and windows

New house plans record the sponsor’s coat colour and, when a friend joined the commission, an accent from that friend’s coat. The council can choose a round, stable or panelled door. Without a model decision the sponsor’s tastes guide the choice. Carved trim brings diamond panes, other generous plans get a projecting bay, and smaller plans get a fanlight. Timber arrives before the glass. The building history records the wood source and who brought the panes. Older projects retain their original fronts.

At Honeysuckle Lodge, listen for two diners choosing a painted plate together. They need time to settle side by side and finish both lines of conversation. The first to arrive suggests the design, and the rim takes its colours from their coats. Follow either diner with C to hear the exchange. If the conversation breaks off, the rack stays as it was.

The flower box displays the three most recent plates. In a later village year, the pair can pick theirs out again and add a gold star to the rim, up to five stars. This brings the plate back into view. Select the lodge with 1–4 to see every pair and the dates they added gold. Press G and I to inspect the pottery close up.

Early deliveries wait on site for the preceding joint or course. The worker who unlocks a batch stays to fit its parts in order. Posts rotate around their feet under a rope hoist. Roofers climb a ladder and lay tiles from the eaves up. Press C to follow a roofer for a close view of the climb and the hammer work. Each tap marks a row of shingles settling into place. Saving during a lift preserves the worker, the progress of the lift and the waiting materials.

Run `swift run Terrarium --preview --raising-frame` for the landing under construction. Add `--wide` for the pond view, `--tiles` for the roof or `--all-stages` to check the construction sequence through launch. Choose `--cottage`, `--workshop` or `--lodge` to preview a different building.

Use `swift run Terrarium --preview --raising-frame --tiles --worker` to inspect the roofer at the eaves. Add `--ascending` or `--descending` for a mid-step save and reload. The preview checks the positions of both hands, both boots and the hammer across the reload. The separate `--raising-frame --all-stages` preview samples both climbs every 50 milliseconds, checks the planted soles and hammer contacts, and counts sound cues against the number of shingle rows.

Press J during the last deliveries to watch the builders fit the trim. Timber brings the carved brackets, lamp supports or oak planters. Glass brings the lantern panes. At a flowering landing, the carrier brings cuttings tucked inside the mooring rope. Look for the names of the carrier and installer in the illustrated history with T. The boxes stay in place through winter and flower again in spring. Elowen’s arch keeps a ribbon for each of its last five recipients, even when the vines die back. Rose’s planter carries their colours on painted diamonds.

Use `swift run Terrarium --preview --eaves flowering` to inspect a specific design in a disposable village. Swap `flowering` for `carved` or `lanterns` to compare the same site and keep the footprint fixed. Add `--cuttings` for the flowering landing delivery, `--frost` to wait for winter, `--next-spring` for the following bloom or `--story` for the illustrated book. Try `--eaves carved --workshop --clay --generous` or `--eaves flowering --cottage --moss` to compare other buildings.

Watch the brook side of the cottages as weather rolls in. The shutters close at different times as the rain or snow thickens. For new buildings, the stone delivery lays the foundation, the timber trusses carry the attic vents and the glass delivery brings matching casements. The design brief determines the painted shutters, carvings, lights or flower boxes.

Press D to watch the waterwheel. The gate lifts when a sheaf reaches the hopper. Watch for a heavier fall of water while the stones grind, then a lighter flow through the lower slot as the wheel finishes its turn. D or Esc returns to the pond. Use `swift run Terrarium --preview --wheel` for the idle mill or `--preview --grinding` to follow an autumn delivery through a save and reload.

Press U to look upstream from the bridge. U or Esc returns to the pond. Drag or zoom to see the falls, the marsh marigolds and two dragonflies. Each dragonfly returns to its own rush in heavy rain. Flight depends on the village seed, season and clock, so it pauses with the world and resumes after reopening. The water sound shifts toward the falls as you move upstream.

From the second spring, once the last site is settled, villagers can take a break by the falls in mild spring or summer weather. Follow a visitor with C to see them track the blue dragonfly. They must spend time at the pool and see it in flight before they can tell a neighbour. The neighbour may go looking later. The chronicle credits the friend who shared the tip.

Try `swift run Terrarium --preview --sighting` for the first sighting, `--preview --tip` for the conversation or `--preview --sighting --guided` for the next visitor. Add `--brook` to see the visitor from the bridge.

Try `swift run Terrarium --preview --brook` for the falls. This checks flight and perching across a full village year and tests switching back to the pond. Add `--seconds 970` to see rain or `--seconds 3800` for a winter view.

Try `swift run Terrarium --preview --shutters --seconds 140` for a close view of the cottage beside the falls. Use `--seconds 970` for rain or `--seconds 3800` for snow. Each preview checks shutter travel and restores the weather pose.

For a repeatable boathouse screenshot and in-engine picking checks, run `swift run Terrarium --preview --landing`. This disposable scenario requests the landing and gives blue pigment. Ordinary worlds choose their own first project. The default preview uses the local rules without gifts. Neither preview reads or updates your save.

Use `swift run Terrarium --preview --seconds 3850` for the developed village at dusk. The preview accepts 0–86400 elapsed seconds. Add `--timed` to measure the update loop and asynchronous Metal reflection refreshes. The reported tick interval is a CPU timer measurement, not a GPU frame rate.

### Life after construction

The calendar advances through four 20-minute seasons. Once Orchard Cottage opens, villagers raise trees, tend the orchard, carry picked fruit to the bakery and gather for a harvest celebration. The council can keep choosing occasions after the last construction job. In the absence of the on-device model, local rules weigh visitor suggestions and weather.

Click a fruit tree or press O for the orchard ledger once construction starts. S suggests the cottage, then cycles harvest suggestions after opening. A contributes seeds for planting or grafting. B supplies blue pigment for roofs, then table linen once the village has commissioned all four buildings. The inspector shows the current season and weather.

### A fire from a gift

Choose a new cottage, workshop or lodge with **1–4** and press **8** to watch the stack go up or look down on the pot. Hide the inspector with I. Click the chimney to see who brought the stone, who set it, who lit the first fire and where the fuel came from. Press 8 again for the building overview or Esc for the pond.

The council can choose a coiled beehive pot, a rain hood or paired flues. Twin pots require a generous footprint. With local decisions the cottage favours the beehive, the workshop a hood and the lodge twin pots. The glaze picks up the window trim. Older houses keep their original clay pot.

The first visitor to settle at a newly built house can burn the offcuts from its door. Later, look for a bundle of apple wood on a fruit basket and a small rack beside the bakery. In winter or passing rain, a neighbour on the way to a cold house can pick up a bundle while passing the rack. One bundle gives about four minutes of heat at normal speed. Smoke and window glow fade as the fire dies. A neighbour who arrives while the room is warm remembers the keeper. The on-device model can consider warm destinations.

Try `swift run Terrarium --preview --hearth --seed 1` with `--masonry`, `--twin`, `--cowl` or `--firewood`. Use `--preview --hearth-card --seed 1 --prunings` to inspect a later fire from gifted seed.

### Gathering at the table

Press **7** during a gathering to sit opposite the guests. Click the tablecloth to trace the gift and the harvest. Between gatherings, 7 opens the orchard book. Cinematic mode can visit once guests arrive.

Once the last site is settled, each new blue pigment parcel dyes one cloth. The baker leaves the needle for a neighbour. The first other guest with time to sew adds trim in their coat colour. A fisher might remember a particular trout with a wave. A gardener can stitch a bee when pollination brought more apples. An apple honours the growers. When the council chooses the same occasion again without fresh dye, the neighbours bring that cloth back. Its maker is especially keen to attend.

Try `swift run Terrarium --preview --linen --seed 1` and add `--needle` to see the first stitches. Use `--preview --linen-card --seed 1 --reunion` to check the history on a later outing. These previews wait for all four buildings and give two parcels.

Use `swift run Terrarium --preview --seconds 2550` to inspect the first autumn and `--seconds 3850` for winter. The regular simulation tests include four eight-hour runs and a round trip through a save during harvest and supper.

### Following a resident

Press C to follow the selected villager or start with Alden. Press C again to cycle through the village, or Escape for the pond view. For a disposable close view, try `swift run Terrarium --preview --follow Elowen --seconds 0`.

Residents work, seek company, eat and rest. Friends remember time spent together when both linger. With practice and a completed place to work, a resident can choose a friend, collect supplies and install a personal gift. Look for the bench, cart, arch, beacon and planter. Over successive years the recipients' coat colours appear on these shared objects. Click the cart, arch, beacon or planter to meet its maker.

### The bench by the brook

When the landing is built, a narrow deck overlooks the brook behind the bridge. Alden can carry wood there and carve a bench for a friend. The last five dedications appear as coloured diamonds in the backrest. The maker and those friends can choose the bench as a resting place. They take the weather, fatigue and the other seat into account. A shared break lasting five seconds strengthens their friendship.

Press N once the bench exists to watch it, then N or Esc to return to the pond. Click the bench for the timber source, dedications and recent visits. Click either sitter to see their memories and catch what they say.

Run `swift run Terrarium --preview --bench` to follow seed 608 until two villagers share the bench, without requests or gifts. Add `--bench-talk` to check the conversation about the timber, `--sitting` for the second arrival, `--alone` for a quiet break or `--wide` for the pond view.

### The hazel coppice

Watch the rack beside the timber yard empty as villagers reserve wood for buildings, upper rooms and gifts. When four lengths remain, Alden or Kit cuts a mature hazel and carries four fresh lengths home. The four stools take ten simulation minutes each to regrow. If the rack runs dry, work that needs timber waits. Inspect a building to find out who cut its wood. Older saves retain deliveries made before record keeping began.

Run `swift run Terrarium --preview --coppice` to follow a cutter on the walk back to the yard.

### Fishing at the mill

Follow a fisher with C as they walk between the wheel and the pond. Their boots leave tracks in the clay. Prints last longer in damp soil and snow. Regular traffic wears the path down, and the grass slowly returns when the path goes unused. The village saves the last sixteen prints and the wear on each strip of the path.

Run `swift run Terrarium --preview --tracks` for a walk to the pier after reopening. Add `--overhead-track` to see the bootprints from above.

Click the pier or press P for the fishing book. Six individually marked trout grow over time and avoid the pier for a while after release. Anglers can recognize fish they have caught before. The book retains the last 24 encounters. The fishing line, bend of the rod and ripples follow the same clock as the catch.

When the boathouse sponsor remembers a trout, a carving of that fish goes above the slip with the shutters. Press L once construction starts to watch the landing. Click the carving for its story and press Esc for the pond.

Try `swift run Terrarium --preview --fishing`, adding `--waiting`, `--rise`, `--wide` or `--returning` to see different moments. With `--rise`, look beside the float for the trout’s dorsal fin and the wake it leaves before the bite. The angler glances toward it. An empty cast only sends out waves from the float. Run `swift run Terrarium --preview --voyage --lintel` to inspect a boathouse that the village chose independently.

In spring and summer a barn swallow sometimes comes down the brook in fair weather. It skims the pond, rises to clear a passing skiff and rests on the last pier post. An angler watching from nearby can remember the visit once a year and tell a neighbour. The story enters the chronicle when the neighbour replies. The next time they make plans, the on-device model can weigh that tip alongside their other interests.

Run `swift run Terrarium --preview --swallow` to see an actual sighting. Add `--brook` to see the flight past the falls or `--skim` for the low pass. Use `--preview --swallow-talk` to find a conversation that follows a sighting. Add `--reply` for the second line. If the birds have left for the year, the listener remembers to watch next spring.

After the loft is finished, a neighbour who heard the story may take hazel from the yard, carry the boards across the bridge and fit a shelf at the boathouse. Press E while the neighbour fits it or any time afterwards to watch the ledge. The swallow builds a mud cup and lines it over three separate visits. Press E again or Esc to return to the pond.

Run `swift run Terrarium --preview --nest` to follow a village given blue pigment through to its first completed nest. Add `--boards`, `--braces`, `--mud` or `--wide` for other stages and views.

The pond view starts close to the fishing pier. As the village begins the boathouse, the camera eases east over 48 seconds of village time to include the landing and the outward stroke of the oars. Pause freezes that movement. Reopening a village with a boathouse project starts at the wider view. Follow and detail views keep their own framing.

Run `swift run Terrarium --preview --landing-pan` to follow a village given blue pigment without requesting a building. This checks the camera and reflected image during the transition, verifies the composition after reopening and renders the new site 200 seconds later.

### A voyage across Millpond

After the boathouse opens, experienced fishers can take the skiff out in fair weather. The boat has one berth and one rower. Its location and passenger persist when the app closes. Click the boat or boathouse for the project record, first crossing and recent voyages.

Gifts queue separately. Seeds wait for the orchard. Blue pigment can colour an earlier roof and leave enough at the timber yard for a later delivery of blue skiff planks. Each new building keeps a record of its leading supporter, their activities and friendships at the time of the decision, and any parcel used.

Run `swift run Terrarium --preview --voyage` for a reproducible local simulation with one gift and no project request. This uses seed 1 and advances to 14 seconds after launch. Add `--follow Kit` for a close view or `--seconds 2330` to see the landing after the first return. As with the other previews this leaves your saved village alone.

### Mallards below the bakery

Press **5** to follow the pair just above the surface. Press 5 again or Esc for the wide pond. The ducks paddle along the shallow shelf and slow to feed, taking turns dipping their bills and tipping up their tails. In frost they keep swimming. Their route depends on the village seed, the clock and the skiff. Space pauses the birds and their wakes together.

Watch what happens when a boat comes close. The ducks move nearer the bank and the rower lifts both blades to glide past. The first close pass goes into the skiff log and the boathouse history. The rower and any passenger remember it. Cinematic mode can also pick out the birds at feeding time.

Every close pass stays with that voyage, including when you quit midway through the trip. A guest who saw the birds with no lilies in bloom will stitch a green-headed mallard if they make a pennant. With both memories, the on-device model can choose the bird. The default is the flowers. Old flags keep their original designs.

Press **T** for the landing book. The first close pass adds two birds to the illustration. Each mallard pennant gets a chapter when its maker raises it. Try `swift run Terrarium --preview --pennants --duck-thread` to see Rose’s lilies beside Elowen’s drake. Add `--story --last-page` to read about the trip.

Run `swift run Terrarium --preview --mallards` for the water view. Add `--dabble` to catch a feeding dip or `--coasting --seed 1` for the first close pass. The simulation tests track a full year of paddling and check the route after reopening mid-voyage.

### Water lilies

Press Y to look across the lily beds and Y or Esc to return to the pond. Five patches grow at different rates in spring. Their ivory and rose flowers open by daylight, close at dusk and disappear before winter. Passing skiffs rock the pads.

When a boat rounds the inner beds, the log records which colours were open within sight at the turn. Look for the memory in the boathouse history, a conversation between travelling companions or a passenger’s pennant. In fair weather, a resident with rowing experience can choose a trip to see the blooms through the on-device model.

Run `swift run Terrarium --preview --lilies` for an actual trip at the turn, or add `--wide` for the whole pond. Use `--lilies --seconds 1040` to see blooms in rain and `--lilies --seconds 3850` for winter.

### The bee garden

Press W to send wildflower seeds. In spring and summer a gardener can collect a packet from the hive and sow it along the bank. The four planted beds can be renewed after three seasons. Bees forage in mild weather and visit the orchard during blossom season. A flower counts toward the honey only when the bee returns to a comb that still has room.

At dusk, look for paired flashes above the reeds and open flowers. A new bed attracts its own pair as it blooms. The gardener may step off the lane to watch, and the personal planner can suggest the same outing to a friend. The first visitor who sees both the call and the answer leaves a dated note in the hive ledger (H) and the chronicle (K). The ledger keeps it with the bed until it is replanted. Heavy rain, daylight and winter quiet the display.

Run `swift run Terrarium --preview --fireflies --call` for the first flash over gifted cornflowers. Remove `--call` for the answer or add `--wide` for the bank as seen from the pond.

Pollinated trees can yield up to twelve apples per basket. Three apples make a slice of pie, with any odd fruit folded into the filling. Watch the plates empty as guests arrive. Neighbours can collect leftovers from the bakery until one village day has passed since the feast opened. The orchard ledger records the growers, pickers, bee contribution and who ate the extra slices. Older baskets count as six apples each.

Run `swift run Terrarium --preview --honey --slices --seconds 0` to follow the first guest and check the fruit and serving counts in the scene.

Click the hive, a bee or a flower bed, or press H, for the garden ledger. The baker can bring a jar of honey to the bakery for apple pies. Its flowers, gardeners and visitor parcels stay in the harvest record. Try `swift run Terrarium --preview --honey` for the feast, or add `--seconds 850 --follow Alden` for a close view of the spring planting.

Spring flights to mature apple trees increase the number of apples set that year, up to twelve per tree. The orchard ledger records each tree’s most recent picker and crop. The bakery still measures recipe quantities in baskets.

### Upstairs

From the second spring, regular visitors can petition for an upstairs room. Each building has two possible uses. The designer weighs their own visits, weather, friendships and craft preferences. The on-device model can choose the use, trim, roofing and footprint. Local rules take over if no valid answer arrives in 96 village seconds.

Neighbours collect supplies one load at a time and install beams, decking, a gable, tiles, optional glazing, a ladder and furniture. Residents can then climb up to spend time there. Click the building to read the proposal, delivery history and first use. Each of the four buildings currently supports one addition.

Run `swift run Terrarium --preview --rooms` to see a resident upstairs and check the stage geometry. Add `--seconds 9803` for a spring view of the mature village.

### A rose for a regular visitor

Once every upstairs room opens, Rose and Elowen can choose to grow a climbing rose for a friend in spring or summer. They look for someone they’ve met at least twice who has made three or more visits to the cottage, workshop or lodge. The on-device model can choose from the gardener’s ideas. Left to themselves, gardeners favour frequent visitors and friends who haven’t received a rose yet.

Look for the pot on the road from the garden. Its ribbon matches the friend’s coat. The gardener returns with a length of hazel from the yard and later trains the canes. The flowers open from spring through summer and the woody framework stays over winter. The recipient has to visit while the rose is in flower to notice it. Listen for a thank-you when the two meet again.

Press 1–4 to read the dedication, the visit count when the plant was chosen and the origin of the wood. Press G and then I to see the doorstep. Try `swift run Terrarium --preview --roses --front`. Add `--cutting`, `--trellis`, `--bare` or `--noticed` for different points in the story. Use `--roses --carrier` for the delivery or `--roses --rosetalk` for the conversation. These previews wait for the villagers to act.


### A second seat

From year two, once the skiff has made a trip, a rower may ask a friend to join them. Keepsakes and shared time influence whom they ask. Guests can turn down a trip, and the rower waits up to 38 village seconds for an answer. Once accepted, both must reach the landing before casting off. A turn in the weather can still keep them ashore.

After two completed trips as a passenger a resident can take the oars. Click either traveller for their most recent shared outing, or inspect Reed Boathouse for the first shared voyage and recent trips. The on-device model can choose an invitation or decide how to respond.

Try `swift run Terrarium --preview --companions` for a voyage reached through local decisions after one blue pigment gift. Add `--follow Kit` for the close view. This preview searches the running simulation for a shared crossing without assigning a passenger.

### The bakery

Press **6** to come up to the bakery counter. Scroll or pinch to zoom, drag to pan, and press 6 again or Esc to return to the pond. Click a loaf to follow it back to its baker, the intended recipient, a starter gift or a row of wheat when those details are known. The card keeps that loaf’s story if a neighbour takes it while you read.

Click the bakery to see what is on its twelve shelves and who has stopped by. An established village starts with a full display. Residents choose a loaf when they reach lunch, favouring bread baked with them in mind. When the shelves are empty they have soup. Completed baking sessions fill the gaps, up to four loaves for Bram and two for neighbours.

For 18 seconds of village time each new loaf gives off steam. A fresh batch sends a thicker plume up the chimney that thins over 84 seconds. Cinematic mode may visit the counter just as a batch comes out. Older saves show existing loaves cool.

Press R to give the bakery a jar of sourdough starter. A culture lasts across seasons. Each sourdough loaf records the parcel it came from. Residents can also choose poppy rolls, oat loaves and braids. The on-device model can suggest a recipe when there is shelf space.

Run `swift run Terrarium --preview --bakery` to send a starter through the keyboard handler and watch the simulation advance to the first sourdough. The preview checks each rendered loaf against the ledger and clicks the bakery window. Add `--seconds 203` to see the earlier dusk view.

Add `--counter` to the bakery preview to reopen the village after the first sourdough, try camera controls and check the displayed bread against every occupied slot. Add `--trace-loaf` to the bakery preview for a later sourdough made with flour from a villager’s own sowing.

Use `swift run Terrarium --preview --bakery --seconds 5010` to check the window click while the harvest lanterns hang in front of the shop.

### From wheat to bread

Press M or click the wheel, mill or wheat beside the bridge to open the mill book. The first crop is already growing and the bakery begins with flour for 32 loaves. Residents sow later crops in spring if reserves warrant it. In autumn they cut ripe wheat in dry weather, one section at a time, and take a sheaf to the mill. One full turn of the wheel mills each sheaf. A sack supplies 14 loaves once it reaches the shop. If the bakery runs out, the shelves stay empty until the next delivery.

With a sourdough starter, the mill book can keep a record of the first lunch made with both the gift and wheat sown by a resident. The record includes the grower, harvester, flour carrier, baker and diner. The separate apple pie gatherings still use orchard baskets.

Run `swift run Terrarium --preview --mill` for the sheaf crossing the bridge, or `swift run Terrarium --preview --flour --worker` to follow the return delivery. The previews wait for real work in the disposable simulation.

### Following deliveries

Run `swift run Terrarium --preview --beam` to see the first timber crossing after 200 seconds. The worker balances the beam on one shoulder. `--preview --mill --worker` follows the wheat carrier and checks planted ankle positions against the bridge deck across a copy of the delivery, including a mid-stride save and reload. Use `--preview --flour --worker` for the two-handed sack grip. Each resident's step phase advances with walking distance and survives a reload. Older saves begin at the start of a stride.

Run `swift run Terrarium --preview --passing` to see Kit meet Alden and Elowen during a timber delivery. Add `--wide` for the pond view. Walkers keep to opposite sides of the arch, glance at oncoming neighbours and leave space for long loads. The preview checks that reloading preserves their poses and that all three stay clear of one another without reversing during the pass. Spacing adjusts the rendered stride along the route and leaves simulation timings unchanged.

Run `swift run Terrarium --preview --approach` to follow Alden behind Elowen in the rain. As Elowen turns off the arch, Alden walks into the space she leaves. The preview checks 35 consecutive steps and reloads the village mid-turn to compare the positions of the carrier, both boots and the beam. Older saves pick up the new spacing as walkers enter the crossing.

### At the bakery door

Click either resident during a conversation to read the current line. After a full exchange, each remembers the other's favourite bread. The inspector lists learned preferences beside friends' names. The on-device model gets these personal notes, and a baker choosing a recipe for a friend can draw on them when ingredients allow. The first time the intended friend eats such a loaf, the bakery book keeps the original words and the lunch together.

Use `swift run Terrarium --preview --chat` and `swift run Terrarium --preview --chat --reply` to check both sides of a conversation in the same seeded village. The lines come from authored dialogue selected by the simulation.

### Pennants at the landing

A passenger who remembers a shared voyage can stitch a pennant at the green, take the folded cloth over the bridge and rig it at the boathouse. Each passenger gets one place on the line. The field matches their coat and the border matches the rower's. A forked tail marks the lily beds and a point marks the mill pool. When the pair saw open flowers, the guest embroiders their ivory or rose petals into the cloth. Click a pennant to read about the trip, the invitation and any saved pigment on the hull. These stories survive after the voyage falls out of the recent log.

In a later year, a passenger who learned to row may invite their original rower back when the lilies reopen. They can ask once each year until the pair makes it back together. The guest can turn them down. A pair of crossed oars above the original pennant records a completed return, whether or not the flowers were still open.

Run `swift run Terrarium --preview --pennants --paired` to watch for the first return in a village given blue pigment. This writes a separate preview save to `.build/paired-preview.json`. Repeat with `--resume-paired` to inspect the same landing in a fresh process.

Run `swift run Terrarium --preview --pennants` for a seeded village given blue pigment and no building suggestion. Add `--stitching`, `--worker` or `--raising` to see the three stages. Use `--embroidery` for a close view of a second village where Rose remembers the flowers. Use `--collection` to wait for three passengers' pennants, with `--wide` for the view from across the pond.

### Roof construction

Run `swift run Terrarium --preview --roofing` to inspect the orchard cottage as actual deliveries arrive. The check waits for both slopes before expecting the ridge and dormer, then verifies the sash appears only after glazing. Clay, slate and moss roofs use different tile spacing. Each slope is one mesh with overlapping courses, cut verge tiles and individual weathering. Frost gathers over the exposed surfaces.

## Winter lights

Once the last site is settled, from the third winter onward, the council can dedicate the season to friendships, gifts or past boat trips. Villagers choose whom to honour and fit coloured glass at the workshop in pairs or alone. Follow a maker with C to see the journey from workbench to waterside. Each pane borrows its colour from a friend's coat. A wave recalls a voyage, a leaf recalls a gift and a star celebrates friendship. Click a hanging lantern to read its dedication. A friend remembers the lantern when they pass close enough to see it.

Run `swift run Terrarium --preview --winter-lights` to see the finished row. Add `--craft`, `--carry` or `--hang` to watch a maker at that stage.

## Overheard at Millpond

Press C to follow a villager at normal speed. When two neighbours stop to talk, the camera frames the pair and a short subtitle names the speaker. Pause with Space to linger over a line. Subtitles stay out of the wide pond view, fast-forward, the inspector and the chronicle. In the inspector you can still read the line beside the speaker’s memories.

Look for the speaker to lower a hammer and gesture with the other hand. Villagers turn to face their neighbour and follow the reply with their eyes. Roofers wait until they are off the ladder before starting a conversation.

A lantern can prompt a visit even after the glass has been put away for spring. The recipient has to notice it first. If the maker has time, the recipient can seek them out or wait until they happen to meet. Their reply reflects what inspired the pattern. Both remember the completed exchange and K opens the chronicle with their exact words. Walking past a lantern alone adds no shared time.

Run `swift run Terrarium --preview --thanks` to find a thank-you in a simulated village. Add `--reply` for the maker’s answer. The same pair of commands with `--chat` in place of `--thanks` checks an earlier conversation about bread in the mill yard.

### A request from the pier

Two fishing friends can ask for a place to dry their nets after meeting a trout. Follow them with C to hear the exchange. The second voice matters. Only after the reply does the request reach the council. Blue pigment left from a roof can help their case. Other needs can still come first.

Once the boathouse reaches its rope delivery, press **9** for the west eaves. Look for a patch in each fisher’s coat colour. Click a cork for the history, or press T for the whole landing book. Esc returns to the pond.

Run `swift run Terrarium --preview --net-pact --seed 12` for the finished net. Add `--request`, `--request --reply`, `--carrier` or `--rig-net` for earlier stages. Use `--net-card --seed 12` to test picking a cork. Try `--net-pact --story --seed 13` for a village that built the lodge first. These previews give pigment and let the local simulation choose what to build.

### Autumn on the water

Watch for fallen leaves at the inner lily beds. In a village where two friends pledged the net, either fisher can take the skiff out to clear them once each autumn. The number of leaves varies with the grove and year. The trip needs clear enough weather and time to get back before winter. A resident can also choose this trip through the on-device model.

Press **9** to see the net aboard during the sweep or under the west eaves after the return. **X** follows the boat. Click the hull to see how many leaves have reached the cork line. The net drips and lightens for two village minutes after the rower returns. In spring, press **Y** to see a new clump of lilies along the cleared edge. The landing book (**T**) remembers who made room for it. Future visitors can remember seeing the new flowers.

Run `swift run Terrarium --preview --skim` for the first sweep after one gift of blue pigment in seed 12. Try `--early`, `--folded`, `--logbook`, `--drying --net-card` or `--runner` with that command. The simulation runs until the matching event and uses the same decision rules as the local fallback.
