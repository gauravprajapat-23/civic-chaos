# Civic Chaos: enterable city roadmap

Goal: a walkable and driveable neighborhood with useful indoor spaces, not just building shells. Start with one good house, prove it through normal player controls, then reuse the kit in streets and civic venues. Preserve the current roads, existing enterable places, checkpoints and civic gameplay. Keep the Windows and Android builds playable throughout.

| Phase | Scope | Acceptance gate | Status |
| --- | --- | --- | --- |
| EC-01 | Two-floor pilot house: level sidewalk connection, front gate with E/USE, functional room openings, furnished kitchen and bedrooms, rail-protected stairs. | Walk from street to kitchen, climb to upper room and return without jumping or teleporting. Existing mall, roads and vehicles must still work. | Implemented; desktop visual and Android playthrough remain |
| EC-02 | Reusable scene kit with open/close doors, door prompts, approach clearance, camera occlusion handling, window and roof treatment, safe blocked-door behavior. | Keyboard and touch: enter, close, leave, reopen and resume without trapping the player or NPCs. Validate camera on stairs and in corners. | Next |
| EC-03 | One residential street and the first store and workshop: varied floor plans, legible facades, navigation, lighting and limited interior activation. | Walk between buildings and the road, verify NPC routes and doorway clearance; compare frame time and memory against the same base. | Planned |
| EC-04 | Car/bike/free-roam loop: preserve and expand current vehicle interactions, add reliable ride-to-door parking and recovery, keep vehicles outside pedestrian interiors. | Drive, park, dismount, enter, leave, remount and return in one Windows and Android run; no stuck vehicle, shortcut through walls or broken civic routes. | Planned |
| EC-05 | World continuity: locations and wayfinding, safe indoor spawn/checkpoints, door states, local residents and small civic activities. | Save on both floors and outside, reload and recover at the same valid state. Previous saves remain usable. | Planned |
| EC-06 | Release gates: route and gameplay regressions, visuals, touch controls, profiles, Windows build and Android device playtest. | Verify the exact candidate on Windows and a real Android phone, then expand coverage only if the frame-time budget holds. | Planned |

## Morning playtest milestone: one complete neighborhood loop

Start here before expanding to a whole street. Use the standard city preset and one marked, reusable player car near the existing bike and pilot house. Do not repurpose a moving traffic car or change NPC dimensions.

| Step | What to implement | Acceptance |
| --- | --- | --- |
| EC-02A House | Tune indoor view and gate prompt, preserve the existing kitchen, stairs, upper rooms and collision. | Walk in from sidewalk, open/close gate without trapping anyone, see the player on stairs and in rooms, then walk back out. No jump or teleport required. |
| EC-04A Identity and scale | Keep one player identity with the same head, hair, outfit and authored proportions. Use walk/turn/stair stance, bike mount/ride/dismount and car entry/seated driving/exit poses. Existing bike copies parts of the avatar already; verify no generic fallback on the normal player path and use that same source for the player car. | No visible swap, duplicate, missing mesh or size jump. Fit body to seat, hands to grips/wheel, feet to pegs/footwell; check clearance under roof and doorframes. Use existing standing scale and body capsule as references; never change the city's scale to hide an animation problem. |
| EC-04B Player car | Add a parked, dedicated player car. Enter from a clear side, drive/steer/brake/reverse, park and leave at a safe point. Keep traffic visuals and traffic ownership separate. | No entry into occupied/moving cars; no exit through walls or into traffic; keyboard and touch map to the same actions. |
| EC-04C Integrated verification | Start on foot → bike → park → house gate → upstairs and back → car → drive/park → exit on foot. Validate repeated transitions, same-identity rendering, collision, camera restoration and handling when side exit is obstructed. | Headless route plus visual Windows and Android checks on the same commit. Report playable branch/build only with evidence; distinguish desktop, Android export and physical phone results. |
| EC-03 / EC-05 / EC-06 | After the loop works, expand to distinct homes and venues, checkpoints and activities, then profile and test both target platforms. | No claim of a complete open world until expanded routes and release gates are verified. |

Baseline audit: pilot-house input route passed 12/12. A separate seated motorcycle rig already copies the player's torso, hips, neck, head and materials; seated limb proportions and mount transitions still require visual checks. Existing car driver meshes belong to NPC traffic and do not establish a working player-car entry/drive loop. This milestone is not yet a tested Windows build or Android APK.

## EC-01 pilot

The first enterable property reuses the existing lot south of the central road at world X=-13, Z=13, facing the central east-west road. Its old solid body is replaced only on the standard city preset. No changes to the traffic graph, bike, or cars. A shared collision plane under the visible stair treads keeps the existing character controller stable without changing global movement. The gate starts open, uses the existing E/USE interaction, is physically solid when closed, and refuses movement if an actor is in its swing area. Locks, saved door state, camera tuning and scaling to other housetypes remain EC-02. Furniture is illustrative and suitable as a layout baseline, not a finished art pass.

Linux headless route verification (Godot 4.7.2):

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script res://tests/city_pilot_house_walk_test.gd
godot --headless --fixed-fps 60 --script res://tests/city_access_walk_test.gd
godot --headless --fixed-fps 60 --script res://tests/vehicle_ride_01_bike_test.gd
```

Read this tracker at the start of each phase, record pass/fail data, and start the next phase only after resolving any new regressions. Capture Windows and Android screenshots at player height and profile indoor/outdoor transitions before scaling from a single block.

## Current verification

Linux headless on Godot 4.7.2: pilot house 12/12 including real camera-targeted E/USE, blocked gate traversal, occupied swing protection, and the round trip to the upper floor. Existing city access walk, rideable bike, building distance LOD and world collision fixtures passed. These runs are not a substitute for a rendered Windows and real Android playthrough. Next: EC-02 door states and interior camera; the existing gate is not yet persistent across save/load.

### EC-02A: pilot-house camera

The walking camera now eases closer and slightly lower inside the house, retaining the spring arm's world collision mask. Both floors and stairs share one zone. Outside, the original walking camera restores; bike camera behavior is unchanged. Godot 4.7.2 headless: 16/16 house checks, 7/7 venue walk checks, and bike movement/identity checks passed. Rendered camera framing, gate persistence, dedicated player car and device tests remain open.
