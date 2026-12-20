-- TapTap制造 (Lua 5.4) Fast-Forwardable Auction Hall State Machine
-- 1:1 parity with godot_client/core/auction_engine.gd

local AuctionEngine = {}

local function roundi(x) return math.floor(x + 0.5) end

local function copy_t(t)
    if type(t) ~= "table" then return t end
    local r = {}
    for k, v in pairs(t) do r[k] = copy_t(v) end
    return r
end

function AuctionEngine.create_lot(lot_id, title, card_id, grade_key, start_price, lot_type, is_player_consignment)
    local mult = is_player_consignment and (1.25 + math.random() * 1.10) or (1.18 + math.random() * 0.77)
    local step = math.max(roundi(start_price * 0.08 / 10.0) * 10, 50)
    return {
        lot_id = lot_id,
        title = title,
        card_id = card_id,
        grade_key = grade_key,
        lot_type = lot_type,
        start_price = start_price,
        current_bid = start_price,
        bid_step = step,
        highest_bidder = "起拍价",
        is_player_high = false,
        is_player_consignment = is_player_consignment == true,
        ai_ceiling = math.max(roundi(start_price * mult), start_price + step * 2),
        state = "BID_ROUND",
        round_ticks = 0,
        last_log = "拍品登场！起拍价 " .. tostring(start_price),
    }
end

function AuctionEngine.place_player_bid(lot, custom_bid)
    local upd = copy_t(lot)
    if upd.state == "SOLD" then return { ok = false, lot = upd, reason = "already_sold" } end
    local min_bid = upd.current_bid + upd.bid_step
    local bid = (custom_bid and custom_bid > 0) and math.max(custom_bid, min_bid) or min_bid
    upd.current_bid = bid
    upd.highest_bidder = "玩家店铺"
    upd.is_player_high = true
    upd.state = "BID_ROUND"
    upd.round_ticks = 0
    upd.last_log = "你举牌出价 " .. tostring(bid) .. "！"
    return { ok = true, lot = upd, bid = bid }
end

function AuctionEngine.advance_tick(lot, ai_names)
    ai_names = ai_names or { "苏白代理", "海湾藏家", "京城财阀", "神秘富商" }
    local upd = copy_t(lot)
    if upd.state == "SOLD" then return upd end

    local should_ai = (not upd.is_player_consignment) and ((upd.current_bid + upd.bid_step) <= upd.ai_ceiling) and (upd.is_player_high or upd.round_ticks == 0)
    if upd.is_player_consignment and ((upd.current_bid + upd.bid_step) <= upd.ai_ceiling) then
        should_ai = true
    end
    if should_ai then
        upd.current_bid = upd.current_bid + upd.bid_step
        upd.highest_bidder = ai_names[(upd.round_ticks % #ai_names) + 1]
        upd.is_player_high = false
        upd.state = "BID_ROUND"
        upd.round_ticks = upd.round_ticks + 1
        upd.last_log = upd.highest_bidder .. " 跟进加价至 " .. tostring(upd.current_bid) .. "！"
        return upd
    end
    if upd.state == "BID_ROUND" then upd.state = "GOING_ONCE"
    elseif upd.state == "GOING_ONCE" then upd.state = "GOING_TWICE"
    elseif upd.state == "GOING_TWICE" then upd.state = "SOLD"
    end
    return upd
end

function AuctionEngine.auto_resolve_to_hammer(lot, player_max_bid)
    player_max_bid = player_max_bid or 0
    local upd = copy_t(lot)
    local safety = 0
    while upd.state ~= "SOLD" and safety < 80 do
        safety = safety + 1
        if (not upd.is_player_consignment) and (not upd.is_player_high) and player_max_bid > 0 then
            local next_p = upd.current_bid + upd.bid_step
            if next_p <= player_max_bid then
                upd = AuctionEngine.place_player_bid(upd, next_p).lot
                goto continue
            end
        end
        upd = AuctionEngine.advance_tick(upd)
        ::continue::
    end
    return upd
end

return AuctionEngine
