local gui = require("scripts/gui")

local test = {}

test.init = function()
    -- Instantiate storage
    storage = storage or {}
end

test.start = function()
    -- Check if unittest is running
    if storage.unittest_deadlock then
        game.print("Test is already running, please wait...")
    else
        -- Create/get the force
        local f = game.forces["ttt-test"]
        if not f then
            f = game.create_force("ttt-test")
        end

        -- Get the entry tech
        local tech = {}
        local total = 0
        for _, t in pairs(f.technologies) do
            if not t.prerequisites then
                table.insert(tech, t)
            end

            local T = prototypes.technology[t.name]
            if T.max_level < 4294960000 then
                total = total + 1
            end
        end

        -- Set the flag and init struct
        storage.unittest_deadlock = true
        storage.deadlock = {
            force = f,
            available_tech = tech,
            recipe_shortlist = {},
            total_tech = total,
            tested_tech = 0,
            visited = {}
        }

        -- Inform user
        game.print("unit test for deadlock started, during this period (severe) lag may be experienced")
    end
end

test.is_running = function()
    return storage.unittest_deadlock
end

test.get_status = function()
    return storage.deadlock
end

local function cleanup_unittest_deadlock()
    -- Reset the flag
    storage.unittest_deadlock = false

    -- Delete the force
    local tgt
    for _, f in pairs(game.forces) do
        if f.index ~= storage.deadlock.force.index then
            tgt = f
            break
        end
    end
    if tgt then
        game.merge_forces(storage.deadlock.force.index, tgt.index)
    end

    -- Delete the data array
    -- storage.deadlock = nil
end

local function fail_unittest_deadlock()
    -- This function is to be called as soon as we fail our deadlock unittest
    game.print("[color=red][FAIL][/color] Unable to research all technologies due to locked recipies")
    cleanup_unittest_deadlock()
end

local function pass_unittest_deadlock()
    -- This function is to be called as soon as we pass our deadlock unittest
    game.print("[color=green][PASS][/color] All technologies can be researched and no deadlocks are found")
    cleanup_unittest_deadlock()
end

test.tick = function()
    -- Get the first next available tech
    local tech = table.remove(storage.deadlock.available_tech)
    if tech then
        local researchable = false
        -- Check if this technology has a trigger
        local T = prototypes.technology[tech.name]
        if T.research_trigger then
            -- Mark researchable
            researchable = true
        else
            if tech.research_unit_ingredients then
                -- Get a list of all "sciences" needed for this tech
                local reqs = {}
                for _, unit in pairs(tech.research_unit_ingredients) do
                    reqs[unit.name] = true
                end

                -- Go through previously used recipe shortlist
                for _, rec in pairs(storage.deadlock.recipe_shortlist or {}) do
                    for _, res in pairs(rec.products or {}) do
                        if reqs[res.name] then
                            reqs[res.name] = nil
                        end
                    end
                end

                -- Go through all unlocked recipes for this force and check if we can produce each research ingredient
                for _, rec in pairs(storage.deadlock.force.recipes or {}) do
                    -- Early exit if we found all "sciences"
                    if next(reqs) == nil then
                        break
                    end

                    -- Go through the products of this recipe and check if it is one of our "sciences"
                    if rec.enabled then
                        for _, res in pairs(rec.products) do
                            if reqs[res.name] then
                                -- Clear this science requirement
                                reqs[res.name] = nil

                                -- Add this recipe as unlocking recipe in our shortlist
                                if not storage.deadlock.recipe_shortlist[res.name] then
                                    storage.deadlock.recipe_shortlist[res.name] = res
                                end
                            end
                        end
                    end
                end

                -- Check if all required research ingredients are produced, or fail our unit test
                if next(reqs) then
                    local missing = {}
                    for r, _ in pairs(reqs) do
                        table.insert(missing, r)
                    end
                    game.print("Unable to research " .. tech.name .. ", unable to produce following items: " ..
                                   serpent.line(missing))
                    fail_unittest_deadlock()
                    return
                end

                -- If we got here it means we can research this tech, mark researchable
                researchable = true
            else
                -- No ingredients either means it costs time to research or it has a trigger, mark researchable
                researchable = true
            end
        end

        if researchable then
            -- Mark visited
            storage.deadlock.visited[tech.name] = true

            -- Research the current tech
            tech.research_recursive()

            -- For each successor, check if it is available (and not yet visited)
            for _, suc in pairs(tech.successors or {}) do
                -- Only non-infinite tech
                local TS = prototypes.technology[suc.name]
                if TS.max_level < 4294960000 then
                    local available = storage.deadlock.visited[suc.name] == nil
                    for _, pre in pairs(suc.prerequisites or {}) do
                        available = available and pre.researched
                    end

                    -- Add this successor as available next tech
                    if available then
                        table.insert(storage.deadlock.available_tech, suc)
                    end
                end
            end

            -- Notify user
            gui.pass_tech(tech.name)
            storage.deadlock.tested_tech = storage.deadlock.tested_tech + 1
        end
    else
        -- There are no more available tech, check if all technologies are indeed researched
        local all_researched = true
        for _, t in pairs(storage.deadlock.force.technologies) do
            local T = prototypes.technology[t.name]
            if T.max_level < 4294960000 and not t.researched then
                -- This tech is not infinite and not researched
                -- Check if it is available by checking if all prerequisites are researched
                local available = storage.deadlock.visited[t.name] == nil
                for _, pre in pairs(t.prerequisites) do
                    available = available and pre.researched
                end

                -- Add this successor as available next tech
                if available then
                    table.insert(storage.deadlock.available_tech, t)
                    all_researched = false
                end
            end
        end

        if all_researched then
            pass_unittest_deadlock()
        end
    end

end

return test
