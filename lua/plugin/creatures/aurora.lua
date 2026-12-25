-- plugin.creatures.aurora — green curtains of light with a pink fringe, folding and rippling high ahead.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Aurora" }

local WIDTH, DROP, FRAMES = 4000, 700, 12

-- The curtain's line at phase `p`: x across, y folding back and forth.
local function line(p, x) return 180 * math.sin(x / 520 + p) + 90 * math.sin(x / 190 - p * 1.7) end

local function curtain(p, lower)
    local s = {}
    for x = -WIDTH / 2, WIDTH / 2, 30 do
        local y = line(p, x)
        local h = DROP * (0.55 + 0.45 * math.sin(x / 300 + p * 1.3) ^ 2)
        if lower then
            wire.seg(s, { x, y, -h }, { x, y + 12, -h * 0.55 })
        else
            wire.seg(s, { x, y, 0 }, { x, y + 8, -h * 0.55 })
        end
    end
    return { s = s, f = {} }
end

local function fringe(p)
    local s = {}
    local prev
    for x = -WIDTH / 2, WIDTH / 2, 40 do
        local q = { x, line(p, x), 20 }
        if prev then wire.seg(s, prev, q) end
        prev = q
    end
    return { s = s, f = {} }
end

local SH = {}
for i = 1, FRAMES do
    local p = (i - 1) / FRAMES * 2 * math.pi
    SH[i] = { up = curtain(p, false), low = curtain(p, true), top = fringe(p) }
end

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local A = { t = 0, i = 0 }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        A.t = A.t + dt
        local t = A.t
        local lon, lat, alt, heading = kit.follow(A, f, pinned, 0, 3500, 1600, 0.3)
        local i = math.floor(t * 2) % FRAMES + 1
        if i ~= A.i then
            sp.clear()
            A.i = i
        end
        local pose = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = 0, roll = 0 }
        local glow = 0.75 + 0.25 * math.sin(t * 0.9)
        local g = string.format("#%02x%02x%02x", math.floor(40 * glow), math.floor(255 * glow), math.floor(150 * glow))
        sp.put("up", SH[i].up, g, pose)
        sp.put("low", SH[i].low, "#1f8f6a", pose)
        sp.put("top", SH[i].top, "#ff5fd2", pose)
    end)
    tps.on_change(function(f)
        if not f then
            sp.clear()
            A.i = 0
        end
    end)
    return tps.creature()
end

return M
