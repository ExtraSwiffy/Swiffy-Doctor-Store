RedEM = exports["redem_roleplay"]:RedEM()

DataView = DataView  -- use the global from inventory

local isInventoryOpen = false




function ShowButcherSellNavigationPrompts()
    if not butcherPrompt then
        butcherPrompt = {}
        butcherPrompt.lb = CreatePrompt("Sell", 0x43DBF61F)  -- x button
        butcherPrompt.back = CreatePrompt1("Back", 0x156F7119)  -- B button
    end
    for _, prompt in pairs(butcherPrompt) do
        PromptSetEnabled(prompt, true)
        PromptSetVisible(prompt, true)
    end
end

function HideButcherSellNavigationPrompts()
    if butcherPrompt then
        for _, prompt in pairs(butcherPrompt) do
            PromptSetEnabled(prompt, false)
            PromptSetVisible(prompt, false)
        end
    end
end

-- Butcher NPC and prompt system
local spawnedNPCs = {}
local butcherPrompt
local butcherPromptGroup = GetRandomIntInRange(0, 0xffffff)

-- Deletes existing NPCs
local function deleteSpawnedNPCs()
    for _, npc in pairs(spawnedNPCs) do
        if DoesEntityExist(npc) then
            DeleteEntity(npc)
        end
    end
    spawnedNPCs = {}
end


-- Robust ped spawn helper (replace your spawnNPC / spawnNPCsFromConfig)
local function toNumber(v)
    if v == nil then return nil end
    if type(v) == "number" then return v end
    if type(v) == "string" then return tonumber(v) end
    return nil
end

local function extractCoords(coords)
    -- Try common shapes: vector3 userdata / table with .x .y .z / array-like
    if not coords then return nil, nil, nil end
    local x = toNumber(coords.x) or toNumber(coords[1])
    local y = toNumber(coords.y) or toNumber(coords[2])
    local z = toNumber(coords.z) or toNumber(coords[3])
    if x and y and z then return x, y, z end

    -- Last resort: try to parse a string "x, y, z"
    if type(coords) == "string" then
        local sx, sy, sz = coords:match("([-+]?%d+%.?%d*),%s*([-+]?%d+%.?%d*),%s*([-+]?%d+%.?%d*)")
        return tonumber(sx), tonumber(sy), tonumber(sz)
    end

    return nil, nil, nil
end

local function safeRequestModel(hash)
    RequestModel(hash)
    local tries = 0
    while not HasModelLoaded(hash) and tries < 50 do
        Citizen.Wait(100)
        tries = tries + 1
    end
    return HasModelLoaded(hash)
end

-- Improved spawnNPC
local function spawnNPC(npcData)
    if not npcData then
        print("^1[spawnNPC] npcData is nil^7")
        return
    end

    local modelHash
    if type(npcData.model) == "number" then
        modelHash = npcData.model
    else
        modelHash = GetHashKey(tostring(npcData.model))
    end

    if not modelHash then
        print("^1[spawnNPC] invalid model for npcData: "..tostring(npcData.model).."^7")
        return
    end

    -- ensure model loads
    if not safeRequestModel(modelHash) then
        print("^1[spawnNPC] failed to load model: "..tostring(npcData.model).."^7")
        return
    end

    local x, y, z = extractCoords(npcData.coords)
    if not x or not y or not z then
        print("^1[spawnNPC] invalid coords for model "..tostring(npcData.model).." coords: "..tostring(npcData.coords).."^7")
        return
    end

    local heading = toNumber(npcData.heading) or 0.0

    -- Try CreatePed (FiveM style) first, then fallback to native if needed
    local npc = nil
    if CreatePed then
        -- some versions expect: CreatePed(modelHash, x, y, z, heading, isNetwork, thisScriptCheck)
        local ok, err = pcall(function()
            npc = CreatePed(modelHash, x, y, z, heading, false, false)
        end)
        if not ok then
            npc = nil
        end
    end

    -- Fallback: CreatePed_2 native (works on many RedM setups)
    if (not npc or not DoesEntityExist(npc)) then
        -- native signature: CreatePed_2(hash, x, y, z, heading, unknownBool, unknownBool, unknownBool, unknownBool)
        -- we pass booleans that commonly work: false, false, true, true
        local ok, res = pcall(function()
            return Citizen.InvokeNative(0xD49F9B0955C367DE, modelHash, x, y, z, heading, false, false, true, true)
        end)
        if ok then npc = res end
    end

    if not npc or not DoesEntityExist(npc) then
        print("^1[spawnNPC] Failed to spawn ped for model "..tostring(npcData.model).." at "..tostring(x)..","..tostring(y)..","..tostring(z).."^7")
        return
    end

