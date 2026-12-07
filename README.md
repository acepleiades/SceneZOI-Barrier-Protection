# SceneZOI Barrier Protection

An add-on that simulates a wearable external condom in SceneZOI sessions. It
requires SceneZOI with participant policies and bottom-dock actions, plus
HZoi for the shared attachment skeleton and original skin and hair materials.

Install the cooked add-on beside its dependencies in `Documents/inZOI/Mods`.
The stock SceneZOI 1.8.4 release predates these two APIs. For this build, use
the companion SceneZOI test package. [ModKit build guide](docs/native-assets.md)

A session gets one **ON/OFF** control and one **AUTO** dial per eligible male
Zoi after the first explicit scene. Switching the main control pins that
Zoi's choice until AUTO is turned back on or the session ends. The protection
decision is applied during scene preparation.

## Automatic defaults

| Action IDs | Auto wearer |
| --- | --- |
| `vaginal_sex`, `anal_sex` | actor |
| `fellatio`, `deep_throating`, `penile_licking` | target |

The external-condom default models a precaution for these acts in encounters
with a casual or unfamiliar partner. Other actions remain off by default for
this device. A dental dam is the corresponding barrier for cunnilingus and
anilingus, including the equivalent licking actions in SceneZOI. A barrier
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
or participant is unavailable. `visual_status` can report that the scene
was unable to display the replacement mesh. The add-on supplies protection
state and its on-screen controls for other gameplay mods to consume.
