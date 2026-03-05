local gui = {}

local structure = {
    type = "frame",
    name = "ttt_gui",
    caption = "Tech Tree Tester",
    direction = "horizontal",
    children = {{
        type = "flow",
        name = "flow",
        direction = "vertical",
        children = {{
            -- Progress frame
            type = "frame",
            name = "progress",
            direction = "vertical",
            style = "inside_shallow_frame",
            children = {{
                type = "label",
                name = "progress-caption",
                caption = "Progress: not started"
            }, {
                type = "progressbar",
                name = "progress-bar"
            }}
        }, {
            -- Result frame
            type = "scroll-pane",
            name = "result",
            direction = "vertical",
            style = "deep_scroll_pane"
        }, {
            -- Start button
            type = "button",
            caption = "Start test",
            tags = {
                ttt_on_click = true,
                handler = "start_test"
            }
        }}
    }}
}

----------------------------------------------------------------------------------------------------
-- Helper functions
----------------------------------------------------------------------------------------------------

local target = "screen"
local get_main = function(player_index)
    local player = game.get_player(player_index)
    if not player then
        return
    end
    local main = player.gui[target]["ttt_gui"]
    return main
end

local get_child_recursive
get_child_recursive = function(parent, target)
    if parent.name == target then
        return parent
    else
        for _, child in pairs(parent.children) do
            local res = get_child_recursive(child, target)
            if res then
                return res
            end
        end
    end
end
local get_child = function(anchor, target)
    return get_child_recursive(anchor, target)
end

----------------------------------------------------------------------------------------------------
-- Builder
----------------------------------------------------------------------------------------------------

local build_recursive
build_recursive = function(parent, structure)
    if not structure.type then
        game.print("[TTT] Error: Got empty structure, please open a bug report on the mod portal")
        return false
    end

    -- Build the properties array
    local prop = {}
    for k, v in pairs(structure) do
        if k ~= "children" then
            prop[k] = v
        end
    end

    -- Add the element
    local new = parent.add(prop)

    -- Recursive add elements
    for _, child in pairs(structure.children or {}) do
        if not build_recursive(new, child) then
            game.print("[TTT] Error while generating children of " .. structure.name ..
                           ", please open a bug report on the mod portal")
        end
    end

    -- Map tabs if any
    if structure.mapping then
        for _, map in pairs(structure.mapping) do
            new.add_tab(new[map[1]], new[map[2]])
        end
    end
    return true
end

local set_style = function(player_index, anchor)
    local player = game.get_player(player_index)
    if not player then
        return
    end

    -- Set custom styles on elements
    local main = get_child(anchor, "ttt_gui")
    main.style.width = 500
    main.style.height = 600

    local progress = get_child(anchor, "progress")
    progress.style.padding = 10
    progress.style.horizontally_stretchable = true

    local result = get_child(anchor, "result")
    result.style.padding = 5
    result.style.top_margin = 5
    result.style.bottom_margin = 5
    result.style.right_margin = 12
    result.style.horizontally_stretchable = true
    result.style.vertically_stretchable = true
    -- result.style.always_draw_borders = true
    -- result.style.scrollbars_go_outside = false

    -- Center the GUI and set as opened
    local main = anchor["ttt_gui"]
    main.auto_center = true
    player.opened = main
end

local build = function(player_index, anchor)
    local player = game.get_player(player_index)
    if not player then
        return
    end

    -- Build the static frame and populate with static content
    build_recursive(anchor, structure)

    -- Postprocess the styling
    set_style(player_index, anchor)
end

----------------------------------------------------------------------------------------------------
-- Update
----------------------------------------------------------------------------------------------------

gui.set_status = function(status)
    if not status then
        return
    end
    for _, p in pairs(game.players) do
        if gui.is_open(p.index) then
            local main = get_main(p.index)
            local progress = get_child(main, "progress")
            progress["progress-caption"].caption = "Progress: " .. status.tested_tech .. "/" .. status.total_tech ..
                                                       " tested"
            progress["progress-bar"].value = status.tested_tech / status.total_tech
        end
    end
end

local add_tech = function(tech_name, passed)
    if not tech_name then
        return
    end
    for _, p in pairs(game.players) do
        if gui.is_open(p.index) then
            local main = get_main(p.index)
            local result = get_child(main, "result")
            local prop = {
                type = "label",
                caption = "",
                style = "label"
            }
            local txt = result.add(prop)
            if passed then
                txt.caption = tech_name .. " is researchable with the available recipes"
                -- txt.style.color = {0, 1, 0}
            else
                txt.caption = "[ERROR] unable to reach " .. tech_name
                -- txt.style.color = {1, 0, 0}
            end
            result.scroll_to_bottom()
        end
    end
end

gui.pass_tech = function(tech_name)
    add_tech(tech_name, true)
end

gui.fail_tech = function(tech_name)
    add_tech(tech_name, false)
end

----------------------------------------------------------------------------------------------------
-- Toggle
----------------------------------------------------------------------------------------------------

local open = function(player_index, anchor)
    -- Close any open windows
    local p = game.get_player(player_index)
    p.opened = nil

    -- Build the skeleton
    build(player_index, anchor)

end

local close = function(player_index, anchor)
    -- Destroy the window
    anchor.destroy()
end

gui.is_open = function(player_index)
    return (get_main(player_index) ~= nil)
end

gui.toggle = function(player_index)
    local player = game.get_player(player_index)
    if not player then
        return
    end

    if gui.is_open(player_index) then
        close(player_index, get_main(player_index))
    else
        open(player_index, player.gui[target])
    end
end

return gui