-- Make ped visible/solid and safe
SetModelAsNoLongerNeeded(modelHash)
SetEntityVisible(npc, true)
SetEntityInvincible(npc, true)
SetBlockingOfNonTemporaryEvents(npc, true)
SetEntityCanBeDamaged(npc, false)

-- ✅ Give ped time to settle on ground before freezing
Citizen.CreateThread(function()
    Citizen.Wait(10000) -- half a second, adjust if needed
    if DoesEntityExist(npc) then
        FreezeEntityPosition(npc, true)
    end
end)

-- Optionally set outfit preset
pcall(function() SetPedOutfitPreset(npc, 0) end)

    -- Animation: prefer given animDict/animName, otherwise scenario
    if npcData.animDict and npcData.animName then
        RequestAnimDict(npcData.animDict)
        local tries = 0
        while not HasAnimDictLoaded(npcData.animDict) and tries < 50 do
            Citizen.Wait(50)
            tries = tries + 1
        end
        if HasAnimDictLoaded(npcData.animDict) then
            TaskPlayAnim(npc, npcData.animDict, npcData.animName, 8.0, -8.0, -1, 1, 0, false, false, false)
        else
            TaskStartScenarioInPlace(npc, "store_butcher_idles", 0, true)
        end
    else
        TaskStartScenarioInPlace(npc, "store_butcher_idles", 0, true)
    end

    -- Speech bank (if present)
    if npcData.speechBank and npcData.speechName then
        pcall(function()
            Citizen.InvokeNative(0xED00D72F81CF7278, npc, npcData.speechBank) -- set speech bank
            PlayAmbientSpeech1(npc, npcData.speechName, "Speech_Params_Force")
        end)
    end

    table.insert(spawnedNPCs, npc)
    print(("^2[spawnNPC] Spawned %s at %.2f, %.2f, %.2f (heading %.2f)^7"):format(tostring(npcData.model), x, y, z, heading))
end

-- spawnNPCsFromConfig (keeps the same behavior, using the improved spawnNPC)
local function spawnNPCsFromConfig()
    deleteSpawnedNPCs()
    for _, npcData in pairs(Config.DoctorStores or {}) do spawnNPC(npcData) end
end


local holdPrompt
local butcherPrompt
local butcherPromptGroup
local butcherPrompt1
local holdCompleted = false

-- Setup Prompts
function SetupButcherPrompts()
    if not butcherPromptGroup then
        butcherPromptGroup = GetRandomIntInRange(0, 0xFFFFFF)
    end

    if not holdPrompt then
        holdPrompt = PromptRegisterBegin()
        PromptSetControlAction(holdPrompt, 0xF84FA74F) -- Right Mouse / Aim
        PromptSetText(holdPrompt, CreateVarString(10, 'LITERAL_STRING', "Doctor"))
        PromptSetHoldMode(holdPrompt, true)
        PromptSetEnabled(holdPrompt, false)
        PromptSetVisible(holdPrompt, false)
        PromptRegisterEnd(holdPrompt)
    end

    if not butcherPrompt then
        butcherPrompt = PromptRegisterBegin()
        PromptSetControlAction(butcherPrompt, 0xCEFD9220) -- E
        PromptSetText(butcherPrompt, CreateVarString(10, 'LITERAL_STRING', "Sell"))
        PromptSetHoldMode(butcherPrompt, true)
        PromptSetGroup(butcherPrompt, butcherPromptGroup)
        PromptSetEnabled(butcherPrompt, false)
        PromptSetVisible(butcherPrompt, false)
        PromptRegisterEnd(butcherPrompt)
    end

    if not butcherPromptBuy then
        butcherPromptBuy = PromptRegisterBegin()
        PromptSetControlAction(butcherPromptBuy, 0xE8342FF2) -- e.g., another key
        PromptSetText(butcherPromptBuy, CreateVarString(10, 'LITERAL_STRING', "Buy"))
        PromptSetHoldMode(butcherPromptBuy, true)
        PromptSetGroup(butcherPromptBuy, butcherPromptGroup)
        PromptSetEnabled(butcherPromptBuy, false)
        PromptSetVisible(butcherPromptBuy, false)
        PromptRegisterEnd(butcherPromptBuy)
    end
end



