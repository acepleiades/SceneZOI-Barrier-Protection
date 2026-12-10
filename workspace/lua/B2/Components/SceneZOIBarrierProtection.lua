-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local M = {}
local addon_id, policy_id = "barrier_protection", "barrier_protection.external"
local run
local function send(state, operation, args, callback)
    state.serial = state.serial + 1
    local id = "barrier." .. state.serial
    state.callbacks[id] = callback
    state.client:request(state.owner, id, operation, args)
end

local function display_name(row, id)
    local name = row.name
    if type(name) ~= "string" or #name > 120 or not name:match("%S") or name:find("%c") then
        return "Zoi " .. id
    end
    return name
end

local function button(state, session, id, label, row, auto)
    local action_id = (auto and "b_auto." or "a_protect.") .. id
    local value = row.on
    if auto then value = row.auto end
    local previously = state.buttons[session]
    local name = display_name(row, id)
    -- Bound actions read their pressed state from the host at presentation time.
    local key = state.policy_actions and name or tostring(value) .. "|" .. name
    if previously[action_id] and previously[action_id].key == key then return end
    local registration = {key=key}
    previously[action_id] = registration
    local action = {
        session_id = session, action_id = action_id, label = label, pressed = value,
        dock = "bottom", group_id = "participant." .. id, group_label = name,
        content_rating = "EXPLICIT", show_state = true, icon = not auto and "condom" or nil,
    }
    if state.policy_actions then
        action.policy_control = {policy_id=policy_id, participant_id=id, toggle=auto and "auto" or "enabled"}
    end
    send(state, "set_panel_action", action, function(reply)
        if not reply.ok and previously[action_id] == registration then previously[action_id] = nil end
    end)
end

local function show(state, snapshot)
    local policy = (snapshot.participant_policies or {})[policy_id]
    if snapshot.phase ~= "playing" or not policy or not policy.visible then return end
    local id = snapshot.session_id or snapshot.id
    if not id then return end
    state.buttons[id] = state.buttons[id] or {}
    for participant_id, row in pairs(policy.participants) do
        button(state, id, participant_id, "Barrier protection", row, false)
        button(state, id, participant_id, "AUTO", row, true)
    end
end

local function refresh(state)
    if state.listing then return end
    local listing = {events={}}
    state.listing = listing
    send(state, "list_sessions", {}, function(reply)
        if state.listing ~= listing then return end
        state.listing = nil
        if not reply.ok then return end
        local cursor = reply.result.event_cursor
        local function superseded(id)
            local event = listing.events[id]
            return event and (event == true or type(cursor) ~= "number" or event > cursor)
        end
        local active = {}
        for _, session in ipairs(reply.result.sessions or {}) do
            active[session.id] = true
            if not superseded(session.id) then show(state, session) end
        end
        for id in pairs(state.buttons) do
            if not active[id] and not superseded(id) then state.buttons[id] = nil end
        end
    end)
end

local function clicked(state, event)
    local action = event.panel_action and event.panel_action.action_id or ""
    local prefix, wearer = action:match("^([ab]_[a-z]+)%.(%d+)$")
    if prefix ~= "a_protect" and prefix ~= "b_auto" then return end
    local policy = (event.participant_policies or {})[policy_id]
    local row = policy and policy.visible and policy.participants[wearer]
    if not row then return end
    local mode = row.on and "off" or "on"
    if prefix == "b_auto" then
        mode = not row.auto and "auto" or (row.on and "on" or "off")
    end
    send(state, "set_participant_policy", {
        session_id = event.session_id, participant_id = wearer, policy_id = policy_id, mode = mode,
    }, function(reply)
        if not reply.ok then
            state.next_list = 0
            if reply.code ~= "session_not_ready" and reply.code ~= "session_not_found" then
                print("[SceneZOI Barrier Protection]", "Toggle", reply.code)
            end
        end
    end)
end

local function reconnect(state, now)
    state.ready, state.listing, state.policy_actions = false, nil, false
    state.callbacks, state.buttons = {}, {}
    state.client = Client.new(addon_id, {
        response = function(reply)
            local cb = state.callbacks[reply.request_id]
            state.callbacks[reply.request_id] = nil
            if cb and reply.code ~= "host_changed" then cb(reply) end
            if not reply.ok and reply.request_id:match("^sdk%.renew%.") then state.reconnect_at = os.time() + 2 end
        end,
        event = function(event)
            if not state.ready then return end
            if state.listing and event.session_id then
                state.listing.events[event.session_id] = event.event_cursor or true
            end
            if event.name == "panel_action_clicked" then
                if not state.policy_actions then clicked(state, event) end
            elseif event.name == "session_ended" then
                state.buttons[event.session_id] = nil
            else
                show(state, event)
            end
        end,
        instance_changed = function() state.reconnect_at = os.time() + 1 end,
    })
    state.reconnect_at = nil
    local function retry()
        state.reconnect_at = os.time() + 5
    end
    send(state, "get_version", {}, function(version)
        local features = version.ok and version.result.features
        if not features or not features.participant_policies or not features.panel_action_layouts then
            retry()
            return
        end
        state.policy_actions = features.panel_policy_actions == true
        send(state, "register_integration", {capabilities={"panel","attachments"}}, function(registration)
            if not registration.ok then retry(); return end
            local events = {
                "node_preparing","node_entered","session_started","session_ended",
                "addon_control_changed","appearance_changed",
            }
            if not state.policy_actions then events[#events + 1] = "panel_action_clicked" end
            send(state, "subscribe", {scope="all",events=events}, function(subscription)
                if not subscription.ok then retry(); return end
                state.ready, state.next_list = true, os.time() + 5
                refresh(state)
            end)
        end)
    end)
end

local function find(id)
    local manager = inzoi.getB2Manager("FB2EntityManager")
    return manager and manager:FindCharacter(id)
end

---@param self table
---@param component FB2StatComponent
function M.on_tick(self, component)
    local id = component:GetOwnerEntityId()
    if not id or id.Value <= 0 then return end
    if run and run.entity_id ~= id.Value then return end
    if not run then
        local controlled = inzoi.FB2ControllerSystem.GetPossessEntityId()
        if not controlled or controlled.Value ~= id.Value then return end
        local owner = find(id)
        if not owner then return end
        run = {entity_id=id.Value,owner=owner,binding=self,now=os.time(),serial=0}
        reconnect(run, run.now)
        return
    end
    local owner, now = find(id), os.time()
    if not owner then return end
    run.owner, run.binding = owner, self
    if run.reconnect_at and now >= run.reconnect_at then reconnect(run, now) end
    run.client:tick(math.max(0, math.min(now-run.now, 2)), owner)
    run.now = now
    if run.ready and now >= run.next_list then
        run.next_list = now + 5
        refresh(run)
    end
end

---@param component FB2StatComponent
function M.on_lua_message(self, component, kind, content)
    local id = component:GetOwnerEntityId()
    if run and id and id.Value == run.entity_id and
        (kind=="SceneZOI.API.Response" or kind=="SceneZOI.API.Event") then
        run.client:on_message(kind, content)
    end
end

---@param self table
function M.on_end(self)
    if run and run.binding == self then run = nil end
end

return M
