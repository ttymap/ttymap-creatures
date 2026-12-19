-- plugin.creatures — creatures for ttymap's 3D view. `:` palette:
-- "Creature: <name>" flies one beside your aircraft, "Creatures: show all
-- ahead" holds them all in a row in front of the camera.

local M = {}

local KINDS = { "dragon", "blue_whale", "whale", "wyvern", "phoenix", "cranes", "airship", "fireworks", "sky_castle" }
-- The ones the row holds: the rest are too big for it, or not a thing to line up.
local LINED = { "dragon", "blue_whale", "whale", "wyvern", "phoenix", "cranes" }
-- Metres right of the row's centre; each faces right, along the row.
local ROW = { dragon = -220, blue_whale = -140, whale = -50, wyvern = 40, phoenix = 130, cranes = 200 }
local AHEAD, ABOVE = 250, 120

local function companion(kind)
    local creature, hooks
    return function()
        if hooks then
            for _, h in ipairs(hooks) do h:remove() end
            hooks = nil
            creature.clear()
            return
        end
        local tps = require("plugin.tps")
        creature = require("plugin.creatures." .. kind).new(false)
        hooks = {
            tps.on_step(function(f, frame) creature.step(f, frame) end),
            tps.on_change(function(f) if not f then creature.clear() end end),
        }
    end
end

local function offset(lon, lat, heading, right, ahead)
    local h = math.rad(heading)
    local east = right * math.cos(h) + ahead * math.sin(h)
    local north = -right * math.sin(h) + ahead * math.cos(h)
    return lon + east / (111320 * math.cos(math.rad(lat))), lat + north / 111320
end

local show

local function gallery()
    if show then
        show.tick:remove()
        for _, e in ipairs(show.row) do e.creature.clear() end
        show = nil
        return
    end
    local cam = ttymap.map.camera()
    local clon, clat = offset(cam.lon, cam.lat, cam.heading, 0, AHEAD)
    show = { row = {} }
    for _, kind in ipairs(LINED) do
        local lon, lat = offset(cam.lon, cam.lat, cam.heading, ROW[kind], AHEAD)
        show.row[#show.row + 1] = {
            creature = require("plugin.creatures." .. kind).new(true),
            lon = lon, lat = lat, heading = (cam.heading + 90) % 360,
        }
    end
    show.tick = ttymap.on_tick(function(frame, dt)
        -- the row floats above the ground under its centre, once that loads
        if not show.alt then
            local ground = frame:elevation(clon, clat)
            if not ground then return end
            show.alt = ground + ABOVE
        end
        dt = math.min(dt or 0.04, 0.1)
        for _, e in ipairs(show.row) do
            e.creature.step({
                id = "creatures", lon = e.lon, lat = e.lat, alt = show.alt, heading = e.heading,
                pitch = 0, roll = 0, speed = 0, span = 10, dt = dt,
            }, frame)
        end
    end)
end

function M.setup()
    for _, kind in ipairs(KINDS) do
        ttymap.register_palette_command({
            label = "Creature: " .. require("plugin.creatures." .. kind).name,
            invoke = companion(kind),
        })
    end
    ttymap.register_palette_command({ label = "Creatures: show all ahead", invoke = gallery })
end

return M
