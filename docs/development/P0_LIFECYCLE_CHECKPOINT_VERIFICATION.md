# Civic Chaos P0 lifecycle, checkpoint and staging verification

## Scope

Current Godot game, review branch only. The exact audit baseline was `15e255d46043978d435924ab141ad7b81fba8488`. No real player save, production build, Android install, deployment or CI was used. The available cloud editor/runner was **Godot 4.8 stable**, not the repository-pinned 4.7.2; the latter remains an independent release gate.

## Reproduced prior defects

1. Actual Main Map: world clock advanced from tick 3 to 11 while paused; F1 unpaused gameplay with Map still expanded.
2. Actual Main market staging: a synthetic conflicting mission registration failed configure after creating an orphan incident; the old code warned without rollback and retry.
3. Full actual campaign checkpoint generated through tutorial, wrong-way, parking and cleanup interactions in a controlled flat fixture and actual Free Roam event. Loading it into the actual Main scene with a physically blocked event site returned success, changed the earlier civic state and emitted only a late warning.

## Changes

- Main keeps always-processing UI/checkpoint queue but makes junction, physical city actors, ambient simulation and exploration pausable. Main's gameplay mutation/retry loop cannot advance during Map, Calls or pause. F1 respects the active overlay owner; held touch input is canceled, ordinary Resume cannot close the wrong modal.
- Failed story-stage configuration retires staged physical actors immediately, rolls back civic history and exposes a real guide Retry. Five automatic retries are bounded at four-second intervals; explicit retry can resume after the obstacle is removed. Incomplete rollback blocks saving rather than granting hypothetical success.
- Free Roam builds a fresh validated director and detached target pair before replacing prior props. Main stages Free Roam/exploration before player placement and final commit; a rejected site rolls back earlier civic/mission/background state, leaves player unchanged and preserves the previous tutorial collider. In-memory incident rollback retains exact Variant identities/ticks.
- Failed semantic reload blocks manual/autosave until full recovery or explicit restart. The exact selected generation stays immutable during the queued physics restore. Explicit previous-backup selection is supported, and the first successful save after recovering backup does not replace that known-good backup with the rejected checksum-valid primary.
- Touch pause actions: Save, Load, Load backup, Restart, Main Menu and Resume with visible status; destructive touch choices confirm. Menu Continue only shows verified generations and transfers the exact selected document once to the fresh Main scene. Existing direct keyboard F5/F9 semantics remain; F10/F12 now confirm before abandoning progress. No invented save data or reward.

## Actual verification

Combined published physics and staged same-source interior graph, isolated engine user-data directory:

- `p0_lifecycle_pause_checkpoint_test.gd`: actual Main Map/Calls/ordinary pause world snapshot and input invariants, touch Save/Load confirmation, rejected primary and explicit backup recovery, backup preserved on first successful Save, menu Start confirmation.
- `p0_stage_recovery_test.gd`: real tutorial and actual Main cleanup configure fault; synthetic inert prior stage prerequisites explicitly bounded; exact rollback, restored crate, five retries, actual guide Retry and zero duplicate/unearned receipts.
- `p0_free_roam_transaction_test.gd`: actual complete story-manager checkpoint, blocked physical event load rejects, entire prior civic/world/player and tutorial actor retained exactly; no overwrite, same persisted selected generation succeeds after blocker removed with all event/receipt records preserved.
- `p0_menu_continue_test.gd`: actual Menu -> fresh Main scene; exact original selected safe save applied on physics tick despite a newer independently written test generation, no overwrite.

All four new fixtures pass. Earlier combined physics run passed all **25 relevant prior fixtures**; final combined interior run also passed pilot house walk, car checkpoint, Free Roam restart and menu UX, with clean import and no ERROR/SCRIPT ERROR in accepted logs. After the exact published car-contact update `06ad4238`, all four new fixtures plus car checkpoint passed again (5/5). Godot4.7.2 exact final full inventory, rendered desktop/touch/physical Android and historical user save migrations remain unverified.
