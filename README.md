# SceneZOI Barrier Protection

Add a visible condom to compatible SceneZOI scenes. Let AUTO follow the action,
or switch protection on and off from the scene panel.

## Installation

1. For the **1.2.1** update, use **SceneZOI 1.11.3** and the **HZoi 1.6.1**
   content pack together. HZoi supplies the shared attachment skeleton and
   skin and hair materials, even when another pack provides the scene.
   The separate [HZoi Reference](https://github.com/acepleiades/HZoi-Reference)
   uses placeholder animations and silent audio for authors.
   [SceneZOI download](https://acepleiades.github.io/SceneZOI/) ·
   [HZoi download](https://www.patreon.com/skyrimaceanimations/posts/hzoi-public-174452155)
2. Close inZOI and extract the Windows release ZIP into
   `Documents/inZOI/Mods`. When upgrading, replace the previous
   `SceneZOIBarrierProtection_3548FC0E` folder. Check that `mod_manifest.json`
   sits directly inside it. Launch inZOI and enable all three mods in Mod Manager.
   [Download Barrier Protection](https://acepleiades.github.io/SceneZOI-Barrier-Protection/) ·
   [GitHub releases](https://github.com/acepleiades/SceneZOI-Barrier-Protection/releases/latest)

## In game

- In explicit scenes, look at the bottom right of Scene Mode for the
  **ON/OFF** button and **AUTO** dial. With several eligible male Zois, the
  controls appear in a scrollable list by name. The controls disappear
  in General and Suggestive scenes.
- Click **ON/OFF** to take over for the current pair. Turning **AUTO** off
  holds the current value. Turning it back on reapplies the pair's automatic
  setting and preserves choices with other partners.
- In a two-Zoi scene, you can turn protection on manually even when the
  action defaults to OFF. In group scenes, a control needs a unique current
  partner and the player must control one of the two Zois in that pair.
- A manual ON choice applies to that pair for the session. Choosing OFF
  during vaginal sex also carries across the pair's later supported actions.
  Choosing OFF during another action or its lead-in keeps that choice
  scoped to non-vaginal activity. On entering a vaginal scene, AUTO normally
  restores protection. With the optional SceneZOI Pregnancy add-on, the
  pair can discuss that earlier choice.
  [SceneZOI Pregnancy](https://github.com/acepleiades/SceneZOI-Pregnancy)

## Automatic defaults

| Action IDs | Auto wearer |
| --- | --- |
| `vaginal_sex`, `anal_sex` | actor |
| `fellatio`, `deep_throating`, `penile_licking` | target |

AUTO uses the current action and its roles. Other actions default to OFF.
SceneZOI Pregnancy can set an OFF default for a pair after the game reveals
a pregnancy. A manual choice takes precedence. Changing partners uses the
new pair's settings. If a wearer has several simultaneous partners, all
of their choices must agree for a shared override to apply. Otherwise the
wearer follows the action's automatic setting.

**Why can the switch say ON without a visible condom?** The protected
mesh replaces an existing compatible attachment. The wearer must match
the variant's male body and `Adult` body age. SceneZOI checks the active
attachment's skeleton and can keep the pack's original mesh on a mismatch.
The button still reports the protection state that gameplay mods read.

## Integration

Read the `participant_policies["barrier_protection.external"]` snapshot on
the `node_entered` or `task_completed` event you are evaluating. Its
`participants` object is keyed by Zoi ID (a string). Look up the actor for
vaginal or anal sex and the target for the supported oral actions. The row's
`on` value is the committed gameplay state. A missing row means protection
is unknown. Use `get_session` for the latest state and the copied event
snapshot for the state at a specific completion.

For a read-only add-on, resolve the wearer from each relevant action
before reading the event. For example, this helper preserves all three
possible results, including an explicit OFF.

```lua
local function protectionAt(event, wearerId)
    local policy = (event.participant_policies or {})["barrier_protection.external"]
    local row = policy and policy.participants and policy.participants[tostring(wearerId)]
    if row and type(row.on) == "boolean" then return row.on end
    return nil
end
```

`visual_status` describes variant selection or a compatibility failure.
Clothing and native mesh readiness also affect what the player sees.
To check whether a pair-specific choice is active, look up
`active_pair_scopes[partnerId]` and the corresponding
`pair_scopes[partnerId]` receipt when present. The wearer's switch alone
cannot identify a partner's decision.

The [policy declaration](packs/barrier/external.json) authorizes SceneZOI
Pregnancy (`scenezoi.pregnancy`) as its only delegate. Pregnancy can request a
change for the pair after an agreement. Barrier Protection owns the policy
and the player's controls. A request can take time to apply, so wait for the
committed state before applying a consequence.
[Pregnancy's event handling](https://github.com/acepleiades/SceneZOI-Pregnancy/blob/main/workspace/lua/B2/SceneZOIPregnancy/Observer.lua) ·
[Participant action policies](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies)

## Use this project as an example

- The [Lua component](workspace/lua/B2/Components/SceneZOIBarrierProtection.lua)
  subscribes to sessions started by other mods and binds grouped dock controls
  to a participant policy. The button selects
  the pack's [condom icon](packs/barrier/condom.json). The AUTO control requests
  a dial. Both request the adaptive participant layout and an explicit-scene filter.
- The [policy declaration](packs/barrier/external.json) picks the wearer by
  action, declares how manual ON and OFF choices carry to the next action,
  and applies a [replacement variant](packs/barrier/latex.json). The
  variant uses shared crotch coverage and HZoi's compatible skeleton and
  material profile. [Native assets and build guide](docs/native-assets.md)

SceneZOI 1.10.0 introduced `panel_action_presentation` and
`participant_policy_toggle_scopes`. The add-on also checks
`panel_policy_actions` before registering its controls. Use the
[installation versions](#installation) for the current pack and scene rules.

## License and credits

The original Barrier Protection code is licensed under GPL-3.0-only, as is
the bundled SceneZOI Lua SDK. The mesh and other assets retain their
respective terms. [GPL-3.0 text](LICENSE) · [Asset credits and terms](CREDITS.txt)
