-- plugin.creatures — creatures for ttymap's 3D view. `:` palette:
-- "Creature: <name>" flies one beside your aircraft, "Creatures: show all
-- ahead" holds them all in a row in front of the camera, "Creatures: tour"
-- sets them all out ahead and flies the camera round each in turn.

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

-- The tour's stops, from the camera: metres right, ahead and above the
-- ground; how far round it the camera flies; and a line about each.
local STOPS = {
    { "dragon", -300, 500, 60, 230, "Dragon: a jade dragon, claws held forward around its pearl" },
    { "blue_whale", -170, 470, 10, 80, "Blue whale: 30 m, throat pleats, and a tall blow every 15 s" },
    { "whale", -60, 500, 10, 110, "Whale: long flippers, beating its flukes" },
    { "wyvern", 60, 470, 20, 70, "Wyvern: bat wings beating from the shoulder" },
    { "phoenix", 170, 490, 20, 70, "Phoenix: wings tipped with flame, five long plumes" },
    { "cranes", 280, 470, 10, 80, "Cranes: seven red-crowned cranes in a V" },
    { "airship", 0, 900, 130, 240, "Airship: 120 m, turning propellers and blinking lights" },
    { "sky_castle", 450, 1100, 90, 340, "Sky castle: an island of rock with a waterfall off its rim" },
    { "fireworks", -450, 1100, 120, 450, "Fireworks: shells that burst into chrysanthemums" },
}
local ORBIT, MOVE, SWEEP = 10, 3, 120 -- seconds round each, seconds between, degrees round

local tour

local function stop_tour()
    tour.tick:remove()
    for _, e in ipairs(tour.stops) do e.creature.clear() end
    tour = nil
end

-- Where the camera stands for stop `e`, `b` degrees round it from north.
local function eye(e, b)
    local d = math.rad(b)
    return {
        lon = e.lon + e.radius * math.sin(d) / (111320 * math.cos(math.rad(e.lat))),
        lat = e.lat + e.radius * math.cos(d) / 111320,
        alt = e.alt, heading = (b + 180) % 360,
    }
end

local function start_tour()
    if tour then return stop_tour() end
    if show then gallery() end
    local cam = ttymap.map.camera()
    local clon, clat = offset(cam.lon, cam.lat, cam.heading, 0, AHEAD)
    tour = { stops = {}, t = 0, heading = cam.heading, at = 0 }
    for _, s in ipairs(STOPS) do
        local lon, lat = offset(cam.lon, cam.lat, cam.heading, s[2], s[3])
        tour.stops[#tour.stops + 1] = {
            creature = require("plugin.creatures." .. s[1]).new(true),
            lon = lon, lat = lat, up = s[4], radius = s[5], line = s[6],
        }
    end
    tour.tick = ttymap.on_tick(function(frame, dt)
        if not tour.ground then
            tour.ground = frame:elevation(clon, clat)
            if not tour.ground then return end
            for _, e in ipairs(tour.stops) do e.alt = tour.ground + ABOVE + e.up end
        end
        dt = math.min(dt or 0.04, 0.1)
        for _, e in ipairs(tour.stops) do
            e.creature.step({
                id = "creatures", lon = e.lon, lat = e.lat, alt = e.alt, heading = (tour.heading + 90) % 360,
                pitch = 0, roll = 0, speed = 0, span = 10, dt = dt,
            }, frame)
        end
        tour.t = tour.t + dt
        local leg = ORBIT + MOVE
        local i = math.floor(tour.t / leg) + 1
        if i > #tour.stops then return stop_tour() end
        local e, u = tour.stops[i], tour.t - (i - 1) * leg
        if tour.at ~= i then tour.at = i; ttymap.notify(e.line) end
        local from = tour.heading + 150
        local p
        if u < MOVE and i > 1 then
            local a, b = eye(tour.stops[i - 1], from + SWEEP), eye(e, from)
            local k = u / MOVE
            k = k * k * (3 - 2 * k)
            p = {
                lon = a.lon + (b.lon - a.lon) * k, lat = a.lat + (b.lat - a.lat) * k, alt = a.alt + (b.alt - a.alt) * k,
                heading = (a.heading + ((b.heading - a.heading + 540) % 360 - 180) * k) % 360,
            }
        else
            local s = i > 1 and MOVE or 0
            p = eye(e, from + SWEEP * (u - s) / (leg - s))
        end
        ttymap.map.set_camera({ mode = "3d", lon = p.lon, lat = p.lat, alt = p.alt, eye = true, sea = true, heading = p.heading, pitch = 90 })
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
    ttymap.register_palette_command({ label = "Creatures: tour", invoke = start_tour })
end

return M
