-- plugin.creatures.sky_castle — a floating island of rock with a walled castle on top, turning slowly, a waterfall spilling off its edge.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Sky castle" }

local R = 70 -- metres, the island's radius

local function rock()
    local s, f = {}, {}
    local top = {}
    for i = 1, 14 do
        local a = 2 * math.pi * (i - 1) / 14
        local w = R * (0.9 + 0.12 * math.sin(i * 2.3))
        top[i] = { w * math.cos(a), w * math.sin(a), 0 }
    end
    local mid = {}
    for i, p in ipairs(top) do
        mid[i] = { p[1] * 0.7, p[2] * 0.7, -35 - 8 * math.sin(i * 1.7) }
    end
    local low = {}
    for i, p in ipairs(top) do
        low[i] = { p[1] * 0.3, p[2] * 0.3, -80 - 10 * math.cos(i * 1.3) }
    end
    wire.band(f, top, mid)
    wire.band(f, mid, low)
    wire.cone(f, low, { 5, -4, -120 })
    for i = 1, 14, 2 do
        wire.seg(s, top[i], mid[i])
        wire.seg(s, mid[i], low[i])
    end
    return { s = s, f = f }
end

local function grass()
    local s, f = {}, {}
    local top = {}
    for i = 1, 14 do
        local a = 2 * math.pi * (i - 1) / 14
        local w = R * (0.9 + 0.12 * math.sin(i * 2.3))
        top[i] = { w * math.cos(a), w * math.sin(a), 0.5 }
    end
    wire.face(f, top)
    wire.ring(s, top)
    -- a few trees
    for _, p in ipairs({ { 45, 20 }, { 50, -15 }, { -48, 25 }, { -40, -35 }, { 15, -55 }, { -10, 55 } }) do
        local base = {}
        for i = 1, 5 do
            local a = 2 * math.pi * (i - 1) / 5
            base[i] = { p[1] + 4 * math.cos(a), p[2] + 4 * math.sin(a), 2 }
        end
        wire.cone(f, base, { p[1], p[2], 14 })
    end
    return { s = s, f = f }
end

-- A round tower at (x, y): `h` tall, `r` across.
local function tower(s, f, x, y, r, h)
    local lo, hi = {}, {}
    for i = 1, 8 do
        local a = 2 * math.pi * (i - 1) / 8
        lo[i] = { x + r * math.cos(a), y + r * math.sin(a), 0 }
        hi[i] = { x + r * math.cos(a), y + r * math.sin(a), h }
    end
    wire.band(f, lo, hi)
    wire.ring(s, hi)
    return hi
end

local function walls()
    local s, f = {}, {}
    local C = { { 32, 32 }, { -32, 32 }, { -32, -32 }, { 32, -32 } }
    for k = 1, 4 do
        local a, b = C[k], C[k % 4 + 1]
        wire.face(f, { { a[1], a[2], 0 }, { b[1], b[2], 0 }, { b[1], b[2], 12 }, { a[1], a[2], 12 } })
        -- battlements
        for t = 0, 1, 0.1 do
            local x, y = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
            wire.seg(s, { x, y, 12 }, { x, y, 14 })
        end
        tower(s, f, a[1], a[2], 5, 22)
    end
    -- the keep and its tall tower
    wire.box(s, -12, -12, 0, 12, 12, 30)
    for _, side in ipairs({ { -12, -12, 12, -12 }, { 12, -12, 12, 12 }, { 12, 12, -12, 12 }, { -12, 12, -12, -12 } }) do
        wire.face(
            f,
            { { side[1], side[2], 0 }, { side[3], side[4], 0 }, { side[3], side[4], 30 }, { side[1], side[2], 30 } }
        )
    end
    tower(s, f, 0, 0, 6, 55)
    return { s = s, f = f }
end

local function roofs()
    local s, f = {}, {}
    local function roof(x, y, r, z, h)
        local base = {}
        for i = 1, 8 do
            local a = 2 * math.pi * (i - 1) / 8
            base[i] = { x + r * math.cos(a), y + r * math.sin(a), z }
        end
        wire.cone(f, base, { x, y, z + h })
    end
    for _, c in ipairs({ { 32, 32 }, { -32, 32 }, { -32, -32 }, { 32, -32 } }) do
        roof(c[1], c[2], 6.5, 22, 12)
    end
    roof(0, 0, 8, 55, 20)
    wire.seg(s, { 0, 0, 75 }, { 0, 0, 82 })
    wire.face(f, { { 0, 0, 82 }, { 6, 0, 80 }, { 0, 0, 78 } }) -- a pennant
    return { s = s, f = f }
end

-- The waterfall `t` seconds in: strands that fall off the rim and fan out.
local function falls(t)
    local s = {}
    for i = 0, 7 do
        local x0 = -8 + i * 2.2
        local pts = {}
        for k = 0, 10 do
            local d = k * 14
            pts[#pts + 1] =
                { x0 + math.sin(t * 3 + i + k) * 0.6 * k * 0.3, -R * 0.95 - k * 1.5 - 0.02 * d * d * 0.05, -d }
        end
        for k = 2, #pts, 2 do
            wire.seg(s, pts[k - 1], pts[k])
        end
    end
    return { s = s, f = {} }
end

local STONE = "#d8d2c4"
local ISLAND = kit.join({
    { rock(), "#6b4f3a", false },
    { grass(), "#4c9a4a", false },
    { walls(), STONE },
    { roofs(), "#2f5d9e" },
})
local FALLS = { falls(0), falls(0.35), falls(0.7) }

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local K = { t = 0, frame = 0 }

    tps.on_step(function(f)
        local dt = f.dt or 0.04
        K.t = K.t + dt
        local t = K.t
        local lon, lat, alt
        if pinned then
            lon, lat, alt = f.lon, f.lat, f.alt
        else
            local tl, ta, tz = kit.place(f, -260, 420, 60)
            if not K.lon then
                K.lon, K.lat, K.alt = tl, ta, tz
            end
            local k = math.min(1, dt * 0.4)
            K.lon, K.lat, K.alt = K.lon + (tl - K.lon) * k, K.lat + (ta - K.lat) * k, K.alt + (tz - K.alt) * k
            lon, lat, alt = K.lon, K.lat, K.alt
        end
        local pose = {
            lon = lon,
            lat = lat,
            alt = alt + 3 * math.sin(t * 0.35),
            heading = (f.heading + t * 4) % 360,
            pitch = 0,
            roll = 1.2 * math.sin(t * 0.25),
        }
        sp.put("island", ISLAND, STONE, pose)
        local frame = math.floor(t / 0.15) % #FALLS + 1
        if frame ~= K.frame then
            sp.drop("falls")
            K.frame = frame
        end
        sp.put("falls", FALLS[frame], "#bfe6ff", pose)
    end)
    tps.on_change(function(f)
        if not f then
            sp.clear()
            K.frame = 0
        end
    end)
    return tps.creature()
end

return M
