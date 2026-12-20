-- TapTap制造 (UrhoX + Lua 5.4) Shared JSON Data Loader
-- Mirrors godot_client/autoload/data_registry.gd 1:1.

local json = require("scripts.lib.json")

local DataLoader = {}
DataLoader.__index = DataLoader

local function read_file(path)
    local f, err = io.open(path, "rb")
    if not f then error("DataLoader: cannot open " .. path .. " (" .. tostring(err) .. ")") end
    local content = f:read("*a")
    f:close()
    return content
end

function DataLoader.load_all(data_dir)
    data_dir = data_dir or "data"
    local self = setmetatable({}, DataLoader)

    local cards_doc = json.decode(read_file(data_dir .. "/cards_mvp30.json"))
    local defects_doc = json.decode(read_file(data_dir .. "/defects_catalog.json"))
    local slabs_doc = json.decode(read_file(data_dir .. "/slab_blueprints.json"))
    local econ_doc = json.decode(read_file(data_dir .. "/economy_tables.json"))
    local dlg_doc = json.decode(read_file(data_dir .. "/dialogues_day1_3.json"))

    self.factions = cards_doc.factions
    self.rarities = cards_doc.rarities
    self.cards = cards_doc.cards
    self.cards_by_id = {}
    for _, c in ipairs(self.cards) do
        self.cards_by_id[c.card_id] = c
    end

    self.tools = defects_doc.tools
    self.defects = defects_doc.defects
    self.defects_by_id = {}
    for _, d in ipairs(self.defects) do
        self.defects_by_id[d.defect_id] = d
    end

    self.blueprints = slabs_doc.blueprints
    self.blueprints_by_id = {}
    for _, b in ipairs(self.blueprints) do
        self.blueprints_by_id[b.blueprint_id] = b
    end

    self.grade_multipliers = econ_doc.grade_multipliers
    self.pop_multipliers = econ_doc.pop_multipliers
    self.shop_tiers = econ_doc.shop_tiers
    self.sealed_packs = econ_doc.sealed_packs
    self.workshop_upgrades = econ_doc.workshop_upgrades
    self.market_ticker_events = econ_doc.market_ticker_events
    self.npcs = dlg_doc.npcs
    self.story_events = dlg_doc.events
    return self
end

function DataLoader:get_shop_tier(tier_level)
    for _, t in ipairs(self.shop_tiers) do
        if t.tier == tier_level then return t end
    end
    return nil
end

return DataLoader
