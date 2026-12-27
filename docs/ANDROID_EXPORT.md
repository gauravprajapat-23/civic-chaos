# Android debug export and acceptance

**Engine:** repository-pinned Godot **4.7.2 standard (GDScript)**, matching 4.7.2 Android export templates, GL Compatibility. The project currently defines only the `Android Debug` preset, arm64-v8a, package `org.civicchaos.game`, version `0.1.0` / code `1`. These are existing source values, not a new production version.

## Verification before export

Use the exact clean requested review branch; preserve local user edits and saves. Do not build, install, publish or trigger GitHub Actions unless the owner separately requests that action. Cloud Godot 4.8 headless diagnostics are not the pinned Windows gate or a rendered/device acceptance.

For the current review branch, the existing Windows gate can be pointed explicitly at that branch (use your installed **4.7.2 standard console** executable and matching templates):

```powershell
$Godot = 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe'
# Review the existing parameters and local clean-status first:
Get-Help .\tools\verify_game024.ps1 -Full
# From the clean requested branch root, use the exact branch name:
.\tools\verify_game024.ps1 -Godot $Godot -ExpectedBranch 'review/enterable-city' -Timeout 120
python .\tools\check_game024_gate.py
```

Supply the script's documented Godot path parameter if your installed engine differs. The checker must return `ready: true` for the exact clean commit and full discovered fixture inventory; the required state replays, negative path, source preflight and focused checks must pass. A stale count-only/older report does not qualify. Rendered MultiMesh wheel-spoke readback remains a separate known acceptance blocker in cloud headless. See [current phased tracker](CIVIC_CHAOS_REALISTIC_IMPROVEMENT_TRACKER.md) for exact diagnostic evidence, not a pinned pass.

## Owner-authorized local debug APK only

Once the exact gate and owner approval are present, configure the matching Godot JDK/Android SDK/export templates locally. Example PowerShell commands (instructions only, not executed here):

```powershell
$Godot = 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $Godot --headless --path . --editor --import --quit
if ($LASTEXITCODE -ne 0) { throw 'Godot import failed' }
New-Item -ItemType Directory -Force build\android | Out-Null
& $Godot --headless --path . --export-debug 'Android Debug' 'build/android/civic-chaos-debug.apk'
if ($LASTEXITCODE -ne 0) { throw 'Debug export failed' }
Get-FileHash build\android\civic-chaos-debug.apk -Algorithm SHA256
```

Do not commit keystores/passwords or repurpose the debug APK as production. Owner-approved optional physical test installation is distinct from building: use the selected Android device and record exact APK hash/package/version, actual launch, touch-only story/Free Roam, actual Switch House bike/gate/rooms/stairs/car/Save/cold Continue, Android pause/resume/cutouts/camera/accessibility, and actual memory/FPS/graphics behavior. Never delete or overwrite real saved progress merely to run QA. No current physical Android or production export is certified by this document.
