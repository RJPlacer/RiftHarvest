#!/usr/bin/env python3
"""RiftHarvest Update 14: Grimhorn conversation and work gestures.
Run from C:\\RiftHarvest after Update 13. No remote, save, or gameplay-action changes.
"""
from pathlib import Path
from datetime import datetime
import argparse
import re
import shutil
import subprocess
import sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
server = 'src/server/GrimhornClansfolk.luau'
main = 'src/client/Main.client.luau'
client = 'src/client/modules/ClansfolkLife.luau'
doc = 'docs/WILDLANDS.md'
if not (root / '.git').exists() or not all((root / p).is_file() for p in [server, main, doc]):
    sys.exit('Run from the RiftHarvest repository after applying Update 13. No files changed.')
if (root / client).exists():
    sys.exit('ClansfolkLife already exists; refusing to overwrite. No files changed.')
old = {p: (root / p).read_text(encoding='utf-8') for p in [server, main, doc]}
new = dict(old)

def replace(path, a, b):
    if new[path].count(a) != 1:
        sys.exit(f'{path}: anchor missing or ambiguous: {a[:90]!r}. No files changed.')
    new[path] = new[path].replace(a, b, 1)

replace(server, 'local Scenery = require(script.Parent.Scenery)', 'local CollectionService = game:GetService("CollectionService")\nlocal Scenery = require(script.Parent.Scenery)')
replace(server, 'local function figure(parent, name, at, yaw, style, tunic, skin, hair)', r'''-- Each movable piece keeps its original CFrame and shoulder pivot. Only clients animate it.
local function gesturePart(part, label, x, origin, style)
    local arm = label == "Sleeve" or label == "Wrist bracer" or label == "Bracer band" or label == "Hand"
    local held = label == "Smith hammer handle" or label == "Smith hammer head"
        or label == "Wooden spoon" or label == "Spoon bowl"
        or label == "Linen seed bag" or label == "Seed bag tie"
        or label == "Trail staff" or label == "Ceremonial axe haft" or label == "Ceremonial axe head"
    if not arm and not held then
        return
    end
    local side = if x < 0 then -1 else 1
    part:SetAttribute("ClanGestureRest", part.CFrame)
    part:SetAttribute("ClanGesturePivot", origin * CFrame.new(side * 1.14, 3.38, 0))
    part:SetAttribute("ClanGestureSide", side)
    part:SetAttribute("ClanGestureStyle", style)
    CollectionService:AddTag(part, "RiftClanGesture")
end

local function figure(parent, name, at, yaw, style, tunic, skin, hair)''')
# The p() helper may already have been formatted by StyLua. Patch only the first helper, never rod().
s = new[server]
a = s.index('local function p(label,') if 'local function p(label,' in s else -1
b = s.index('local function rod(label,') if 'local function rod(label,' in s else -1
if a < 0 or b <= a:
    sys.exit('Figure helper anchors missing. No files changed.')
section = s[a:b]
section, count = re.subn(r'(?m)^([ \t]*)return part\s*$', r'\1gesturePart(part, label, x, origin, style)\n\1return part', section)
if count != 1:
    sys.exit('Figure return anchor missing or ambiguous. No files changed.')
