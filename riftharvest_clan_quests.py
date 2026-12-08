#!/usr/bin/env python3
"""Update 17: Grimhorn commissions and NPC trust. Apply after Update 16.1."""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--dry-run',action='store_true')
args=ap.parse_args()
root=Path.cwd()
P='src/shared/Profile.luau'; R='src/shared/Rules.luau'; G='src/server/GameService.luau'; J='src/client/modules/Journal.luau'; C='tests/core.spec.luau'; F='tests/game.fixture.luau'; D='tests/data.fixture.luau'; DOC='docs/WILDLANDS.md'
paths=[P,R,G,J,C,F,D,DOC]
if not (root/'.git').exists() or not all((root/p).is_file() for p in paths+['src/server/HollowPlan.luau','src/server/GrimhornMarket.luau']):
    sys.exit('Run from the RiftHarvest repository root after Update 16.1. No files changed.')
old={p:(root/p).read_text(encoding='utf-8') for p in paths}; new=dict(old)
def replace(p,a,b):
    if new[p].count(a)!=1: sys.exit(f'{p}: expected one anchor {a[:100]!r}; found {new[p].count(a)}. No files changed.')
    new[p]=new[p].replace(a,b,1)
if 'Profile.ClanQuests =' in old[P]: sys.exit('Update 17 already present. No files changed.')
replace(P,'local version = 8','local version = 9')
replace(P,'export type Data = {',r'''export type ClanCommission = {
    Speaker: string, Title: string, Request: string, Item: string?, Amount: number, Coins: number, XP: number,
}
local commissions: { [string]: ClanCommission } = {
    ClanHrothgar = { Speaker = "Hrothgar", Title = "The Old Watch", Request = "Visit the Old Watch cairn in the southern Highlands and examine its inscription. Return with your report.", Amount = 0, Coins = 8, XP = 45 },
    ClanBrenna = { Speaker = "Brenna", Title = "Iron for the Clan", Request = "Bring three Iron Ingots for repairs to the clan's equipment.", Item = "IronIngot", Amount = 3, Coins = 12, XP = 40 },
    ClanEirik = { Speaker = "Eirik", Title = "The Fractured Earth", Request = "Deliver two common Earth Mana Stones. The infested ridge is guarded; prepare before you venture there.", Item = "Earth_Common", Amount = 2, Coins = 10, XP = 40 },
    ClanSigrid = { Speaker = "Sigrid", Title = "A Meal for the Watch", Request = "Bring one Grilled River Fish for the evening watch.", Item = "GrilledFish", Amount = 1, Coins = 6, XP = 25 },
    ClanAstrid = { Speaker = "Astrid", Title = "Winter Provisions", Request = "Deliver four Highland Oats to replenish the barn.", Item = "HighlandOats", Amount = 4, Coins = 8, XP = 35 },
    ClanTorvald = { Speaker = "Torvald", Title = "Trail Harness Repairs", Request = "Bring two Highland Deer Hides to repair the trail ram harnesses.", Item = "DeerHide", Amount = 2, Coins = 10, XP = 35 },
    ClanRuna = { Speaker = "Runa", Title = "Herbs for the Herd", Request = "Collect three Wayleaf for the goat keeper's supplies.", Item = "Herbs", Amount = 3, Coins = 6, XP = 25 },
}
for _, quest in commissions do table.freeze(quest) end
Profile.ClanQuests = table.freeze(commissions)
Profile.ClanQuestOrder = table.freeze({ "ClanHrothgar", "ClanBrenna", "ClanEirik", "ClanSigrid", "ClanAstrid", "ClanTorvald", "ClanRuna" })
export type Data = {''')
replace(P,'\tWildlands: Wildlands,','\tWildlands: Wildlands,\n\tClanQuestProgress: { [string]: number },')
replace(P,'\t\tQuiet = false,\n\t\tWildlands = {','\t\tQuiet = false,\n\t\tClanQuestProgress = {},\n\t\tWildlands = {')
replace(P,'\treturn out\nend\nfunction Profile.harvestDeer',r'''    -- Version 8 and earlier migrate to an empty commission ledger.
    if raw.Version >= 9 then
        if type(raw.ClanQuestProgress) ~= "table" then return nil end
        for id, stage in raw.ClanQuestProgress do
            if type(id) ~= "string" or not commissions[id] or not validCount(stage, 2) then return nil end
            if stage > 0 then out.ClanQuestProgress[id] = stage end
        end
    end
    return out
end
function Profile.harvestDeer''')
replace(P,'return table.freeze(Profile)',r'''-- States: absent/0 = available, 1 = accepted, 2 = completed. Trust derives from completion.
function Profile.clanCommission(data: Data, id: string, command: string): (boolean, string)
    local quest = commissions[id]
    if not quest or not data.Arrived then return false, "Commission unavailable." end
    local stage = data.ClanQuestProgress[id] or 0
    if stage == 2 then return false, "This commission is already complete. " .. quest.Speaker .. " trusts you." end
    if command == "Accept" then
        if stage ~= 0 then return false, "Commission already accepted." end
        data.ClanQuestProgress[id] = 1
        return true, "Commission accepted: " .. quest.Title
    end
    if command ~= "Complete" or stage ~= 1 then return false, "Accept the commission first." end
    if data.Currency > 100000000 - quest.Coins then return false, "Your coin purse is full." end
    local item = quest.Item
    if item then
        if not Profile.remove(data, item, quest.Amount) then return false, "Bring the required supplies first." end
    elseif not data.Wildlands.Ridge then
        return false, "Examine the Old Watch cairn first."
    end
    -- No yield or remote calls between debit and reward. Only the server invokes this for gameplay.
    data.ClanQuestProgress[id] = 2
    data.Currency += quest.Coins
    data.XP = math.min(100000000, data.XP + quest.XP)
    return true, "Commission complete! +" .. quest.Coins .. " coins, +" .. quest.XP .. " XP. " .. quest.Speaker .. " now trusts you."
end
return table.freeze(Profile)''')
replace(R,'\t\tor action == "ClanTrade"','\t\tor action == "ClanQuest"\n\t\tor action == "ClanTrade"')
# GameService is also executed by the mock-engine fixture; use only its existing dependencies.
replace(G,'function GameService:handle(player, action, arg)',r'''function GameService:clanCommissionAnchor(id)
    local w = self.world
    local h = w.highlands
    if not h then return nil end
    if id == "ClanHrothgar" then return w.mentors and w.mentors.Barbarian end
    if id == "ClanBrenna" then return w.forges and w.forges.Barbarian end
    if id == "ClanEirik" then return h.refinery end
    if id == "ClanSigrid" then return h.hearth end
    if id == "ClanAstrid" then return h.seed end
    if id == "ClanTorvald" then return h.stable end
    if id == "ClanRuna" then return h.trough end
    return nil
end
function GameService:handle(player, action, arg)''')
replace(G,'\telseif action == "ClanTrade" then',r'''    elseif action == "ClanQuest" then
        local command, id = string.match(arg, "^(%a+):(%a+)$")
        if not id or not Profile.ClanQuests[id] or (command ~= "Open" and command ~= "Accept" and command ~= "Complete") then return end
        if not p.Arrived or self.participants[player] then return end
        local anchor = self:clanCommissionAnchor(id)
        if not anchor or not self:near(player, anchor) then
            self:send(player, "Approach the clan commission station.")
            return
        end
        if command == "Open" then
            self:send(player, Profile.ClanQuests[id].Request, false, id)
        else
            local _, message = Profile.clanCommission(p, id, command)
            self:send(player, message, false, id)
        end
    elseif action == "ClanTrade" then''')
