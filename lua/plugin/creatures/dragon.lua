-- plugin.creatures.dragon — an eastern dragon: a long jade body that
-- coils as it swims, antlers, whiskers, a mane, and a pearl in its claws.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local SIDES = 10
local N = 26 -- body segments
local STEP = 5.5 -- metres between segment centres

local function ringY(r, y, zs, xs)
    local pts = {}
    for i = 1, SIDES do
        local a = 2 * math.pi * (i - 1) / SIDES
        pts[i] = { (xs or 1) * r * math.cos(a), y, (zs or 1) * r * math.sin(a) }
    end
    return pts
end

local function radius(i)
    -- thick behind the neck, tapering to a thin tail
    local u = i / N
    return 1.2 + 4.2 * math.sin(math.pi * math.min(1, (u + 0.12) * 0.95)) ^ 0.8
end

local function segment(i)
    local s, f = {}, {}
    local r1, r2 = radius(i - 0.5), radius(i + 0.5)
    local front, back = ringY(r1 * 1.04, STEP * 1.05, 0.85), ringY(r2 * 1.04, -STEP * 1.05, 0.85)
    wire.ring(s, front)
    for k = 1, SIDES, 2 do
        wire.seg(s, front[k], back[k])
    end
    wire.band(f, back, front)
    -- scale lattice: diagonals both ways round the sides and belly
    local mid = ringY((r1 + r2) / 2, 0, 0.85)
    for k = 1, SIDES do
        local j = k % SIDES + 1
        wire.seg(s, front[k], mid[j])
        wire.seg(s, mid[j], back[k])
    end
    -- serrated dorsal fin, two teeth a segment
    local h = math.max(1.0, r1 * 0.75)
    local top = r1 * 0.85
    for _, y in ipairs({ STEP * 0.5, -STEP * 0.2 }) do
        local tooth = { { 0, y, top }, { 0, y - STEP * 0.55, top + h }, { 0, y - STEP * 0.7, top } }
        wire.face(f, tooth)
        wire.seg(s, tooth[1], tooth[2])
        wire.seg(s, tooth[2], tooth[3])
    end
    return { s = s, f = f }
end