-- Wait for player, spawn NPCs, and setup prompts
Citizen.CreateThread(function()
    while not NetworkIsPlayerActive(PlayerId()) or not DoesEntityExist(PlayerPedId()) do
        Citizen.Wait(100)
    end

    Citizen.Wait(2000)
    spawnNPCsFromConfig()
    SetupButcherPrompts() -- << make sure prompts are created here
    print("^2[swiffy_inventory] NPCs spawned, prompts ready.^7")
end)

-- Proximity + prompt interaction
Citizen.CreateThread(function()
    while true do
        local waitTime = 1000
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local closestNPC = nil
        local closestDistance = 3.0

        -- Find closest NPC
        for _, npc in pairs(spawnedNPCs) do
            if DoesEntityExist(npc) then
                local dist = #(playerCoords - GetEntityCoords(npc))
                if dist < closestDistance then
                    closestDistance = dist
                    closestNPC = npc
                end
            end
        end

        if closestNPC then
            waitTime = 5

            -- Hide all prompts if menu is open
            if isInventoryOpen then
                PromptSetVisible(holdPrompt, false)
                PromptSetEnabled(holdPrompt, false)
                PromptSetVisible(butcherPrompt, false)
                PromptSetEnabled(butcherPrompt, false)
                PromptSetVisible(butcherPromptBuy, false)
                PromptSetEnabled(butcherPromptBuy, false)
                --PromptSetVisible(butcherPromptClothes, false)
                --PromptSetEnabled(butcherPromptClothes, false)
                --PromptSetVisible(butcherPromptOutfit, false)
                --PromptSetEnabled(butcherPromptOutfit, false)
                
            else
                -- Step 1: standalone hold prompt
                if not holdCompleted then
                    PromptSetVisible(holdPrompt, true)
                    PromptSetEnabled(holdPrompt, true)
                    PromptSetVisible(butcherPrompt, false)
                    PromptSetEnabled(butcherPrompt, false)
                    PromptSetVisible(butcherPromptBuy, false)
                    PromptSetEnabled(butcherPromptBuy, false)
                    --PromptSetVisible(butcherPromptClothes, false)
                    --PromptSetEnabled(butcherPromptClothes, false)
                    --PromptSetVisible(butcherPromptOutfit, false)
                    --PromptSetEnabled(butcherPromptOutfit, false)
                    

                    if PromptHasHoldModeCompleted(holdPrompt) then
                        holdCompleted = true
                        PromptSetVisible(holdPrompt, false)
                        PromptSetEnabled(holdPrompt, false)

                        -- Show group prompts
                        PromptSetVisible(butcherPrompt, true)
                        PromptSetEnabled(butcherPrompt, true)
                        PromptSetVisible(butcherPromptBuy, true)
                        PromptSetEnabled(butcherPromptBuy, true)
                        --PromptSetVisible(butcherPromptClothes, true)
                       -- PromptSetEnabled(butcherPromptClothes, true)
                       -- PromptSetVisible(butcherPromptOutfit, true)
                       -- PromptSetEnabled(butcherPromptOutfit, true)
                        
                    end
                else
                    -- Step 2: group active prompts
                    PromptSetActiveGroupThisFrame(
                        butcherPromptGroup,
                        CreateVarString(10, 'LITERAL_STRING', "Doctor")
                    )
                    PromptSetVisible(butcherPrompt, true)
                    PromptSetEnabled(butcherPrompt, true)
                    PromptSetVisible(butcherPromptBuy, true)
                    PromptSetEnabled(butcherPromptBuy, true)
                    --PromptSetVisible(butcherPromptClothes, true)
                    --PromptSetEnabled(butcherPromptClothes, true)
                   -- PromptSetVisible(butcherPromptOutfit, true)
                   -- PromptSetEnabled(butcherPromptOutfit, true)
                    

                    -- Sell menu
                    if PromptHasHoldModeCompleted(butcherPrompt) then
                        isInventoryOpen = true
                        PromptSetVisible(butcherPrompt, false)
                        PromptSetEnabled(butcherPrompt, false)

                        local sellCategory = GetNPCSellCategory(closestNPC)
                        exports['swiffy_inventory']:OpenInventory(sellCategory)


                        -- NPC speech
                        for _, npcData in pairs(Config.DoctorStores) do
                            if GetEntityModel(closestNPC) == GetHashKey(npcData.model) then
                                play_ambient_speech_from_entity(
                                    closestNPC,
                                    npcData.speechBank,
                                    npcData.speechNameSell,
                                    "speech_params_force",
                                    0
                                )
                                break
                            end
                        end

                        -- NPC camera for Sell menu
                        local npcCoords = GetEntityCoords(closestNPC)
                        local npcHeading = GetEntityHeading(closestNPC)
                        local offsetDistance = 2.0
                        local camCoords = vector3(
                            npcCoords.x - math.sin(math.rad(npcHeading)) * offsetDistance,
                            npcCoords.y + math.cos(math.rad(npcHeading)) * offsetDistance,
                            npcCoords.z + 0.6
                        )
                        currentCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
                        SetCamCoord(currentCam, camCoords.x, camCoords.y, camCoords.z)
                        PointCamAtCoord(currentCam, npcCoords.x, npcCoords.y, npcCoords.z + 0.4)
                        SetCamFov(currentCam, 25.0)
                        SetCamActive(currentCam, true)
                        RenderScriptCams(true, false, 0, true, true)
                    end

                    -- Buy menu (swiffy_menu_base)
                    if PromptHasHoldModeCompleted(butcherPromptBuy) then
                        isInventoryOpen = true
                        PromptSetVisible(butcherPromptBuy, false)
                        PromptSetEnabled(butcherPromptBuy, false)

                        TriggerServerEvent("swiffy_doctor_store:openMenu")

                        -- NPC speech
                        for _, npcData in pairs(Config.DoctorStores) do
                            if GetEntityModel(closestNPC) == GetHashKey(npcData.model) then
                                play_ambient_speech_from_entity(
                                    closestNPC,
                                    npcData.speechBank,
                                    npcData.speechNameBuy,
                                    "speech_params_force",
                                    0
                                )
                                break
                            end
                        end

                        -- NPC camera for Buy menu
                        local npcCoords = GetEntityCoords(closestNPC)
                        local npcHeading = GetEntityHeading(closestNPC)
                        local offsetDistance = 2.0
                        local camCoords = vector3(
                            npcCoords.x - math.sin(math.rad(npcHeading)) * offsetDistance,
                            npcCoords.y + math.cos(math.rad(npcHeading)) * offsetDistance,
                            npcCoords.z + 0.6
                        )
                        currentCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
                        SetCamCoord(currentCam, camCoords.x, camCoords.y, camCoords.z)
                        PointCamAtCoord(currentCam, npcCoords.x, npcCoords.y, npcCoords.z + 0.4)
                        SetCamFov(currentCam, 25.0)
                        SetCamActive(currentCam, true)
                        RenderScriptCams(true, false, 0, true, true)
                    end

                    -- Clothing menu
if PromptHasHoldModeCompleted(butcherPromptClothes) then
    PromptSetVisible(butcherPromptClothes, false)
    PromptSetEnabled(butcherPromptClothes, false)

    print("^3[DEBUG] Sending LoadClothes event to server^7")

    local storeKey = nil
    local npcCoords = GetEntityCoords(closestNPC)
    local tolerance = 2.0 -- distance to match NPC with store

    -- Determine which store this NPC belongs to based on proximity
    for key, npcData in pairs(Config.DoctorStores) do
        if #(npcCoords - npcData.coords) <= tolerance then
            storeKey = key
            -- Play NPC speech for clothing menu
            play_ambient_speech_from_entity(
                closestNPC,
                npcData.speechBank,
                npcData.speechNameClothes,
                "speech_params_force",
                0
            )
            break
        end
    end

    if storeKey then
        local insidePos = Config.ClothingRooms[storeKey].inside
        local outsidePos = Config.ClothingRooms[storeKey].outside
        local roomCam = Config.ClothingRooms[storeKey].camera

        -- Teleport player inside
        SetEntityCoords(PlayerPedId(), insidePos.x, insidePos.y, insidePos.z, false, false, false, true)
        SetEntityHeading(PlayerPedId(), insidePos.w)

        -- Open clothing menu with proper camera
        TriggerEvent("rdr_clothes_store:OpenClothingMenu", ClothesCacheFromServer, outsidePos, roomCam)
    else
        print("^1[DEBUG] No storeKey found for this NPC^7")
    end
end
end
end

-- Outfit menu
if PromptHasHoldModeCompleted(butcherPromptOutfit) then
    PromptSetVisible(butcherPromptOutfit, false)
    PromptSetEnabled(butcherPromptOutfit, false)

    print("^3[DEBUG] Opening Outfit Menu^7")

    local storeKey = nil
    local npcCoords = GetEntityCoords(closestNPC)
    local tolerance = 2.0

    -- Match NPC to store
    for key, npcData in pairs(Config.DoctorStores) do
        if #(npcCoords - npcData.coords) <= tolerance then
            storeKey = key

            -- Optional NPC voice line
            play_ambient_speech_from_entity(
                closestNPC,
                npcData.speechBank,
                npcData.speechNameOutfit or npcData.speechNameClothes,
                "speech_params_force",
                0
            )
            break
        end
    end

    if storeKey then
        -- Directly open outfits menu (NO teleport, NO camera)
        TriggerEvent('rdr_clothes_store:OpenOutfits')
        isInventoryOpen = true
    else
        print("^1[DEBUG] No storeKey found for Outfit menu^7")
    end
end


            -- Optional: Close interaction (back button)
            if isInventoryOpen then
                if Citizen.InvokeNative(0xC92AC953F0A982AE, butcherPromptBuy) or IsControlJustPressed(0, 0x156F7119) then
                    CloseButcherInteraction()
                    holdCompleted = false
                    isInventoryOpen = false
                end
            end
        else
            -- Not near NPC, hide everything
            holdCompleted = false
            isInventoryOpen = false
            PromptSetVisible(holdPrompt, false)
            PromptSetEnabled(holdPrompt, false)
            PromptSetVisible(butcherPrompt, false)
            PromptSetEnabled(butcherPrompt, false)
            PromptSetVisible(butcherPromptBuy, false)
            PromptSetEnabled(butcherPromptBuy, false)
            --PromptSetVisible(butcherPromptClothes, false)
            --PromptSetEnabled(butcherPromptClothes, false)
            --PromptSetVisible(butcherPromptOutfit, false)
            --PromptSetEnabled(butcherPromptOutfit, false)
            
        end

        Citizen.Wait(waitTime)
    end
end)





