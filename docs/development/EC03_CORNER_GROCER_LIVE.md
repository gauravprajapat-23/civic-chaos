# EC-03 / CC-R12: southeast corner grocer

## One reviewed enterable lot

The canonical neighborhood appends one actual corner grocery building at an independently cleared vacant plot. It does not replace any existing building, road, public space or authored asset. The reusable workshop and single-storey home remain **staged only**; this batch does not activate another venue or implement commerce/repair simulation.

- Stable venue/door IDs: `southeast_corner_grocer` / `entrance`.
- Authored world center: (33.0, 0.0, 33.0) m; yaw -90° toward the east sidewalk of the x=46 m street. Body X/Z 28.25..37.75 m (9.5m square). Access/threshold strip X 37.65..40.75 m, Z 31.45..34.55 m. Sidewalk arrival (41, 0, 33).
- Existing Switch House retains stable `pilot_house` / `front_gate` and its original location/geometry.
- Only canonical district dimensions/world transform accepted. Construction rejects duplicate names, occupied original lot/approach, actual curved road clearance failure or protected/infill overlap. Its static geometry scan is run during construction, not per frame. It inspects actual mesh/collider bounds and conservatively rejects unknown collision geometry rather than deleting/moving another authored object.
- Existing registered door checkpoint contract controls safe save/restore and rollback. Door registry v2 carries both exact authored IDs; an explicit v1 pilot-only record migrates only via the new venue's authored open default. Unknown, partial, duplicate and future records fail closed. See the accompanying R10-v2 migration evidence for actual property save/Continue tests.

## World host evidence

Gate/persistence predecessor: exact verified R10 `3c018186bf3c160601316909a3c73b321e955185`; current published player follow-up `38f66c19d9be3adc307dd4a30e0293539b52e337`. Full original source/assets were materialized and isolated; no user saves or deployed APK used. Godot 4.8 cloud diagnostic; pinned 4.7.2, actual graphics/device QA and release acceptance remain unverified.

- Pre-activation vacant-lot prototype: 24/24 actual walk tests.
- Normal Main registration and final full-city fixture: **31/31** actual checks passed. This verifies stable IDs for both real venues, noncanonical/duplicate rejection, original geometry/actual physics clearance and a synthetic new static obstruction rejected with no geometry replacement, protected/infill locations and discovery/free-roam anchor preservation, actual road/lane/junction data, and actual access strip clear of every mapped carriageway. Explicit ordinary input moves along the existing east sidewalk, through the center aisle and actual doorway, inside to E/USE close, blocked exit, retreat, reopen, egress to sidewalk, camera restoration and ordinary exterior E/USE. No teleport occurs after initial synthetic player spawn.
- Independent full-neighborhood comparison: base R10 and activated neighborhood had **1,942 identical original Node3D records** after excluding only the newly added corner grocer subtree. Same SHA-256 `6f004b19a1071d708c0019ad1e14836df0d34ac5f5a784154eb90fa306fb477d`, covering original relative paths, world transforms, collision type/bounds/enabled, mesh type/bounds/resource path/surface count and labels. No original geometry or authored asset coordinates changed.
- A direct diagonal inside the solid door frame is blocked by the actual wall; the correct centered aisle is physically traversable. A deliberately blocked closed-door approach is an expected fixture log, not a defect.

Reproduce using the available engine and a disposable synthetic user-data directory:

```
godot --headless --path . --script tests/enterable_city_lot_test.gd
```

Expected final marker `CIVIC_CHAOS_ENTERABLE_CITY_LOT_PASS checks=31 failures=0`, exit 0. No script errors, no omitted checks accepted.

## Remaining gates

Full integrated v2 record/legacy migration/rollback/Continue evidence is kept separately with the versioned registry change. Only this one lot may be registered; the other staged kit variations do not inherit this lot's approval. Exact pinned Godot and physical desktop/mobile input/visual/performance checks remain mandatory for release.
