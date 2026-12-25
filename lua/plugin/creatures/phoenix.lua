-- plugin.creatures.phoenix — a firebird: golden wings tipped with flame and five long tail plumes.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Phoenix" }

-- A new phoenix: `step(f)` each frame with `f` as `plugin.tps`'s
-- `on_step` gives a flight, `clear()` to take it away. Pinned, it holds
-- `f`'s spot and heading; otherwise it keeps a flight company.
function M.new(pinned)
    local tps = kit.hooks()
    local Ph = { t = 0, models = {}, handles = {}, flap = 0, roll = 0 }

    local function ring(r, y, z0, n)
        local pts = {}
        for i = 1, n do
            local a = 2 * math.pi * (i - 1) / n
            pts[i] = { r * math.cos(a), y, z0 + r * 0.9 * math.sin(a) }
        end
        return pts
    end

    local function body()
        local s, f = {}, {}
        local prof = {
            { -5, 0.8, 0 },
            { -2, 2.0, 0 },
            { 1, 2.4, 0.2 },
            { 4, 1.6, 1 },
            { 6.5, 1.0, 2.4 },
            { 8.5, 1.1, 3.6 },
            { 10.5, 1.2, 4 },
            { 12, 0.7, 3.9 },
        }
        local rings = {}
        for k, p in ipairs(prof) do
            rings[k] = ring(p[2], p[1], p[3], 8)
        end
        for k = 2, #rings do
            wire.band(f, rings[k - 1], rings[k])
        end
        -- hooked beak
        wire.cone(f, rings[#rings], { 0, 14.5, 3.2 })
        wire.seg(s, { 0, 12, 4.4 }, { 0, 14.5, 3.2 })
        return { s = s, f = f }
    end

    local function crest()
        local s, f = {}, {}
        -- three plumes up and back from the crown, each ending in a little flame
        for k = -1, 1 do
            local base = { k * 0.5, 10.5, 5 }
            local mid = { k * 1.8, 8, 9 }
            local tip = { k * 3, 5, 11.5 - math.abs(k) }
            wire.seg(s, base, mid)
            wire.seg(s, mid, tip)
            wire.face(f, {
                tip,
                { tip[1] + 0.9, tip[2] - 1.5, tip[3] + 1 },
                { tip[1], tip[2] - 2.5, tip[3] + 0.3 },
                { tip[1] - 0.9, tip[2] - 1.5, tip[3] + 1 },
            })
        end
        -- wattles and eye
        for _, side in ipairs({ -1, 1 }) do
            wire.face(f, { { side * 1.1, 11, 4.4 }, { side * 1.3, 11.6, 4.1 }, { side * 1.1, 11.2, 3.8 } })
        end
        return { s = s, f = f }
    end

    -- A wing from the shoulder along +x (mirrored for the left): `outer`
    -- picks the flame-tipped primaries, otherwise the golden coverts.
    local function wing(side, outer)
        local s, f = {}, {}
        local function P(x, y, z) return { side * x, y, z } end
        if not outer then
            local sh, el, wr = P(0, 0, 0), P(7, 2, 0.5), P(14, 1, 0.8)
            wire.seg(s, sh, el)
            wire.seg(s, el, wr)
            local trail = { P(14, -4, 0), P(10, -6, 0), P(6, -6.5, 0), P(2, -6, 0), P(0, -3, 0) }
            wire.face(f, { sh, el, wr, trail[1], trail[2], trail[3], trail[4], trail[5] })
            for k = 1, 4 do
                wire.seg(s, { trail[k][1] * 0.6, trail[k][2] * 0.3 + 1, 0.4 }, trail[k])
            end
        else
            local wr = P(0, 0, 0)
            -- primaries: long feathers fanning out from the wrist
            for k = 0, 7 do
                local a = math.rad(8 - k * 15)
                local len = 16 - k * 0.9
                local dir = { math.cos(a), math.sin(a) }
                local tip = P(dir[1] * len, dir[2] * len, -0.2 - k * 0.15)
                local w = 1.3
                local l1 = P(dir[1] * len * 0.5 - dir[2] * w, dir[2] * len * 0.5 + dir[1] * w, -0.2)
                local l2 = P(dir[1] * len * 0.5 + dir[2] * w, dir[2] * len * 0.5 - dir[1] * w, -0.2)
                wire.face(f, { wr, l1, tip, l2 })
                wire.seg(s, wr, tip)
            end
        end
        return { s = s, f = f }
    end

    -- One tail plume: a thin ribbon ending in an eye, from its root along -y.
    local function plume(len)
        local s, f = {}, {}
        local prev = { 0, 0, 0 }
        for k = 1, 8 do
            local y = -len * k / 8
            local w = 0.3 + 0.15 * k
            local p = { 0, y, -0.4 * k }
            wire.face(f, {
                { prev[1] - w * 0.8, prev[2], prev[3] },
                { prev[1] + w * 0.8, prev[2], prev[3] },
                { p[1] + w, p[2], p[3] },
                { p[1] - w, p[2], p[3] },
            })
            prev = p
        end
        local c = { 0, -len - 2.5, -3.6 }
        wire.face(f, { { 0, -len, -3.2 }, { 2.4, c[2], c[3] }, { 0, -len - 5, -4 }, { -2.4, c[2], c[3] } })
        wire.ring(s, { { 0, -len, -3.2 }, { 2.4, c[2], c[3] }, { 0, -len - 5, -4 }, { -2.4, c[2], c[3] } })
        return { s = s, f = f }
    end

    local CREST = "#ff006e"
    local SH = {
        body = kit.join({ { body(), "#ffd166", false }, { crest(), CREST } }),
        wl = wing(-1, false),
        wr = wing(1, false),
        pl = wing(-1, true),
        pr = wing(1, true),
        plumes = { plume(26), plume(32), plume(38), plume(32), plume(26) },
    }
    local PLUME_COL = { "#ff006e", "#fb5607", "#ffbe0b", "#fb5607", "#ff006e" }

    local O
    local function toxyz(lon, lat, alt) return { (lon - O.lon) * 111320 * O.c, (lat - O.lat) * 111320, alt } end
    local function tolla(p) return O.lon + p[1] / (111320 * O.c), O.lat + p[2] / 111320, p[3] end

    local function put(key, shape, color, pose)
        local m = Ph.models[key]
        if m then
            m:set(pose)
            return
        end
        pose.segments, pose.faces, pose.face_colors, pose.color, pose.sea = shape.s, shape.f, shape.c, color, true
        Ph.models[key] = ttymap.map.add_model(pose)
    end

    local function clear()
        for k, m in pairs(Ph.models) do
            m:remove()
            Ph.models[k] = nil
        end
        O, Ph.p, Ph.v, Ph.prev = nil, nil, nil, nil
    end

    local function basis(heading, pitch, roll)
        local hr, pr, rr = math.rad(heading), math.rad(pitch), math.rad(roll)
        local fwd = { math.sin(hr) * math.cos(pr), math.cos(hr) * math.cos(pr), math.sin(pr) }
        local r0 = { math.cos(hr), -math.sin(hr), 0 }
        local u0 = { -math.sin(hr) * math.sin(pr), -math.cos(hr) * math.sin(pr), math.cos(pr) }
        local right, up = {}, {}
        for i = 1, 3 do
            right[i] = r0[i] * math.cos(rr) - u0[i] * math.sin(rr)
            up[i] = u0[i] * math.cos(rr) + r0[i] * math.sin(rr)
        end
        return fwd, right, up
    end

    Ph.handles[1] = tps.on_step(function(f)
        local dt = math.min(f.dt, 0.1)
        Ph.t = Ph.t + dt
        local t = Ph.t
        if not O then O = { lon = f.lon, lat = f.lat, c = math.cos(math.rad(f.lat)) } end
        local me = toxyz(f.lon, f.lat, f.alt)
        local pv = Ph.prev and { (me[1] - Ph.prev[1]) / dt, (me[2] - Ph.prev[2]) / dt, (me[3] - Ph.prev[3]) / dt }
            or { 0, 0, 0 }
        Ph.prev = me
        local a = -t * 0.28 + math.pi
        local R = 140 + 40 * math.sin(t * 0.17)
        local tgt = { me[1] + R * math.sin(a), me[2] + R * math.cos(a), me[3] + 60 + 30 * math.sin(t * 0.23) }
        if not Ph.p then
            Ph.p = { tgt[1], tgt[2], tgt[3] }
            Ph.v = { pv[1], pv[2] + 1, pv[3] }
        end
        local h0 = math.atan(Ph.v[1], Ph.v[2])
        local k = math.min(1, dt * 1.2)
        for i = 1, 3 do
            Ph.v[i] = Ph.v[i] + (pv[i] + (tgt[i] - Ph.p[i]) * 0.8 - Ph.v[i]) * k
            Ph.p[i] = Ph.p[i] + Ph.v[i] * dt
        end
        if pinned then
            local hh = math.rad(f.heading)
            Ph.p = { me[1], me[2], me[3] }
            Ph.v = { math.sin(hh) * 1e-3, math.cos(hh) * 1e-3, 0 }
        end
        local h1 = math.atan(Ph.v[1], Ph.v[2])
        local turn = ((math.deg(h1 - h0) + 540) % 360 - 180) / dt
        Ph.roll = Ph.roll + (math.max(-45, math.min(45, turn * 1.0)) - Ph.roll) * math.min(1, dt * 2.5)
        local heading = math.deg(h1) % 360
        local pitch = math.deg(math.atan(Ph.v[3], math.sqrt(Ph.v[1] ^ 2 + Ph.v[2] ^ 2) + 1e-6))
        -- slow, majestic strokes
        Ph.flap = Ph.flap + dt * 1.3 * 2 * math.pi
        local flap = 30 * math.sin(Ph.flap) + 6
        local fold = 12 * math.sin(Ph.flap - 0.7) -- primaries lag the arm
        local lon, lat, alt = tolla(Ph.p)
        local function pose(extra_roll, h, p)
            return {
                lon = lon,
                lat = lat,
                alt = alt,
                heading = h or heading,
                pitch = p or pitch,
                roll = Ph.roll + (extra_roll or 0),
            }
        end
        put("body", SH.body, CREST, pose())
        local fwd, right, up = basis(heading, pitch, Ph.roll)
        local function at(v)
            local p = { Ph.p[1] + v[1], Ph.p[2] + v[2], Ph.p[3] + v[3] }
            return tolla(p)
        end
        for _, side in ipairs({ -1, 1 }) do
            local sh = {}
            for i = 1, 3 do
                sh[i] = right[i] * 1.8 * side + fwd[i] * 2 + up[i] * 1.2
            end
            local slon, slat, salt = at(sh)
            local r = Ph.roll - side * flap
            put(
                side < 0 and "wl" or "wr",
                side < 0 and SH.wl or SH.wr,
                "#ffb703",
                { lon = slon, lat = slat, alt = salt, heading = heading, pitch = pitch, roll = r }
            )
            -- primaries hinge at the wrist: (14, 1, 0.8) in the arm's rolled frame
            local fwd0, right0, up0 = basis(heading, pitch, 0)
            local rw = math.rad(r)
            local wv = {}
            for i = 1, 3 do
                local x = right0[i] * math.cos(rw) - up0[i] * math.sin(rw)
                local z = up0[i] * math.cos(rw) + right0[i] * math.sin(rw)
                wv[i] = sh[i] + x * 14 * side + fwd0[i] * 1 + z * 0.8
            end
            local wlon, wlat, walt = at(wv)
            put(
                side < 0 and "pl" or "pr",
                side < 0 and SH.pl or SH.pr,
                "#fb5607",
                { lon = wlon, lat = wlat, alt = walt, heading = heading, pitch = pitch, roll = r - side * fold }
            )
        end
        -- tail plumes stream and ripple behind
        local tail = {}
        for i = 1, 3 do
            tail[i] = -fwd[i] * 4.5
        end
        local tlon, tlat, talt = at(tail)
        for i, shp in ipairs(SH.plumes) do
            local spread = (i - 3) * 7
            local wave = 6 * math.sin(t * 2.2 - i * 0.9)
            put("plume" .. i, shp, PLUME_COL[i], {
                lon = tlon,
                lat = tlat,
                alt = talt,
                heading = (heading + spread + wave) % 360,
                pitch = pitch - 8 + 5 * math.sin(t * 1.7 + i),
                roll = Ph.roll,
            })
        end
    end)
    Ph.handles[2] = tps.on_change(function(f)
        if not f then clear() end
    end)

    return tps.creature()
end

return M
