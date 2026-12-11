# Build and test Barrier Protection

Barrier Protection packages two ModKit assets from
[its native project](../modkit/SceneZOIBarrierProtection_3548FC0E).

- `Attachments/SK_BarrierProtection_MaleAnatomy.uasset` is the skeletal mesh
  assembled from the base, original pubic-hair mesh, and fitted latex shell in
  the original Blender project. This checkout contains the imported Unreal
  assets used for the Windows build.
- `Materials/M_BarrierProtection_Latex.uasset` is the pale pink latex shader.
  It uses the translucent blend mode, Surface ForwardShading, roughness
  0.155, specular 0.65, and Fresnel-driven opacity.

The skeletal mesh uses HZoi's exact `HZoi_MaleAnatomy_Skeleton` asset so it
can follow the pack's original attachment tracks. Its `Penis_001` and
`Pubes_001` slots reference HZoi's skin and pubic-hair materials. The `Latex`
slot uses the add-on's own shader. The original HZoi assets stay in that
dependency's package. [Variant declaration](../packs/barrier/latex.json)

## Stage and cook

Use the registered `SceneZOIBarrierProtection_3548FC0E` project in ModKit.
Keep HZoi and SceneZOI in the ModKit project so the skeleton and material
references resolve. Copy the `.uplugin`, `Meta` and `Content` files from
`modkit/SceneZOIBarrierProtection_3548FC0E` to the corresponding paths in
the registered project. The author manifest declares both dependencies.
Copy this checkout's `workspace/lua` into the registered project's workspace.
Copy `sdk/lua/SceneZOIAddon` from the matching SceneZOI checkout into that
project's `workspace/lua/B2`.

Use SceneZOI 1.9.1 or newer. Its host scopes the controls to the current pair
and supports the two-Zoi fallback when an explicit scene has no listed
policy action. Generate the native declaration patch from this checkout's
[pack manifest](../packs/barrier.json). Run these PowerShell commands from
the repository root with your ModKit location and a fresh export directory.

```powershell
$modkit = 'C:/Path/To/inZOIModKit'
$framework = Resolve-Path '../SceneZOI'
$source = Get-Location
$id = 'SceneZOIBarrierProtection_3548FC0E'
$project = Join-Path $modkit 'inZOIModKit/inZOIModKit.uproject'
$native = Join-Path $modkit "inZOIModKit/Mods/$id"
$build = 'C:/Path/To/Builds/barrier-protection'
python "$framework/tools/build_catalog.py" --packs "$source/packs/barrier.json" --project $native
if ($LASTEXITCODE -ne 0) { throw 'Barrier Protection catalog generation failed' }
```

In ModKit, run the Lua validator, then run the native preparation from the
editor's Python console.

```python
import unreal
assert unreal.inZoiUGCFunctionLibrary.pre_share_plugin("SceneZOIBarrierProtection_3548FC0E")
```

Compare the prepared Lua files with the staged workspace before cooking.
Export into a fresh directory and filter the result to the two owned assets.

```powershell
& "$modkit/Engine/Build/BatchFiles/RunUAT.bat" -WaitForUATMutex PackageUGC -Prepare=true -ugc_cook `
    "-Project=$project" -TargetPlatform=Windows -Migration `
    "-StagingDirectory=$native" "-ExportToGameMods=$build/raw" `
    -nocompileeditor -skipbuildeditor -installed -NoCompile -NoZenDDC -ddc=NoZenLocalFallback `
    -nocompile -nocompileuat
if ($LASTEXITCODE -ne 0) { throw 'Barrier Protection cook failed' }

python "$framework/tools/filter_package.py" "$build/raw/$id" "$build/filtered/$id" `
    --modkit-root $modkit --plugin $id --inventory "$source/asset-inventory.json"
if ($LASTEXITCODE -ne 0) { throw 'Barrier Protection package filtering failed' }
```

## Verify the package

Filter before another cook replaces ModKit's response files. For each file
listed in `FileChecksums` in the filtered `mod_manifest.json`, recompute the
MD5 of the UTF-8 string `basename|byte-size`. Keep its relative path in the
manifest. The filter audit should list exactly two owned assets and a
registry-only companion PAK. Check that the filtered manifest declares
SceneZOI and HZoi in `Dependencies`, and that their assets stay in their
separate installs. Check for the native declaration patch and protected Lua
files in the filtered folder.

Include [LICENSE](../LICENSE) and [CREDITS.txt](../CREDITS.txt) beside
`mod_manifest.json`. Put the `SceneZOIBarrierProtection_3548FC0E` folder at
the top level of the ZIP. Make the matching editable add-on code and bundled
SceneZOI Lua SDK source available to recipients under GPL-3.0-only.

## Test changes

Run `lua tests/barrier-protection.lua` from the repository root with a local
Lua interpreter. The fixture checks registration, explicit-only controls,
reconciliation with session updates, and recovery after a host restart. It
mocks the native runtime and the SceneZOI SDK.

In a disposable save with the packaged dependencies, check a compatible
attachment switch in an explicit scene, a two-Zoi scene with no listed
policy action, and a transition back to a general scene. In a group scene,
check that a manual change stays with its pair. With an incompatible
skeleton, confirm that the base attachment remains in place while the
committed policy still reports `on = true`.
[Framework development checks](https://github.com/acepleiades/SceneZOI/blob/main/docs/development.md)
