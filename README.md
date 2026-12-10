# SceneZOI Barrier Protection

An add-on that simulates a wearable external condom in SceneZOI sessions.

## Installation

Install SceneZOI 1.9.1 or later and HZoi, then extract the Barrier Protection
release ZIP into `Documents/inZOI/Mods` alongside both dependencies and restart
inZOI. HZoi supplies the shared attachment skeleton and the skin and hair
materials. [Barrier Protection download](https://github.com/acepleiades/SceneZOI-Barrier-Protection/releases/latest) · [SceneZOI downloads](https://acepleiades.github.io/SceneZOI/) · [HZoi download](https://www.patreon.com/skyrimaceanimations/posts/hzoi-public-174452155) · [ModKit build guide](docs/native-assets.md)

In an explicit scene, each eligible male Zoi gets an **ON/OFF** control and
an **AUTO** dial. You can use the controls with the other Zoi in a two-Zoi
scene even when the action defaults to OFF. In group scenes the controls
require a unique current partner. Setting AUTO restores that pair's automatic
policy and preserves decisions with other partners.

## Automatic defaults

| Action IDs | Auto wearer |
| --- | --- |
| `vaginal_sex`, `anal_sex` | actor |
| `fellatio`, `deep_throating`, `penile_licking` | target |

AUTO uses the current action and its roles. For this device, other actions
default to OFF. SceneZOI Pregnancy defaults to OFF for a pair when a Zoi
already knows she is pregnant. A manual choice takes precedence. A dental dam
is the corresponding barrier for cunnilingus and anilingus, including the
equivalent licking actions in SceneZOI. A barrier
changed between people can be used on shared toys. This mod represents the
external condom only. The defaults implement game behavior and do not
estimate health outcomes.
[CDC guidance on condoms](https://www.cdc.gov/condom-use/) ·
[CDC guidance on oral sex and barriers](https://www.cdc.gov/sti/about/about-sti-risk-and-oral-sex.html/)

## Integration

Read the copy of `participant_policies["barrier_protection.external"]`
that SceneZOI includes with each `node_entered` and `task_completed` event.
The `participants` object is keyed by Zoi ID (a string), and each row has
`on` and `auto`. The participant's `on` is the simulated protection state.
For coital and anal penetration, look up the actor; for oral contact with a
penis, look up the target. Use the event's state for that event, since a later
`get_session` can already describe a different scene. Use
`get_session` to query the live state. A missing state means this dependency
or participant is unavailable. If the skeleton differs, the scene keeps
the pack's attachment and `on` still reports protection for gameplay.
Use `visual_status` to check whether the mesh swap succeeded.

The source policy authorizes SceneZOI Pregnancy (`scenezoi.pregnancy`) as its
only delegate. On a compatible host, Pregnancy can request a protection change
after an agreement. Barrier Protection owns the policy and the player's
**ON/OFF** and **AUTO** controls. A request can take time to apply, so read
the committed policy state when evaluating an encounter.
[Participant action policies](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies)

## License and credits

The original Barrier Protection code is licensed under GPL-3.0-only, as is
the bundled SceneZOI Lua SDK. The mesh and other assets retain their
respective terms. [GPL-3.0 text](LICENSE) · [Asset credits and terms](CREDITS.txt)
