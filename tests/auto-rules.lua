-- SPDX-License-Identifier: GPL-3.0-only
-- Run from this checkout with SceneZOI alongside it or set SCENEZOI_REPO.
local framework = os.getenv("SCENEZOI_REPO") or "../SceneZOI"
package.path = framework .. "/modkit/SceneZOI_93C44199/workspace/lua/B1/?.lua;" .. package.path
local Json = require("SceneZOI.Json")
local Policies = require("SceneZOI.ParticipantPolicies")
local function read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return Json.decode(text)
end

local metadata = {actions={}}
for _, a in ipairs(read(framework .. "/packs/scenezoi/metadata/actions.json").actions) do
    metadata.actions[a.id] = a
end
local path = "packs/barrier/external.json"
local definitions, warnings = Policies.compile({by_kind={participant_policy={
    {owner="barrier_protection", source=path, data=read(path)}
}}}, metadata)
assert(#warnings == 0, warnings[1])
local id = "barrier_protection.external"
local policy = assert(definitions[id])
assert(policy.auto_rules and Policies.can_delegate(policy, "scenezoi.pregnancy"))
assert(not Policies.can_delegate(policy, "example.sti"))

-- Use the framework's actual request handlers, rules, player scopes and mesh
-- candidate selection. Only the catalog lookup and native session are fixtures.
local wearer, partner = {id="11", role="a", body="male"}, {id="22", role="b", body="female"}
local session = {token="test", revision=1, participants={wearer, partner}}
package.loaded["SceneZOI.Catalog"] = {get_snapshot=function() return {participant_policies=definitions} end}
package.loaded["SceneZOI.Runtime"] = {
    api_session=function(token) assert(token == session.token); return session end,
    auto_rules_changed=function(policy_id) assert(policy_id == id) end,
    release_integration=function() end,
}
local Services = require("SceneZOI.AddonServices")
local owner = {GetEntityId=function() return {Value=11} end}
local function request(addon, operation, args)
    local handled, result = Services.execute(owner, {
        addon_id=addon, client_id="test", operation=operation, arguments=args,
    })
    assert(handled and result)
    return result
end
local function set(addon, args)
    args.policy_id, args.rule_id = id, "shared"
    assert(request(addon, "set_participant_auto_rule", args).applied)
end
local function remove(addon)
    assert(request(addon, "remove_participant_auto_rule", {policy_id=id, rule_id="shared"}).changed)
end
local function check(action, expected, manual)
    local oral = action == "fellatio" or action == "deep_throating" or action == "penile_licking"
    session.node = {id="node", content_rating="EXPLICIT", actions={
        {type=action, actor=oral and "b" or "a", target=oral and "a" or "b"}
    }}
    local candidates = Policies.resolve(session.node, session.participants, definitions, {}, session)
    Policies.enter(session)
    local state = Policies.snapshot(session)[id]
    local row = state.participants[wearer.id]
    assert(state.auto_rules and row.on == expected and row.auto == (not manual), action)
    local slots = candidates[wearer.id]
    if expected then
        assert(slots.body_region[1].variant_id == "barrier_protection.latex")
    else
        assert(not slots)
    end
    return row
end
local actions = {"vaginal_sex","anal_sex","fellatio","deep_throating","penile_licking"}
for _, action in ipairs(actions) do
    local row = check(action, action == "vaginal_sex")
    assert(row.player_contact.other_id == partner.id)
    assert(row.player_contact.action == (action ~= "vaginal_sex" and action or nil))
end
local sti, effect, species = "example.sti", "example.effect", "example.species"
for _, addon in ipairs({sti, effect, species}) do
    request(addon, "register_integration", {capabilities={"participant_auto_rules"}})
end
set(sti, {mode="on", priority=100, actions=actions})
for _, action in ipairs(actions) do check(action, true) end
check("kissing", false)
set(effect, {mode="off", priority=200, wearer_id=wearer.id})
for _, action in ipairs(actions) do check(action, false) end
local row = check("fellatio", false)
assert(row.auto_by_partner[partner.id].fellatio.addon_id == effect and not row.player_change)
local scope = Policies.player_scope_for_mode(row, "on", policy)
session.participant_policy_modes = Policies.modes(session, id, wearer.id, "on", scope, nil, {})
check("vaginal_sex", true, true)
session.participant_policy_modes = Policies.modes(session, id, wearer.id, "auto", scope)
check("vaginal_sex", false)
remove(effect)
check("fellatio", true)
for _, person in ipairs(session.participants) do
    set(species, {mode="off", priority=50, actions={"vaginal_sex"}, participant_id=person.id,
        session_id=session.token, flags={"scenezoi.pregnancy.infertile"}})
    local predictions = check("vaginal_sex", true).auto_by_partner[partner.id]
    assert(predictions.vaginal_sex.flags["scenezoi.pregnancy.infertile"] and not predictions.fellatio.flags)
    remove(sti)
    check("vaginal_sex", false)
    remove(species)
    check("vaginal_sex", true)
    set(sti, {mode="on", priority=100, actions=actions})
end
print("Barrier Protection AUTO passed for all five actions, manual choices and overlapping mod rules.")
