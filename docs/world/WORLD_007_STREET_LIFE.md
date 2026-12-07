# Street life review
This appearance pass starts from world branch commit `443ac6734bd1dd3df1f5a0f5bdfb7f9f50516493`. The same roads, mission anchors, Garden doors and Mall entrances remain in place.

- Twenty-four new lots supplement the 35 prior infill lots, without relocating them. The four quadrants use a mix of brick, civic, low terraces, warehouses, storefronts, and taller apartments. Each additional building uses one solid shell and one batched facade with distance-based detail culling.
- Eight zones add visual pedestrians: civic corner, North Depot, Riverfront Park, Station Mall, waterfront, and three public squares. These people walk on car-free loops. The original eight simulation pedestrians still control physical traffic interactions and retain the same save schema.
- Mobile can draw the two nearest groups at a time, at most 10 ambient people in 12 mesh batches. Desktop can draw three groups. Nearby players have visual clearance, distant groups are not updated, and crowd bodies have no collision or shadows.

## Local checks
Run Godot 4.7.2 after editor import:
```
godot --headless -s res://tests/city_street_life_test.gd
godot --headless -s res://tests/city_block_infill_test.gd
```
The street-life suite checks real floor, obstacle and road clearance at 0.5 m samples. It also checks the new colliders, scene integration, and mobile/desktop group budgets. Headless results do not establish rendered appearance or phone frame rate. For a device pass, walk the civic corner at spawn, North Depot, both Garden and Mall entries, and turn toward the waterfront, then repeat while driving on a release test build. Compare frame pacing with the previous APK and check that original crossings and activities still behave normally.
