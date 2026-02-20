local StoreMenuActive = false
local GreetingInside = false
local LastGreetingAt = 0
local LastPurchaseSpeechAt = 0

local function buildCategories()
    local categories = {}
    local seen = {}
    for _, item in pairs(Config.doctorItems or {}) do
        if item.category and not seen[item.category] then
            table.insert(categories, item.category)
            seen[item.category] = true
        end
    end
    return categories
end

local function getClosestStoreNpc(maxDistance)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local bestStore, bestPed, bestDist = nil, nil, (maxDistance or 10.0)

    local ok, pedPool = pcall(function()
        return GetGamePool("CPed")
    end)
    if not ok or type(pedPool) ~= "table" then
        return nil, nil
    end

    for _, storeData in pairs(Config.DoctorStores or {}) do
        local storeCoords = storeData.coords
        if storeCoords then
            local storeDist = #(vector2(playerCoords.x, playerCoords.y) - vector2(storeCoords.x, storeCoords.y))
            if storeDist <= (maxDistance or 10.0) + 4.0 then
                local modelHash = GetHashKey(storeData.model)
                for _, ped in ipairs(pedPool) do
                    if DoesEntityExist(ped) and not IsEntityDead(ped) and GetEntityModel(ped) == modelHash then
                        local pedCoords = GetEntityCoords(ped)
                        local dist = #(playerCoords - pedCoords)
                        if dist < bestDist then
                            bestDist = dist
                            bestStore = storeData
                            bestPed = ped
                        end
                    end
                end
            end
        end
    end

    return bestStore, bestPed
end

local function playStoreSpeech(tag)
    if type(play_ambient_speech_from_entity) ~= "function" then return end
    local storeData, storePed = getClosestStoreNpc(10.0)
    if not storeData or not storePed then return end

    local line = storeData.speechNameBuy
    if tag == "greet" then
        line = storeData.speechNameGreeting or storeData.speechNameBuy
    elseif tag == "purchase" then
        line = storeData.speechNamePurchase or storeData.speechNameBuy
    elseif tag == "close" then
        line = storeData.speechNameClose or storeData.speechNameClothes or storeData.speechNameSell or storeData.speechNameBuy
    end
    if not line or not storeData.speechBank then return end

    play_ambient_speech_from_entity(
        storePed,
        storeData.speechBank,
        line,
        "speech_params_force",
        0
    )
end

local function openDoctorMenu()
    StoreMenuActive = true
    exports['swiffy_menu_base']:OpenMenu({
        title = 'Doctor',
        categories = buildCategories(),
        useCallbacks = true,
        useBaseHandlers = true,
        ownedText = { enabled = false }
    })
end

RegisterNetEvent('swiffy_doctor_store:openMenu')
AddEventHandler('swiffy_doctor_store:openMenu', function()
    openDoctorMenu()
end)

RegisterNetEvent("swiffy_menu_base:updateItemStock")
AddEventHandler("swiffy_menu_base:updateItemStock", function(itemName, _remaining)
    if not StoreMenuActive then return end
    if not itemName or not Config.doctorItems or not Config.doctorItems[itemName] then return end

    local cooldown = 800
    local now = GetGameTimer()
    if (now - LastPurchaseSpeechAt) < cooldown then
        return
    end
    LastPurchaseSpeechAt = now
    playStoreSpeech("purchase")
end)

AddEventHandler('swiffy_menu_base:closed', function()
    if StoreMenuActive then
        playStoreSpeech("close")
    end
    StoreMenuActive = false
    TriggerEvent('swiffy_doctor_store:menuClosed')
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(250)
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local greetingDistance = 5.0
        local greetingCooldownMs = 12000

        local inGreetingZone = false
        for _, storeData in pairs(Config.DoctorStores or {}) do
            if storeData.coords then
                local dist = #(vector2(playerCoords.x, playerCoords.y) - vector2(storeData.coords.x, storeData.coords.y))
                if dist < greetingDistance then
                    inGreetingZone = true
                    break
                end
            end
        end

        if inGreetingZone and not GreetingInside and not StoreMenuActive then
            local now = GetGameTimer()
            if (now - LastGreetingAt) >= greetingCooldownMs then
                LastGreetingAt = now
                playStoreSpeech("greet")
            end
        end

        GreetingInside = inGreetingZone
    end
end)
