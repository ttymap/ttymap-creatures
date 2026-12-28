-- plugin.creatures.mothership — a vast saucer with a ring of turning lights and a pulsing beam beneath.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Mothership" }

local R = 110 -- metres, the rim's radius

local function hull()
    local s, f = {}, {}
    local prof = { { 0, 30 }, { 25, 28 }, { 55, 20 }, { 85, 10 }, { R, 2 }, { 85, -6 }, { 50, -11 }, { 20, -12 } }
    local rings = {}
    for k, p in ipairs(prof) do
        rings[k] = kit.ring(24, 0, p[1], p[1], 0)
        for _, q in ipairs(rings[k]) do
            q[3], q[2] = p[2], q[3]
        end
    end
    for k = 2, #rings do
        wire.band(f, rings[k - 1], rings[k])
    end
    wire.face(f, rings[#rings])
    wire.ring(s, rings[5])
    wire.ring(s, rings[3])
    wire.ring(s, rings[7])
    for i = 1, 24, 3 do
        for k = 2, #rings do
            wire.seg(s, rings[k - 1][i], rings[k][i])
        end
    end
    return { s = s, f = f }
end

local function dome()
    local s, f = {}, {}
    local rings = {}
    for k, p in ipairs({ { 28, 30 }, { 24, 40 }, { 14, 47 }, { 2, 49 } }) do
        rings[k] = kit.ring(16, 0, p[1], p[1], 0)
        for _, q in ipairs(rings[k]) do
            q[3], q[2] = p[2], q[3]
        end
    end
    for k = 2, #rings do
        wire.band(f, rings[k - 1], rings[k])
    end
    wire.ring(s, rings[1])
    wire.ring(s, rings[2])
    return { s = s, f = f }
end

-- Every other light round the rim, `odd` picking which half.
local function lights(odd)
    local s = {}
    for i = odd and 1 or 2, 36, 2 do
        local a = 2 * math.pi * i / 36
        local x, y = R * 0.98 * math.cos(a), R * 0.98 * math.sin(a)
        wire.seg(s, { x, y, 1 }, { x * 0.96, y * 0.96, 3 })
        wire.seg(s, { x * 0.98, y * 0.98, -1 }, { x * 0.98, y * 0.98, 4 })
    end
    return { s = s, f = {} }
end

-- The beam, `k` (0..1) through its pulse: rings sliding down a cone.
local function beam(k)
    local s = {}
    for j = 0, 4 do
        local d = ((j + k) / 5) * 260
        local r = 18 + d * 0.25
        wire.ring(
            s,
            (function()
                local p = kit.ring(20, 0, r, r, 0)
                for _, q in ipairs(p) do
                    q[3], q[2] = -12 - d, q[3]
                end
                return p
            end)()
        )
    end
    for i = 0, 7 do
        local a = i * math.pi / 4
        wire.seg(s, { 18 * math.cos(a), 18 * math.sin(a), -12 }, { 83 * math.cos(a), 83 * math.sin(a), -272 })
    end
    return { s = s, f = {} }
end

local GREY = "#8d99ae"
local SH =
    { saucer = kit.join({ { hull(), GREY }, { dome(), "#9ef0ff", false } }), a = lights(true), b = lights(false) }
local BEAMS = {}
for i = 1, 6 do
    BEAMS[i] = beam((i - 1) / 6)
end
local DEPTH = kit.depth(kit.corners(SH.saucer, SH.a, SH.b, table.unpack(BEAMS)), 0)

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local U = { t = 0, beam = 0 }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        U.t = U.t + dt
        local t = U.t
        local lon, lat, alt, heading = kit.follow(U, f, pinned, 0, 250, 260, 0.3)
        alt = kit.keep_up(alt + 4 * math.sin(t * 0.3), lon, lat, DEPTH)
        local pose = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = 0, roll = 0 }
        sp.put("saucer", SH.saucer, GREY, pose)
        local spin = { lon = lon, lat = lat, alt = alt, heading = (heading + t * 25) % 360, pitch = 0, roll = 0 }
        local blink = math.floor(t * 2) % 2 == 0
        sp.put("a", SH.a, blink and "#ff4d6d" or "#7cf7ff", spin)
        sp.put("b", SH.b, blink and "#7cf7ff" or "#ff4d6d", spin)
        local b = math.floor(t * 6) % #BEAMS + 1
        if b ~= U.beam then
            sp.drop("beam")
            U.beam = b
        end
        sp.put("beam", BEAMS[b], "#b8fff2", pose)
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
