Config = {}

Config.GeneralStockPerItem = 150

Config.GeneralDiscounts = false
Config.DiscountPercent = 25
Config.DiscountRefreshMs = 2 * 60 * 60 * 1000
Config.DiscountItemPercent = 0.25

--Config.CraftableItems = {

-- Define room positions in your config per store
Config.ClothingRooms = {
    valentine = { --vec4(-327.993774, 807.807068, 117.894188, 259.357391)
        inside = vec4(-2569.200439, 342.178314, 150.517685, 41.367695),  -- inside room
        --vec4(-2583.708740, 471.865662, 145.517471, 0.792556)
        outside = vec4(-325.678467, 805.727539, 117.881676, 228.046005), -- back outside
        camera = {
                        --vec3(-2571.125977, 343.466125, 151.523407)
            coords = vector3(-2571.125977, 343.466125, 151.523407),  -- adjust offset as needed
                        --vec3(-327.993774, 807.807068, 117.894188)
            pointAt = vector3(-2569.200439, 342.178314, 151.400000),
            fov = 55.0
        }
    }
}
Config.DoctorStores = {
    valentine = {
                -- vec4(-287.997131, 804.309082, 119.385994, 278.993103)
    coords = vector3(-287.997131, 804.309082, 118.385994),
    model = "u_m_m_valdoctor_01",
    --vec4(-2584.683105, 471.856873, 145.557938, 180.472855)
    heading = 278.993103,
    animDict = "amb_rest@world_human_cheer@female_a@idle_a",
    animName = "idle_b",
    speechBank = "0477_U_M_M_VALDOCTOR_01",
    speechNameBuy = "ACCEPT_CATALOG",   -- when buying
    speechNameGreeting = "CHAT_PEDTYPE_DIALOG",
    speechNamePurchase = "SELL_QUALITY_ITEM",
    speechNameClose = "GENERIC_GOODBYE",
    speechNameClothes = "CHAT_PEDTYPE_DIALOG",    -- when selling
    speechNameSell = "CHAT_SHOPKEEPER_GOSSIP",    -- when selling
    blipIcon = GetHashKey("blip_shop_doctor"),
    blipName = "Doctor",
    store = "valentine",
    camera = {
        heading = 101.3069,
        rot = vector3(-25.0, 0.0, 150.0),
        fov = 50.0
        },

        displayItems = {
            { 
                weapon = "WEAPON_MELEE_KNIFE", 
                coords = vector3(-282.700000, 779.900000, 119.550000),
                heading = 90.0,
                rotation = vector3(90, 90, 0)
            },
            { 
                weapon = "WEAPON_BOW_IMPROVED", 
                coords = vector3(-282.700000, 779.900000, 119.550000),
                heading = 70,
                rotation = vector3(90.0, 0.0, 70.0)
            },
            { 
                weapon = "WEAPON_REPEATER_CARBINE", 
                coords = vector3(-282.980000, 779.900000, 119.550000),
                heading = 100,
                rotation = vector3(60, 0, 0)
            }
        }
    },

}



Config.doctorItems = {
    ["consumable_tonic"] = {
        category = "Tonics",
        label = "Tonic",
        description = "Small Health Boost.",
        imgsrc = "items/consumable_tonic.png",
        price = 50,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },

    ["consumable_poison_tonic"] = {
        category = "Tonics",
        label = "Poison Tonic",
        description = "Small Health + Stamina Boost.",
        imgsrc = "items/consumable_poison_tonic.png",
        price = 80,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },

    ["consumable_potent_tonic"] = {
        category = "Tonics",
        label = "Potent Tonic",
        description = "Medium Health + Stamina boost.",
        imgsrc = "items/consumable_potent_tonic.png",
        price = 90,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },

    ["consumable_special_tonic"] = {
        category = "Tonics",
        label = "Special Tonic",
        description = "Medium Health + Stamina Boost.",
        imgsrc = "items/consumable_special_tonic.png",
        price = 100,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },







    ["consumable_medicine"] = {
        category = "Medicine",
        label = "Medicine",
        description = "Small Health Boost + Stamina.",
        imgsrc = "items/consumable_medicine.png",
        price = 80,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },

    ["consumable_potent_medicine"] = {
        category = "Medicine",
        label = "Potent Medicine",
        description = "Medium Health Boost + Stamina + Thirst.",
        imgsrc = "items/consumable_potent_medicine.png",
        price = 100,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },

    ["consumable_special_medicine"] = {
        category = "Medicine",
        label = "Special Medicine",
        description = "Medium Health Boost + Stamina + Thirst + Hunger.",
        imgsrc = "items/consumable_special_medicine.png",
        price = 125,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },

    ["consumable_health_serum"] = {
        category = "Medicine",
        label = "Health Serum",
        description = "Strongest Medicine Around Health + Stamina + Thirst + Hunger.",
        imgsrc = "items/consumable_health_serum.png",
        price = 250,
        objectModel = "w_melee_knife01", -- prop model to spawn on counter
        limit = 10  -- Make sure this exists!
    },


}

----------------------------------------------------------------------------Ammunition----------------------------------------------------------------------------


