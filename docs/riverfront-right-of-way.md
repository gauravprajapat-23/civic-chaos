# Riverfront right of way

These optional Civic Chaos driving drills are available on the south waterfront
before or after completing the campaign. The map shows the painted zebra at
closer zoom and the east lay-by with **P**. Use the practice motorcycle in the
west lay-by, or any rideable bike.

| Drill | How to play | What counts |
| --- | --- | --- |
| Zebra crossing | Ride east in the left lane toward the zebra by the park. Stop before the white line. | Wait until the pedestrian reaches the other side. A premature start does not count. If interrupted, ride clear of the practice area to try again. |
| Ambulance | On the east bend, approach the P bay riding west in the left lane. Watch for the HUD prompt and the ambulance's flashing roof lights behind you. | Check the way is clear, pull left into the marked bay, line up with the road, and hold the brake until the ambulance passes. Blocking the lane, stopping elsewhere, or moving off too soon does not count. |

The practice ambulance moves along the real westbound lane, uses the existing
traffic permission adapter, and stops for physical obstructions. It doesn't
replace municipal dispatch or turn routine calls into emergencies. An expired
attempt does not keep spawning while the rider remains in the trigger area.
Both drills are one-time safety credit on the existing save ledger.

Run `godot --headless --path . --fixed-fps 60 --script tests/riverfront_right_of_way_test.gd`
for the local gameplay checks. Verify touch steering, HUD text, and marker
readability on an actual phone before release.
