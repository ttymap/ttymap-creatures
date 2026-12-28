-- plugin.creatures.torii — a great vermilion gate floating on a slab of stone, swaying gently in the sky.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Floating torii" }

local function pillar(s, f, x)
    local lo, hi = {}, {}
    for i = 1, 10 do
        local a = -2 * math.pi * (i - 1) / 10
        lo[i] = { x + 2.2 * math.cos(a), 2.2 * math.sin(a), 0 }
        hi[i] = { x + 1.9 * math.cos(a), 1.9 * math.sin(a), 36 }
    end
    wire.band(f, lo, hi)
    wire.seg(s, { x - 2.2, 0, 0 }, { x - 1.9, 0, 36 })
    wire.seg(s, { x + 2.2, 0, 0 }, { x + 1.9, 0, 36 })
end

local function beam(s, f, x0, x1, z0, z1, d)
    local c = {
        { x0, -d, z0 },
        { x1, -d, z0 },
        { x1, d, z0 },
        { x0, d, z0 },
        { x0, -d, z1 },
        { x1, -d, z1 },
        { x1, d, z1 },
        { x0, d, z1 },
    }
    for _, q in ipairs({
        { 1, 2, 6, 5 },
        { 3, 4, 8, 7 },
        { 5, 6, 7, 8 },
        { 1, 4, 3, 2 },
        { 1, 5, 8, 4 },
        { 2, 3, 7, 6 },
    }) do
        wire.face(f, { c[q[1]], c[q[2]], c[q[3]], c[q[4]] })
    end
    wire.ring(s, { c[1], c[2], c[6], c[5] })
end

local function gate()
    local s, f = {}, {}
    pillar(s, f, -13)
    pillar(s, f, 13)
    beam(s, f, -18, 18, 27, 30, 1.5) -- nuki
    beam(s, f, -1.2, 1.2, 30, 35, 1.2) -- the tablet's post
    beam(s, f, -19, 19, 35, 37.5, 2) -- shimaki
    return { s = s, f = f }
end

-- The black kasagi on top, its ends sweeping up.
local function kasagi()
    local s, f = {}, {}
    local top, bot = {}, {}
    for i = 0, 12 do
        local x = -24 + i * 4
        local lift = 0.012 * x * x
        top[#top + 1] = { x, 0, 40 + lift }
        bot[#bot + 1] = { x * 0.98, 0, 37.5 + lift * 0.8 }
    end
    for i = 2, #top do
        for _, d in ipairs({ -2.6, 2.6 }) do
            wire.face(f, {
                { top[i - 1][1], d, top[i - 1][3] },
                { top[i][1], d, top[i][3] },
                { bot[i][1], d * 0.8, bot[i][3] },
                { bot[i - 1][1], d * 0.8, bot[i - 1][3] },
            })
        end
        wire.face(f, {
            { top[i - 1][1], -2.6, top[i - 1][3] },
            { top[i][1], -2.6, top[i][3] },
            { top[i][1], 2.6, top[i][3] },
            { top[i - 1][1], 2.6, top[i - 1][3] },
        })
        wire.seg(s, top[i - 1], top[i])
    end
    return { s = s, f = f }
end

local function tablet()
    local s, f = {}, {}
    local p = { { -2.4, 1.3, 30.5 }, { 2.4, 1.3, 30.5 }, { 2.4, 1.3, 35 }, { -2.4, 1.3, 35 } }
    wire.face(f, p)
    wire.ring(s, p)
    return { s = s, f = f }
end

local function rock()
    local s, f = {}, {}
    local top, mid = {}, {}
    for i = 1, 12 do
        local a = 2 * math.pi * (i - 1) / 12
        local w = 1 + 0.1 * math.sin(i * 2.9)
        top[i] = { 26 * w * math.cos(a), 9 * w * math.sin(a), 0 }
        mid[i] = { 18 * w * math.cos(a), 6 * w * math.sin(a), -8 - 2 * math.sin(i) }
    end
    wire.band(f, top, mid)
    wire.cone(f, mid, { 2, 0, -22 })
    wire.face(f, top)
    wire.ring(s, top)
    return { s = s, f = f }
end

local RED, BLACK = "#d7261e", "#1b1b1b"
local SHAPE =
    kit.join({ { rock(), "#6c757d", false }, { gate(), RED }, { kasagi(), BLACK, false }, { tablet(), BLACK, false } })
local LOW = kit.corners(SHAPE)

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local G = { t = 0 }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        G.t = G.t + dt
        local t = G.t
        local lon, lat, alt, heading = kit.follow(G, f, pinned, -120, 300, 10, 0.3)
        local roll = 1.2 * math.sin(t * 0.37)
        local pose = {
            lon = lon,
            lat = lat,
            alt = kit.keep_up(alt + 2 * math.sin(t * 0.5), lon, lat, kit.depth(LOW, 0, roll)),
            heading = (heading + 90 + 4 * math.sin(t * 0.13)) % 360,
            pitch = 0,
            roll = roll,
        }
        sp.put("torii", SHAPE, RED, pose)
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
