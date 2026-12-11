# SceneZOI Barrier Protection

Add a visible condom to compatible SceneZOI scenes. Let AUTO follow the action,
or switch protection on and off from the scene panel.

## Installation

1. For Barrier Protection **1.2.0**, install SceneZOI **1.10.0** or newer
   and the HZoi pack. HZoi supplies the
   shared attachment skeleton and the skin and hair materials.
   [SceneZOI download](https://acepleiades.github.io/SceneZOI/) ·
   [HZoi download](https://www.patreon.com/skyrimaceanimations/posts/hzoi-public-174452155)
2. Close inZOI and extract the Windows Barrier Protection ZIP into
   `Documents/inZOI/Mods`. When upgrading, replace the previous
   `SceneZOIBarrierProtection_3548FC0E` folder. Launch inZOI and enable all
   three mods in the game's Mod Manager.
   [Nexus Mods](https://www.nexusmods.com/inzoi/mods/1991) ·
   [GitHub releases](https://github.com/acepleiades/SceneZOI-Barrier-Protection/releases/latest)

## In game

- In explicit scenes, look at the bottom right of Scene Mode for the
  **ON/OFF** button and **AUTO** dial. With several eligible male Zois, the
  controls appear in a scrollable list by name.
- Click **ON/OFF** to take over for the current pair. Turning **AUTO** off
  holds the current value. Turning it back on reapplies the pair's automatic
  setting and preserves choices with other partners.
- In a two-Zoi scene, you can turn protection on manually even when the
  action defaults to OFF. In group scenes, a control needs a unique current
  partner and the player must control one of the two Zois in that pair.
- A manual OFF choice during vaginal sex carries across the pair's later
  supported actions. Choosing OFF during another action or its lead-in keeps
  that choice scoped to non-vaginal activity. SceneZOI Pregnancy can ask for
  a decision when that pair enters a vaginal scene.
  [SceneZOI Pregnancy](https://github.com/acepleiades/SceneZOI-Pregnancy)

## Automatic defaults

| Action IDs | Auto wearer |
| --- | --- |
| `vaginal_sex`, `anal_sex` | actor |
| `fellatio`, `deep_throating`, `penile_licking` | target |

AUTO uses the current action and its roles. For this device, other actions
default to OFF. SceneZOI Pregnancy defaults to OFF for a pair when a Zoi
already knows she is pregnant. A manual choice takes precedence.

## Integration

Read the `participant_policies["barrier_protection.external"]` snapshot on
the `node_entered` or `task_completed` event you are evaluating. Its
`participants` object is keyed by Zoi ID (a string). Look up the actor for
vaginal or anal sex and the target for the supported oral actions. The row's
`on` value is the committed gameplay state. A missing row means protection
is unknown. Use `get_session` for the latest state and the copied event
snapshot for the state at a specific completion.

The visual replacement checks the skeleton required by the active attachment
track or base mesh. On a mismatch, SceneZOI selects the next compatible
attachment, usually the scene's original. Gameplay can still read `on = true`.
`visual_status` describes variant selection or a compatibility failure.
Clothing and native mesh readiness also affect what the player sees.

The [policy declaration](packs/barrier/external.json) authorizes SceneZOI
Pregnancy (`scenezoi.pregnancy`) as its only delegate. Pregnancy can request a
change for the pair after an agreement. Barrier Protection owns the policy
and the player's controls. A request can take time to apply, so wait for the
committed state before applying a consequence.
[Pregnancy's event handling](https://github.com/acepleiades/SceneZOI-Pregnancy/blob/main/workspace/lua/B2/SceneZOIPregnancy/AttemptQueue.lua) ·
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

SceneZOI 1.10.0 exposes both capabilities used by this add-on,
`panel_action_presentation` and `participant_policy_toggle_scopes`.

## License and credits

The original Barrier Protection code is licensed under GPL-3.0-only, as is
the bundled SceneZOI Lua SDK. The mesh and other assets retain their
respective terms. [GPL-3.0 text](LICENSE) · [Asset credits and terms](CREDITS.txt)
