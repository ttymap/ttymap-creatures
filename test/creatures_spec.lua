local t = require "ttymap.test"

-- The creatures draw with ttymap's flight plugin, plugin.tps, which ttymap.pack
-- fetches, so `ttymap test` does not load it: TTYMAP_PLUGINS names ttymap's plugins/lua.
local function with_tps()
    local dir = os.getenv("TTYMAP_PLUGINS")
    assert(dir, "set TTYMAP_PLUGINS to the plugins/lua directory of a ttymap checkout")
    package.path = dir .. "/?.lua;" .. dir .. "/?/init.lua;" .. package.path
end

-- Models are not on the test screen, so count the ones on the map.
local function watch_models()
    local live = {}
    local add = ttymap.map.add_model
    -- The test wraps ttymap's own add_model.
    ---@diagnostic disable-next-line: duplicate-set-field
    ttymap.map.add_model = function(spec)
        local h, m = add(spec), {}
        function m.set(_, pose) return h:set(pose) end
        function m.remove()
            live[m] = nil
            return h:remove()
        end
        live[m] = true
        return m
    end
    return function()
        local n = 0
        for _ in pairs(live) do
            n = n + 1
        end
        return n
    end
end

-- Flying the default aircraft over Lake Kawaguchi, with the creatures set up.
local function fly(tps_opts)
    with_tps()
    -- The flight drops a creature that raises, and says so in an error notice.
    ttymap.on_event("notify", function(e)
        if e.level == "error" or e.level == "warn" then error(e.message, 0) end
    end)
    local models = watch_models()
    require("plugin.tps").setup(tps_opts)
    require("plugin.creatures").setup()
    ttymap.map.set_camera({ lon = 138.76, lat = 35.51 })
    t.step()
    t.keys("f")
    t.step(200) -- the flight waits up to 3 s for ground the test never has
    assert(require("plugin.tps").current(), "the aircraft did not take off")
    return models
end

