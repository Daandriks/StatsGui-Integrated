local format = require("scripts.format")
local logistic_network = require("scripts.logistic-network")
local production_flow = require("scripts.production-flow")

--- @type table<string, StatFunction>
local stats = {}

--- @param cell StatCell
--- @return double produced per minute
--- @return double consumed per minute
local function get_flows(surface, context, cell)
  local force, all = context.force, cell.quality == "all"
  local quality = not all and cell.quality or nil
  local statistics = cell.elem_type == "fluid" and force.get_fluid_production_statistics(surface)
    or force.get_item_production_statistics(surface)
  return production_flow.get(statistics, cell.name, "input", cell.period, quality, all),
    production_flow.get(statistics, cell.name, "output", cell.period, quality, all)
end

local flow_icons = {
  produced = "[img=virtual-signal/up-arrow]",
  consumed = "[img=virtual-signal/down-arrow]",
}

--- What is produced and consumed of a product, as far as the player wants to see it.
stats["product-flow"] = function(surface, context, cell)
  local produced, consumed = get_flows(surface, context, cell)
  local amounts = { produced = produced, consumed = consumed, net = produced - consumed }
  local texts, details = {}, { "" }
  for i, flow in ipairs(cell.flows) do
    local amount = amounts[flow]
    texts[i] = flow == "net" and format.signed(amount) or flow_icons[flow] .. format.short(amount)
    details[i + 1] = { "", i > 1 and "\n" or "", { "statsgui.flow-" .. flow, format.exact(amount) } }
  end
  return table.concat(texts, "  "), nil, details
end

stats["production-target"] = function(surface, context, cell)
  local produced = get_flows(surface, context, cell)
  return format.short(produced) .. " / " .. format.short(cell.amount),
    produced < cell.amount,
    { "statsgui.production-target-detail", format.exact(produced), format.exact(cell.amount) }
end

stats["tracked-stock"] = function(network, _, cell)
  local stock = logistic_network.get_stock(network, cell.name, cell.quality)
  local detail = { "", { "statsgui.stock-detail", format.exact(stock) } }
  if cell.amount then
    detail[#detail + 1] = { "", "\n", { "statsgui.minimum-detail", format.exact(cell.amount) } }
  end
  return format.short(stock), cell.amount ~= nil and stock < cell.amount, detail
end

stats["recipe-productivity"] = function(force, _, cell)
  local recipe = force.recipes[cell.name]
  return recipe and format.bonus(recipe.productivity_bonus)
end

return stats
