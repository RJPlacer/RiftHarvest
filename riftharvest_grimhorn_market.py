#!/usr/bin/env python3
"""Update 16 — Grimhorn market. Run from the RiftHarvest root after Update 15."""
from pathlib import Path
from datetime import datetime
import argparse, shutil, subprocess, sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
profile = 'src/shared/Profile.luau'
rules = 'src/shared/Rules.luau'
game = 'src/server/GameService.luau'
world = 'src/server/World.luau'
folk = 'src/server/GrimhornClansfolk.luau'
journal = 'src/client/modules/Journal.luau'
core = 'tests/core.spec.luau'
fixture = 'tests/game.fixture.luau'
doc = 'docs/WILDLANDS.md'
module = 'src/server/GrimhornMarket.luau'
paths = [profile, rules, game, world, folk, journal, core, fixture, doc]
if not (root/'.git').exists() or not all((root/p).is_file() for p in paths + ['src/server/GrimhornRoutines.luau']):
    sys.exit('Run from the RiftHarvest root after Update 15. No changes made.')
if (root/module).exists():
    sys.exit('GrimhornMarket already exists; no changes made.')
old = {p:(root/p).read_text(encoding='utf-8') for p in paths}
new = dict(old)
def replace(p,a,b):
    if new[p].count(a)!=1:
        sys.exit(f'{p}: expected one anchor {a[:100]!r}; found {new[p].count(a)}. No changes made.')
    new[p] = new[p].replace(a,b,1)

# Whitelisted immutable catalog. One unit per action, no caller-supplied price/quantity.
replace(profile, 'return table.freeze(Profile)', r'''
export type MarketOffer = { Shop: string, Item: string, Price: number, Buy: boolean }
local marketShops: { [string]: string } = {
    MarketGeneral = "Leif | General supplies",
    MarketGear = "Freya | Equipment trader",
    MarketFood = "Solveig | Food supplier",
}
Profile.MarketShops = table.freeze(marketShops)
local marketOffers: { [string]: MarketOffer } = {
    BuyWood = { Shop = "MarketGeneral", Item = "Riverwood", Price = 3, Buy = true },
    BuyOre = { Shop = "MarketGeneral", Item = "Iron", Price = 3, Buy = true },
    BuyHerbs = { Shop = "MarketGeneral", Item = "Herbs", Price = 3, Buy = true },
    SellWood = { Shop = "MarketGeneral", Item = "Riverwood", Price = 1, Buy = false },
    SellOre = { Shop = "MarketGeneral", Item = "Iron", Price = 1, Buy = false },
    SellHerbs = { Shop = "MarketGeneral", Item = "Herbs", Price = 1, Buy = false },
    SellRiftHide = { Shop = "MarketGeneral", Item = "RiftHide", Price = 1, Buy = false },
    SellDeerHide = { Shop = "MarketGeneral", Item = "DeerHide", Price = 3, Buy = false },
    BuyPick = { Shop = "MarketGear", Item = "MiningPick", Price = 12, Buy = true },
    BuyRod = { Shop = "MarketGear", Item = "FishingRod", Price = 10, Buy = true },
    BuyCampKit = { Shop = "MarketGear", Item = "CampKit", Price = 8, Buy = true },
    BuyRation = { Shop = "MarketFood", Item = "Ration", Price = 2, Buy = true },
    BuyPorridge = { Shop = "MarketFood", Item = "OatPorridge", Price = 5, Buy = true },
    BuyFishMeal = { Shop = "MarketFood", Item = "GrilledFish", Price = 5, Buy = true },
    SellOats = { Shop = "MarketFood", Item = "HighlandOats", Price = 1, Buy = false },
    SellTrout = { Shop = "MarketFood", Item = "HighlandTrout", Price = 2, Buy = false },
    SellPerch = { Shop = "MarketFood", Item = "RiverPerch", Price = 3, Buy = false },
    SellVenison = { Shop = "MarketFood", Item = "Venison", Price = 2, Buy = false },
}
for _, offer in marketOffers do
    table.freeze(offer)
end
Profile.MarketOffers = table.freeze(marketOffers)

function Profile.marketTrade(data: Data, offerId: string): (boolean, string)
    local offer = Profile.MarketOffers[offerId]
    if not data.Arrived or not offer then
        return false, "Trade unavailable."
    end
    local item = Profile.Items[offer.Item]
    if not item or item.Bound then
        return false, "That item cannot be traded."
    end
    local price = offer.Price
    if offer.Buy then
        if data.Currency < price then
            return false, "Not enough coins."
        end
        if item.Unique and (data.Inventory[offer.Item] or 0) > 0 then
            return false, "You already own this equipment."
        end
        if not Profile.add(data, offer.Item, 1) then
            return false, "Make room in your bag."
        end
        data.Currency -= price
        return true, "Bought " .. item.Name .. " for " .. price .. " coins."
    end
    -- Equipment and bound items are never liquidated; do not change equipped slots.
    if item.Slot or item.Unique then
        return false, "This item cannot be sold."
    end
    if data.Currency > 100000000 - price then
        return false, "Your coin purse is full."
    end
    if not Profile.remove(data, offer.Item, 1) then
        return false, "You do not have that item."
    end
    data.Currency += price
    return true, "Sold " .. item.Name .. " for " .. price .. " coins."
end
return table.freeze(Profile)''')
replace(rules, '\t\tor action == "Wildlands"', '\t\tor action == "ClanTrade"\n\t\tor action == "Wildlands"')
# The existing Request path checks active session, alive player, request throttle before this branch.
replace(game, '\telseif action == "Wildlands" then\n\t\tWildlands.action(self, player, s, arg, now)', r'''	elseif action == "ClanTrade" then
        if not p.Arrived or self.participants[player] then
            self:send(player, "Visit your homeland before trading, and leave any active rift.")
            return
        end
        local offer = Profile.MarketOffers[arg]
        local shop = if offer then offer.Shop elseif string.sub(arg, 1, 4) == "Open" then string.sub(arg, 5) else nil
        if not shop or not Profile.MarketShops[shop] then
            return
        end
        local anchor = self.world.clanMarkets and self.world.clanMarkets[shop]
        if not anchor or not self:near(player, anchor) then
            self:send(player, "Approach the correct Grimhorn market counter.")
            return
        end
        if offer then
            local _, message = Profile.marketTrade(p, arg)
            self:send(player, message, false, shop)
        else
            self:send(player, "Welcome to the Grimhorn market. All prices are per item.", false, shop)
        end
	elseif action == "Wildlands" then
		Wildlands.action(self, player, s, arg, now)'''.replace('\\t','\t'))