replace(G,'\t\tInventory = p.Inventory,','\t\tInventory = p.Inventory,\n\t\tClanQuestProgress = table.clone(p.ClanQuestProgress),')
replace(G,'\tWildlands.bind(self)',r'''    for _, id in Profile.ClanQuestOrder do
        local anchor = self:clanCommissionAnchor(id)
        if anchor then
            local prompt = World.prompt(anchor, "Clan commission", function(player)
                self:handle(player, "ClanQuest", "Open:" .. id)
            end)
            prompt.Name = "ClanCommission"
            prompt.ObjectText = Profile.ClanQuests[id].Speaker
            prompt.KeyboardKeyCode = Enum.KeyCode.U
            prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
        end
    end
	Wildlands.bind(self)'''.replace('\\t','\t'))
replace(J,'\t\telseif Profile.MarketShops[tab] then',r'''        elseif Profile.ClanQuests[tab] then
            local quest = Profile.ClanQuests[tab]
            local stage = (snapshot.ClanQuestProgress or {})[tab] or 0
            label(quest.Speaker .. " | " .. quest.Title)
            label(if stage == 2 then "Relationship: Trusted" else "Relationship: Acquaintance")
            label(quest.Request)
            label("Reward: " .. quest.Coins .. " coins | " .. quest.XP .. " XP")
            if snapshot.Message ~= "" then label(snapshot.Message) end
            if stage == 0 then
                choose("Accept commission", function() request("ClanQuest", "Accept:" .. tab) end)
            elseif stage == 1 then
                local id = quest.Item
                if id then label(Profile.Items[id].Name .. ": " .. (snapshot.Inventory[id] or 0) .. " / " .. quest.Amount) end
                choose("Report completion", function() request("ClanQuest", "Complete:" .. tab) end)
            else
                label("Completed. Thank you for helping Grimhorn.")
            end
        elseif Profile.MarketShops[tab] then''')
