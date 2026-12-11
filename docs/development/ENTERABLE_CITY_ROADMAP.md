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
