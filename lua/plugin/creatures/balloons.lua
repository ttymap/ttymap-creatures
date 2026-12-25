-- plugin.creatures.balloons — a festival of hot-air balloons drifting at different heights, burners flaring.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Balloons" }

local GORES = 12

local function envelope(odd)
    local s, f = {}, {}
    local prof = { { 0, 3 }, { 4, 7 }, { 10, 10 }, { 17, 11 }, { 23, 10 }, { 27, 7 }, { 29.5, 3 }, { 30, 0.5 } }
    local rings = {}
    for k, p in ipairs(prof) do
        rings[k] = {}
        for i = 1, GORES do
            local a = 2 * math.pi * (i - 1) / GORES
            rings[k][i] = { p[2] * math.cos(a), p[2] * math.sin(a), p[1] }
        end
    end
    for k = 2, #rings do
        for i = 1, GORES do
            if (i % 2 == 1) == odd then
                local j = i % GORES + 1
                wire.face(f, { rings[k - 1][i], rings[k - 1][j], rings[k][j], rings[k][i] })
            end
        end
    end
    for i = 1, GORES, odd and 2 or 3 do
        for k = 2, #rings do
            wire.seg(s, rings[k - 1][i], rings[k][i])
        end
    end
    wire.ring(s, rings[4])
    return { s = s, f = f }
end

local function basket()
    local s, f = {}, {}
    wire.box(s, -1.2, -1.2, -7, 1.2, 1.2, -5.5)
    wire.face(f, { { -1.2, -1.2, -7 }, { 1.2, -1.2, -7 }, { 1.2, 1.2, -7 }, { -1.2, 1.2, -7 } })
    for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
        wire.seg(s, { c[1] * 1.2, c[2] * 1.2, -5.5 }, { c[1] * 3, c[2] * 3, 0 })
    end
    return { s = s, f = f }
end

local FLAME = { s = {}, f = {} }
wire.face(FLAME.f, { { -0.6, 0, -4.5 }, { 0.6, 0, -4.5 }, { 0, 0, 0.5 } })
wire.face(FLAME.f, { { 0, -0.6, -4.5 }, { 0, 0.6, -4.5 }, { 0, 0, 0.5 } })
wire.seg(FLAME.s, { 0, 0, -4.5 }, { 0, 0, 0.5 })

local BASKET = basket()
-- right, ahead, up; the two colours of its gores
local FLEET = {
    { 0, 0, 0, "#e63946", "#f1faee" },
    { -70, 40, 35, "#ffb703", "#fb8500" },
    { 60, 60, 20, "#2a9d8f", "#e9c46a" },
    { -30, 120, 60, "#6a4c93", "#ffca3a" },
    { 110, 130, 45, "#1982c4", "#f1faee" },
    { -120, 150, 10, "#8ac926", "#ff595e" },
    { 30, 200, 80, "#ff70a6", "#70d6ff" },
    { -60, 240, 40, "#ffd166", "#06d6a0" },
}
local ENVELOPES = {}
do
    local a, b = envelope(true), envelope(false)
    for i, c in ipairs(FLEET) do
        ENVELOPES[i] = kit.join({ { a, c[4] }, { b, c[5], false } })
    end
end

function M.new(pinned)
    local tps = kit.hooks()
    local sp = kit.space()
    local F = { t = 0 }
    tps.on_step(function(f)
        local dt = f.dt or 0.04
        F.t = F.t + dt
        local t = F.t
        local lon, lat, alt, heading = kit.follow(F, f, pinned, 120, 150, -20, 0.4)
        local origin = { lon = lon, lat = lat, alt = alt, heading = heading }
        for i, b in ipairs(FLEET) do
            local up = 8 * math.sin(t * 0.15 + i * 1.7)
            local bl, ba, bz = kit.place(origin, b[1], b[2], b[3] + up)
            local pose = {
                lon = bl,
                lat = ba,
                alt = bz,
                heading = (heading + i * 40 + t * 3) % 360,
                pitch = 0,
                roll = 1.5 * math.sin(t * 0.5 + i),
            }
            sp.put(i .. "envelope", ENVELOPES[i], b[4], pose)
            sp.put(i .. "basket", BASKET, "#8b5a2b", pose)
            if (t + i * 0.9) % 5 < 1.2 then
                sp.put(i .. "flame", FLAME, (t * 10) % 2 < 1 and "#ffb703" or "#ff5400", pose)
            else
                sp.drop(i .. "flame")
            end
        end
    end)
    tps.on_change(function(f)
        if not f then sp.clear() end
    end)
    return tps.creature()
end

return M
