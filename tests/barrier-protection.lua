-- SPDX-License-Identifier: GPL-3.0-only
local addon_id, policy_id = 'barrier_protection', 'barrier_protection.external'
local requests, clients, characters = {}, {}, {}
local controlled, now = 1, 100
local function actor(id)
    return {GetEntityId=function() return {Value=id} end}
end
local function binding(id)
    return {}, {value=id, GetOwnerEntityId=function(self) return {Value=self.value} end}
end

package.loaded['SceneZOIAddon.Client'] = {
    new=function(id, callbacks)
        assert(id==addon_id)
        local client = {callbacks=callbacks}
        function client:request(owner, request_id, operation, args)
            requests[#requests+1]={client=self, owner=owner, id=request_id, operation=operation, args=args}
        end
        function client:tick() end
        clients[#clients+1] = client
        return client
    end,
}
inzoi = {
    getB2Manager=function() return {FindCharacter=function(_, id) return characters[id.Value] end} end,
    FB2ControllerSystem={GetPossessEntityId=function() return {Value=controlled} end},
}
os.time = function() return now end
local barrier = dofile('workspace/lua/B2/Components/SceneZOIBarrierProtection.lua')
local function latest(operation)
    for index=#requests,1,-1 do if requests[index].operation==operation then return requests[index] end end
    error('Expected request: '..operation)
end
local function wearer_button()
    for index=#requests,1,-1 do
        local request = requests[index]
        if request.operation=='set_panel_action' and request.args.action_id=='a_protect.1' then return request end
    end
    error('Expected a wearer button registration')
end
local function reply(request, result, ok)
    request.client.callbacks.response({request_id=request.id,ok=ok~=false,result=result or {}})
end
local function subscribe(bound)
    reply(latest('get_version'), {features={participant_policy_toggle_scopes=1,panel_action_presentation=1,
        panel_policy_actions=bound,participant_auto_rules=1}})
    reply(latest('register_integration'))
    reply(latest('subscribe'))
end
local function snapshot(id, name, on, cursor)
    return {id=id,session_id=id,phase='playing',event_cursor=cursor,participant_policies={
        [policy_id]={visible=true,participants={['1']={name=name,on=on,auto=true},['3']={name='Other wearer',on=false,auto=true}}},
    }}
end
local function panel_requests(session, later)
    local total = 0
    for index=(later or 0)+1,#requests do
        local request = requests[index]
        if request.operation=='set_panel_action' and request.args.session_id==session then total=total+1 end
    end
    return total
end

characters[1], characters[2] = actor(1), actor(2)
local first, first_stat = binding(1)
local other, other_stat = binding(2)
barrier.on_tick(first, first_stat)
subscribe(true)
local client = clients[1]
local first_list = latest('list_sessions')
local newer = snapshot('scene.one','Current name',true,8)
newer.name = 'node_entered'
client.callbacks.event(newer)
assert(panel_requests('scene.one')==4,'Two wearers get independent controls')
for _, request in ipairs(requests) do
    if request.operation == 'set_panel_action' then
        assert(request.args.content_rating == 'EXPLICIT', 'Both controls are exclusive to explicit scenes')
        assert(request.args.group_layout == 'adaptive')
        if request.args.control_style == 'dial' then assert(not request.args.icon)
        else assert(request.args.control_style == 'icon_toggle' and request.args.icon == 'barrier_protection.condom') end
    end
end
local start = #requests
reply(first_list, {event_cursor=7,sessions={snapshot('scene.one','Old name',false,7)}})
assert(panel_requests('scene.one',start)==0, 'A delayed list reply must not overwrite a newer player label')

local function rename(name, cursor)
    local update = snapshot('scene.one',name,true,cursor)
    update.name = 'appearance_changed'
    client.callbacks.event(update)
    return wearer_button()
end
local original = rename('Another name',9)
rename('A later name',10)
local replacement = rename('Another name',11)
assert(original ~= replacement and original.args.group_label==replacement.args.group_label)
reply(original, {}, false)
start = #requests
assert(rename('Another name',12)==replacement and #requests==start,
    'An old rejected name registration must not invalidate its replacement')

now = now + 6
barrier.on_tick(first, first_stat)
local second_list = latest('list_sessions')
client.callbacks.event({name='session_ended',session_id='scene.one',event_cursor=14})
start = #requests
reply(second_list, {event_cursor=13,sessions={snapshot('scene.one','Old name',false,13)}})
assert(panel_requests('scene.one',start)==0, 'A delayed list reply must not revive an ended session')

first_stat.value = -1
barrier.on_end(first, first_stat)
controlled = 2
barrier.on_tick(other, other_stat)
assert(#clients==2 and latest('get_version').owner==characters[2], 'An invalidated native ID must still release its own binding')
local previous_count = #requests
reply(latest('get_version'), {features={participant_policy_toggle_scopes=1,panel_action_presentation=1,
    panel_policy_actions=true}})
assert(#requests==previous_count, 'A host without AUTO rules must not register controls for an unsupported policy')
now = now + 6
barrier.on_tick(other, other_stat)
previous_count = #requests
reply(latest('get_version'), {features={panel_action_layouts=1,panel_policy_actions=true,participant_auto_rules=1}})
assert(#requests==previous_count, 'A mismatched host cannot register unscoped controls')
now = now + 6
barrier.on_tick(other, other_stat)
subscribe(true)
local active = clients[#clients]
barrier.on_end(first, first_stat)
barrier.on_tick(other, other_stat)
assert(#clients==4, 'Late teardown from a retired owner cannot clear the current binding')
active.callbacks.instance_changed('old.host','new.host')
now = now + 1
barrier.on_tick(other, other_stat)
assert(#clients==5 and latest('get_version').owner==characters[2], 'Host restart renegotiates the current owner')
print('Barrier Protection passed: out-of-order snapshots, independent wearers, owner unload, host restart and capability checks.')
