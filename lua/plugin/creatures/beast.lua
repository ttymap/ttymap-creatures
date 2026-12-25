-- plugin.creatures.beast — a winged four-legged beast: what the pegasus and the griffin are made from.
local kit = require("plugin.creatures.kit")
local wire = kit.wire

local M = {}

-- `spec`: name, scale, colours { body, wing, accent, legs }, and
-- head(s, f) / accent(s, f) to draw in body units (metres before scaling).
function M.make(spec)
    local S = spec.scale
    local function scale_shape(sh)
        local function mul(list)
            local out = {}
            for i, xs in ipairs(list) do
                local g = {}
                for j, x in ipairs(xs) do
                    g[j] = x * S
                end
                out[i] = g
            end
            return out
        end
        return { s = mul(sh.s), f = mul(sh.f) }
    end

    local function body()
        local s, f = {}, {}
        kit.tube(
            f,
            { { 0, -0.95, 0.02 }, { 0, -0.6, 0.05 }, { 0, 0, 0.05 }, { 0, 0.55, 0.08 }, { 0, 0.85, 0.15 } },
            { 0.2, 0.36, 0.4, 0.38, 0.26 },
            8
        )
        -- an outline, so it still draws as a shape from far off
        wire.seg(s, { 0, -0.95, 0.22 }, { 0, 0.85, 0.42 })
        wire.seg(s, { 0, -0.95, -0.18 }, { 0, 0.85, -0.1 })
        spec.head(s, f)
        return scale_shape({ s = s, f = f })
    end

    local function accent()
        local s, f = {}, {}
        spec.accent(s, f)
        return scale_shape({ s = s, f = f })
    end

    -- A feathered wing out to `side` from the shoulder at the origin.
    local function wing(side)
        local s, f = {}, {}
        local root_f, root_b = { side * 0.1, 0.25, 0 }, { side * 0.1, -0.45, 0 }
        local elbow = { side * 0.9, 0.3, 0.05 }
        local wrist = { side * 1.6, 0.15, 0.05 }
        wire.face(f, { root_f, elbow, { side * 0.9, -0.6, 0 }, root_b })
        wire.face(f, { elbow, wrist, { side * 1.6, -0.55, 0 }, { side * 0.9, -0.6, 0 } })
        local tip = { side * 2.4, -0.25, 0 }
        wire.face(f, { wrist, tip, { side * 2.1, -0.65, 0 }, { side * 1.6, -0.55, 0 } })
        wire.seg(s, root_f, elbow)
        wire.seg(s, elbow, wrist)
        wire.seg(s, wrist, tip)
        for k = 0, 6 do
            local x = 0.9 + k * 0.22
            wire.seg(s, { side * x, 0.05, 0.01 }, { side * (x + 0.15), -0.68 + k * 0.02, 0.01 })
        end
        return scale_shape({ s = s, f = f })
    end

    -- Legs at gallop phase `ph`: front pair reaching forward, hind pair back.
    local function legs(ph)
        local s, f = {}, {}
        local tips = {}
        for _, l in ipairs({ { -1, 0.55, 0 }, { 1, 0.55, 0.5 }, { -1, -0.65, 1.6 }, { 1, -0.65, 2.1 } }) do
            local front = l[2] > 0
            local swing = math.sin(ph + l[3]) * 0.45
            local a1 = (front and 0.9 or -0.8) + swing
            local a2 = a1 + (front and -1.6 or 1.2) + swing * 0.5
            local hip = { l[1] * 0.2, l[2], -0.15 }
            local knee = { hip[1], hip[2] + math.sin(a1) * 0.45, hip[3] - math.cos(a1) * 0.45 }
            local foot = { hip[1], knee[2] + math.sin(a2) * 0.45, knee[3] - math.cos(a2) * 0.45 }
            kit.tube(f, { hip, knee, foot }, { 0.11, 0.07, 0.05 }, 5)
            tips[#tips + 1] = foot
        end
        if spec.feet then spec.feet(s, f, tips) end
        return scale_shape({ s = s, f = f })
    end

    local SH = { body = body(), accent = accent(), lw = wing(-1), rw = wing(1) }

    local B = {}
    function B.new(pinned)
        local tps = kit.hooks()
        local sp = kit.space()
        local st = { t = 0 }
        tps.on_step(function(f)
            local dt = f.dt or 0.04
            st.t = st.t + dt
            local t = st.t
            local lon, lat, alt, heading = kit.follow(
                st,
                f,
                pinned,
                spec.right or 45,
                30 + 10 * math.sin(t * 0.23),
                8 + 4 * math.sin(t * 0.31),
                1.2
            )
            local ph = t * (spec.beat or 1.3) * 2 * math.pi
            local rise = math.sin(ph - 0.8) * 0.12 * S
            local pose = { lon = lon, lat = lat, alt = alt + rise, heading = heading, pitch = 0, roll = 0 }
            sp.put("body", SH.body, spec.colors.body, pose)
            sp.put("accent", SH.accent, spec.colors.accent, pose)
            sp.drop("legs")
            sp.put(
                "legs",
                legs(t * 3),
                spec.colors.legs,
                { lon = lon, lat = lat, alt = alt + rise, heading = heading, pitch = 0, roll = 0 }
            )
            local wl, wa, wz =
                kit.place({ lon = lon, lat = lat, alt = alt + rise, heading = heading }, 0, 0.35 * S, 0.3 * S)
            local flap = 38 * math.sin(ph)
            sp.put(
                "lw",
                SH.lw,
                spec.colors.wing,
                { lon = wl, lat = wa, alt = wz, heading = heading, pitch = 0, roll = flap }
            )
            sp.put(
                "rw",
                SH.rw,
                spec.colors.wing,
                { lon = wl, lat = wa, alt = wz, heading = heading, pitch = 0, roll = -flap }
            )
        end)
        tps.on_change(function(f)
            if not f then sp.clear() end
        end)
        return tps.creature()
    end
    return B
end

return M