new[server] = s[:a] + section + s[b:]
replace(server, 'local function caption(anchor, name, role, oldBlock)', r'''local function talkPrompt(model, entry)
    local head = model:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then
        return
    end
    -- This prompt is informational only: it has no server action or reward callback.
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "ClansfolkTalk"
    prompt.ActionText = "Talk"
    prompt.ObjectText = entry.name
    prompt.KeyboardKeyCode = Enum.KeyCode.T
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonL3
    prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
    prompt.UIOffset = Vector2.new(0, -72)
    prompt.MaxActivationDistance = 9
    prompt.HoldDuration = 0
    prompt.RequiresLineOfSight = true
    prompt:SetAttribute("ClanSpeaker", entry.name)
    prompt:SetAttribute("ClanRole", entry.role)
    prompt:SetAttribute("ClanStyle", entry.style)
    prompt.Parent = head
end

local function caption(anchor, name, role, oldBlock)''')
# Match across StyLua line wrapping of the figure call, and preserve arguments verbatim.
s = new[server]
pattern = r'(?m)^([ \t]*)figure\(\s*group,\s*entry\.name\s*\.\.\s*" \| "\s*\.\.\s*entry\.role,\s*at,\s*entry\.yaw,\s*entry\.style,\s*entry\.tunic,\s*entry\.skin,\s*entry\.hair\s*\)'
s, count = re.subn(pattern, lambda m: m.group(1) + 'local model = ' + m.group(0).lstrip() + '\n' + m.group(1) + 'talkPrompt(model, entry)', s)
if count != 1:
    sys.exit('Clansfolk figure call missing or ambiguous. No files changed.')