local function head()
    local s, f = {}, {}
    local rings = {
        ringY(4.6, -3, 0.85),
        ringY(5.4, 1, 0.9),
        ringY(4.4, 5, 0.75, 1.05),
        ringY(3.0, 9, 0.6, 1.1),
        ringY(2.2, 12, 0.55, 1.15),
    }
    for k, r in ipairs(rings) do
        if k > 1 then wire.band(f, rings[k - 1], r) end
    end
    wire.cone(f, rings[#rings], { 0, 13.5, 0.4 })
    wire.ring(s, rings[3])
    wire.ring(s, rings[5])
    -- brow ridges
    wire.face(f, { { -4.5, 3, 3.2 }, { -1, 6, 3.8 }, { -1.5, 2, 4.8 } })
    wire.face(f, { { 4.5, 3, 3.2 }, { 1, 6, 3.8 }, { 1.5, 2, 4.8 } })
    -- open lower jaw
    local jaw = { { -2.8, 0, -2.5 }, { 2.8, 0, -2.5 }, { 1.6, 11, -4.5 }, { -1.6, 11, -4.5 } }
    wire.face(f, jaw)
    wire.ring(s, jaw)
    -- teeth
    for x = -1.4, 1.4, 0.7 do
        wire.seg(s, { x, 10.5, -1.4 }, { x, 10.5, -2.6 })
    end
    -- mane spikes behind the head
    for k = -2, 2 do
        local x = k * 1.8
        wire.face(f, { { x, -1, 3.5 - math.abs(k) * 0.6 }, { x * 1.4, -7, 6.5 - math.abs(k) }, { x, -3, 2.5 } })
    end
    return { s = s, f = f }
end

local function gold_head()
    local s, f = {}, {}
    for _, side in ipairs({ -1, 1 }) do
        -- tall antlers swept back, three tines each
        local base = { side * 2, 0, 4.5 }
        local a1, a2, tip = { side * 2.8, -2.5, 10 }, { side * 3.6, -5.5, 15 }, { side * 4.2, -9, 20 }
        wire.seg(s, base, a1)
        wire.seg(s, a1, a2)
        wire.seg(s, a2, tip)
        wire.seg(s, a1, { side * 5.5, -1.5, 12.5 })
        wire.seg(s, a2, { side * 6.5, -4.5, 17.5 })
        wire.seg(s, a2, { side * 1.5, -6, 18.5 })
        wire.face(f, { base, { side * 3.2, 0, 4.5 }, a1 })
        wire.face(f, { a1, { side * 3.6, -2.5, 10 }, a2 })
        -- whiskers: long S-curves from the snout, streaming back
        local prev = { side * 2.3, 12, 0.5 }
        for k = 1, 12 do
            local p = { side * (2.3 + k * 1.6 + 2 * math.sin(k * 0.6)), 12 - k * 3.4, 0.5 - 2.5 * math.sin(k * 0.45) }
            wire.seg(s, prev, p)
            prev = p
        end
        -- beard tufts under the jaw
        for k = 0, 3 do
            local o = { side * (1 + k * 0.6), 8 - k * 2, -4.5 }
            wire.seg(s, o, { side * (2 + k * 1.2), 4 - k * 2.5, -9 - k * 0.5 })
        end
    end
    -- flowing mane: strands from the crown, swept back and up
    for k = 0, 13 do
        local x = (k - 6.5) * 0.9
        local o = { x, 2 - math.abs(x) * 0.3, 4 - math.abs(x) * 0.25 }
        local len = 9 + (k % 3) * 3
        local m1 = { x * 1.5, o[2] - len * 0.5, o[3] + 3 + (k % 2) * 2 }
        local m2 = { x * 1.9, o[2] - len, o[3] + 1.5 + (k % 3) }
        wire.seg(s, o, m1)
        wire.seg(s, m1, m2)
        if k % 2 == 0 then wire.face(f, { o, m1, { x * 1.2, o[2] - len * 0.3, o[3] } }) end
    end
    return { s = s, f = f }
end

local function eyes()
    local s, f = {}, {}
    for _, side in ipairs({ -1, 1 }) do
        local c = { side * 3.9, 5.2, 2.6 }
        wire.face(f, {
            { c[1], c[2] + 1.2, c[3] },
            { c[1] + side * 0.6, c[2], c[3] + 0.7 },
            { c[1], c[2] - 1.2, c[3] },
            { c[1] + side * 0.6, c[2], c[3] - 0.7 },
        })
    end
    return { s = s, f = f }
end

local function limb(f, s, a, b, r1, r2)
    local d = { b[1] - a[1], b[2] - a[2], b[3] - a[3] }
    local len = math.sqrt(d[1] ^ 2 + d[2] ^ 2 + d[3] ^ 2)
    d = { d[1] / len, d[2] / len, d[3] / len }
    local up = math.abs(d[3]) < 0.9 and { 0, 0, 1 } or { 1, 0, 0 }
    local u = { d[2] * up[3] - d[3] * up[2], d[3] * up[1] - d[1] * up[3], d[1] * up[2] - d[2] * up[1] }
    local ul = math.sqrt(u[1] ^ 2 + u[2] ^ 2 + u[3] ^ 2)
    u = { u[1] / ul, u[2] / ul, u[3] / ul }
    local v = { d[2] * u[3] - d[3] * u[2], d[3] * u[1] - d[1] * u[3], d[1] * u[2] - d[2] * u[1] }
    local function sq(c, r)
        local t = {}
        for k = 0, 5 do
            local an = 2 * math.pi * k / 6
            local cu, cv = r * math.cos(an), r * math.sin(an)
            t[k + 1] = { c[1] + u[1] * cu + v[1] * cv, c[2] + u[2] * cu + v[2] * cv, c[3] + u[3] * cu + v[3] * cv }
        end
        return t
    end
    local A, B = sq(a, r1), sq(b, r2)
    wire.band(f, A, B)
    wire.ring(s, A)
    wire.ring(s, B)
end

local function legs(r)
    local s, f = {}, {}
    -- reaching forward, claws open: poised to grab
    for _, side in ipairs({ -1, 1 }) do
        local hip = { side * r * 0.75, -1, -r * 0.3 }
        local knee = { side * (r + 2.2), 5, -r - 1.5 }
        local foot = { side * (r + 1.8), 11, -r + 0.2 }
        limb(f, s, hip, knee, 2.0, 1.5)
        limb(f, s, knee, foot, 1.5, 1.1)
        for c = -1.5, 1.5 do
            local knuckle = { foot[1] + c * 0.9, foot[2] + 1.6, foot[3] + 0.3 }
            local tip = { foot[1] + c * 1.6, foot[2] + 3.4, foot[3] - 1.2 + math.abs(c) * 0.5 }
            wire.face(f, {
                { foot[1] + c * 0.5 - 0.5, foot[2], foot[3] },
                { foot[1] + c * 0.5 + 0.5, foot[2], foot[3] },
                knuckle,
            })
            wire.face(
                f,
                { { knuckle[1] - 0.4, knuckle[2], knuckle[3] }, { knuckle[1] + 0.4, knuckle[2], knuckle[3] }, tip }
            )
            wire.seg(s, foot, knuckle)
            wire.seg(s, knuckle, tip)
        end
    end
    return { s = s, f = f }
end

local function tail_fin()
    local s, f = {}, {}
    -- a brush-like tuft: strands fanning back, a few filled flames
    for k = 0, 16 do
        local a = (k / 16 - 0.5) * 2.4
        local len = 10 + 6 * math.cos(a * 1.3) + (k % 3) * 2
        local tip = { len * 0.45 * math.sin(a), -2 - len, len * 0.55 * math.sin(a * 0.7 + 0.4) }
        local mid = { tip[1] * 0.45, -2 - len * 0.5, tip[3] * 0.6 + 1 }
        wire.seg(s, { 0, -1, 0 }, mid)
        wire.seg(s, mid, tip)
        if k % 3 == 0 then wire.face(f, { { 0, -1, 0.6 }, mid, tip, { mid[1] * 0.6, mid[2], mid[3] - 1 } }) end
    end
    return { s = s, f = f }
end

local function pearl()
    local s, f = {}, {}
    local rs = {}
    for k = 0, 6 do
        local a = math.pi * k / 6
        local r = math.max(0.15, 2.6 * math.sin(a))
        local t = {}
        for i = 1, 10 do
            local b = 2 * math.pi * i / 10
            t[i] = { r * math.cos(b), r * math.sin(b), -2.6 * math.cos(a) }
        end
        rs[#rs + 1] = t
    end
    for k = 2, #rs do
        wire.band(f, rs[k - 1], rs[k])
    end
    wire.ring(s, rs[4])
    return { s = s, f = f }
end

local SHAPES =
    { head = head(), gold = gold_head(), eyes = eyes(), fin = tail_fin(), pearl = pearl(), body = {}, legs = {} }
for i = 1, N do
    SHAPES.body[i] = segment(i)
end
local LEGS_AT = { [4] = true, [15] = true }
for i in pairs(LEGS_AT) do
    SHAPES.legs[i] = legs(radius(i))
end

local BODY = {}
for i = 1, N do
    BODY[i] = (i % 2 == 0) and "#1f7a4d" or "#2d9a62"
end
local GOLD, HEAD, EYES = "#f4b400", "#38b277", "#ff3030"
-- what moves as one: the head whole, its gold and eyes for the head you ride, a segment with its legs
SHAPES.whole = kit.join({ { SHAPES.head, HEAD, false }, { SHAPES.gold, GOLD }, { SHAPES.eyes, EYES } })
SHAPES.crown = kit.join({ { SHAPES.gold, GOLD }, { SHAPES.eyes, EYES } })
for i, shape in pairs(SHAPES.legs) do
    SHAPES.body[i] = kit.join({ { SHAPES.body[i], BODY[i] }, { shape, GOLD, false } })
end

local M = { name = "Dragon" }

-- Its drawings, for the dragon you ride (`plugin.creatures.aircraft.dragon`).
M.parts = {
    SHAPES = SHAPES,
    BODY = BODY,
    GOLD = GOLD,
    N = N,
    STEP = STEP,
    radius = radius,
    HEAD = HEAD,
    PEARL = "#e8fbff",
}

-- A new dragon: `step(f)` each frame with `f` as `plugin.tps`'s `on_step`
-- gives a flight, `clear()` to take it away. Pinned, its head holds `f`'s
-- spot; otherwise it chases a spot beside the flight.
function M.new(pinned)
    local tps = kit.hooks()
    local D = { t = 0, models = {}, handles = {} }
    local function place(f, right, ahead, up)
        local h = math.rad(f.heading)
        local e = right * math.cos(h) + ahead * math.sin(h)
        local n = -right * math.sin(h) + ahead * math.cos(h)
        return f.lon + e / (111320 * math.cos(math.rad(f.lat))), f.lat + n / 111320, f.alt + up
    end

    local O -- local metric origin
    local function toxyz(lon, lat, alt) return { (lon - O.lon) * 111320 * O.c, (lat - O.lat) * 111320, alt } end
    local function tolla(p) return O.lon + p[1] / (111320 * O.c), O.lat + p[2] / 111320, p[3] end

    local function put(key, shape, color, pose)
        local m = D.models[key]
        if m then
            m:set(pose)
            return
        end
        pose.segments, pose.faces, pose.face_colors, pose.color, pose.sea = shape.s, shape.f, shape.c, color, true
        D.models[key] = ttymap.map.add_model(pose)
    end

    local function clear()
        for k, m in pairs(D.models) do
            m:remove()
            D.models[k] = nil
        end
        D.head, O, D.trail = nil, nil, nil
    end

    local K, C = 1.8, 1.9 -- spring and damping of the head chasing its spot
    local TRAIL_MAX = 400

    -- Point at arc distance `dist` back along the trail.
    local function along(dist)
        local tr = D.trail
        local acc = 0
        for k = #tr, 2, -1 do
            local a, b = tr[k], tr[k - 1]
            local seg = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
            if acc + seg >= dist and seg > 1e-6 then
                local u = (dist - acc) / seg
                return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u }
            end
            acc = acc + seg
        end
        -- trail too short: extend straight back from its end
        local last, dir = tr[1], D.back
        return { last[1] + dir[1] * (dist - acc), last[2] + dir[2] * (dist - acc), last[3] + dir[3] * (dist - acc) }
    end

    local function orient(a, b) -- a ahead of b
        local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
        return math.deg(math.atan(dx, dy)) % 360, math.deg(math.atan(dz, math.sqrt(dx * dx + dy * dy)))
    end

    D.handles[1] = tps.on_step(function(f)
        local dt = math.min(f.dt, 0.1)
        D.t = D.t + dt
        local t = D.t
        if not O then O = { lon = f.lon, lat = f.lat, c = math.cos(math.rad(f.lat)) } end
        -- where the head wants to be: beside and ahead, weaving slowly
        local tgt = pinned and toxyz(place(f, 0, 0, 0))
            or toxyz(
                place(f, -55 + 15 * math.sin(t * 0.25), 110 + 15 * math.sin(t * 0.17), 20 + 8 * math.sin(t * 0.21))
            )
        local me = toxyz(f.lon, f.lat, f.alt)
        local pv = D.plane_prev
                and { (me[1] - D.plane_prev[1]) / dt, (me[2] - D.plane_prev[2]) / dt, (me[3] - D.plane_prev[3]) / dt }
            or { 0, 0, 0 }
        D.plane_prev = me
        if not D.head then
            D.head = { p = tgt, v = pv }
            D.trail = { tgt }
            local h = math.rad(f.heading)
            D.back = { -math.sin(h), -math.cos(h), 0 }
        end
        local H = D.head
        for k = 1, 3 do
            local a = K * (tgt[k] - H.p[k]) + C * (pv[k] - H.v[k])
            H.v[k] = H.v[k] + a * dt
            H.p[k] = H.p[k] + H.v[k] * dt
        end
        local tr = D.trail
        local lastp = tr[#tr]
        if (H.p[1] - lastp[1]) ^ 2 + (H.p[2] - lastp[2]) ^ 2 + (H.p[3] - lastp[3]) ^ 2 > 0.25 then
            tr[#tr + 1] = { H.p[1], H.p[2], H.p[3] }
            if #tr > TRAIL_MAX then table.remove(tr, 1) end
        end
        -- spine points: along the head's path, plus a wave travelling down the body
        local pts = {}
        for i = 0, N + 1 do
            local base = (i == 0) and { H.p[1], H.p[2], H.p[3] } or along(i * STEP)
            pts[i] = base
        end
        for i = 1, N + 1 do
            local a, b = pts[i - 1], pts[math.min(N + 1, i + 1)]
            local dx, dy = a[1] - b[1], a[2] - b[2]
            local l = math.sqrt(dx * dx + dy * dy) + 1e-6
            local amp = math.min(1, i / 4) * (5 + i * 0.4)
            local ph = t * 1.3 - i * 0.22
            pts[i] = {
                pts[i][1] + (-dy / l) * amp * math.sin(ph),
                pts[i][2] + (dx / l) * amp * math.sin(ph),
                pts[i][3] + amp * 0.6 * math.cos(ph * 0.8),
            }
        end
        local function pose_of(i)
            local a, b = pts[math.max(0, i - 1)], pts[i + 1]
            if i == 0 then
                a = { H.p[1] + H.v[1] * 0.05, H.p[2] + H.v[2] * 0.05, H.p[3] + H.v[3] * 0.05 }
                b = pts[1]
            end
            local hd, pt = orient(a, b)
            local bank = 0
            local lon, lat, alt = tolla(pts[i])
            return { lon = lon, lat = lat, alt = alt, heading = hd, pitch = pt, roll = bank }
        end
        local hp = pose_of(0)
        local function cp(p)
            return { lon = p.lon, lat = p.lat, alt = p.alt, heading = p.heading, pitch = p.pitch, roll = p.roll }
        end
        put("head", SHAPES.whole, GOLD, cp(hp))
        for i = 1, N do
            local p = pose_of(i)
            put("b" .. i, SHAPES.body[i], BODY[i], cp(p))
            if i == 4 then
                local r = radius(4)
                local hh, pp = math.rad(p.heading), math.rad(p.pitch)
                local x, y, z = -(r + 1.8), 14.5, -r - 0.5
                local e = x * math.cos(hh) + y * math.cos(pp) * math.sin(hh)
                local n = -x * math.sin(hh) + y * math.cos(pp) * math.cos(hh)
                local u = z + y * math.sin(pp)
                local q = cp(p)
                q.lon = q.lon + e / (111320 * math.cos(math.rad(q.lat)))
                q.lat = q.lat + n / 111320
                q.alt = q.alt + u
                q.heading = (t * 60) % 360
                put("pearl", SHAPES.pearl, "#e8fbff", q)
            end
            if i == N then put("fin", SHAPES.fin, GOLD, cp(p)) end
        end
    end)
    D.handles[2] = tps.on_change(function(f)
        if not f then clear() end
    end)

    return tps.creature()
end

return M
