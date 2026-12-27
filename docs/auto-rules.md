# AUTO rules for gameplay mods

Barrier Protection keeps the wearer mapping for all five supported actions in
[external.json](../packs/barrier/external.json). Only `vaginal_sex` starts
with protection ON. Your mod can change that decision for a particular Zoi,
pair, action or session while the player leaves AUTO enabled. The examples
use Barrier Protection 1.3.0 and SceneZOI 1.17.0. See the
[SceneZOI AUTO reference](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#customize-auto)
for all request fields, limits and tie breakers.

## Connect once

Use the [SceneZOI SDK](https://github.com/acepleiades/SceneZOI/tree/main/sdk).
Check that `get_version` returns `features.participant_auto_rules == 1`.
Include `participant_auto_rules` in your integration registration. An existing
`attachments` registration also works. Register once with all your capabilities.
Registering again replaces the old integration and its rules.

The examples below use an existing SDK client, a live owner and one request
counter per client. Each request gets a fresh ID. A rule keeps the same ID
across updates.

```lua
local policy = "barrier_protection.external"
local serial = 0
local function send(operation, args)
    serial = serial + 1
    return client:request(owner, "protection." .. serial, operation, args)
end

send("register_integration", {capabilities={"participant_auto_rules"}})
```

`send` returns a request ID. In your SDK response callback, match
`reply.request_id` to that ID and check `reply.ok`. Wait for successful
registration before sending rules. A rule request can fail with
`participant_policy_unavailable` if the Barrier Protection policy is missing
or does not accept rules. Keep calling `client:tick(dt, owner)` with elapsed
real seconds to maintain the lease. After a host restart or lost lease,
register again and restore only the rules that still apply.

## Protect against STIs

An STI mod can request protection during vaginal, anal and supported oral
actions. Omitting `actions` covers every action in the policy. Listing them
explicitly keeps the rule tied to the actions your mod models.

```lua
send("set_participant_auto_rule", {
    policy_id=policy, rule_id="sti_prevention", mode="on", priority=100,
    actions={"vaginal_sex", "anal_sex", "fellatio", "deep_throating", "penile_licking"},
})
```

## Temporarily change one Zoi's behavior

Your mod decides when a trait and a temporary effect make a Zoi reckless.
On effect start, register an OFF rule for that wearer. On effect end, remove
the same rule. Use decimal strings for Zoi IDs.

```lua
local function setReckless(zoiId, active)
    local rule = "reckless." .. zoiId
    if active then
        return send("set_participant_auto_rule", {
            policy_id=policy, rule_id=rule, mode="off", priority=200,
            wearer_id=zoiId,
        })
    end
    return send("remove_participant_auto_rule", {policy_id=policy, rule_id=rule})
end
```

An OFF rule changes the switch for that Zoi. Pregnancy still checks whether
the pair can conceive.
Pass `actions={"vaginal_sex"}` to limit the effect to vaginal sex.
Add `partner_id` for a specific pair. To restrict a rule to one current
session, pass its `session_id` and give the rule a unique ID for that session.
SceneZOI drops session rules at session end. If an effect ends earlier, remove
the rule then.

## Mark a supernatural Zoi as infertile

Suppose a succubus or incubus can neither conceive nor cause a pregnancy.
Use `participant_id` to match the Zoi on either side of the action. Pass
the Zoi's ID as a decimal string when their fertility changes.

```lua
local function setInfertile(zoiId, active)
    local rule = "supernatural." .. zoiId
    if active then
        return send("set_participant_auto_rule", {
            policy_id=policy, rule_id=rule, participant_id=zoiId,
            actions={"vaginal_sex"}, mode="off", priority=50,
            flags={"scenezoi.pregnancy.infertile"},
        })
    end
    return send("remove_participant_auto_rule", {policy_id=policy, rule_id=rule})
end
```

[SceneZOI Pregnancy](https://github.com/acepleiades/SceneZOI-Pregnancy) 1.1.0
uses this flag to exclude that contact from pregnancy discussions and conception.
It stays in effect even if STI prevention wins and turns the condom ON or
the player makes a manual choice. Keep the flag registered for as long as the
Zoi is infertile. This rule only affects the SceneZOI integrations that read it.

## Overlap and cleanup

The priorities in these examples are choices made by the example mods.
SceneZOI Pregnancy uses priority 50 for a known pregnancy. The following
sequence shows one pair during vaginal sex with a known pregnancy.

| Change | AUTO prediction | Committed protection after the update |
| --- | --- | --- |
| Pregnancy requests OFF for this pair | OFF | OFF |
| The STI rule starts at priority 100 | ON | ON |
| The temporary effect starts at priority 200 | OFF | OFF |
| The player clicks ON | OFF | ON |
| The player restores AUTO while the effect is active | OFF | OFF |
| The temporary effect ends | ON | ON |
| The STI rule ends | OFF | OFF |

- Resend `set_participant_auto_rule` with the same rule ID on the same integration
  to replace your rule. Use separate IDs for overlapping effects, even if
  they share a Zoi. Other mods can use the same ID independently.
- Explicit player choices and agreed decisions take priority within their
  [normal scopes](../README.md#in-game). Restoring AUTO clears that pair's
  manual decision and evaluates the current rules. For AUTO, higher priority
  wins. Use integers from 1 to 1000.
  At equal priority, more specific rules win. A remaining ON/OFF tie favors ON.
- Removing a rule reveals whichever remaining rule applies now. Releasing or
  losing your integration removes its rules. Never write back a remembered
  switch value when an effect ends.
- SceneZOI reevaluates ongoing sessions. A successful reply reports
  `reply.result.changed` for the rule registration. The mesh swap can finish
  later. Watch `appearance_changed` for updates and read the committed
  [event snapshot](../README.md#integration) when applying a consequence.
  The wearer's `auto_by_partner[partnerId][action]` entry, when present,
  describes the automatic choice, its winning `addon_id` and `rule_id` if any,
  and the combined `flags` from matching rules. The wearer's `on` field is the
  actual switch at that event. Group snapshots may omit unflagged predictions
  for inactive partners or actions without a matching rule.
