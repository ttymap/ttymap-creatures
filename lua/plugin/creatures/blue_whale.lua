-- plugin.creatures.blue_whale — a blue whale, 30 m: flat head, throat pleats, a bending tail and a tall blow.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = { name = "Blue whale" }

-- A new blue whale: `step(f)` each frame with `f` as `plugin.tps`'s
-- `on_step` gives a flight, `clear()` to take it away. Pinned, it holds
-- `f`'s spot and heading; otherwise it keeps a flight company.
function M.new(pinned)
    local tps = kit.hooks()
    local B = { t = 0, models = {}, handles = {} }
    local SIDES = 16

    -- A cross-section at `y`: half-width w, back height top, belly depth bot.
    local function section(y, w, top, bot, zc)
        local pts = {}
        for i = 1, SIDES do
            local a = 2 * math.pi * (i - 1) / SIDES
            local s = math.sin(a)
            pts[i] = { w * math.cos(a), y, zc + (s > 0 and top or bot) * s }
        end
        return pts
    end

    -- nose (y = +15) to tail stock (y = -6); the tail stock is its own piece
    local PROFILE = {
        { 15.2, 0.5, 0.2, 0.3, -0.4 },
        { 14.0, 1.3, 0.35, 0.6, -0.4 },
        { 12.0, 2.0, 0.6, 1.1, -0.4 },
        { 9.5, 2.35, 0.9, 1.7, -0.4 },
        { 6.5, 2.5, 1.3, 2.2, -0.3 },
        { 3.0, 2.55, 1.6, 2.2, -0.1 },
        { -0.5, 2.45, 1.75, 1.9, 0 },
        { -3.5, 2.15, 1.7, 1.6, 0.1 },
        { -6.0, 1.75, 1.55, 1.3, 0.15 },
    }
    local RINGS = {}
    for k, p in ipairs(PROFILE) do
        RINGS[k] = section(p[1], p[2], p[3], p[4], p[5])
    end

    -- two models of alternating bands give the mottled hide
    local function hide(parity)
        local s, f = {}, {}
        for k = 2, #RINGS do
            if k % 2 == parity then
                wire.band(f, RINGS[k - 1], RINGS[k])
                for i = 1, SIDES, 4 do
                    wire.seg(s, RINGS[k - 1][i], RINGS[k][i])
                end
            end
        end
        if parity == 0 then
            wire.cone(f, { RINGS[1][1], RINGS[1][5], RINGS[1][9], RINGS[1][13] }, { 0, 15.8, -0.4 })
            -- mouth line, rising slightly to the eye
            for _, side in ipairs({ -1, 1 }) do
                local prev = { side * 0.5, 15.4, -0.55 }
                for _, p in ipairs({ { 1.35, 14, -0.75 }, { 2.05, 12, -0.9 }, { 2.4, 9.5, -0.85 }, { 2.52, 7.6, -0.6 } }) do
                    local q = { side * p[1], p[2], p[3] }
                    wire.seg(s, prev, q)
                    prev = q
                end
                -- eye just behind the gape
                wire.ring(s, {
                    { side * 2.53, 7.1, -0.35 },
                    { side * 2.53, 6.8, -0.2 },
                    { side * 2.53, 6.5, -0.35 },
                    { side * 2.53, 6.8, -0.5 },
                })
                -- long slender flippers
                local root1, root2, tip =
                    { side * 2.4, 5.8, -1.2 }, { side * 2.4, 4.4, -1.4 }, { side * 5.6, 2.2, -2.6 }
                wire.face(f, { root1, tip, root2 })
                wire.seg(s, root1, tip)
                wire.seg(s, tip, root2)
            end
            -- splashguard ridge and the blowholes
            wire.face(f, { { -0.35, 10.6, 0.55 }, { 0.35, 10.6, 0.55 }, { 0, 9.2, 0.95 } })
            wire.seg(s, { 0, 13.8, 0.36 }, { 0, 10.6, 0.6 })
            -- small dorsal fin far back
            wire.face(f, { { 0, -2.8, 1.72 }, { 0, -4.6, 2.5 }, { 0, -4.8, 1.68 } })
        end
        return { s = s, f = f }
    end

    local function pleats()
        local s, f = {}, {}
        -- ventral grooves from the chin to the navel
        local strip = {}
        for x = -1.9, 1.9, 0.38 do
            local a = { x * 0.55, 14.6, -0.7 }
            local m = { x, 9, -1.85 + math.abs(x) * 0.12 }
            local b = { x * 0.8, 0.5, -2.05 + math.abs(x) * 0.1 }
            wire.seg(s, a, m)
            wire.seg(s, m, b)
            strip[#strip + 1] = m
        end
        wire.face(f, {
            { -1.0, 14.6, -0.68 },
            { 1.0, 14.6, -0.68 },
            { 1.9, 9, -1.62 },
            { 1.5, 0.5, -1.85 },
            { -1.5, 0.5, -1.85 },
            { -1.9, 9, -1.62 },
        })
        return { s = s, f = f }
    end

    -- tail stock from its root (origin) back 8 m, laterally flattened
    local function stock()
        local s, f = {}, {}
        local rs = {
            section(0, 1.75, 1.55, 1.3, 0.15),
            section(-3, 1.2, 1.4, 1.0, 0.15),
            section(-6, 0.6, 1.0, 0.7, 0.1),
            section(-8, 0.35, 0.55, 0.4, 0.05),
        }
        for k = 2, #rs do
            wire.band(f, rs[k - 1], rs[k])
            wire.ring(s, rs[k])
        end
        -- keel ridge along the top
        wire.seg(s, { 0, 0, 1.7 }, { 0, -7.5, 0.6 })
        return { s = s, f = f }
    end

    local function flukes()
        local s, f = {}, {}
        local P = {
            { 0, 0.3, 0 },
            { 1.4, -0.4, 0 },
            { 3.2, -1.3, 0 },
            { 3.9, -2.2, 0 },
            { 3.0, -2.5, 0 },
            { 1.2, -2.0, 0 },
            { 0, -1.5, 0 },
        }
        local R, L = {}, {}
        for i, p in ipairs(P) do
            R[i] = p
            L[i] = { -p[1], p[2], p[3] }
        end
        wire.face(f, { R[1], R[2], R[3], R[4], R[5], R[6], R[7] })
        wire.face(f, { L[1], L[7], L[6], L[5], L[4], L[3], L[2] })
        wire.ring(s, { R[1], R[2], R[3], R[4], R[5], R[6], R[7], L[6], L[5], L[4], L[3], L[2] })
        return { s = s, f = f }
    end

    local function spout()
        local s, f = {}, {}
        -- a tall, straight column that opens a little at the top
        for k = 0, 9 do
            local a = 2 * math.pi * k / 10
            local prev = { 0, 0, 0 }
            for j = 1, 6 do
                local r = 0.2 + (j / 6) ^ 2 * 1.6
                local p = { math.cos(a) * r, math.sin(a) * r * 0.7 - j * 0.15, j * 1.7 }
                wire.seg(s, prev, p)
                prev = p
            end
        end
        return { s = s, f = f }
    end

    local COL = { body = "#5d7f9e", stock = "#557796", flukes = "#43617c", spout = "#f1f8ff" }
    local SH = {
        body = kit.join({ { hide(0), COL.body }, { hide(1), "#4b6c8a" }, { pleats(), "#b9c8d6" } }),
        stock = stock(),
        flukes = flukes(),
        spout = spout(),
    }

    local function basis(heading, pitch)
        local h, p = math.rad(heading), math.rad(pitch)
        local fwd = { math.sin(h) * math.cos(p), math.cos(h) * math.cos(p), math.sin(p) }
        local up = { -math.sin(h) * math.sin(p), -math.cos(h) * math.sin(p), math.cos(p) }
        return fwd, up
    end
    local function shift(pose, v)
        return {
            lon = pose.lon + v[1] / (111320 * math.cos(math.rad(pose.lat))),
            lat = pose.lat + v[2] / 111320,
            alt = pose.alt + v[3],
        }
    end

    local function put(key, shape, color, pose)
        local m = B.models[key]
        if m then
            m:set(pose)
            return
        end
        pose.segments, pose.faces, pose.face_colors, pose.color, pose.sea = shape.s, shape.f, shape.c, color, true
        B.models[key] = ttymap.map.add_model(pose)
    end
    local function drop(key)
        if B.models[key] then
            B.models[key]:remove()
            B.models[key] = nil
        end
    end

    local function place(f, right, ahead, up)
        local h = math.rad(f.heading)
        local e = right * math.cos(h) + ahead * math.sin(h)
        local n = -right * math.sin(h) + ahead * math.cos(h)
        return f.lon + e / (111320 * math.cos(math.rad(f.lat))), f.lat + n / 111320, f.alt + up
    end

    local function pose(lon, lat, alt, h, p, r)
        return { lon = lon, lat = lat, alt = alt, heading = h, pitch = p, roll = r }
    end

    B.handles[1] = tps.on_step(function(f)
        B.t = B.t + math.min(f.dt, 0.1)
        local t = B.t
        local beat = t * 0.9 -- slow, heavy strokes
        local lon, lat, alt = place(
            f,
            pinned and 0 or 45 + 10 * math.sin(t * 0.11),
            pinned and 0 or 110 + 15 * math.sin(t * 0.07),
            (pinned and 0 or 18) + 2.5 * math.sin(beat - 1.2)
        )
        local heading = (f.heading + (pinned and 0 or 5 * math.sin(t * 0.11 + 1))) % 360
        local pitch = 2.5 * math.cos(beat - 1.2)
        local roll = 3 * math.sin(t * 0.25)
        put("body", SH.body, COL.body, pose(lon, lat, alt, heading, pitch, roll))
        -- tail stock bends at its root, the flukes bend further at its end
        local fwd = basis(heading, pitch)
        local root = shift({ lon = lon, lat = lat, alt = alt }, { -fwd[1] * 6, -fwd[2] * 6, -fwd[3] * 6 })
        local sp = pitch + 9 * math.sin(beat)
        put("stock", SH.stock, COL.stock, pose(root.lon, root.lat, root.alt, heading, sp, roll))
        local sf = basis(heading, sp)
        local end_ = shift(root, { -sf[1] * 8, -sf[2] * 8, -sf[3] * 8 })
        put(
            "flukes",
            SH.flukes,
            COL.flukes,
            pose(end_.lon, end_.lat, end_.alt, heading, sp + 16 * math.sin(beat - 0.7), roll)
        )
        -- blow every fifteen seconds
        local c = t % 15
        if c < 2.5 then
            local fwd0, up0 = basis(heading, pitch)
            local b = shift(
                { lon = lon, lat = lat, alt = alt },
                { fwd0[1] * 10.2 + up0[1] * 0.9, fwd0[2] * 10.2 + up0[2] * 0.9, fwd0[3] * 10.2 + up0[3] * 0.9 }
            )
            local grow = math.min(1, c / 0.5)
            put("spout", SH.spout, COL.spout, pose(b.lon, b.lat, b.alt - (1 - grow) * 10, heading, 0, 0))
        else
            drop("spout")
        end
    end)
    B.handles[2] = tps.on_change(function(f)
        if not f then
            for k in pairs(B.models) do
                drop(k)
            end
        end
    end)

    return tps.creature()
end

return M
