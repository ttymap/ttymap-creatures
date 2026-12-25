-- plugin.creatures.sky_ship — a three-masted sailing ship that sails the sky on fanned wings, pitching as it goes.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Sky ship" }

local function hull()
    local s, f = {}, {}
    -- cross-sections fore to aft: y, half-beam at the deck, depth of the keel
    local prof = { { -20, 5, 4 }, { -12, 7, 6 }, { 0, 7.5, 6.5 }, { 12, 6.5, 5.5 }, { 19, 3.5, 3.5 }, { 24, 0.5, 1 } }
    local rings = {}
    for k, p in ipairs(prof) do
        rings[k] = {
            { -p[2], p[1], 0 },
            { -p[2] * 0.8, p[1], -p[3] * 0.6 },
            { 0, p[1], -p[3] },
            { p[2] * 0.8, p[1], -p[3] * 0.6 },
            { p[2], p[1], 0 },
        }
    end
    for k = 2, #rings do
        for j = 2, 5 do
            wire.face(f, { rings[k - 1][j - 1], rings[k][j - 1], rings[k][j], rings[k - 1][j] })
        end
        wire.seg(s, rings[k - 1][1], rings[k][1])
        wire.seg(s, rings[k - 1][5], rings[k][5])
        wire.seg(s, rings[k - 1][3], rings[k][3])
    end
    wire.face(f, rings[1]) -- the transom
    -- the stern castle
    wire.box(s, -6.5, -20, 0, 6.5, -12, 4)
    wire.face(f, { { -6.5, -20, 4 }, { 6.5, -20, 4 }, { 6.5, -12, 4 }, { -6.5, -12, 4 } })
    wire.face(f, { { -6.5, -20, 0 }, { 6.5, -20, 0 }, { 6.5, -20, 4 }, { -6.5, -20, 4 } })
    -- bowsprit
    wire.seg(s, { 0, 23, 1 }, { 0, 34, 6 })
    return { s = s, f = f }
end

local function rigging()
    local s = {}
    for _, m in ipairs({ { 14, 26 }, { 0, 32 }, { -12, 24 } }) do
        wire.seg(s, { 0, m[1], 0 }, { 0, m[1], m[2] })
        for _, h in ipairs({ 0.45, 0.75, 0.97 }) do
            local w = 9 * (1.2 - h)
            wire.seg(s, { -w, m[1], m[2] * h }, { w, m[1], m[2] * h })
        end
        wire.seg(s, { 0, m[1], m[2] }, { 0, 34, 6 })
        wire.seg(s, { -7, m[1] - 2, 0 }, { 0, m[1], m[2] })
        wire.seg(s, { 7, m[1] - 2, 0 }, { 0, m[1], m[2] })
    end
    return { s = s, f = {} }
end

-- Sails filled by `gust` (0..1), bellying forward.
local function sails(gust)
    local s, f = {}, {}
    for _, m in ipairs({ { 14, 26 }, { 0, 32 }, { -12, 24 } }) do
        for _, band in ipairs({ { 0.45, 0.75 }, { 0.75, 0.97 } }) do
            local lo, hi = m[2] * band[1], m[2] * band[2]
            local wl, wh = 9 * (1.2 - band[1]), 9 * (1.2 - band[2])
            local b = 1.5 + 1.5 * gust
            local pts = {
                { -wh, m[1], hi },
                { wh, m[1], hi },
                { wl * 0.95, m[1] + b * 0.6, lo },
                { 0, m[1] + b, (lo + hi) / 2 },
                { -wl * 0.95, m[1] + b * 0.6, lo },
            }
            wire.face(f, { pts[4], pts[1], pts[2] })
            wire.face(f, { pts[4], pts[2], pts[3] })
            wire.face(f, { pts[4], pts[5], pts[1] })
            wire.face(f, { pts[4], pts[3], pts[5] })
            wire.ring(s, { pts[1], pts[2], pts[3], pts[5] })
        end
    end
    -- jib
    local j = { { 0, 34, 6 }, { 0, 14, 25 }, { 0, 18, 2 } }
    wire.face(f, j)
    wire.ring(s, j)
    return { s = s, f = f }
end

-- A fanned wing out to `side` along the hull's flank, from the origin.
local function wing(side)
    local s, f = {}, {}
    local root = { 0, 0, 0 }
    for k = 0, 4 do
        local a = math.rad(-30 + k * 22)
        local tip = { side * 22 * math.cos(a) * 0.9, 6 + 14 * math.sin(a), 3 + 4 * math.sin(a) }
        wire.seg(s, root, tip)
        if k > 0 then
            local a0 = math.rad(-30 + (k - 1) * 22)
            wire.face(f, { root, { side * 22 * math.cos(a0) * 0.9, 6 + 14 * math.sin(a0), 3 + 4 * math.sin(a0) }, tip })
        end
    end
    return { s = s, f = f }
end

local SH = { lw = wing(-1), rw = wing(1) }
local FLAG = { s = {}, f = {} }
wire.face(FLAG.f, { { 0, 0, 32 }, { 0, -6, 31 }, { 0, 0, 29.5 } })
local ROPE = "#3b2a1a"
-- the whole ship but its wings, once for each filling of the sails
local SHIPS = {}
do
    local h, r = hull(), rigging()
    for i, gust in ipairs({ 0, 0.5, 1 }) do
        SHIPS[i] = kit.join({ { h, "#7b4a26" }, { r, ROPE }, { FLAG, "#c1121f" }, { sails(gust), "#f1e6c8", false } })
    end
end

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local P = { t = 0, gust = 0 }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        P.t = P.t + dt
        local t = P.t
        local lon, lat, alt, heading = kit.follow(P, f, pinned, -150, 140, 20, 0.6)
        local pose = {
            lon = lon,
            lat = lat,
            alt = alt + 3 * math.sin(t * 0.6),
            heading = heading,
            pitch = 3 * math.sin(t * 0.6 + 1),
            roll = 4 * math.sin(t * 0.45),
        }
        local g = math.floor((math.sin(t * 0.7) + 1) * 1.49) + 1
        if g ~= P.gust then
            sp.drop("ship")
            P.gust = g
        end
        sp.put("ship", SHIPS[g], ROPE, pose)
        local flap = 12 * math.sin(t * 1.4)
        for key, side in pairs({ lw = -1, rw = 1 }) do
            local l, a, z = kit.place({ lon = lon, lat = lat, alt = pose.alt, heading = heading }, side * 7, 2, -1)
            sp.put(
                key,
                SH[key],
                "#d9c9a3",
                { lon = l, lat = a, alt = z, heading = heading, pitch = pose.pitch, roll = pose.roll + side * -flap }
            )
        end
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
