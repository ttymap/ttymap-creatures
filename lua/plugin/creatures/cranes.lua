-- plugin.creatures.cranes — a skein of red-crowned cranes in a V, wings beating out of step.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Cranes" }

local S = 2.5 -- the cranes are drawn this many times life size, to be seen

local function v(x, y, z) return { x * S, y * S, z * S } end

local function body()
    local s, f = {}, {}
    local r1, r2 = kit.ring(8, -0.5 * S, 0.22 * S, 0.2 * S), kit.ring(8, 0.4 * S, 0.18 * S, 0.17 * S)
    wire.band(f, r1, r2)
    wire.cone(f, r2, v(0, 0.75, 0.05))
    wire.cone(f, r1, v(0, -0.85, -0.05))
    wire.ring(s, r1)
    wire.ring(s, r2)
    -- long neck straight out ahead, then the head and bill
    wire.seg(s, v(0, 0.6, 0.05), v(0, 1.5, 0.12))
    wire.seg(s, v(0, 1.5, 0.12), v(0, 1.75, 0.12))
    -- legs trailing past the tail
    for _, x in ipairs({ -0.05, 0.05 }) do
        wire.seg(s, v(x, -0.3, -0.1), v(x, -1.5, -0.15))
    end
    return { s = s, f = f }
end

local function black()
    local s = {}
    wire.seg(s, v(0, 0.9, 0.08), v(0, 1.48, 0.12)) -- the black neck
    wire.seg(s, v(-0.06, 0.9, 0.08), v(-0.04, 1.45, 0.12))
    wire.seg(s, v(0.06, 0.9, 0.08), v(0.04, 1.45, 0.12))
    return { s = s, f = {} }
end

local function crown()
    local s = {}
    wire.seg(s, v(-0.04, 1.5, 0.16), v(0.04, 1.6, 0.16))
    wire.seg(s, v(0.04, 1.5, 0.16), v(-0.04, 1.6, 0.16))
    return { s = s, f = {} }
end

-- A wing out to `side`, from the shoulder at the origin: white in front,
-- its trailing primaries and secondaries black.
local function wing(side, part)
    local s, f = {}, {}
    local root_f, root_b = v(side * 0.15, 0.25, 0), v(side * 0.15, -0.3, 0)
    local tip = v(side * 1.15, -0.2, 0)
    local mid_f, mid_b = v(side * 0.7, 0.2, 0), v(side * 0.7, -0.45, 0)
    if part == "white" then
        wire.face(f, { root_f, mid_f, mid_b, root_b })
        wire.face(f, { mid_f, tip, mid_b })
        wire.seg(s, root_f, mid_f)
        wire.seg(s, mid_f, tip)
    else
        local trail = { root_b, v(side * 0.4, -0.55, 0), v(side * 0.9, -0.6, 0), v(side * 1.25, -0.35, 0), tip }
        for k = 2, #trail do
            wire.seg(s, trail[k - 1], trail[k])
        end
        wire.face(f, { mid_b, v(side * 0.9, -0.6, 0), v(side * 1.25, -0.35, 0), tip })
        wire.face(f, { root_b, v(side * 0.4, -0.55, 0), v(side * 0.9, -0.6, 0), mid_b })
    end
    return { s = s, f = f }
end

local COLOR = { body = "#f4f4f0", black = "#1b1b1b", crown = "#e0202a" }
local function wings(side)
    return kit.join({ { wing(side, "white"), COLOR.body }, { wing(side, "black"), COLOR.black, false } })
end
local SHAPES = { body = body(), black = black(), crown = crown(), lw = wings(-1), rw = wings(1) }

-- Places in the V, right and back of the leader, in metres.
local V = { { 0, 0 }, { -9, -7 }, { 9, -7 }, { -18, -14 }, { 18, -14 }, { -27, -21 }, { 27, -21 } }

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local C = { t = 0 }

    tps.on_step(function(f)
        local dt = f.dt or 0.04
        C.t = C.t + dt
        local t = C.t
        local lon, lat, alt
        if pinned then
            lon, lat, alt = f.lon, f.lat, f.alt
        else
            local tl, ta, tz =
                kit.place(f, -70 + 12 * math.sin(t * 0.21), 60 + 15 * math.sin(t * 0.13), 15 + 6 * math.sin(t * 0.3))
            if not C.lon then
                C.lon, C.lat, C.alt = tl, ta, tz
            end
            local k = math.min(1, dt * 1.5)
            C.lon, C.lat, C.alt = C.lon + (tl - C.lon) * k, C.lat + (ta - C.lat) * k, C.alt + (tz - C.alt) * k
            lon, lat, alt = C.lon, C.lat, C.alt
        end
        local lead = { lon = lon, lat = lat, alt = alt, heading = f.heading }
        for i, p in ipairs(V) do
            local ph = t * 2.2 - i * 0.7
            local bob = math.sin(ph - 0.6) * 0.5
            local cl, ca, cz = kit.place(lead, p[1], p[2] + math.sin(t * 0.5 + i) * 0.8, bob)
            local pose = function(roll)
                return { lon = cl, lat = ca, alt = cz, heading = f.heading, pitch = 0, roll = roll }
            end
            local flap = 30 * math.sin(ph)
            for _, key in ipairs({ "body", "black", "crown" }) do
                sp.put(i .. key, SHAPES[key], COLOR[key], pose(0))
            end
            sp.put(i .. "lw", SHAPES.lw, COLOR.body, pose(flap))
            sp.put(i .. "rw", SHAPES.rw, COLOR.body, pose(-flap))
        end
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)

    return tps.creature()
end

return M
