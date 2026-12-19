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

return M
