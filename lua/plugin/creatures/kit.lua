-- plugin.creatures.kit — what the creatures share: the wireframe helpers
-- of `plugin.tps.wire`, and stand-ins for `plugin.tps`'s hooks so that a
-- creature can be stepped by a flight or by a fixed spot alike.

local M = { wire = require("plugin.tps.wire") }

-- Hooks with `plugin.tps`'s `on_step` / `on_change` shape. `creature()`
-- turns what was hooked into `{ step = fn(f, frame), clear = fn() }`.
function M.hooks()
    local steps, changes = {}, {}
    local none = { remove = function() end }
    local h = {}
    function h.on_step(fn) steps[#steps + 1] = fn; return none end
    function h.on_change(fn) changes[#changes + 1] = fn; return none end
    function h.current() return nil end
    function h.creature()
        return {
            step = function(f, frame) for _, fn in ipairs(steps) do fn(f, frame) end end,
            clear = function() for _, fn in ipairs(changes) do fn(nil) end end,
        }
    end
    return h
end

-- A creature's own models, each kept under a key and moved by `put`.
function M.space()
    local S = { models = {} }
    function S.put(key, shape, color, pose)
        local m = S.models[key]
        if m then m:set(pose); return end
        pose.segments, pose.faces, pose.color, pose.sea = shape.s, shape.f, color, true
        S.models[key] = ttymap.map.add_model(pose)
    end
    function S.drop(key)
        if S.models[key] then S.models[key]:remove(); S.models[key] = nil end
    end
    function S.clear()
        for key in pairs(S.models) do S.drop(key) end
    end
    return S
end

-- `right`, `ahead` and `up` metres from `f`, in its heading.
function M.place(f, right, ahead, up)
    local h = math.rad(f.heading)
    local east = right * math.cos(h) + ahead * math.sin(h)
    local north = -right * math.sin(h) + ahead * math.cos(h)
    return f.lon + east / (111320 * math.cos(math.rad(f.lat))), f.lat + north / 111320, f.alt + up
end

-- Ahead and up for a heading and pitch, as east, north, up vectors.
function M.basis(heading, pitch)
    local h, p = math.rad(heading), math.rad(pitch)
    return { math.sin(h) * math.cos(p), math.cos(h) * math.cos(p), math.sin(p) },
        { -math.sin(h) * math.sin(p), -math.cos(h) * math.sin(p), math.cos(p) }
end

-- A pose moved by `v` metres east, north and up.
function M.shift(pose, v)
    return {
        lon = pose.lon + v[1] / (111320 * math.cos(math.rad(pose.lat))),
        lat = pose.lat + v[2] / 111320,
        alt = pose.alt + v[3],
        heading = pose.heading, pitch = pose.pitch, roll = pose.roll,
    }
end

-- A ring of `n` points round the y axis at `y`: half-width `w`, half-height `h`.
function M.ring(n, y, w, h, z)
    local pts = {}
    for i = 1, n do
        local a = 2 * math.pi * (i - 1) / n
        pts[i] = { w * math.cos(a), y, (z or 0) + h * math.sin(a) }
    end
    return pts
end

return M
