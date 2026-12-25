-- plugin.creatures.wyvern — a two-legged dragon with bat wings that beat from the shoulder, circling as it hunts and breathing fire now and then.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Wyvern" }

-- A new wyvern: `step(f)` each frame with `f` as `plugin.tps`'s
-- `on_step` gives a flight, `clear()` to take it away. Pinned, it holds
-- `f`'s spot and heading; otherwise it keeps a flight company.
function M.new(pinned)
    local tps = kit.hooks()
    local W = { t = 0, models = {}, handles = {}, flap = 0, roll = 0 }

    local function ring(r, y, zs, z0, n)
        local pts = {}
        n = n or 8
        for i = 1, n do
            local a = 2 * math.pi * (i - 1) / n
            pts[i] = { r * math.cos(a), y, (z0 or 0) + (zs or 1) * r * math.sin(a) }
        end
        return pts
    end

    local function body()
        local s, f = {}, {}
        -- tail tip → hips → chest → neck → head
        local spine = {
            { -34, 0.3, 0 },
            { -28, 0.6, 0.2 },
            { -22, 1.0, 0.4 },
            { -16, 1.6, 0.6 },
            { -10, 2.4, 0.8 },
            { -5, 3.4, 1 },
            { 0, 4.2, 1.2 },
            { 5, 4.0, 1.4 },
            { 9, 2.6, 2.4 },
            { 13, 1.8, 4 },
            { 17, 1.6, 5.5 },
            { 20, 2.2, 6.2 },
            { 24, 1.8, 6 },
            { 27, 0.9, 5.6 },
        }
        local rings = {}
        for k, sp in ipairs(spine) do
            rings[k] = ring(sp[2], sp[1], 0.85, sp[3])
        end
        for k = 2, #rings do
            wire.band(f, rings[k - 1], rings[k])
            if k % 2 == 0 then wire.ring(s, rings[k]) end
        end
        wire.cone(f, rings[#rings], { 0, 29, 5.4 })
        -- spade at the tail tip
        wire.face(f, { { 0, -33, 0 }, { 3.5, -37, 0 }, { 0, -42, 0 }, { -3.5, -37, 0 } })
        wire.ring(s, { { 0, -33, 0 }, { 3.5, -37, 0 }, { 0, -42, 0 }, { -3.5, -37, 0 } })
        -- back ridge
        for k = 2, #spine - 3 do
            local sp = spine[k]
            wire.face(f, {
                { 0, sp[1] + 2, sp[3] + sp[2] * 0.8 },
                { 0, sp[1] - 1, sp[3] + sp[2] * 0.8 + 1.6 },
                { 0, sp[1] - 2, sp[3] + sp[2] * 0.8 },
            })
        end
        -- open jaw
        wire.face(f, { { -1.2, 20, 4 }, { 1.2, 20, 4 }, { 0.6, 28, 3.6 }, { -0.6, 28, 3.6 } })
        -- hind legs with talons
        for _, side in ipairs({ -1, 1 }) do
            local hip, knee, foot = { side * 3, -4, -1 }, { side * 4, -1, -5 }, { side * 3.5, -5, -8 }
            wire.seg(s, hip, knee)
            wire.seg(s, knee, foot)
            wire.face(f, { hip, { side * 3, -7, -1 }, knee })
            wire.face(f, { knee, { side * 3.2, -2, -5 }, foot })
        end
        return { s = s, f = f }
    end

    local function bone()
        local s, f = {}, {}
        for _, side in ipairs({ -1, 1 }) do
            -- horns swept back
            wire.seg(s, { side * 1, 21, 7.5 }, { side * 2.2, 17, 10.5 })
            wire.seg(s, { side * 2.2, 17, 10.5 }, { side * 2.6, 13.5, 11.5 })
            wire.face(f, { { side * 0.6, 21.5, 7.4 }, { side * 1.6, 20.5, 7.4 }, { side * 2.2, 17, 10.5 } })
            -- talons
            for c = -1, 1 do
                wire.seg(s, { side * 3.5, -5, -8 }, { side * 3.5 + c * 1.2, -2.8, -9 })
            end
            -- teeth
            for y = 22, 27, 1.2 do
                wire.seg(s, { side * 0.9, y, 4.6 }, { side * 0.9, y, 3.8 })
            end
        end
        return { s = s, f = f }
    end

    -- One wing, origin at the shoulder, spreading along +x (mirrored for the left).
    local function wing(side)
        local s, f = {}, {}
        local function P(x, y, z) return { side * x, y, z } end
        local sh, el, wr = P(0, 0, 0), P(8, 2, 1.5), P(15, -1, 2)
        local fingers = { P(30, -6, 0), P(26, -14, -0.5), P(19, -19, -0.8), P(11, -20, -1) }
        local root = P(1, -16, -0.5)
        wire.seg(s, sh, el)
        wire.seg(s, el, wr)
        for _, tip in ipairs(fingers) do
            wire.seg(s, wr, tip)
        end
        wire.seg(s, wr, P(17, 3, 2.5)) -- thumb claw
        local edge = { el, fingers[1], fingers[2], fingers[3], fingers[4], root }
        -- membrane between the bones, scalloped at the trailing edge
        wire.face(f, { sh, el, wr, root })
        wire.face(f, { wr, el, fingers[1] })
        for k = 1, 3 do
            local a, b = fingers[k], fingers[k + 1]
            local dip = { (a[1] + b[1]) / 2 * 0.85, (a[2] + b[2]) / 2 + 1.5, (a[3] + b[3]) / 2 }
            wire.face(f, { wr, a, dip, b })
        end
        wire.face(f, { wr, fingers[4], P(6, -15, -0.8), root })
        wire.seg(s, fingers[4], root)
        return { s = s, f = f }
    end

    -- A gout of fire from the open jaw, `n` picking the flicker.
    local function fire(n, hot)
        local s, f = {}, {}
        local pts, r = {}, {}
        for k = 0, 9 do
            local d = k * 6
            local j = math.sin(n * 2.1 + k * 1.7) * d * 0.06
            pts[#pts + 1] = { j, 28 + d, 3.8 - d * 0.08 + math.cos(n + k) * d * 0.04 }
            r[#r + 1] = (hot and 0.45 or 1) * (0.8 + d * 0.2) * (1 + 0.15 * math.sin(n * 3 + k))
        end
        kit.tube(f, pts, r, 7)
        for k = 2, #pts do
            wire.seg(s, pts[k - 1], pts[k])
        end
        return { s = s, f = f }
    end

    local COL = { body = "#2f3e46", bone = "#e9d8a6", wing = "#9b2226", fire = "#ff5400" }
    local SHAPES =
        { body = kit.join({ { body(), COL.body, false }, { bone(), COL.bone } }), wl = wing(-1), wr = wing(1) }
    local FIRE = {}
    for n = 1, 4 do
        FIRE[n] = kit.join({ { fire(n, false), COL.fire }, { fire(n + 0.5, true), "#ffd166" } })
    end

    local O
    local function toxyz(lon, lat, alt) return { (lon - O.lon) * 111320 * O.c, (lat - O.lat) * 111320, alt } end
    local function tolla(p) return O.lon + p[1] / (111320 * O.c), O.lat + p[2] / 111320, p[3] end

    local function put(key, shape, color, pose)
        local m = W.models[key]
        if m then
            m:set(pose)
            return
        end
        pose.segments, pose.faces, pose.face_colors, pose.color, pose.sea = shape.s, shape.f, shape.c, color, true
        W.models[key] = ttymap.map.add_model(pose)
    end

    local function clear()
        for k, m in pairs(W.models) do
            m:remove()
            W.models[k] = nil
        end
        O, W.p, W.v, W.prev, W.fire = nil, nil, nil, nil, nil
    end

    W.handles[1] = tps.on_step(function(f)
        local dt = math.min(f.dt, 0.1)
        W.t = W.t + dt
        local t = W.t
        if not O then O = { lon = f.lon, lat = f.lat, c = math.cos(math.rad(f.lat)) } end
        local me = toxyz(f.lon, f.lat, f.alt)
        local pv = W.prev and { (me[1] - W.prev[1]) / dt, (me[2] - W.prev[2]) / dt, (me[3] - W.prev[3]) / dt }
            or { 0, 0, 0 }
        W.prev = me
        -- a spot circling the aircraft, swooping up and down
        local a = t * 0.35
        local R = 170 + 50 * math.sin(t * 0.21)
        local tgt = { me[1] + R * math.sin(a), me[2] + R * math.cos(a), me[3] + 35 + 45 * math.sin(t * 0.27) }
        if not W.p then
            W.p = { tgt[1], tgt[2], tgt[3] }
            W.v = { pv[1], pv[2], pv[3] + 0.01 }
        end
        local want = {}
        for k = 1, 3 do
            want[k] = pv[k] + (tgt[k] - W.p[k]) * 0.9
        end
        local k = math.min(1, dt * 1.4)
        local h0 = math.atan(W.v[1], W.v[2])
        for i = 1, 3 do
            W.v[i] = W.v[i] + (want[i] - W.v[i]) * k
            W.p[i] = W.p[i] + W.v[i] * dt
        end
        if pinned then
            local hh = math.rad(f.heading)
            W.p = { me[1], me[2], me[3] }
            W.v = { math.sin(hh) * 1e-3, math.cos(hh) * 1e-3, 0 }
        end
        local hz = math.sqrt(W.v[1] ^ 2 + W.v[2] ^ 2) + 1e-6
        local h1 = math.atan(W.v[1], W.v[2])
        local turn = ((math.deg(h1 - h0) + 540) % 360 - 180) / dt
        W.roll = W.roll + (math.max(-60, math.min(60, turn * 1.2)) - W.roll) * math.min(1, dt * 3)
        local heading = math.deg(h1) % 360
        local pitch = math.deg(math.atan(W.v[3], hz))
        -- flap harder climbing, glide when diving
        local climb = (W.v[3] - pv[3])
        local rate = climb < -12 and 0.6 or 2.4 + math.max(0, climb) / 15
        W.flap = W.flap + dt * rate * 2 * math.pi
        local amp = climb < -12 and 6 or 38
        local flap = amp * math.sin(W.flap) + (climb < -12 and -8 or 5)
        local lon, lat, alt = tolla(W.p)
        local pose = { lon = lon, lat = lat, alt = alt, heading = heading, pitch = pitch, roll = W.roll }
        put("body", SHAPES.body, COL.bone, pose)
        -- breathes fire for 2.5 s in every 8
        local n = (t % 8 < 2.5) and math.floor(t * 12) % #FIRE + 1 or nil
        if n ~= W.fire then
            if W.models.fire then
                W.models.fire:remove()
                W.models.fire = nil
            end
            W.fire = n
        end
        if n then
            put(
                "fire",
                FIRE[n],
                COL.fire,
                { lon = lon, lat = lat, alt = alt, heading = heading, pitch = pitch, roll = W.roll }
            )
        end
        -- shoulders: 2.8 m to each side, 3 m ahead, 2.5 m up, in the body's frame
        local hr, pr, rr = math.rad(heading), math.rad(pitch), math.rad(W.roll)
        local fwd = { math.sin(hr) * math.cos(pr), math.cos(hr) * math.cos(pr), math.sin(pr) }
        local right0 = { math.cos(hr), -math.sin(hr), 0 }
        local up0 = {
            fwd[2] * right0[3] - fwd[3] * right0[2],
            fwd[3] * right0[1] - fwd[1] * right0[3],
            fwd[1] * right0[2] - fwd[2] * right0[1],
        }
        local right, up = {}, {}
        for i = 1, 3 do
            right[i] = right0[i] * math.cos(rr) - up0[i] * math.sin(rr)
            up[i] = up0[i] * math.cos(rr) + right0[i] * math.sin(rr)
        end
        for _, side in ipairs({ -1, 1 }) do
            local p = {}
            for i = 1, 3 do
                p[i] = W.p[i] + right[i] * 2.8 * side + fwd[i] * 3 + up[i] * 2.5
            end
            local wlon, wlat, walt = tolla(p)
            put(
                side < 0 and "wl" or "wr",
                side < 0 and SHAPES.wl or SHAPES.wr,
                COL.wing,
                { lon = wlon, lat = wlat, alt = walt, heading = heading, pitch = pitch, roll = W.roll - side * flap }
            )
        end
    end)
    W.handles[2] = tps.on_change(function(f)
        if not f then clear() end
    end)

    return tps.creature()
end

return M
