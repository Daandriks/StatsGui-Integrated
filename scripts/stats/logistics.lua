local format = require("scripts.format")
local logistic_network = require("scripts.logistic-network")
local scan = require("scripts.scan")

--- @type table<string, StatFunction>
local stats = {}

-- ROBOTS

for _, kind in pairs({ "logistic", "construction" }) do
  local all, available = "all_" .. kind .. "_robots", "available_" .. kind .. "_robots"

  stats[kind .. "-robots-total"] = function(network)
    return format.count(network[all])
  end

  stats[kind .. "-robots-available"] = function(network)
    return format.count(network[available])
  end

  stats[kind .. "-robots-utilization"] = function(network)
    local total = network[all]
    return total > 0 and (format.ratio((total - network[available]) / total)) or nil
  end
end

stats["robot-speed"] = function(force)
  return format.bonus(force.worker_robots_speed_modifier)
end

stats["robot-cargo"] = function(force)
  return "+" .. format.exact(force.worker_robots_storage_bonus)
end

-- CONSTRUCTION

stats["construction-jobs"] = function(surface, context)
  local jobs = scan.get("construction", context.force, surface)
  if jobs then
    local detail = {
      "statsgui.construction-jobs-detail",
      format.exact(jobs.ghosts),
      format.exact(jobs.deconstruct),
      format.exact(jobs.upgrade),
    }
    return format.short(jobs.ghosts + jobs.deconstruct + jobs.upgrade), nil, detail
  end
end

--- At most this many products in a tooltip
local max_products = 10

--- @param products { name: string, quality: string, text: string }[]
--- @return LocalisedString
local function list_products(products)
  local lines = { "" }
  for i = 1, math.min(#products, max_products) do
    local product = products[i]
    local quality = product.quality ~= "normal" and product.quality ~= "all" and ",quality=" .. product.quality or ""
    local icon = "[item=" .. product.name .. quality .. "] "
    lines[i + 1] =
      { "", i > 1 and "\n" or "", icon, prototypes.item[product.name].localised_name, ": " .. product.text }
  end
  if #products > max_products then
    lines[#lines + 1] = { "", "\n", { "statsgui.more-products", #products - max_products } }
  end
  return lines
end

stats["missing-items"] = function(network, context)
  local result = scan.get("missing", context.force, context.surface)
  if not result then
    return nil
  end
  local missing, total = {}, 0
  for _, need in pairs(result.networks[network.network_id] or {}) do
    local amount = need.amount - network.get_item_count({ name = need.name, quality = need.quality })
    if amount > 0 then
      total = total + amount
      missing[#missing + 1] = { name = need.name, quality = need.quality, amount = amount, text = format.exact(amount) }
    end
  end
  if total == 0 then
    return "0"
  end
  table.sort(missing, function(a, b)
    if a.amount ~= b.amount then
      return a.amount > b.amount
    elseif a.name ~= b.name then
      return a.name < b.name
    end
    return a.quality < b.quality
  end)
  return "≈ " .. format.short(total), true, list_products(missing)
end

-- STORAGE

stats["low-stock"] = function(network, context)
  local low, has_minimum = {}, false
  for _, entry in ipairs(context.player_table.selections.stock.list) do
    if entry.amount then
      has_minimum = true
      local stock = logistic_network.get_stock(network, entry.name, entry.quality)
      if stock < entry.amount then
        local text = format.exact(stock) .. " / " .. format.exact(entry.amount)
        low[#low + 1] = { name = entry.name, quality = entry.quality, text = text }
      end
    end
  end
  if not has_minimum then
    return nil, nil, { "statsgui.no-minimum" }
  end
  return tostring(#low), #low > 0, #low > 0 and list_products(low) or nil
end

stats["storage-utilization"] = function(network, context)
  local result = scan.get("storage", context.force, context.surface)
  local slots = result and result.networks[network.network_id]
  if not slots or slots.total == 0 then
    return nil
  end
  local used = slots.total - slots.empty
  local text, percentage = format.ratio(used / slots.total)
  return text, percentage >= 95, { "statsgui.storage-detail", format.exact(used), format.exact(slots.total) }
end

-- TRAINS

--- The trains of a force on a surface, shared by the stats about trains.
local function get_trains(surface, context)
  local key = "trains/" .. context.force.index .. "/" .. surface.index
  local trains = context.cache[key]
  if not trains then
    trains = game.train_manager.get_trains({ force = context.force, surface = surface })
    context.cache[key] = trains
  end
  return trains
end

stats["trains-total"] = function(surface, context)
  return format.count(#get_trains(surface, context))
end

stats["trains-no-path"] = function(surface, context)
  local count = 0
  for _, train in pairs(get_trains(surface, context)) do
    if train.state == defines.train_state.no_path then
      count = count + 1
    end
  end
  return format.short(count), count > 0
end

local function needs_fuel(train)
  for _, movers in pairs(train.locomotives) do
    for _, locomotive in pairs(movers) do
      local burner = locomotive.burner
      if burner and burner.remaining_burning_fuel <= 0 and burner.inventory.is_empty() then
        return true
      end
    end
  end
  return false
end

stats["trains-no-fuel"] = function(surface, context)
  local count = 0
  for _, train in pairs(get_trains(surface, context)) do
    if needs_fuel(train) then
      count = count + 1
    end
  end
  return format.short(count), count > 0
end

-- NETWORKS

stats["networks-total"] = function(surface, context)
  return tostring(#logistic_network.get_all(context.force, surface))
end

return stats
