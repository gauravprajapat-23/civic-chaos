# CC-EDU-P01 — verified in-game practice record

Source baseline: runtime `6f04a320904d73df6a0be250b9ed55f8429ffd21`; docs-only successor `1dbd76b3fe7b6fd7af21c204e5b12a5a7390abbc`.

The district report now includes a scrollable Civic Skill Passport with 12 grouped in-game practice categories, exact demonstrated/undemonstrated status, concise actionable practice descriptions, and a unique category count. The existing Continue and Replay controls remain above the detailed record. Revisiting District Results reflects fresh receipts. No scores, currency, badges, unlock conditions, world objects, save schema, or awards are added or changed.

- The model cross-joins exact receipt keys and reasons to resolved incident kind, resolution event/cause and tick. Story requires completed mission objectives and claimed reward; standalone Riverfront practices require exact existing receipt keys and reasons. Repeated actions can be recorded but do not increase unique category count. Unknown, expired, orphaned and duplicate records are not practice evidence.
- Categories group related actions instead of claiming 12 new games. Existing Free Roam resolution records identify activity kind but do not retain every historical physical site ID. No historical site/variation is inferred from seed or from the current event; multi-variant mastery is not yet measured. No claim of actual real-world learning outcomes, clinical efficacy, or tamper-proof identity.
- New pedestrian activity identifiers are intentionally not counted before their independently verified implementation and model mapping.

## Host verification

Official Godot 4.8 stable Linux headless diagnostic: exact isolated existing runtime source with the intended model/report/UI changes.
- Civic Skill Passport: **67/67** model checks (no-write snapshots, deterministic repeated review, JSON incident restore, known evidence, same-kind farming prevention and invalid evidence).
- Actual district finale Controls: **44/44** checks (authoritative report, visible practiced/not-practiced text, old report hides stale text, Continue/Review interaction, score and mission totals preserved).
- Existing district campaign unlock, finale UI and finale checkpoint tests: **3/3 PASS**, assertions unchanged.

These tests exercise actual model/Control code with synthetic manager fixtures, not physical rendered touch play or a complete campaign playthrough. Pinned Godot 4.7.2, rendered UI/device accessibility and player calibration remain separate unrun gates. No CI, APK, signing, main merge or release.
