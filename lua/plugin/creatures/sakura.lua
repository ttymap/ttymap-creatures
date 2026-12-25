-- plugin.creatures.sakura — a swirl of cherry petals, tumbling and drifting on the wind.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Sakura" }

local H, LEN, WIDE = 160, 1.8, 1.1 -- metres: the swirl's height, a petal's half length and half width
local REBUILD = 1 / 15 -- seconds between redrawing the petals; between, each group only turns
-- Groups of petals, each its own model: a shade, the ring it drifts in, how fast it turns.
local GROUPS = {
    { "#ffb7c5", 10, 50, 26 },
    { "#ffd1dc", 30, 80, 20 },
    { "#ffc0cb", 50, 110, 15 },
    { "#ffe4ea", 70, 130, 12 },
    { "#ffb7c5", 90, 150, 9 },
    { "#fff0f3", 20, 140, 17 },
}
local PER = 45

local function petals(g)
    local list = {}
    for i = 1, PER do
        list[i] = {
            r = g[2] + math.random() * (g[3] - g[2]),
            a = math.random() * 2 * math.pi,
            z = math.random() * H,
            fall = 3 + math.random() * 4,
            ph = math.random() * 2 * math.pi,
            spin = 1.5 + math.random() * 3,
        }
    end
    return list
end

-- The group's petals at time `t`, the wind turned by `turn` so it keeps blowing one way.
local function draw(list, t, turn)
    local s = {}
    local wx, wy = math.cos(turn), math.sin(turn)
    for _, p in ipairs(list) do
        local z = (p.z - p.fall * t) % H
        local r = p.r + 6 * math.sin(t * 0.8 + p.ph)
        local a = p.a + 0.05 * math.sin(t * 1.1 + p.ph)
        local lean = 0.3 * z
        local c = { r * math.cos(a) + wx * lean, r * math.sin(a) + wy * lean, z - H / 2 + 3 * math.sin(t * 2 + p.ph) }
        local sa = p.ph + t * 0.7
        local tilt = 1.3 * math.sin(t * p.spin + p.ph)
        local u = { math.cos(sa) * LEN, math.sin(sa) * LEN, 0 }
        local v = { -math.sin(sa) * math.cos(tilt) * WIDE, math.cos(sa) * math.cos(tilt) * WIDE, math.sin(tilt) * WIDE }
        local q = {
            { c[1] + u[1], c[2] + u[2], c[3] + u[3] },
            { c[1] + v[1], c[2] + v[2], c[3] + v[3] },
            { c[1] - u[1] * 0.7, c[2] - u[2] * 0.7, c[3] - u[3] * 0.7 },
            { c[1] - v[1], c[2] - v[2], c[3] - v[3] },
        }
        -- lines only: a face fills its whole cell in a shade that reads brown, and hides the pink
        wire.ring(s, q)
        wire.seg(s, q[1], q[3])
        wire.seg(s, q[2], q[4])
    end
    return { s = s, f = {} }
end

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local P = { t = 0, drawn = -1 }
    for k, g in ipairs(GROUPS) do
        P[k] = petals(g)
    end
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        P.t = P.t + dt
        local t = P.t
        local lon, lat, alt, heading = kit.follow(P, f, pinned, -120, 260, 20, 0.4)
        local redraw = t - P.drawn >= REBUILD
        if redraw then P.drawn = t end
        for k, g in ipairs(GROUPS) do
            local turn = math.rad(g[4] * t)
            local pose = { lon = lon, lat = lat, alt = alt, heading = (heading + g[4] * t) % 360, pitch = 0, roll = 0 }
            if redraw then sp.drop(k) end
            -- `put` only moves a model it already has, so the petals are worked out only when redrawn
            sp.put(k, not sp.models[k] and draw(P[k], t, turn) or nil, g[1], pose)
        end
    end)
    tps.on_change(function(f)
        if not f then
            sp.clear()
            P.drawn = -1
        end
    end)
    return tps.creature()
end

return M