replace(game, '\tWildlands.bind(self)', '''    for shop, anchor in self.world.clanMarkets or {} do
        World.prompt(anchor, "Browse goods", function(player)
            self:handle(player, "ClanTrade", "Open" .. shop)
        end)
    end
\tWildlands.bind(self)''')
# Add a small public constructor for decorative stationary vendors, without altering the seven scheduled NPCs.
replace(folk, 'return Clansfolk', r'''function Clansfolk.vendor(parent, name, at, tunic)
    return figure(parent, name, at, 90, "Merchant", tunic, Color3.fromRGB(202, 166, 126), Color3.fromRGB(81, 58, 42))
end
return Clansfolk''')
replace(world, 'local GrimhornRoutines = require(script.Parent.GrimhornRoutines)', 'local GrimhornRoutines = require(script.Parent.GrimhornRoutines)\nlocal GrimhornMarket = require(script.Parent.GrimhornMarket)')
replace(world, 'GrimhornRoutines.start(self)', 'self.clanMarkets = GrimhornMarket.build(self, World)\n\tGrimhornRoutines.start(self)')
# Client UI uses precisely the same catalog, but the server is authoritative about every trade.
replace(journal, '\t\telseif tab == "Merchant" then', r'''		elseif Profile.MarketShops[tab] then
            label(Profile.MarketShops[tab] .. " | " .. snapshot.Currency .. " coins")
            label("Trade one item at a time. Goods are delivered to your bag.")
            if snapshot.Message ~= "" then label(snapshot.Message) end
            local ids = {}
            for id, offer in Profile.MarketOffers do
                if offer.Shop == tab then table.insert(ids, id) end
            end
            table.sort(ids)
            for _, buying in { true, false } do
                label(if buying then "BUY GOODS" else "SELL GOODS")
                for _, id in ids do
                    local offer = Profile.MarketOffers[id]
                    if offer.Buy ~= buying then continue end
                    local item = Profile.Items[offer.Item]
                    local have = snapshot.Inventory[offer.Item] or 0
                    local description = (if buying then "Buy " else "Sell ") .. item.Name .. " | " .. offer.Price .. " coins | Own: " .. have
                    if buying and item.Unique and have > 0 then
                        label(description .. " — Already owned")
                    elseif buying and snapshot.Currency < offer.Price then
                        label(description .. " — Not enough coins")
                    elseif not buying and have == 0 then
                        label(description .. " — Nothing to sell")
                    else
                        choose(description, function() request("ClanTrade", id) end)
                    end
                end
            end
		elseif tab == "Merchant" then'''.replace('\\t','\t'))
