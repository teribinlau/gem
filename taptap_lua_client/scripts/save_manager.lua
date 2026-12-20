-- TapTap制造 (UrhoX + Lua 5.4) Save Manager (Save v3 Schema)
-- 1:1 compatible with godot_client/autoload/game_state.gd & TDS clientCloud JSON payloads.

local json = require("scripts.lib.json")

local SaveManager = {
    SAVE_VERSION = 3,
}

function SaveManager.default_state()
    return {
        save_version = SaveManager.SAVE_VERSION,
        day = 1,
        weekday = 1,
        shop_tier = 1,
        gold = 4500,
        reputation = 0,
        stardust_tickets = 4,
        craft_points = 2,
        control_mode = "rhythm",
        audio_offset_ms = 0,
        unlocked_tools = { "loupe_40x", "raking_light" },
        unlocked_blueprints = { "SLAB-001", "SLAB-002", "SLAB-003" },
        owned_upgrades = {},
        locked_blueprint_id = "",
        skill_levels = { steady_hand = 0, rhythm_flow = 0, eagle_eye = 0, auction_intel = 0 },
        inventory_cards = {},
        pop_registry = {},
        discovered_cards = {},
        discovered_fakes = {},
        stardust_pity_count = 0,
        display_wall_uids = {},
        museum_exhibit_uids = {},
        npc_affinity = {},
        completed_story_events = {},
        claimed_achievements = {},
        claimed_npc_gifts = {},
        zhouming_quest_done = false,
        no_ad_pass_active = false,
        next_uid = 1,
    }
end

function SaveManager.serialize(state)
    state.save_version = SaveManager.SAVE_VERSION
    return json.encode(state)
end

function SaveManager.deserialize(raw_json)
    local ok, parsed = pcall(json.decode, raw_json)
    if not ok or type(parsed) ~= "table" then
        return nil, "invalid_json"
    end
    local base = SaveManager.default_state()
    for k, v in pairs(parsed) do
        base[k] = v
    end
    return base, nil
end

function SaveManager.save_file(path, state)
    local f, err = io.open(path, "wb")
    if not f then return false, err end
    f:write(SaveManager.serialize(state))
    f:close()
    return true, nil
end

function SaveManager.load_file(path)
    local f, err = io.open(path, "rb")
    if not f then return nil, err end
    local raw = f:read("*a")
    f:close()
    return SaveManager.deserialize(raw)
end

return SaveManager