function GetNPCSellCategory(npc)
    for _, data in pairs(Config.ButcherNPCs or {}) do
        if GetEntityModel(npc) == GetHashKey(data.model) then
            return "doctor"
        end
    end

    for _, data in pairs(Config.DoctorStores or {}) do
        if GetEntityModel(npc) == GetHashKey(data.model) then
            return "doctor"
        end
    end

    return "doctor" -- fallback
end




-- Function to close butcher interaction and camera
function CloseButcherInteraction()
    isInventoryOpen = false
    if currentCam and DoesCamExist(currentCam) then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(currentCam, false)
        currentCam = nil
    end
    SetNuiFocus(false, false)
    PromptSetVisible(holdPrompt, false)
    PromptSetEnabled(holdPrompt, true) -- re-enable for next time
end






local created_blips = {}

function createBlipForNPC(npcData)
    if not npcData.blipIcon or not npcData.blipName then return end

    local blipId = Citizen.InvokeNative(0x554D9D53F696D002, GetHashKey("BLIP_STYLE_PICKUP"), npcData.coords.x, npcData.coords.y, npcData.coords.z)

    -- Apply blip modifiers and set blip sprite
    SetBlipSprite(blipId, npcData.blipIcon, 0)
    
    -- Set blip name
    Citizen.InvokeNative(0x9CB1A1623062F402, blipId, npcData.blipName)

    -- Store the created blip for future reference
    created_blips[blipId] = true
