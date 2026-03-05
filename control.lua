local gui = require("scripts.gui")
local test = require("scripts.test")

local init = function()
    test.init()
end

local load = function()
end

script.on_configuration_changed(function()
    init()
end)

script.on_init(function()
    init()
    load()
end)

script.on_load(function()
    load()
end)

script.on_event(defines.events.on_lua_shortcut, function(e)
    if e.prototype_name == "tech-tree-tester" then
        gui.toggle(e.player_index)
    end
end)

----------------------------------------------------------------------------------------------------
-- GUI
----------------------------------------------------------------------------------------------------

-- Player events handling
script.on_event(defines.events.on_gui_closed, function(e)
    if gui.is_open(e.player_index) then
        gui.toggle(e.player_index)
    end
end)

script.on_event(defines.events.on_gui_click, function(e)
    -- Early exit if the gui element doesnt have our on_click tag
    if not e.element.tags or not e.element.tags["ttt_on_click"] then
        return
    end

    local t = e.element.tags
    local h = t.handler
    local p = game.get_player(e.player_index)
    local f = p.force

    -- Handle action
    if h == "start_test" then
        test.start()
    end
end)

script.on_event(defines.events.on_tick, function(e)
    if test.is_running() then
        test.tick()
        gui.set_status(test.get_status())
    end
end)
