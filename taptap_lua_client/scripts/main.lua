-- TapTap制造 (UrhoX + Lua 5.4) Unified Game Entry Module (v1.2.0)
-- Wires all 5 shared JSON tables, 9 pure-function Phase 1-4 core modules,
-- stateful GameController, UrhoX 3D Slab shader driver, and SaveManager v3.

package.path = "./?.lua;./?/init.lua;" .. package.path

local DataLoader = require("scripts.data_loader")
local Valuation = require("scripts.core.valuation")
local GradingEngine = require("scripts.core.grading_engine")
local PackWeigher = require("scripts.core.pack_weigher")
local AppraisalEngine = require("scripts.core.appraisal_engine")
local CraftSession = require("scripts.core.craft_session")
local MarketEngine = require("scripts.core.market_engine")
local AuctionEngine = require("scripts.core.auction_engine")
local GachaDisplay = require("scripts.core.gacha_display")
local MuseumFestival = require("scripts.core.museum_festival")
local SaveManager = require("scripts.save_manager")
local GameController = require("scripts.game_controller")
local UrhoXSlabController = require("scripts.urhox_slab_controller")

local PixelSlabApp = {}

function PixelSlabApp.init(data_dir, urho_node, urho_material)
    local db = DataLoader.load_all(data_dir or "data")
    PixelSlabApp.db = db
    PixelSlabApp.modules = {
        valuation = Valuation,
        grading = GradingEngine,
        pack = PackWeigher,
        appraisal = AppraisalEngine,
        craft = CraftSession,
        market = MarketEngine,
        auction = AuctionEngine,
        gacha = GachaDisplay,
        museum = MuseumFestival,
        save = SaveManager,
        game_controller = GameController,
        urhox_slab = UrhoXSlabController,
    }
    PixelSlabApp.controller = GameController.new(db)
    PixelSlabApp.slab_controller = UrhoXSlabController.new(urho_node, urho_material)
    PixelSlabApp.state = PixelSlabApp.controller.state
    PixelSlabApp.state.active_festival = MuseumFestival.get_active_festival(PixelSlabApp.state.day)
    return PixelSlabApp
end

return PixelSlabApp