end

function createBlipsFromConfig()
    for _, npcData in pairs(Config.DoctorStores) do
        createBlipForNPC(npcData)
    end
end

-- Initialize blips when needed
Citizen.CreateThread(function()
    Citizen.Wait(10000) -- Delay to ensure map and game elements are loaded
    createBlipsFromConfig()
end)


function play_ambient_speech_from_entity(entity_id, sound_ref_string, sound_name_string, speech_params_string, speech_line)
    if not DoesEntityExist(entity_id) or IsEntityDead(entity_id) or not NetworkHasControlOfEntity(entity_id) then
        return
    end

    local struct = DataView.ArrayBuffer(128)
    local sound_name = Citizen.InvokeNative(0xFA925AC00EB830B9, 10, "LITERAL_STRING", sound_name_string, Citizen.ResultAsLong())
    local sound_ref = Citizen.InvokeNative(0xFA925AC00EB830B9, 10, "LITERAL_STRING", sound_ref_string, Citizen.ResultAsLong())
    local speech_params = GetHashKey(speech_params_string)
    local sound_name_BigInt = DataView.ArrayBuffer(16)
    sound_name_BigInt:SetInt64(0, sound_name)
    local sound_ref_BigInt = DataView.ArrayBuffer(16)
    sound_ref_BigInt:SetInt64(0, sound_ref)
    local speech_params_BigInt = DataView.ArrayBuffer(16)
    speech_params_BigInt:SetInt64(0, speech_params)
    struct:SetInt64(0, sound_name_BigInt:GetInt64(0))
    struct:SetInt64(8, sound_ref_BigInt:GetInt64(0))
    struct:SetInt32(16, speech_line or 0)
    struct:SetInt64(24, speech_params_BigInt:GetInt64(0))
    struct:SetInt32(32, 0)
    struct:SetInt32(40, 1)
    struct:SetInt32(48, 1)
    struct:SetInt32(56, 1)
    Citizen.InvokeNative(0x8E04FEDD28D42462, entity_id, struct:Buffer())
