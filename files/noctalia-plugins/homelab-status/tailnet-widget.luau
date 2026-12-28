local state = noctalia.state.get("tailnet") or { status = "loading", peers = {} }

local RED = "#FF949D"
local GREEN = "#3DFF5C"

local function render()
  local children = {
    ui.glyph({ key = "icon", name = "network", color = state.status == "error" and RED or "on_surface" }),
  }
  local tooltip

  if state.status == "loading" then
    table.insert(children, ui.label({ key = "status", text = "…", color = "on_surface_variant" }))
    tooltip = "Loading tailnet devices"
  elseif state.status == "error" then
    table.insert(children, ui.label({ key = "status", text = "ERR", color = RED }))
    tooltip = "Tailnet: " .. tostring(state.message or "request failed")
  else
    -- only nodes that aren't in their expected state are shown in the bar
    for _, node in ipairs(state.unexpected or {}) do
      table.insert(children, ui.label({
        key = "node-" .. node.name,
        text = node.name,
        color = node.connected and GREEN or RED,
      }))
    end

    local lines = {}
    for _, peer in ipairs(state.peers or {}) do
      table.insert(lines, peer.name .. (peer.connected and "  UP" or "  DOWN"))
    end
    tooltip = #lines == 0 and "No tailnet devices" or table.concat(lines, "\n")
  end

  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.setVisible(true)
  barWidget.render(container({ gap = 6, align = "center" }, children))
  barWidget.setTooltip(tooltip)
end

noctalia.state.watch("tailnet", function(value)
  state = value
  render()
end)
noctalia.setUpdateInterval(30000)
render()

function update()
  state = noctalia.state.get("tailnet") or state
  render()
end

function onClick()
  local revision = noctalia.state.get("refresh-tailnet") or 0
  noctalia.state.set("refresh-tailnet", revision + 1)
end