new[server] = s
replace(main, 'local modules = script.Parent:WaitForChild("ClientModules")', 'local modules = script.Parent:WaitForChild("ClientModules")\nrequire(modules:WaitForChild("ClansfolkLife")).start(player)')
new[client] = r'''-- Cosmetic local conversation and nearby work gestures. No server requests or player rewards.
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Life = {}

local stories = {
    Mentor = {
        greeting = "Welcome to Grimhorn, traveler. A steady hand and a clear purpose will carry you farther than pride.",
        work = "I teach the combat paths. Use the mentor's original E interaction to choose your role when you are ready.",
        advice = "Follow the valley trail to the guarded stones. Keep enough stamina to dodge or guard, and return before your supplies run out.",
    },
    Smith = {
        greeting = "Mind the hot iron. Every blade begins with ore, patience and a good fire.",
        work = "Mine iron ore, smelt it into ingots, then use the forge to craft equipment. Some recipes require Blacksmith mastery.",
        advice = "Equip your gathering kit or a mining pick in your Bag before entering the mine. A shield needs a compatible one-handed weapon.",
    },
    Cook = {
        greeting = "Come in out of the cold. A full belly is worth more than a fine cloak on a long trail.",
        work = "Bring ingredients to the hearth and use its cooking interaction. More recipes unlock as your cooking mastery grows.",
        advice = "Fish at the river, gather oats at the terraces, and keep provisions in your Bag before venturing beyond the settlement.",
    },
    Refiner = {
        greeting = "The valley remembers the Fracture. These stones still hum with its energy.",
        work = "Use the refinery to combine compatible mana materials and prepare the fusions you have unlocked.",
        advice = "Guarded mana stones are not ordinary ore. Clear the danger first, and carry a compatible gathering tool.",
    },
    Seed = {
        greeting = "Even the toughest warrior depends on a good harvest. Take care of our oats and they will take care of you.",
        work = "Use the seed rack interaction to collect an oat seed when you do not already have one or a planted crop. Tend your personal plot at the terraces.",
        advice = "Water your planted crop and return when it is ready. Rain can help, and Growth Essence can enrich a crop.",
    },
    Keeper = {
        greeting = "A trail ram is a companion, not just a saddle with legs. Treat yours well.",
        work = "Use the stable interaction to fit a trail saddle, register a ram and ride when available.",
        advice = "Riding consumes mount stamina. Rest or feed oats to restore it, and dismount before leaving the valley.",
    },
    Herder = {
        greeting = "Easy now. The crag goats know these hills better than either of us.",
        work = "Bring highland oats and use the goat-care interaction to earn a goat's trust. The companion menu explains the available actions.",
        advice = "Do not chase a skittish goat. Give it room and bring food from the oat terraces.",
    },
}

-- One shoulder angle per style/side. All parts on that limb (including held tools) share its pivot.
local function gesture(style: string, side: number, t: number): CFrame
    local wave = math.sin(t * 1.6 + side * 0.4)
    if style == "Smith" and side == 1 then
        local stroke = (1 + math.sin(t * 3.2)) * 0.5
        return CFrame.Angles(0.22 + stroke * stroke * 1.25, 0.08, -0.08)
    elseif style == "Cook" and side == 1 then
        return CFrame.Angles(0.55 + math.sin(t * 2.8) * 0.15, math.cos(t * 2.8) * 0.25, -0.12)
    elseif style == "Refiner" then
        return CFrame.Angles(0.62 + math.sin(t * 1.9 + side) * 0.14, side * 0.12, side * 0.12)
    elseif style == "Seed" and side == 1 then
        return CFrame.Angles(0.18 + wave * 0.12, 0, -0.12)
    elseif style == "Herder" or style == "Keeper" then
        return CFrame.Angles(if side == 1 then 0.035 * wave else 0.16 + 0.13 * wave, 0, 0)
    end
    return CFrame.Angles(wave * 0.07, 0, side * 0.025)
end

function Life.start(player: Player)
    local gui = Instance.new("ScreenGui")
    gui.Name = "ClansfolkConversation"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 15
    gui.Enabled = false
    gui.Parent = player:WaitForChild("PlayerGui")

    local panel = Instance.new("Frame")
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.50)
    panel.Size = UDim2.new(0.94, 0, 0, 242)
    panel.BackgroundColor3 = Color3.fromRGB(28, 32, 29)
    panel.BorderSizePixel = 0
    panel.Parent = gui
    local limit = Instance.new("UISizeConstraint")
    limit.MaxSize = Vector2.new(580, 242)
    limit.Parent = panel
    local border = Instance.new("UIStroke")
    border.Color, border.Thickness = Color3.fromRGB(155, 130, 88), 1.5
    border.Parent = panel
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = panel

    local function label(y: number, h: number, size: number, tint: Color3): TextLabel
        local item = Instance.new("TextLabel")
        item.Position, item.Size = UDim2.fromOffset(16, y), UDim2.new(1, -32, 0, h)
        item.BackgroundTransparency = 1
        item.Font, item.TextSize, item.TextColor3 = Enum.Font.Garamond, size, tint
        item.TextWrapped, item.TextXAlignment = true, Enum.TextXAlignment.Left
        item.Parent = panel
        return item
    end
    local title = label(10, 30, 24, Color3.fromRGB(235, 213, 161))
    local role = label(42, 22, 17, Color3.fromRGB(190, 184, 163))
    local words = label(71, 111, 19, Color3.fromRGB(237, 229, 208))
    words.TextYAlignment = Enum.TextYAlignment.Top
    local function button(text: string, x: number, width: number): TextButton
        local item = Instance.new("TextButton")
        item.Position = UDim2.new(x, 5, 1, -49)
        item.Size = UDim2.new(width, -10, 0, 37)
        item.Text, item.TextWrapped = text, true
        item.Font, item.TextSize = Enum.Font.Garamond, 17
        item.TextColor3, item.BackgroundColor3 = Color3.fromRGB(238, 227, 202), Color3.fromRGB(67, 71, 58)
        item.BorderSizePixel = 0
        item.Parent = panel
        return item
    end
    local work = button("Your work", 0, 0.36)
    local advice = button("Local advice", 0.36, 0.39)
    local leave = button("Leave", 0.75, 0.25)
    local active: ProximityPrompt? = nil
    local story = stories.Mentor
    local function close()
        gui.Enabled = false
        active = nil
    end
    leave.Activated:Connect(close)
    work.Activated:Connect(function()
        words.Text = story.work
    end)
    advice.Activated:Connect(function()
        words.Text = story.advice
    end)
    player.CharacterAdded:Connect(close)
    ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
        if who ~= player then
            return
        end
        if prompt.Name ~= "ClansfolkTalk" then
            close()
            return
        end
        local speaker, occupation, style = prompt:GetAttribute("ClanSpeaker"), prompt:GetAttribute("ClanRole"), prompt:GetAttribute("ClanStyle")
        if type(speaker) ~= "string" or type(occupation) ~= "string" or type(style) ~= "string" then
            return
        end
        local found = stories[style]
        if not found then
            return
        end
        story, active = found, prompt
        title.Text, role.Text, words.Text = speaker, occupation, story.greeting
        gui.Enabled = true
    end)

    -- Streaming-safe: the replicated tags are queried at a bounded rate, not every render frame.
    -- Original poses are restored when leaving range; no CFrame updates are sent to the server.
    local moving: { [BasePart]: boolean } = {}
    local elapsed = 0
    RunService.Heartbeat:Connect(function(dt)
        elapsed += dt
        if elapsed < 0.05 then
            return
        end
        elapsed = 0
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local position = if root and root:IsA("BasePart") then root.Position else nil
        if active then
            local parent = active.Parent
            if not position or not parent or not parent:IsA("BasePart") or (parent.Position - position).Magnitude > 12 then
                close()
            end
        end
        local clock = os.clock()
        local seen: { [BasePart]: boolean } = {}
        for _, item in CollectionService:GetTagged("RiftClanGesture") do
            if not item:IsA("BasePart") or not item:IsDescendantOf(workspace) then
                continue
            end
            local rest, pivot = item:GetAttribute("ClanGestureRest"), item:GetAttribute("ClanGesturePivot")
            local side, style = item:GetAttribute("ClanGestureSide"), item:GetAttribute("ClanGestureStyle")
            if typeof(rest) ~= "CFrame" or typeof(pivot) ~= "CFrame" or type(side) ~= "number" or type(style) ~= "string" then
                continue
            end
            seen[item] = true
            if position and (position - rest.Position).Magnitude < 65 then
                -- A deterministic phase is shared across the parts of each NPC.
                item.CFrame = pivot * gesture(style, side, clock + pivot.Position.X * 0.07) * pivot:ToObjectSpace(rest)
                moving[item] = true
            elseif moving[item] then
                item.CFrame = rest
                moving[item] = nil
            end
        end
        for item in moving do
            if not seen[item] then
                moving[item] = nil
            end
        end
    end)
end
return Life
'''
new[doc] += '''\n\n### Update 14 — Grimhorn conversations and work gestures\n\nThe seven Update 13 clansfolk now have a separate T-to-Talk proximity prompt (controller L3; mobile prompt tap), a greeting, work information and local advice. Conversation is entirely informational and closes when leaving range, respawning or using another prompt. Existing E interactions remain server-authoritative. Nearby clients animate the original non-colliding arm/tool pieces with bounded-rate shoulder transforms; distant figures reset to their original poses. These are stationary procedural gestures, not Humanoid rigs, precise tool-contact animations, walking routines or quest dialogue. No profile migration, new reward, remote action or shared inventory. Studio acceptance: speak to each NPC, switch topics, leave range, check the original E interaction, inspect arm/tool alignment and test two clients and touch/gamepad prompts.\n'''
if args.dry_run:
    for p in new:
        print(('Would update: ' if p in old else 'Would create: ') + p)
    print('All local anchors matched. No files changed.')
    sys.exit(0)
formatter = root / '.tools' / ('stylua.exe' if sys.platform == 'win32' else 'stylua')
if not formatter.is_file():
    sys.exit(f'StyLua missing: {formatter}. No files changed.')
backup = root / '.git' / 'riftharvest-patch-backups' / ('living-clansfolk-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
backup.mkdir(parents=True)
for p in old:
    (backup / p).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / p, backup / p)
try:
    for p, content in new.items():
        (root / p).write_text(content, encoding='utf-8', newline='\n')
    subprocess.run([str(formatter), server, main, client], cwd=root, check=True)
except BaseException:
    for p in old:
        shutil.copy2(backup / p, root / p)
    (root / client).unlink(missing_ok=True)
    print('Patch failed; originals restored.', file=sys.stderr)
    raise
for p in new:
    print(('Updated: ' if p in old else 'Created: ') + p)
print('Backup:', backup)
print('Run python scripts/check.py, then test both E and T prompts in Studio. No commit or push performed.')
