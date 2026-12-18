local wezterm = require("wezterm")
local action = wezterm.action

-- Tried in this order when rebuilding the split tree. grow moves the split
-- bar toward the second child, which grows the first child.
local AXES = {
    { pos = "left", size = "width", grow = "Right", shrink = "Left" },
    { pos = "top", size = "height", grow = "Down", shrink = "Up" },
}

-- Equalize all panes: each column gets equal width, each row within a column gets
-- equal height. Weights are column/row group counts so mixed split orientations
-- produce the expected N-ary equal-split layout.
--
-- WezTerm's AdjustPaneSize targets the nearest ancestor split in the internal tree,
-- which may differ from our reconstructed tree (multiple binary trees produce the same
-- pixel layout). We probe with +1 adjustments to discover which boundary each pane
-- actually targets, verifying by checking that panes on BOTH sides of the intended
-- boundary are affected. This ensures adjustments hit the correct split bar.
local function equalize_tab(window)
    local tab = window:active_tab()
    local initial_panes = tab:panes_with_info()
    if #initial_panes <= 1 then
        return
    end

    local active_idx = 0
    for _, pi in ipairs(initial_panes) do
        if pi.is_active then
            active_idx = pi.index
        end
    end

    -- First split edge along axis that puts every pane fully on one side.
    local function split_on(ps, axis)
        local edges = {}
        for _, p in ipairs(ps) do
            edges[p[axis.pos] + p[axis.size]] = true
        end
        local sorted = {}
        for e in pairs(edges) do
            table.insert(sorted, e)
        end
        table.sort(sorted)
        for _, e in ipairs(sorted) do
            local first, second = {}, {}
            for _, p in ipairs(ps) do
                if p[axis.pos] + p[axis.size] <= e then
                    table.insert(first, p)
                elseif p[axis.pos] >= e then
                    table.insert(second, p)
                end
            end
            if #first + #second == #ps and #first > 0 and #second > 0 then
                return first, second
            end
        end
    end

    -- Reconstruct the binary split tree from pane positions. Leaves have no axis.
    local function build_tree(ps)
        if #ps > 1 then
            for _, axis in ipairs(AXES) do
                local first_ps, second_ps = split_on(ps, axis)
                if first_ps then
                    local first, second = build_tree(first_ps), build_tree(second_ps)
                    local node = { axis = axis, first = first, second = second, width = first.width, height = first.height }
                    node[axis.size] = first[axis.size] + second[axis.size]
                    return node
                end
            end
        end
        return { pane = ps[1], width = ps[1].width, height = ps[1].height }
    end

    -- Rightmost/bottommost pane in subtree (second-child path — cascade absorber).
    local function far_pane(node)
        if not node.axis then
            return node.pane
        end
        return far_pane(node.second)
    end

    local function collect_panes(node, out)
        out = out or {}
        if not node.axis then
            table.insert(out, node.pane)
        else
            collect_panes(node.first, out)
            collect_panes(node.second, out)
        end
        return out
    end

    -- Columns (or rows) a subtree splits into along axis.
    local function count_groups(node, axis)
        if node.axis == axis then
            return count_groups(node.first, axis) + count_groups(node.second, axis)
        end
        return 1
    end

    -- Snapshot pane sizes keyed by index.
    local function snapshot()
        local s = {}
        for _, pi in ipairs(tab:panes_with_info()) do
            s[pi.index] = { width = pi.width, height = pi.height }
        end
        return s
    end

    -- Probe from a candidate pane to see if it targets the intended boundary.
    -- Returns "grow"/"shrink"/nil: the effect of axis.grow on the candidate.
    -- verify_idx: a pane on the OTHER side whose size must also change.
    local function probe(candidate_idx, axis, verify_idx)
        local before = snapshot()
        window:perform_action(action.ActivatePaneByIndex(candidate_idx), tab:active_pane())
        window:perform_action(action.AdjustPaneSize({ axis.grow, 1 }), tab:active_pane())
        local after = snapshot()

        local cand_delta = after[candidate_idx][axis.size] - before[candidate_idx][axis.size]
        local verify_delta = after[verify_idx][axis.size] - before[verify_idx][axis.size]

        window:perform_action(action.AdjustPaneSize({ axis.shrink, 1 }), tab:active_pane())

        if cand_delta ~= 0 and verify_delta ~= 0 and cand_delta ~= verify_delta then
            return cand_delta > 0 and "grow" or "shrink"
        end
        return nil
    end

    -- Move a boundary by delta (positive grows the first child), adjusting from
    -- the first candidate whose probe hits that boundary.
    local function try_adjust(candidates, delta, axis)
        for _, c in ipairs(candidates) do
            local result = probe(c.index, axis, c.verify)
            if result then
                window:perform_action(action.ActivatePaneByIndex(c.index), tab:active_pane())
                -- axis.grow grows the first child exactly when it grows a first-side
                -- candidate or shrinks a second-side one.
                local grow = (c.first_side == (result == "grow")) == (delta > 0)
                window:perform_action(
                    action.AdjustPaneSize({ grow and axis.grow or axis.shrink, math.abs(delta) }),
                    tab:active_pane()
                )
                return true
            end
        end
        return false
    end

    -- BFS: process one boundary at a time, re-reading between each.
    for _ = 1, #initial_panes - 1 do
        local tree = build_tree(tab:panes_with_info())

        -- Find shallowest unbalanced split (BFS).
        local queue = { tree }
        local adjusted = false
        while #queue > 0 and not adjusted do
            local node = table.remove(queue, 1)
            if node.axis then
                local first, second, size = node.first, node.second, node.axis.size
                local first_groups = count_groups(first, node.axis)
                local second_groups = count_groups(second, node.axis)
                local total = first[size] + second[size]
                local target = math.floor(total * first_groups / (first_groups + second_groups))
                local delta = target - first[size]
                if delta ~= 0 then
                    local candidates = {}
                    for _, p in ipairs(collect_panes(first)) do
                        table.insert(candidates, { index = p.index, first_side = true, verify = far_pane(second).index })
                    end
                    for _, p in ipairs(collect_panes(second)) do
                        table.insert(candidates, { index = p.index, first_side = false, verify = far_pane(first).index })
                    end
                    adjusted = try_adjust(candidates, delta, node.axis)
                end
                if not adjusted then
                    table.insert(queue, first)
                    table.insert(queue, second)
                end
            end
        end
        if not adjusted then
            break
        end
    end

    window:perform_action(action.ActivatePaneByIndex(active_idx), tab:active_pane())
end

-- Split and equalize all panes in the current tab
local function split_and_equalize(direction)
    return wezterm.action_callback(function(window, pane)
        if direction == "vertical" then
            window:perform_action(action.SplitPane({ direction = "Down" }), pane)
        else
            window:perform_action(action.SplitPane({ direction = "Right" }), pane)
        end
        equalize_tab(window)
    end)
end

return {
    equalize = wezterm.action_callback(function(window)
        equalize_tab(window)
    end),
    close_and_equalize = wezterm.action_callback(function(window, pane)
        window:perform_action(action.CloseCurrentPane({ confirm = false }), pane)
        equalize_tab(window)
    end),
    split_and_equalize = split_and_equalize,
}
