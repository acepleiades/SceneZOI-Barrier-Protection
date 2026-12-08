# Build the native barrier assets

Barrier Protection packages two ModKit assets from
[its native project](../modkit/SceneZOIBarrierProtection_3548FC0E).

- `Attachments/SK_BarrierProtection_MaleAnatomy.uasset` is the skeletal mesh
  assembled from the base, original pubic-hair mesh, and fitted latex shell in
  the local authoring file
  `C:/dev/inZOI-Modding/Blender/Animations/inZOI male zoi genital - condom variant.blend`.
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
references resolve. From this checkout, copy the two owned assets and author
manifest from `modkit/SceneZOIBarrierProtection_3548FC0E` to the corresponding
paths in the registered project. The manifest declares both dependencies.
Copy `workspace/lua` there, and copy the SceneZOI SDK's `lua/SceneZOIAddon`
directory under `workspace/lua/B2`.

Generate the native declaration patch with the matching SceneZOI checkout.
Use a framework build that supports `delegates` in participant policies when
staging the [external policy](../packs/barrier/external.json) from this checkout.
Use PowerShell to set the locations for your machine and choose a fresh build
directory.

```powershell
$modkit = 'S:/Epic Games/inZOIModKit'
$framework = Resolve-Path '../SceneZOI'
$source = Get-Location
$id = 'SceneZOIBarrierProtection_3548FC0E'
$native = Join-Path $modkit "inZOIModKit/Mods/$id"
$build = 'C:/SceneZOI-builds/barrier-protection'
python "$framework/tools/build_catalog.py" --packs "$source/packs/barrier.json" --project $native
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
    -TargetPlatform=Windows -Migration "-StagingDirectory=$native" "-ExportToGameMods=$build/raw" `
    -nocompileeditor -skipbuildeditor -installed -NoCompile -NoZenDDC -ddc=NoZenLocalFallback `
    -nocompile -nocompileuat

python "$framework/tools/filter_package.py" "$build/raw/$id" "$build/filtered/$id" `
    --modkit-root $modkit --plugin $id --inventory "$source/asset-inventory.json"
```

For the filtered files listed in `mod_manifest.json`, regenerate each
`FileChecksums` value from the UTF-8 string `basename|byte-size` using MD5.
Verify the ZIP contains the plugin directory, both dependencies, the native
declaration patch, and the protected Lua files. The filter audit should list
exactly two owned assets and a registry-only companion PAK.

Include [LICENSE](../LICENSE) and [CREDITS.txt](../CREDITS.txt) beside
`mod_manifest.json`. Make the matching editable add-on code and bundled
SceneZOI Lua SDK source available to recipients under GPL-3.0-only.
