-- plugin.creatures.airship — a silver rigid airship with a gondola, four fins and a turning propeller.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Airship" }

local L = 120 -- metres nose to tail

local function envelope()
    local s, f = {}, {}
    local prof = {
        { -60, 1 },
        { -52, 6 },
        { -38, 11 },
        { -20, 13.5 },
        { 0, 14 },
        { 20, 13.5 },
        { 38, 11.5 },
        { 50, 8 },
        { 57, 4 },
    }
    local rings = {}
    for k, p in ipairs(prof) do
        rings[k] = kit.ring(16, p[1], p[2], p[2])
    end
    for k = 2, #rings do
        wire.band(f, rings[k - 1], rings[k])
    end
    wire.cone(f, rings[#rings], { 0, 60, 0 })
    -- the girders between the gas cells
    for k = 2, #rings - 1 do
        wire.ring(s, rings[k])
    end
    for i = 1, 16, 2 do
        for k = 2, #rings do
            wire.seg(s, rings[k - 1][i], rings[k][i])
        end
    end
    return { s = s, f = f }
end

local function fins()
    local s, f = {}, {}
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local function at(r, y) return { d[1] * r, y, d[2] * r } end
        local pts = { at(5, -56), at(11, -42), at(24, -50), at(24, -60) }
        wire.face(f, pts)
        wire.ring(s, pts)
    end
    return { s = s, f = f }
end

local function gondola()
    local s, f = {}, {}
    local top, bot = -14, -19
    local c = { { -3, 20 }, { 3, 20 }, { 3, -2 }, { -3, -2 } }
    local up, dn = {}, {}
    for k, p in ipairs(c) do
        up[k] = { p[1], p[2], top }
        dn[k] = { p[1] * 0.85, p[2] - (k <= 2 and 1.5 or 0), bot }
    end
    wire.band(f, up, dn)
    wire.face(f, dn)
    wire.ring(s, up)
    wire.ring(s, dn)
    -- windows
    for y = 1, 17, 3 do
        for _, x in ipairs({ -3.05, 3.05 }) do
            wire.seg(s, { x, y, -15.5 }, { x, y + 1.6, -15.5 })
        end
    end
    -- engine pods on outriggers
    for _, x in ipairs({ -12, 12 }) do
        wire.seg(s, { x * 0.3, 6, -15 }, { x, 6, -12 })
        wire.band(f, kit.ring(6, 2, 1.4, 1.4, -12), kit.ring(6, 9, 1.4, 1.4, -12))
    end
    return { s = s, f = f }
end

local function lights()
    local s = {}
    for y = -40, 40, 10 do
        wire.seg(s, { 0, y, -14.2 }, { 0, y + 0.8, -14.2 })
    end
    return { s = s, f = {} }
end

-- A two-bladed propeller about its hub at the origin, in the x-z plane.
local function prop(r)
    local s, f = {}, {}
    for _, a in ipairs({ 0, math.pi }) do
        local c, sn = math.cos(a), math.sin(a)
        wire.face(
            f,
            { { 0, 0, 0 }, { r * c - 0.6 * sn, 0, r * sn + 0.6 * c }, { r * c + 0.6 * sn, 0, r * sn - 0.6 * c } }
        )
        wire.seg(s, { 0, 0, 0 }, { r * c, 0, r * sn })
    end
    return { s = s, f = f }
end

local SILVER = "#c9ced6"
local SHAPES = {
    hull = kit.join({ { envelope(), SILVER }, { fins(), "#9e2a2b", false }, { gondola(), "#3a3f47", false } }),
    lights = lights(),
    tail = prop(5),
    engine = prop(3),
}

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local A = { t = 0 }

    tps.on_step(function(f)
        local dt = f.dt or 0.04
        A.t = A.t + dt
        local t = A.t
        local lon, lat, alt, heading
        if pinned then
            lon, lat, alt, heading = f.lon, f.lat, f.alt, f.heading
        else
            local tl, ta, tz = kit.place(f, 160, 120 + 30 * math.sin(t * 0.07), 30 + 5 * math.sin(t * 0.11))
            if not A.lon then
                A.lon, A.lat, A.alt, A.heading = tl, ta, tz, f.heading
            end
            local k = math.min(1, dt * 0.6)
            A.lon, A.lat, A.alt = A.lon + (tl - A.lon) * k, A.lat + (ta - A.lat) * k, A.alt + (tz - A.alt) * k
            A.heading = A.heading + ((f.heading - A.heading + 540) % 360 - 180) * k
            lon, lat, alt, heading = A.lon, A.lat, A.alt, A.heading
        end
        alt = alt + 1.5 * math.sin(t * 0.4)
        local pitch = 1.5 * math.sin(t * 0.3)
        local hull = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = pitch, roll = 0 }
        sp.put("hull", SHAPES.hull, SILVER, hull)
        sp.put("lights", SHAPES.lights, (t % 1.2 < 0.6) and "#ffd166" or "#5a4a20", hull)
        local ahead = kit.basis(heading, pitch)
        sp.put(
            "tail",
            SHAPES.tail,
            "#2b2d31",
            kit.shift(
                { lon = lon, lat = lat, alt = alt, heading = heading, pitch = pitch, roll = t * 400 },
                { ahead[1] * -61, ahead[2] * -61, ahead[3] * -61 }
            )
        )
        for i, x in ipairs({ -12, 12 }) do
            local pose = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = pitch, roll = -t * 700 + i * 40 }
            local bl, ba, bz = kit.place({ lon = lon, lat = lat, alt = alt, heading = heading }, x, 9.3, -12)
            pose.lon, pose.lat, pose.alt = bl, ba, bz
            sp.put("engine" .. i, SHAPES.engine, "#2b2d31", pose)
        end
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
