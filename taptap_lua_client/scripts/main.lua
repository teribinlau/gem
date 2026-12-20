-- TapTap制造 (UrhoX + Lua 5.4) Unified Game Entry Module
-- Wires all 5 shared JSON tables and all 9 pure-function Phase 1-4 core modules
-- so the project drops straight into TapTap制造 UrhoX runtime + TDS clientCloud.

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

local PixelSlabApp = {}

function PixelSlabApp.init(data_dir)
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
    }
    PixelSlabApp.state = {
        save_version = 2,
        day = 1,
        weekday = 1,
        shop_tier = 1,
        gold = 4500,
        reputation = 0,
        stardust_tickets = 4,
        stardust_pity_count = 0,
        active_market_events = MarketEngine.roll_weekly_events(db.market_ticker_events, 2),
        active_festival = MuseumFestival.get_active_festival(1),
    }
    return PixelSlabApp
end

return PixelSlabApp