-- The lowest metre above sea any of the models reaches, each posed as the 3D view poses it.
local function watch_lowest()
    local live = {}
    local add = ttymap.map.add_model
    ---@diagnostic disable-next-line: duplicate-set-field
    ttymap.map.add_model = function(spec)
        -- the flight's spray, unlit, lies on the water
        if spec.unlit then return add(spec) end
        local pts = {}
        for _, list in ipairs({ spec.segments or {}, spec.faces or {} }) do
            for _, c in ipairs(list) do
                for i = 1, #c - 2, 3 do
                    pts[#pts + 1] = { c[i], c[i + 1], c[i + 2] }
                end
            end
        end
        local h, m = add(spec), { pts = pts, pose = spec }
        function m.set(_, pose)
            m.pose = pose
            return h:set(pose)
        end
        function m.remove()
            live[m] = nil
            return h:remove()
        end
        live[m] = true
        return m
    end
    return function()
        local least = math.huge
        for m in pairs(live) do
            local p = m.pose
            local sr, cr = math.sin(math.rad(p.roll or 0)), math.cos(math.rad(p.roll or 0))
            local sp, cp = math.sin(math.rad(p.pitch or 0)), math.cos(math.rad(p.pitch or 0))
            for _, c in ipairs(m.pts) do
                least = math.min(least, p.alt + c[2] * sp + (c[3] * cr - c[1] * sr) * cp)
            end
        end
        return least
    end
end

local function pick(row) t.keys(":", "Creatures", "Enter", row, "Enter") end

-- An aircraft over a sea as wide as the world, or south of `shore` if given,
-- flown down to the water; with `creature`, it alone is watched.
local function skim(aircraft, creature, shore)
    with_tps()
    ---@diagnostic disable-next-line: duplicate-set-field
    ttymap.world.water = function(_, lat) return not shore or lat < shore end
    t.ground(0)
    local lowest = watch_lowest()
    require("plugin.tps").setup({ aircraft = aircraft and { aircraft } })
    require("plugin.creatures").setup()
    ttymap.map.set_camera({ lon = 139.85, lat = 35.45 })
    t.step()
    t.keys("f")
    t.step(60)
    local tps = require("plugin.tps")
    for i = 1, 3600 do
        if i % 20 == 1 then t.keys("J", "J", "J", "J", "J") end
        t.step()
        if tps.current().alt < 15 then break end
    end
    assert(tps.current().alt < 15, "the aircraft did not come down to the water: " .. tps.current().alt .. " m")
    if creature then
        lowest = watch_lowest()
        pick(creature)
    end
    return lowest
end

local CREATURES = {
    { "dragon", "Dragon" },
    { "blue_whale", "Blue whale" },
    { "whale", "Whale" },
    { "wyvern", "Wyvern" },
    { "phoenix", "Phoenix" },
    { "cranes", "Cranes" },
    { "kraken", "Kraken" },
    { "pegasus", "Pegasus" },
    { "griffin", "Griffin" },
    { "mantas", "Manta rays" },
    { "airship", "Airship" },
    { "sky_ship", "Sky ship" },
    { "mothership", "Mothership" },
    { "balloons", "Balloons" },
    { "fireworks", "Fireworks" },
    { "aurora", "Aurora" },
    { "meteors", "Meteors" },
    { "tornado", "Tornado" },
    { "thundercloud", "Thundercloud" },
    { "rainbow", "Rainbow" },
    { "sakura", "Sakura" },
    { "sky_castle", "Sky castle" },
    { "torii", "Floating torii" },
    { "robot", "Giant robot" },
    { "buddha", "Great Buddha" },
}

describe("creatures", function()
    for _, c in ipairs(CREATURES) do
        local kind, name = c[1], c[2]
        it(name .. " keeps the aircraft company and leaves when run again", function()
            local models = fly()
            local alone = models()
            pick(name)
            assert(package.loaded["plugin.creatures." .. kind], "the palette ran another creature")
            t.step(600) -- 10 s, past the whales' blows and the thundercloud's strikes
            assert(models() > alone, name .. " put nothing on the map")
            pick(name)
            t.step(2)
            assert(models() == alone, name .. " left " .. (models() - alone) .. " models behind")
        end)
    end

    it("one command lists them all and says which is with you", function()
        fly()
        t.keys(":", "creature")
        local _, rows = t.screen():gsub("[Cc]reatures?[^\n]*", "")
        assert(rows == 2, "not one row under the prompt:\n" .. t.screen())
        t.keys("Enter", "dragon")
        assert(not t.screen():find("with you", 1, true), "the dragon is not with you yet")
        t.keys("Enter", ":", "Creatures", "Enter", "dragon")
        assert(t.screen():find("Dragon%s+%[with you%]"), "no word that the dragon is with you:\n" .. t.screen())
    end)

    it("a creature leaves when the flight ends", function()
        local models = fly()
        pick("Phoenix")
        t.step(60)
        t.keys("f")
        t.step(2)
        assert(not require("plugin.tps").current(), "the flight did not end")
        assert(models() == 0, models() .. " models left after the flight")
    end)

    it("the dragon is in the flight without a word in its settings", function()
        local models = fly()
        require("plugin.tps").fly("dragon", { lon = 138.76, lat = 35.51 })
        t.step(120)
        assert(require("plugin.tps").current().id == "dragon", "flying something else")
        assert(models() > 26, "the dragon's body did not follow: " .. models() .. " models")
    end)

    it("settings that name the dragon themselves still fly it, with no warning", function()
        local models = fly({
            aircraft = {
                "plugin.tps.aircraft.airliner",
                "plugin.tps.aircraft.fighter",
                "plugin.tps.aircraft.drone",
                "plugin.creatures.aircraft.dragon",
            },
        })
        require("plugin.tps").fly("dragon", { lon = 138.76, lat = 35.51 })
        t.step(120)
        assert(require("plugin.tps").current().id == "dragon", "flying something else")
        assert(models() > 26, "the dragon's body did not follow: " .. models() .. " models")
    end)

    it("the dragon can be flown", function()
        local models = fly({ aircraft = { "plugin.creatures.aircraft.dragon" } })
        t.step(120)
        assert(require("plugin.tps").current().id == "dragon", "flying something else")
        assert(models() > 26, "the dragon's body did not follow: " .. models() .. " models")
    end)

    for _, way in ipairs({
        { "straight", {} },
        { "turning", { "l", "l", "l", "l", "l" } },
        { "pulling up", { "K", "K", "K", "K", "K" } },
    }) do
        it("the dragon's body stays out of the water, skimming it " .. way[1], function()
            local lowest = skim("plugin.creatures.aircraft.dragon")
            local least = math.huge
            for i = 1, 600 do
                if #way[2] > 0 and i % 30 == 1 then t.keys(table.unpack(way[2])) end
                t.step()
                least = math.min(least, lowest())
            end
            assert(least >= 0, "the dragon went " .. string.format("%.1f", -least) .. " m under the water")
        end)
    end

    for _, name in ipairs({ "Mothership", "Floating torii" }) do
        for _, way in ipairs({ { "straight", {} }, { "turning", { "l", "l", "l", "l", "l" } } }) do
            it(name .. " stays a metre over the water, the aircraft skimming it " .. way[1], function()
                local lowest = skim(nil, name)
                local least = math.huge
                for i = 1, 900 do
                    if #way[2] > 0 and i % 30 == 1 then t.keys(table.unpack(way[2])) end
                    t.step()
                    if i > 300 then least = math.min(least, lowest()) end
                end
                assert(least >= 0.99, name .. " came " .. string.format("%.1f", least) .. " m over the water")
            end)
        end

        it(name .. " does not jump where the aircraft crosses a shore", function()
            local lowest = skim(nil, name, 35.47)
            local tps = require("plugin.tps")
            t.step(120)
            local last, most, least = lowest(), 0, math.huge
            for _ = 1, 900 do
                t.step()
                local now = lowest()
                most, least, last = math.max(most, math.abs(now - last)), math.min(least, now), now
            end
            assert(tps.current().lat > 35.47, "the aircraft did not cross the shore")
            assert(most < 1, name .. " jumped " .. string.format("%.1f", most) .. " m in a frame at the shore")
            assert(least >= 0.99, name .. " came " .. string.format("%.1f", least) .. " m over the shore")
        end)
    end

    it("show all ahead and the tour start and stop", function()
        fly()
        for _, label in ipairs({ "Show all ahead", "Tour" }) do
            pick(label)
            t.step(60)
            t.keys(":", "Creatures", "Enter", label)
            assert(t.screen():find(label .. "%s+%[on%]"), label .. " did not start")
            t.keys("Enter", ":", "Creatures", "Enter", label)
            assert(not t.screen():find(label .. "%s+%[on%]"), label .. " did not stop")
            t.keys("Esc")
            t.step(2)
        end
    end)
end)