replace(journal, 'or (tab == "Merchant" and (previous.Currency ~= s.Currency or previous.Arrived ~= s.Arrived))', 'or ((tab == "Merchant" or Profile.MarketShops[tab]) and (previous.Currency ~= s.Currency or previous.Arrived ~= s.Arrived))')

new[module] = r'''-- Fixed staffed market counters; no new remote, player-run shop, or shared stock.
local Scenery = require(script.Parent.Scenery)
local Clansfolk = require(script.Parent.GrimhornClansfolk)
local Market = {}
local timber = Color3.fromRGB(105, 74, 48)
local plank = Color3.fromRGB(151, 112, 74)
local stone = Color3.fromRGB(112, 112, 107)
local iron = Color3.fromRGB(72, 78, 81)
local supplies = Color3.fromRGB(181, 157, 103)

function Market.build(world, World)
    local market = Instance.new("Folder")
    market.Name, market.Parent = "Grimhorn market row", world.root
    local anchors = {}
    local stalls = {
        { id = "MarketGeneral", name = "Leif", label = "GENERAL SUPPLIES", z = 588, dye = Color3.fromRGB(89, 124, 100) },
        { id = "MarketGear", name = "Freya", label = "EQUIPMENT TRADER", z = 602, dye = Color3.fromRGB(118, 64, 56) },
        { id = "MarketFood", name = "Solveig", label = "FOOD SUPPLIER", z = 616, dye = Color3.fromRGB(96, 109, 141) },
    }
    for _, entry in stalls do
        local stall = Instance.new("Model")
        stall.Name, stall.Parent = entry.name .. " market stall", market
        local origin = Vector3.new(15.5, 0, entry.z)
        local function piece(name, x, y, z, sx, sy, sz, color, material, solid, rotation)
            return Scenery.part(stall, name, Vector3.new(sx, sy, sz), CFrame.new(origin + Vector3.new(x, y, z)) * (rotation or CFrame.identity), color, material, solid)
        end
        -- Leave the main road to the west and goat pasture to the east open.
        piece("Stone stall foundation", 0, 0.18, 0, 9, 0.36, 10, stone, Enum.Material.Cobblestone, true)
        piece("Market floor", 0, 0.44, 0, 8.8, 0.24, 9.8, plank, Enum.Material.WoodPlanks, true)
        piece("Entry step", -5.05, 0.13, 0, 1.1, 0.26, 7, stone, Enum.Material.Slate, true)
        for _, x in { -3.9, 3.9 } do
            for _, z in { -4.4, 4.4 } do
                piece("Timber stall post", x, 3.65, z, 0.6, 6.4, 0.6, timber, Enum.Material.Wood, true)
            end
        end
        for _, z in { -4.45, 4.45 } do
            piece("Roof cross beam", 0, 6.75, z, 8.8, 0.35, 0.42, timber, Enum.Material.Wood, true)
        end
        for i = 1, 8 do
            local z = -4.6 + (i - 0.5) * 1.15
            piece("Market canvas stripe", 0, 7.05, z, 9.5, 0.20, 1.16, if i % 2 == 0 then entry.dye else supplies, Enum.Material.Fabric, false, CFrame.Angles(0, 0, 0.07))
        end
        -- A waist-height counter; the invisible prompt stays on its open customer side.
        piece("Counter", -0.45, 2.47, 0, 1.8, 0.28, 7.2, plank, Enum.Material.WoodPlanks, true)
        for _, z in { -2.8, 2.8 } do
            piece("Counter leg", -0.45, 1.43, z, 0.45, 1.75, 0.45, timber, Enum.Material.Wood, true)
            piece("Display crate", 2.7, 1.06, z, 1.35, 1, 1.45, timber, Enum.Material.WoodPlanks, true)
        end
        for i = 1, 3 do
            local z = -2.2 + i * 1.1
            local shade = if entry.id == "MarketGear" then iron elseif entry.id == "MarketFood" then supplies else timber
            piece("Decorative goods", -0.25, 2.84, z, 0.62, 0.46, 0.72, shade, if entry.id == "MarketGear" then Enum.Material.Metal else Enum.Material.Wood, false)
        end
        local lamp = piece("Market lantern", -3.6, 5.2, -3.8, 0.52, 0.7, 0.52, Color3.fromRGB(255, 188, 109), Enum.Material.Neon, false)
        local glow = Instance.new("PointLight")
        glow.Color, glow.Range, glow.Brightness, glow.Parent = lamp.Color, 18, 1.4, lamp
        Clansfolk.vendor(stall, entry.name, origin + Vector3.new(1.9, 0.56, 0), entry.dye)
        local anchor = piece(entry.name, -2.7, 3.15, 0, 0.3, 0.3, 0.3, timber, Enum.Material.SmoothPlastic, false)
        anchor.Transparency = 1
        anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
        World.label(anchor, entry.name .. "\n" .. entry.label)
        local label = anchor:FindFirstChildOfClass("BillboardGui")
        if label then
            label.MaxDistance = 36
            label.StudsOffset = Vector3.new(0, 2.9, 0)
        end
        anchors[entry.id] = anchor
    end
    return anchors
end
return Market
'''
# Unit tests: existing Profile functions stay as-is. Explicit isolation and failures.
replace(core, 'print(string.format("%d core checks passed", count))', r'''
do
    local buyer = Profile.new()
    assert(Profile.choose(buyer, "Barbarian"))
    buyer.Arrived = true
    buyer.Currency = 20
    check(Profile.marketTrade(buyer, "BuyOre") == true and buyer.Currency == 17 and buyer.Inventory.Iron == 1, "market buys one ore for catalog price")
    check(Profile.marketTrade(buyer, "SellOre") == true and buyer.Currency == 18 and not buyer.Inventory.Iron, "resale cannot generate purchase profit")
    check(Profile.marketTrade(buyer, "SellOre") == false and buyer.Currency == 18, "market rejects unowned goods")
    check(Profile.marketTrade(buyer, "BuyPick") == true and buyer.Currency == 6 and buyer.Inventory.MiningPick == 1, "market sells a basic pick")
    check(Profile.marketTrade(buyer, "BuyPick") == false and buyer.Currency == 6, "insufficient funds preserve balance")
    buyer.Currency = 50
    check(Profile.marketTrade(buyer, "BuyPick") == false and buyer.Currency == 50 and buyer.Inventory.MiningPick == 1, "unique tool cannot be bought twice")
    check(Profile.marketTrade(buyer, "SellGathererKit") == false and buyer.Currency == 50, "unlisted bound equipment cannot be sold")
    check(Profile.marketTrade(buyer, "SetCurrency") == false and buyer.Currency == 50, "unknown market offer refused")
    assert(Profile.add(buyer, "Iron", 59))
    check(Profile.marketTrade(buyer, "BuyRation") == false and buyer.Currency == 50 and not buyer.Inventory.Ration, "full pack does not consume money")
    buyer.Currency = 100000000
    check(Profile.marketTrade(buyer, "SellOre") == false and buyer.Inventory.Iron == 59, "currency cap preserves sold item")
    buyer.Arrived = false
    check(Profile.marketTrade(buyer, "SellOre") == false and buyer.Inventory.Iron == 59, "unarrived profile cannot trade")
    check(Rules.validAction("ClanTrade", "BuyRation") and not Rules.validAction("ClanTrade", 42) and not Rules.validAction("ClanTrade", string.rep("x", 33)), "market request shape bounded")
    buyer.Arrived = true
    local restored = assert(Profile.decode(buyer))
    check(restored.Currency == buyer.Currency and restored.Inventory.Iron == 59, "existing save fields persist market balances")
end
print(string.format("%d core checks passed", count))''')
replace(fixture, 'print(string.format("%d GameService checks passed (mock engine)", n))', r'''
do
    g.participants = {}
    s.data.Arrived = true
    s.data.Inventory, s.data.Equipment, s.data.Currency = {}, {}, 10
    world.clanMarkets = { MarketGeneral = at(400), MarketFood = at(440), MarketGear = at(480) }
    World.visible = function() return true end
    root.Position = world.clanMarkets.MarketGeneral.Position
    request("ClanTrade", "OpenMarketGeneral")
    check(sent[#sent].Panel == "MarketGeneral", "market counter opens its own panel")
    request("ClanTrade", "BuyRation")
    check(s.data.Currency == 10 and not s.data.Inventory.Ration, "wrong shop cannot execute food purchase")
    request("ClanTrade", "BuyOre")
    check(s.data.Currency == 7 and s.data.Inventory.Iron == 1 and sent[#sent].Panel == "MarketGeneral", "local market trades at server price")
    World.visible = function() return false end
    request("ClanTrade", "SellOre")
    check(s.data.Currency == 7 and s.data.Inventory.Iron == 1, "market rejects blocked line of sight")
    World.visible = function() return true end
    root.Position = world.clanMarkets.MarketFood.Position
    request("ClanTrade", "BuyRation")
    check(s.data.Currency == 5 and s.data.Inventory.Ration == 1, "food vendor sells one ration")
    g.participants[player] = true
    request("ClanTrade", "BuyRation")
    check(s.data.Currency == 5 and s.data.Inventory.Ration == 1, "active rift blocks trade")
    g.participants = {}
    root.Position = at(800).Position
    request("ClanTrade", "BuyPick")
    check(s.data.Currency == 5 and not s.data.Inventory.MiningPick, "remote counter cannot trade")
end
print(string.format("%d GameService checks passed (mock engine)", n))''')
new[doc] += '''\n\n### Update 16 — Grimhorn market\n\nThree fixed market counters on the east side of the main trail offer general supplies (Leif), basic equipment (Freya) and food (Solveig). The server uses the existing saved Currency and Inventory fields and an immutable whitelist of one-unit offers. Each purchase checks funds and inventory limits, each sale checks ownership and the currency cap, and all requests use the existing active-session, living-character, rate-limit, distance, line-of-sight and rift guards. Advanced equipment and rare crystals are not sold. Existing Mara transactions remain untouched. Vendors are stationary decorative figures separate from the seven scheduled clansfolk; unlimited catalog stock, no player-to-player exchange, no traveling merchant or persistent shop inventory. Prices are provisional balance values. Verify each E prompt and buy/sell flow in Studio, including leaving range, full bags, repeated purchases and two players; inspect the market row and path clearance near the pasture.\n'''

if args.dry_run:
    for p in new: print(('Would update: ' if p in old else 'Would create: ')+p)
    print('All local anchors matched. No files changed.')
    sys.exit(0)
formatter = root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit('StyLua is missing. No files changed.')
backup = root/'.git'/'riftharvest-patch-backups'/('grimhorn-market-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
backup.mkdir(parents=True)
for p in old:
    (backup/p).parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(root/p,backup/p)
try:
    for p,c in new.items(): (root/p).write_text(c,encoding='utf-8',newline='\n')
    subprocess.run([str(formatter),*[p for p in new if p.endswith('.luau')]],cwd=root,check=True)
except BaseException:
    for p in old: shutil.copy2(backup/p,root/p)
    (root/module).unlink(missing_ok=True)
    print('Patch failed: originals restored.',file=sys.stderr)
    raise
for p in new: print(('Updated: ' if p in old else 'Created: ')+p)
print('Backup:',backup)
print('Run python scripts/check.py. No commit or push performed.')
