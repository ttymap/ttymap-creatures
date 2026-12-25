-- plugin.creatures.kraken — a giant squid that swims mantle first, arms flaring and closing as it jets.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Kraken" }

local ARMS, TENTACLES = 8, 2

local function mantle()
    local s, f = {}, {}
    local pts, r = {}, {}
    local prof = { { 0, 6 }, { 6, 8 }, { 12, 8.5 }, { 18, 8 }, { 24, 6.5 }, { 29, 4 }, { 33, 1.5 }, { 35, 0.2 } }
    for i, p in ipairs(prof) do
        pts[i], r[i] = { 0, p[1], 0 }, p[2]
    end
    kit.tube(f, pts, r, 10)
    -- the fins at the tip
    for _, side in ipairs({ -1, 1 }) do
        local fin = { { side * 4, 24, 0 }, { side * 13, 30, 0 }, { side * 1, 35, 0 } }
        wire.face(f, fin)
        wire.ring(s, fin)
    end
    wire.seg(s, { 0, 0, 8.4 }, { 0, 34, 0.5 })
    wire.seg(s, { 0, 0, -8.4 }, { 0, 34, -0.5 })
    -- the head between mantle and arms
    kit.tube(f, { { 0, -6, 0 }, { 0, -1, 0 } }, { 5, 6 }, 10)
    return { s = s, f = f }
end

local function eyes()
    local s, f = {}, {}
    for _, side in ipairs({ -1, 1 }) do
        local ring = {}
        for i = 1, 8 do
            local a = 2 * math.pi * (i - 1) / 8
            ring[i] = { side * 6.1, -3.5 + 2.2 * math.cos(a), 2.2 * math.sin(a) }
        end
        wire.face(f, ring)
        wire.ring(s, ring)
    end
    return { s = s, f = f }
end

-- The arms `t` seconds in, `open` from 0 (closed) to 1 (flared).
local function arms(t, open)
    local s, f = {}, {}
    local n = ARMS + TENTACLES
    for k = 1, n do
        local long = k > ARMS
        local a = 2 * math.pi * (k - 1) / ARMS + (long and 0.4 or 0)
        local len = long and 70 or 38
        local spread = 0.12 + 0.45 * open
        local pts, r = {}, {}
        for j = 0, 9 do
            local d = j / 9 * len
            local rad = 4 + d * spread * (long and 0.5 or 1)
            local wav = math.sin(t * 2.3 - j * 0.6 + k) * d * 0.06
            pts[#pts + 1] = {
                math.cos(a) * rad + math.sin(a) * wav,
                -6 - d,
                math.sin(a) * rad - math.cos(a) * wav,
            }
            r[#r + 1] = (long and 1.0 or 1.6) * (1 - j / 10) + 0.2
        end
        kit.tube(f, pts, r, 4)
        for j = 2, #pts do
            wire.seg(s, pts[j - 1], pts[j])
        end
        if long then -- the club at the end
            local e = pts[#pts]
            kit.tube(f, { e, { e[1] * 1.05, e[2] - 8, e[3] * 1.05 } }, { 1.6, 0.3 }, 5)
        end
    end
    return { s = s, f = f }
end

local RED = "#b5384f"
local BODY = kit.join({ { mantle(), RED }, { eyes(), "#ffd23f", false } })

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local K = { t = 0 }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        K.t = K.t + dt
        local t = K.t
        local cyc = (t % 4) / 4 -- one jet every 4 s: flare slowly, snap shut
        local open = cyc < 0.75 and cyc / 0.75 or 1 - (cyc - 0.75) / 0.25
        local surge = pinned and 0 or (cyc < 0.75 and -cyc * 10 or 0)
        local lon, lat, alt, heading = kit.follow(K, f, pinned, 120, 160 + surge, -25 + 6 * math.sin(t * 0.2), 0.8)
        local pose = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = 4 * math.sin(t * 0.3), roll = 0 }
        sp.put("body", BODY, RED, pose)
        sp.drop("arms")
        sp.put(
            "arms",
            arms(t, open),
            "#9c2f45",
            { lon = lon, lat = lat, alt = alt, heading = heading, pitch = pose.pitch, roll = 0 }
        )
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
