-- plugin.creatures.buddha — a great seated Buddha in weathered bronze on a lotus throne, with a golden halo.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Great Buddha" }

local function ring_at(n, r, z, sx, sy, y0)
    local p = {}
    for i = 1, n do
        local a = -2 * math.pi * (i - 1) / n
        p[i] = { r * (sx or 1) * math.cos(a), (y0 or 0) + r * (sy or 1) * math.sin(a), z }
    end
    return p
end

local function figure()
    local s, f = {}, {}
    -- crossed legs: a wide flat oval
    local l0, l1 = ring_at(16, 17, 6, 1, 0.55, 2), ring_at(16, 16, 12, 1, 0.55, 2)
    wire.band(f, l0, l1)
    wire.face(f, l1)
    -- the robed body, tapering to the shoulders
    local prof = { { 12, 10, 0.6 }, { 20, 11, 0.62 }, { 28, 11.5, 0.6 }, { 33, 10.5, 0.55 }, { 35, 6, 0.6 } }
    local rings = {}
    for k, p in ipairs(prof) do
        rings[k] = ring_at(16, p[2], p[1], 1, p[3], -1)
    end
    for k = 2, #rings do
        wire.band(f, rings[k - 1], rings[k])
    end
    -- neck and head
    local head = { { 35, 2.6 }, { 37, 3.4 }, { 40, 4.6 }, { 43, 4.8 }, { 46, 4.4 }, { 48, 3.4 } }
    local hr = {}
    for k, p in ipairs(head) do
        hr[k] = ring_at(12, p[2], p[1], 1, 0.95, 0)
    end
    for k = 2, #hr do
        wire.band(f, hr[k - 1], hr[k])
    end
    -- ears, long-lobed
    for _, x in ipairs({ -4.9, 4.9 }) do
        wire.face(f, { { x, 0, 44.5 }, { x * 1.08, -0.4, 42 }, { x * 1.04, -0.2, 39 }, { x, 0, 40 } })
    end
    -- outlines: the robe's folds and the hands in the lap
    for k = 2, #rings do
        wire.seg(s, rings[k - 1][13], rings[k][13])
        wire.seg(s, rings[k - 1][9], rings[k][9])
    end
    wire.ring(s, l1)
    wire.ring(s, ring_at(10, 3.2, 13.5, 1, 0.6, 7))
    return { s = s, f = f }
end

local function curls()
    local s, f = {}, {}
    -- the topknot and rows of curls
    local top = {}
    for k, p in ipairs({ { 47.5, 3.6 }, { 49.5, 3.4 }, { 51.5, 2.6 }, { 53, 1.2 } }) do
        top[k] = ring_at(10, p[2], p[1])
    end
    for k = 2, #top do
        wire.band(f, top[k - 1], top[k])
    end
    wire.cone(f, top[#top], { 0, 0, 53.8 })
    for z = 44, 52, 1.5 do
        local r = z < 48 and 4.6 or 3.6 - (z - 48) * 0.4
        local p = ring_at(14, r + 0.1, z)
        for i = 1, #p do
            wire.seg(s, p[i], { p[i][1] * 1.02, p[i][2] * 1.02, p[i][3] + 0.6 })
        end
    end
    return { s = s, f = f }
end

local function lotus()
    local s, f = {}, {}
    for layer = 0, 1 do
        local n = 16
        for i = 1, n do
            local a = 2 * math.pi * (i - 0.5 * layer) / n
            local r0, r1 = 15 + layer * 3, 22 + layer * 3
            local c, sn = math.cos(a), math.sin(a)
            local w = 0.22
            local p = {
                { r0 * math.cos(a - w), 0.6 * r0 * math.sin(a - w), 0 + layer * -3 },
                { r1 * c, 0.6 * r1 * sn, 6 - layer * 3 },
                { r0 * math.cos(a + w), 0.6 * r0 * math.sin(a + w), 0 + layer * -3 },
                { r0 * 0.8 * c, 0.6 * r0 * 0.8 * sn, 5 - layer * 3 },
            }
            wire.face(f, p)
            wire.ring(s, p)
        end
    end
    local base = ring_at(16, 17, -6, 1, 0.6)
    wire.band(f, base, ring_at(16, 15, 0, 1, 0.6))
    return { s = s, f = f }
end

local function halo()
    local s, f = {}, {}
    local outer, inner = {}, {}
    for i = 1, 24 do
        local a = 2 * math.pi * (i - 1) / 24
        outer[i] = { 13 * math.cos(a), -7, 42 + 13 * math.sin(a) }
        inner[i] = { 10 * math.cos(a), -7, 42 + 10 * math.sin(a) }
    end
    wire.band(f, outer, inner)
    wire.ring(s, outer)
    wire.ring(s, inner)
    return { s = s, f = f }
end

local WOOD = "#8a6f4d"
local SHAPE = kit.join({
    { lotus(), WOOD },
    { figure(), "#5f7d6e", false },
    { curls(), "#4b6558", false },
    { halo(), "#f4c542", false },
})

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local G = { t = 0 }
    tps.on_step(function(f, frame)
        local dt = f.dt or 0.04
        G.t = G.t + dt
        local lon, lat, alt, heading = kit.follow(G, f, pinned, -400, 600, 0, 0.2)
        if not pinned then
            local g = frame and frame:elevation(lon, lat)
            alt = g or (alt - 300)
        end
        -- faces back toward the viewer
        local pose = { lon = lon, lat = lat, alt = alt + 6, heading = (heading + 180) % 360, pitch = 0, roll = 0 }
        sp.put("buddha", SHAPE, WOOD, pose)
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
