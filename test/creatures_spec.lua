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

-- The dragon over a sea as wide as the world, flown down to the water.
local function skim()
    with_tps()
    ---@diagnostic disable-next-line: duplicate-set-field
    ttymap.world.water = function() return true end
    t.ground(0)
    local lowest = watch_lowest()
    require("plugin.tps").setup({ aircraft = { "plugin.creatures.aircraft.dragon" } })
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
    assert(tps.current().alt < 15, "the dragon did not come down to the water: " .. tps.current().alt .. " m")
    return lowest
end

local function pick(row) t.keys(":", "Creatures", "Enter", row, "Enter") end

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
            local lowest = skim()
            local least = math.huge
            for i = 1, 600 do
                if #way[2] > 0 and i % 30 == 1 then t.keys(table.unpack(way[2])) end
                t.step()
                least = math.min(least, lowest())
            end
            assert(least >= 0, "the dragon went " .. string.format("%.1f", -least) .. " m under the water")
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