# Put progress in existing journal's Wildlands overview, without another overlapping panel.
replace(J,'\t\t\tif snapshot.NoctharQuest > 0 then',r'''            label("GRIMHORN COMMISSIONS")
            local completed = 0
            for _, id in Profile.ClanQuestOrder do
                local q = Profile.ClanQuests[id]
                local progress = (snapshot.ClanQuestProgress or {})[id] or 0
                if progress == 2 then completed += 1 end
                label(q.Speaker .. " - " .. q.Title .. " | " .. (if progress == 2 then "Trusted" elseif progress == 1 then "Accepted" else "Available"))
            end
            label("Trusted clansfolk: " .. completed .. " / " .. #Profile.ClanQuestOrder .. ". Press U at a clan station to accept or complete a commission.")
			if snapshot.NoctharQuest > 0 then'''.replace('\\t','\t'))
# Existing checks assert latest schema version; migrate only exact positive expectations.
for p in [C,D]:
    new[p],n=re.subn(r'\.Version == 8\b','.Version == 9',new[p])
    if not n: sys.exit(f'{p}: missing v8 version assertions; no changes made.')
replace(C,'print(string.format("%d core checks passed", count))',r'''do
    local q = Profile.new()
    assert(Profile.choose(q, "Barbarian"))
    check(not Profile.clanCommission(q, "ClanAstrid", "Accept"), "unarrived cannot accept commissions")
    q.Arrived = true
    check(not Profile.clanCommission(q, "Unknown", "Accept"), "unknown commission rejected")
    check(not Profile.clanCommission(q, "ClanAstrid", "Complete"), "must accept before turning in")
    check(Profile.clanCommission(q, "ClanAstrid", "Accept"), "commission accepted")
    check(not Profile.clanCommission(q, "ClanAstrid", "Accept"), "duplicate acceptance rejected")
    check(not Profile.clanCommission(q, "ClanAstrid", "Complete") and q.Currency == 0, "missing supplies pay no reward")
    assert(Profile.add(q, "HighlandOats", 4))
    q.Currency = 100000000
    check(not Profile.clanCommission(q, "ClanAstrid", "Complete") and q.Inventory.HighlandOats == 4, "full purse preserves quest materials")
    q.Currency = 0
    local resumed = assert(Profile.decode(q))
    check(resumed.ClanQuestProgress.ClanAstrid == 1, "accepted commission survives decoding")
    assert(Profile.clanCommission(resumed, "ClanAstrid", "Complete"))
    check(resumed.Currency == 8 and resumed.XP == 35 and not resumed.Inventory.HighlandOats, "quest consumes exact supplies and pays once")
    check(not Profile.clanCommission(resumed, "ClanAstrid", "Complete") and resumed.Currency == 8, "completed commission cannot replay")
    local restored = assert(Profile.decode(resumed))
    check(restored.ClanQuestProgress.ClanAstrid == 2, "trust survives decoding")
    assert(Profile.clanCommission(restored, "ClanHrothgar", "Accept"))
    check(not Profile.clanCommission(restored, "ClanHrothgar", "Complete"), "exploration quest requires discovery")
    restored.Wildlands.Ridge = true
    check(Profile.clanCommission(restored, "ClanHrothgar", "Complete"), "exploration quest accepts existing discovery")
    local legacy: any = Profile.new()
    legacy.Version, legacy.ClanQuestProgress = 8, nil
    local migrated = assert(Profile.decode(legacy))
    check(migrated.Version == 9 and next(migrated.ClanQuestProgress) == nil, "v8 migrates with empty quest ledger")
    local invalid: any = Profile.new()
    invalid.ClanQuestProgress = { ClanAstrid = 3 }
    check(Profile.decode(invalid) == nil, "invalid commission stage rejected")
    invalid.ClanQuestProgress = { Unknown = 2 }
    check(Profile.decode(invalid) == nil, "unknown saved commission rejected")
    invalid.ClanQuestProgress = nil
    check(Profile.decode(invalid) == nil, "v9 requires commission ledger")
end
print(string.format("%d core checks passed", count))''')
replace(F,'print(string.format("%d GameService checks passed (mock engine)", n))',r'''do
    g.participants = {}
    s.data = Profile.new()
    assert(Profile.choose(s.data, "Barbarian"))
    s.data.Arrived, s.data.Role = true, "Warrior"
    assert(Profile.add(s.data, "HighlandOats", 4))
    world.highlands.seed = at(200)
    root.Position = at(800).Position
    request("ClanQuest", "Accept:ClanAstrid")
    check(not s.data.ClanQuestProgress.ClanAstrid, "remote quest request blocked")
    root.Position = world.highlands.seed.Position
    World.visible = function() return true end
    request("ClanQuest", "Open:ClanAstrid")
    check(sent[#sent].Panel == "ClanAstrid", "local commission opens panel")
    request("ClanQuest", "Accept:ClanAstrid")
    check(s.data.ClanQuestProgress.ClanAstrid == 1, "local quest accepted")
    World.visible = function() return false end
    request("ClanQuest", "Complete:ClanAstrid")
    check(s.data.Currency == 0 and s.data.Inventory.HighlandOats == 4, "blocked sight rejects quest delivery")
    World.visible = function() return true end
    g.participants[player] = true
    request("ClanQuest", "Complete:ClanAstrid")
    check(s.data.Currency == 0, "active rift rejects commission")
    g.participants = {}
    request("ClanQuest", "Complete:ClanAstrid")
    check(s.data.Currency == 8 and s.data.ClanQuestProgress.ClanAstrid == 2, "local accepted commission pays reward")
    request("ClanQuest", "Complete:ClanAstrid")
    check(s.data.Currency == 8, "duplicate network completion cannot pay twice")
end
print(string.format("%d GameService checks passed (mock engine)", n))''')
new[DOC]+='''\n\n### Update 17 - Grimhorn commissions and NPC trust\n\nSeven one-time commissions are available at existing clan stations (U / DPadUp / touch prompt); the T conversations and E station functions remain unchanged. Hrothgar uses the existing Old Watch discovery flag; the other six request existing resources or prepared food. Server-side checks require an arrived living player, correct station proximity and line of sight, no active rift, accepted state, valid inventory and currency capacity. Rewards are fixed and delivered once. Completion derives each NPC's Trusted relationship; no romance, discounts or repeatable quests. Profile v9 adds ClanQuestProgress and migrates v1-v8 with an empty ledger. Cloud saves remain disabled unless already explicitly configured. Journal shows statuses. Validate migration, duplicate requests, wrong station, multiplayer, and all seven in Studio.\n'''
if args.dry_run:
    for p in paths: print('Would update:',p)
    print('All anchors matched. No files changed.'); sys.exit(0)
formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit('StyLua missing. No files changed.')
backup=root/'.git'/'riftharvest-patch-backups'/('clan-quests-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in paths:
    (backup/p).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/p,backup/p)
try:
    for p,c in new.items(): (root/p).write_text(c,encoding='utf-8',newline='\n')
    subprocess.run([str(formatter),*[p for p in paths if p.endswith('.luau')]],cwd=root,check=True)
except BaseException:
    for p in paths: shutil.copy2(backup/p,root/p)
    print('Patch failed: originals restored.',file=sys.stderr); raise
print('Applied Update 17. Backup:',backup)
print('Run python scripts/check.py. No commit or push performed.')