end

function GetClosestNPC()
    local playerCoords = GetEntityCoords(PlayerPedId())
    local closestNPC = nil
    local closestDistance = -1

    for _, npc in pairs(spawnedNPCs) do
        local npcCoords = GetEntityCoords(npc)
        local distance = #(playerCoords - npcCoords)

        if closestDistance == -1 or distance < closestDistance then
            closestDistance = distance
            closestNPC = npc
        end
    end

    return closestNPC
end

function CloseInventorySell()
    isInventoryOpen = false
    if DoesCamExist(currentCam) then
        DestroyCam(currentCam, false)
    end
    SetNuiFocus(false, false)
    DisplayHud(true)
    DisplayRadar(true)
    HideButcherSellNavigationPrompts()
end

RegisterNetEvent("swiffy_doctor_store:menuClosed")
AddEventHandler("swiffy_doctor_store:menuClosed", function()
    isInventoryOpen = false
    holdCompleted = false
    if DoesCamExist(currentCam) then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(currentCam, false)
        currentCam = nil
    end
    DisplayHud(true)
    DisplayRadar(true)
end)


-- Create the individual prompt for controller
function CreatePrompt(text, control)
    local prompt = PromptRegisterBegin()
    PromptSetControlAction(prompt, control)
    PromptSetText(prompt, CreateVarString(10, 'LITERAL_STRING', text))
    PromptSetEnabled(prompt, true)
    PromptSetVisible(prompt, true)
    PromptSetStandardMode(prompt, true)
    PromptRegisterEnd(prompt)
    return prompt
end

function CreatePrompt1(text, control)
    local prompt = PromptRegisterBegin()
    PromptSetControlAction(prompt, control)
    PromptSetText(prompt, CreateVarString(10, 'LITERAL_STRING', text))
    PromptSetEnabled(prompt, true)
    PromptSetVisible(prompt, true)
    PromptSetStandardMode(prompt, true)
    PromptRegisterEnd(prompt)
    return prompt
end

-- Cleanup when resource stops
AddEventHandler("onResourceStop", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    -- Delete NPCs
    deleteSpawnedNPCs()

    -- Delete prompts if they exist
    if butcherPrompt and PromptIsValid(butcherPrompt) then
        PromptDelete(butcherPrompt)
        butcherPrompt = nil
    end
    if butcherPromptBuy and PromptIsValid(butcherPromptBuy) then
        PromptDelete(butcherPromptBuy)
        butcherPromptBuy = nil
    end

    -- Remove blips
    for blipId, _ in pairs(created_blips) do
        if DoesBlipExist(blipId) then
            RemoveBlip(blipId)
        end
    end
    created_blips = {}

    print("^3[ButcherScript]^7 Cleaned up NPCs, prompts, and blips on resource stop.")
end)

-- Cleanup on resource start (handles dev restarts)
AddEventHandler("onResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    -- Delete lingering prompts
    if butcherPrompt and PromptIsValid(butcherPrompt) then
        PromptDelete(butcherPrompt)
        butcherPrompt = nil
    end
    if butcherPromptBuy and PromptIsValid(butcherPromptBuy) then
        PromptDelete(butcherPromptBuy)
        butcherPromptBuy = nil
    end

    -- Clear NPC list just in case
    deleteSpawnedNPCs()

    -- Clear blips
    for blipId, _ in pairs(created_blips) do
        if DoesBlipExist(blipId) then
            RemoveBlip(blipId)
        end
    end
    created_blips = {}

    print("^3[ButcherScript]^7 Cleared leftover NPCs, prompts, and blips on resource start.")
end)
