local DiscountedItems = {}

local function buildDiscounts()
    DiscountedItems = {}
    if not Config.GeneralDiscounts then return end

    local keys = {}
    for itemName, _ in pairs(Config.doctorItems) do
        table.insert(keys, itemName)
    end

    local count = math.floor(#keys * (Config.DiscountItemPercent or 0.25))
    if count < 1 then count = 1 end

    for i = #keys, 2, -1 do
        local j = math.random(i)
        keys[i], keys[j] = keys[j], keys[i]
    end

    for i = 1, math.min(count, #keys) do
        DiscountedItems[keys[i]] = true
    end
end

Citizen.CreateThread(function()
    buildDiscounts()
    while true do
        Citizen.Wait(Config.DiscountRefreshMs or (2 * 60 * 60 * 1000))
        buildDiscounts()
    end
end)

local function toNumber(value)
    if type(value) == "number" then
        return value
    end
    if type(value) == "string" then
        return tonumber(value) or 0
    end
    if type(value) == "table" then
        return tonumber(value.money or value.cash or value.amount or value.value) or 0
    end
    return 0
end

local function buildItems()
    local items = {}
    local defaultStock = tonumber(Config.GeneralStockPerItem) or 150

    for itemName, itemData in pairs(Config.doctorItems) do
        local price = toNumber(itemData.price)
        if Config.GeneralDiscounts and DiscountedItems[itemName] then
            local pct = (Config.DiscountPercent or 25) / 100.0
            local discounted = math.floor(price * (1.0 - pct))
            if discounted < 1 then discounted = 1 end
            price = discounted
        end
        items[itemName] = {
            category = itemData.category,
            imgsrc = itemData.imgsrc,
            price = price,
            label = itemData.label,
            description = itemData.description,
            isDiscounted = Config.GeneralDiscounts and DiscountedItems[itemName] == true or false,
            originalPrice = itemData.price,
            stockRemaining = defaultStock,
            limit = itemData.limit
        }
    end

    return items
end

RegisterNetEvent("swiffy_doctor_store:openMenu")
AddEventHandler("swiffy_doctor_store:openMenu", function()
    local src = source
    local items = buildItems()
    TriggerEvent("swiffy_menu_base:setItems", src, items)
    TriggerClientEvent("swiffy_doctor_store:openMenu", src)
end)
