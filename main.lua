--[[
    ========================================================
    🛠️ NGPHU HUB V31.3 - OFFICIAL FULL CODE (FIXED QUEST + FARM)
    ========================================================
    - Đọc đúng quest text từ Main.Quest (tránh nhầm "QUEST")
    - Parse tên quái Việt ↔ Anh (Khỉ=Monkey, Vua Gorilla...)
    - 4 bước nhận quest chuẩn + fallback remote CommF_/QuestRequest
    - Tự farm ngay khi có quest (kể cả nhận thủ công)
    - Auto Buso mặc định BẬT (CommF_ Buso + HasBuso)
    - Auto Farm Max Level mặc định TẮT khi khởi động
    - Nút Load Config + Save Config
    - HoverOffset = 9, Ice TP +18, Sky TP tới NPC
    - M1 click góc dưới ngoài màn hình (3, vp.Y-3) + CM1 + CommE
    ========================================================
]]

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

for _, g in ipairs(PlayerGui:GetChildren()) do
    if g:IsA("ScreenGui") and (g.Name:find("NGPHU") or g.Name:find("NGPHUHUB")) then
        g:Destroy()
    end
end
pcall(function()
    local cg = game:GetService("CoreGui")
    for _, g in ipairs(cg:GetChildren()) do
        if g:IsA("ScreenGui") and (g.Name:find("NGPHU") or g.Name:find("NGPHUHUB")) then
            g:Destroy()
        end
    end
end)

local VERSION = "V31.3"
local CFG_FILE = "NGPHU_HUB_V31.cfg"

-- ========================================================
-- CONFIG MẶC ĐỊNH (AutoBuso = true, AutoFarmMaxLv = false)
-- ========================================================
local Config = {
    ESPEnabled      = true,
    BoxEnabled      = true,
    SkeletonEnabled = true,
    LineEnabled     = true,
    ShowLevel       = true,
    ShowIsland      = true,
    ShowHealth      = true,
    ShowName        = true,
    ShowDistance    = true,
    ShowPvPTag      = true,

    ShowFOVCircle     = false,
    AimbotFOV         = 120,
    CameraLockEnabled = false,
    CameraSmooth      = 0.35,
    CameraReleaseDelay = 0.5,
    CameraLockRange   = 800,
    RequirePvP        = false,
    AimOnlyInFOV      = false,
    ESPOnlyInFOV      = false,

    SilentAimEnabled  = false,
    AimLockDuration   = 0.35,
    Camera_AimHeightRatio = 0.7,

    AutoFarmCandy     = false,
    CandyMinLevel     = 5,
    CandyMaxLevel     = 100,

    AutoFarmMaxLv     = false,  -- MẶC ĐỊNH TẮT
    AutoEquipWeapon   = true,
    WeaponType        = "Sword",
    M1Reach           = 8.0,
    HoverOffset       = 9.0,    -- FIX: Độ cao bay = 9

    AutoBuso          = true,   -- MẶC ĐỊNH BẬT
    AutoRemoteChest   = false,
    AutoChest         = false,
    AutoBoss          = false,

    AutoStatsEnabled  = false,
    StatMelee         = true,
    StatSword         = true,
    StatDefense       = true,
    StatFruit         = false,

    AntiAFK           = true,
    AutoHitboxFarm    = true,
    HitboxExpandSize  = 12,

    ESP_BoxScale   = 1.0,
    ESP_LiftScale  = 0.0,
    ESP_TextSize   = 13,

    ColorBox      = Color3.fromRGB(255, 60, 60),
    ColorAlly     = Color3.fromRGB(70, 255, 160),
    ColorSkeleton = Color3.fromRGB(255, 255, 255),
    ColorLine     = Color3.fromRGB(255, 255, 0),
    ColorText     = Color3.fromRGB(255, 255, 255),
    ColorLevel    = Color3.fromRGB(255, 220, 120),
    ColorFOV      = Color3.fromRGB(255, 60, 60),
    ColorPvP      = Color3.fromRGB(255, 180, 0),
    ColorNoPvP    = Color3.fromRGB(140, 140, 140),
}

local function saveConfig()
    local data = {}
    for k, v in pairs(Config) do
        if (type(v) == "boolean" or type(v) == "number" or type(v) == "string")
        and v ~= math.huge and v ~= -math.huge then
            table.insert(data, k .. "=" .. tostring(v))
        end
    end
    pcall(function()
        if writefile then writefile(CFG_FILE, table.concat(data, "\n")) end
    end)
end

local function loadConfig()
    local content
    pcall(function()
        if isfile and isfile(CFG_FILE) and readfile then
            content = readfile(CFG_FILE)
        end
    end)
    if not content then
        print("[Config] Không có file config để load")
        return false
    end
    for line in content:gmatch("[^\n]+") do
        local k, v = line:match("^([^=]+)=(.+)$")
        if k and v and Config[k] ~= nil then
            if v == "true" then Config[k] = true
            elseif v == "false" then Config[k] = false
            else
                local n = tonumber(v)
                if n then Config[k] = n else Config[k] = v end
            end
        end
    end
    print("[Config] Đã load config đã lưu!")
    return true
end

-- KHÔNG tự loadConfig() khi khởi động để giữ đúng default (AutoBuso=true, AutoFarmMaxLv=false)

-- ========================================================
-- ENEMY ALIASES (VIỆT ↔ ANH)
-- ========================================================
local ENEMY_ALIASES = {
    ["Khỉ"] = "Monkey", ["Khi"] = "Monkey", ["Con khỉ"] = "Monkey", ["Monkey"] = "Monkey",
    ["Khỉ đột"] = "Gorilla", ["Khi dot"] = "Gorilla", ["Gorilla"] = "Gorilla",
    ["Vua Gorilla"] = "The Gorilla King", ["Vua khi dot"] = "The Gorilla King", ["The Gorilla King"] = "The Gorilla King",
    ["Cướp"] = "Bandit", ["Cuop"] = "Bandit", ["Bandit"] = "Bandit",
    ["Cướp biển"] = "Pirate", ["Cuop bien"] = "Pirate", ["Pirate"] = "Pirate",
    ["Cướp sa mạc"] = "Desert Bandit", ["Desert Bandit"] = "Desert Bandit",
    ["Cướp tuyết"] = "Snow Bandit", ["Snow Bandit"] = "Snow Bandit",
    ["Người tuyết"] = "Snowman", ["Snowman"] = "Snowman",
    ["Yeti"] = "Yeti",
    ["Hạ sĩ quan"] = "Chief Petty Officer", ["Chief Petty Officer"] = "Chief Petty Officer",
    ["Phó đô đốc"] = "Vice Admiral", ["Vice Admiral"] = "Vice Admiral",
    ["Cướp trời"] = "Sky Bandit", ["Sky Bandit"] = "Sky Bandit",
    ["Chúa tể bóng tối"] = "Dark Master", ["Dark Master"] = "Dark Master",
    ["Đấu sĩ"] = "Gladiator", ["Gladiator"] = "Gladiator",
    ["Chiến binh Toga"] = "Toga Warrior", ["Toga Warrior"] = "Toga Warrior",
    ["Lính quân đội"] = "Military Soldier", ["Military Soldier"] = "Military Soldier",
    ["Gián điệp quân đội"] = "Military Spy", ["Military Spy"] = "Military Spy",
    ["Đô đốc Magma"] = "Magma Admiral", ["Magma Admiral"] = "Magma Admiral",
    ["Chiến binh người cá"] = "Fishman Warrior", ["Fishman Warrior"] = "Fishman Warrior",
    ["Lính người cá"] = "Fishman Commando", ["Fishman Commando"] = "Fishman Commando",
    ["Lãnh chúa người cá"] = "Fishman Lord", ["Fishman Lord"] = "Fishman Lord",
    ["Vệ binh của Chúa"] = "God's Guard", ["God's Guard"] = "God's Guard",
    ["Shanda"] = "Shanda",
    ["Đội hoàng gia"] = "Royal Squad", ["Royal Squad"] = "Royal Squad",
    ["Lính hoàng gia"] = "Royal Soldier", ["Royal Soldier"] = "Royal Soldier",
    ["Wysper"] = "Wysper",
    ["Thần Sấm"] = "Thunder God", ["Thunder God"] = "Thunder God",
    ["Hải tặc Galley"] = "Galley Pirate", ["Galley Pirate"] = "Galley Pirate",
    ["Thuyền trưởng Galley"] = "Galley Captain", ["Galley Captain"] = "Galley Captain",
    ["Cyborg"] = "Cyborg",
    ["Warden"] = "Warden", ["Chief Warden"] = "Chief Warden",
    ["Tù nhân nguy hiểm"] = "Dangerous Prisoner", ["Dangerous Prisoner"] = "Dangerous Prisoner",
    ["Bobby"] = "Bobby", ["Mob Leader"] = "Mob Leader",
    ["The Saw"] = "The Saw", ["Brute"] = "Brute",
}

-- ========================================================
-- ISLAND DATA
-- ========================================================
local Islands = {
    { name = "Windmill",   pos = Vector3.new(1068.1, 34.5, 1442.7),   minLv = 1,   maxLv = 10,  questEnemy = "Bandit",        questId = "BanditQuest1", questNum = 1 },
    { name = "Jungle",     pos = Vector3.new(-1368.7, 62.2, -56.9),   minLv = 10,  maxLv = 40,  questEnemy = "Monkey",        questId = "MonkeyQuest",  questNum = 1 },
    { name = "Pirate",     pos = Vector3.new(-1087.8, 44.6, 4148.4),  minLv = 40,  maxLv = 60,  questEnemy = "Pirate",        questId = "PirateQuest",  questNum = 1 },
    { name = "Desert",     pos = Vector3.new(1216.3, 32.1, 4366.7),   minLv = 60,  maxLv = 90,  questEnemy = "Desert Bandit", questId = "DesertQuest",  questNum = 1 },
    { name = "Ice",        pos = Vector3.new(1254.0, 7.1, -1464.8),   minLv = 90,  maxLv = 120, questEnemy = "Snow Bandit",   questId = "SnowQuest",    questNum = 1 },
    { name = "MarineBase", pos = Vector3.new(-4934.1, 165.4, 4324.1), minLv = 120, maxLv = 150, questEnemy = "Chief Petty Officer", questId = "MarineQuest2", questNum = 1 },
    { name = "Sky",        pos = Vector3.new(-5017.7, 357.8, -2391.3),minLv = 150, maxLv = 190, questEnemy = "Sky Bandit",    questId = "SkyQuest",     questNum = 1 },
    { name = "Colosseum",  pos = Vector3.new(-1650.8, 56.7, -3169.9), minLv = 190, maxLv = 250, questEnemy = "Toga Warrior",  questId = "ColosseumQuest", questNum = 1 },
    { name = "Magma",      pos = Vector3.new(-5563.2, 118.4, 8656.6), minLv = 250, maxLv = 350, questEnemy = "Military Soldier", questId = "MagmaQuest", questNum = 1 },
    { name = "Fishmen",    pos = Vector3.new(61376.1, 143.5, 1415.8), minLv = 350, maxLv = 450, questEnemy = "Fishman Warrior", questId = "FishmanQuest", questNum = 1 },
    { name = "SkyArea1",   pos = Vector3.new(-4662.9, 907.1, -1777.5),minLv = 450, maxLv = 575, questEnemy = "God's Guard",   questId = "SkyQuest",     questNum = 2 },
    { name = "SkyArea2",   pos = Vector3.new(-7822.0, 5645.8, -1457.7),minLv = 575,maxLv = 700, questEnemy = "Shanda",        questId = "SkyQuest",     questNum = 3 },
    { name = "Fountain",   pos = Vector3.new(5713.7, 281.5, 4392.4),  minLv = 700, maxLv = 750, questEnemy = "Galley Pirate", questId = "FountainQuest", questNum = 1 },
}

local KHO_DO_POS = Vector3.new(-673.2, 6.4, 1606.6)

local QUEST_GIVERS = {
    ["Windmill"]   = { npc = "bandit quest giver",    enemy = "Bandit" },
    ["Jungle"]     = { npc = "adventurer",             enemy = "Monkey" },
    ["Pirate"]     = { npc = "pirate adventurer",      enemy = "Pirate" },
    ["Desert"]     = { npc = "desert adventurer",      enemy = "Desert Bandit" },
    ["Ice"]        = { npc = "villager",               enemy = "Snow Bandit" },
    ["MarineBase"] = { npc = "marine",                 enemy = "Chief Petty Officer" },
    ["Sky"]        = { npc = "sky adventurer",         enemy = "Sky Bandit" },
    ["Colosseum"]  = { npc = "colosseum quest giver",  enemy = "Toga Warrior" },
    ["Magma"]      = { npc = "the mayor",              enemy = "Military Soldier" },
    ["Fishmen"]    = { npc = "king neptune",           enemy = "Fishman Warrior" },
    ["SkyArea1"]   = { npc = "sky quest giver",        enemy = "God's Guard" },
    ["SkyArea2"]   = { npc = "sky quest giver 2",      enemy = "Shanda" },
    ["Fountain"]   = { npc = "freezeburg quest giver", enemy = "Galley Pirate" },
}

local TELEPORT_OVERRIDES = {
    Ice      = Vector3.new(0, 18, 0),
    Sky      = Vector3.new(0, 10, 0),
    SkyArea1 = Vector3.new(0, 12, 0),
    SkyArea2 = Vector3.new(0, 12, 0),
}

local BOSS_NAMES = {
    "warden", "chief warden", "yeti", "the gorilla king",
    "fishman lord", "mob leader", "wysper", "thunder god",
    "bobby", "vice admiral", "galley captain", "dark master",
}

local function getRemote(name)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then return remotes:FindFirstChild(name) end
    return nil
end

local function findIslandByName(name)
    for _, isl in ipairs(Islands) do
        if isl.name == name then return isl end
    end
    return nil
end

-- ========================================================
-- OVERLAY ESP + FOV
-- ========================================================
local OverlayGui = Instance.new("ScreenGui")
OverlayGui.Name = "NGPHUHUB_Overlay_" .. VERSION
OverlayGui.ResetOnSpawn = false
OverlayGui.IgnoreGuiInset = true
OverlayGui.DisplayOrder = 2147483640
OverlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
OverlayGui.Parent = PlayerGui

local ESPContainer = Instance.new("Frame")
ESPContainer.Size = UDim2.new(1, 0, 1, 0)
ESPContainer.BackgroundTransparency = 1
ESPContainer.ZIndex = 1
ESPContainer.Parent = OverlayGui

local fovCircle = Instance.new("Frame")
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.BackgroundTransparency = 1
fovCircle.ZIndex = 10
fovCircle.Visible = false
fovCircle.Parent = ESPContainer
Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(0.5, 0)
local fovStroke = Instance.new("UIStroke", fovCircle)
fovStroke.Color = Config.ColorFOV
fovStroke.Thickness = 2
fovStroke.Transparency = 0.25
fovStroke.ZIndex = 11

local function getFOVRadius()
    if not Camera then return 0 end
    local vp = Camera.ViewportSize
    local minDim = math.min(vp.X, vp.Y)
    return (Config.AimbotFOV / 360) * (minDim * 0.75)
end

local function updateFOVCircle()
    if not Camera then return end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    fovCircle.Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2)
    if not Config.ShowFOVCircle then
        fovCircle.Visible = false
        return
    end
    local radius = getFOVRadius()
    fovCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
    fovCircle.Visible = true
end

-- ========================================================
-- GIỮ MÀN HÌNH
-- ========================================================
local MenuGui
local screenHeld = false
local activeTouches = 0

local function isPointInOurGui(x, y)
    if not MenuGui then return false end
    local ok, objs = pcall(function() return UserInputService:GetGuiObjectsAtPosition(x, y) end)
    if not ok or not objs then return false end
    for _, obj in ipairs(objs) do
        if obj:IsDescendantOf(MenuGui) then return true end
    end
    return false
end

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        if not isPointInOurGui(input.Position.X, input.Position.Y) then
            activeTouches = activeTouches + 1
            screenHeld = true
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeTouches = math.max(0, activeTouches - 1)
        if activeTouches == 0 then screenHeld = false end
    end
end)

-- ========================================================
-- CACHE & HELPERS
-- ========================================================
local levelCache, islandCache, bodyCache, bodyCacheTime, espBoxCache, pvpCache = {}, {}, {}, {}, {}, {}

local function getRoot(player)
    local char = player.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso")
end

local function getAimPoint(player)
    local char = player.Character
    if not char then return nil end
    local parts = { "UpperTorso", "Torso", "HumanoidRootPart", "LowerTorso", "Head" }
    for _, n in ipairs(parts) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then return p.Position end
    end
    return nil
end

local function parseNumber(val)
    if type(val) == "number" then
        if val > 0 then return val end
        return nil
    end
    if type(val) == "string" then
        local digits = val:match("%d+")
        if digits then
            local n = tonumber(digits)
            if n and n > 0 then return n end
        end
    end
    return nil
end

local function isLevelKey(name)
    local n = tostring(name):lower()
    return n == "level" or n == "lv" or n == "lvl"
        or n:find("level") or n:find("cấp")
end

local function computeLevel(player)
    if player == LocalPlayer then
        local pg = player:FindFirstChild("PlayerGui")
        local main = pg and pg:FindFirstChild("Main")
        local lvlLbl = main and main:FindFirstChild("Level")
        if lvlLbl and lvlLbl:IsA("TextLabel") then
            local n = tonumber(string.match(lvlLbl.Text, "%d+"))
            if n and n > 0 then return n end
        end
    end
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") and isLevelKey(v.Name) then
                local num = parseNumber(v.Value)
                if num then return num end
            end
        end
    end
    local okAttr, attrs = pcall(function() return player:GetAttributes() end)
    if okAttr and attrs then
        for k, v in pairs(attrs) do
            if isLevelKey(k) then
                local num = parseNumber(v)
                if num then return num end
            end
        end
    end
    return 0
end

local function getPlayerLevel(player)
    local now = os.clock()
    local c = levelCache[player]
    if c and (now - c.time) < 0.5 then return c.value end
    local v = computeLevel(player)
    levelCache[player] = { value = v, time = now }
    return v
end

local function getNPCLevel(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    local lvl = model:GetAttribute("Level")
    if lvl then return lvl end
    local nameMap = {
        ["bandit"] = 5,
        ["monkey"] = 14, ["gorilla"] = 20, ["the gorilla king"] = 25,
        ["pirate"] = 35, ["brute"] = 45, ["bobby"] = 55, ["the saw"] = 100,
        ["desert bandit"] = 60, ["desert officer"] = 75,
        ["snow bandit"] = 90, ["snowman"] = 100, ["yeti"] = 110,
        ["chief petty officer"] = 120, ["vice admiral"] = 130,
        ["sky bandit"] = 150, ["dark master"] = 175,
        ["warden"] = 190, ["dangerous prisoner"] = 210, ["chief warden"] = 230,
        ["toga warrior"] = 250, ["gladiator"] = 275,
        ["military soldier"] = 300, ["military spy"] = 325, ["magma admiral"] = 350,
        ["fishman warrior"] = 375, ["fishman commando"] = 400, ["fishman lord"] = 425,
        ["god's guard"] = 450, ["shanda"] = 475, ["royal squad"] = 525, ["royal soldier"] = 550,
        ["wysper"] = 500, ["thunder god"] = 575,
        ["galley pirate"] = 625, ["galley captain"] = 650, ["cyborg"] = 675,
        ["mob leader"] = 30,
    }
    local lower = string.lower(model.Name)
    for k, v in pairs(nameMap) do
        if lower:find(k) then return v end
    end
    return nil
end

local function isBossNPC(obj)
    local n = string.lower(obj.Name)
    for _, boss in ipairs(BOSS_NAMES) do
        if n == boss or n:find(boss) then return true end
    end
    return false
end

local function isPureBossNPC(obj)
    local n = string.lower(obj.Name)
    for _, boss in ipairs(BOSS_NAMES) do
        if n == boss then return true end
    end
    return false
end

local function getNPCPos(model)
    local hrp = model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("Head")
    if hrp and hrp:IsA("BasePart") then return hrp.Position end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then return d.Position end
    end
    return nil
end

-- ========================================================
-- NORMALIZE + WORD MATCH
-- ========================================================
local function normalizeString(s)
    local str = string.lower(tostring(s))
    str = str:gsub("á","a"):gsub("à","a"):gsub("ả","a"):gsub("ã","a"):gsub("ạ","a")
    str = str:gsub("ă","a"):gsub("â","a")
    str = str:gsub("é","e"):gsub("è","e"):gsub("ẻ","e"):gsub("ẽ","e"):gsub("ẹ","e")
    str = str:gsub("ê","e")
    str = str:gsub("í","i"):gsub("ì","i"):gsub("ỉ","i"):gsub("ĩ","i"):gsub("ị","i")
    str = str:gsub("ó","o"):gsub("ò","o"):gsub("ỏ","o"):gsub("õ","o"):gsub("ọ","o")
    str = str:gsub("ô","o"):gsub("ơ","o")
    str = str:gsub("ú","u"):gsub("ù","u"):gsub("ủ","u"):gsub("ũ","u"):gsub("ụ","u")
    str = str:gsub("ư","u")
    str = str:gsub("ý","y"):gsub("ỳ","y"):gsub("ỷ","y"):gsub("ỹ","y"):gsub("ỵ","y")
    str = str:gsub("đ","d")
    return str
end

local function containsWord(haystack, needle)
    if not haystack or not needle or needle == "" then return false end
    local pattern = "%f[%w]" .. needle:gsub("(%W)", "%%%1") .. "%f[%W]"
    local ok, res = pcall(function() return haystack:find(pattern) end)
    if ok and res then return true end
    return haystack:find(needle, 1, true) ~= nil
end

local function getEnemyNameCandidates(enemyName)
    local list = {}
    local target = normalizeString(enemyName)
    table.insert(list, target)
    for alias, eng in pairs(ENEMY_ALIASES) do
        local engNorm = normalizeString(eng)
        if engNorm == target then
            table.insert(list, normalizeString(alias))
        end
    end
    return list
end

-- ========================================================
-- TELEPORT + HOVER LOCK
-- ========================================================
local hoverLockActive = false
local hoverLockTarget = nil
local hoverLockPos = nil
local hoverLastTP = 0
local HOVER_TP_INTERVAL = 0.12

local function teleportToPosition(pos)
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum  = char:FindFirstChildOfClass("Humanoid")
    if not root then return end
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    pcall(function() root.Velocity = Vector3.zero end)
    root.CFrame = CFrame.new(pos)
    if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
end

local function setHoverLock(targetModel, hoverPos)
    hoverLockActive = true
    hoverLockTarget = targetModel
    hoverLockPos = hoverPos
end

local function releaseHoverLock()
    hoverLockActive = false
    hoverLockTarget = nil
    hoverLockPos = nil
end

task.spawn(function()
    while true do
        task.wait(0.05)
        if not hoverLockActive then continue end
        if not LocalPlayer.Character then continue end
        if not hoverLockTarget or not hoverLockTarget.Parent then
            releaseHoverLock()
            continue
        end
        local hum = hoverLockTarget:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then
            releaseHoverLock()
            continue
        end
        local now = os.clock()
        if now - hoverLastTP >= HOVER_TP_INTERVAL then
            hoverLastTP = now
            local npcPos = getNPCPos(hoverLockTarget)
            if npcPos then
                local newHover = npcPos + Vector3.new(0, Config.HoverOffset or 9, 0)
                hoverLockPos = newHover
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
                    pcall(function() root.Velocity = Vector3.zero end)
                    root.CFrame = CFrame.new(newHover)
                end
            end
        end
    end
end)

-- ========================================================
-- PVP & ISLAND DETECT
-- ========================================================
local function parsePvPValue(v)
    if type(v) == "boolean" then return v end
    if type(v) == "number" then return v > 0 end
    if type(v) == "string" then
        local s = v:lower()
        if s == "true" or s == "on" or s == "bật" or s == "enabled" or s == "1" then return true end
        if s == "false" or s == "off" or s == "tắt" or s == "disabled" or s == "0" then return false end
    end
    return nil
end

local function detectPvP(player)
    if not player then return false end
    local okA, attrs = pcall(function() return player:GetAttributes() end)
    if okA and attrs then
        for k, v in pairs(attrs) do
            local lk = tostring(k):lower()
            if lk:find("pvp") or lk:find("combat") or lk:find("insafe") or lk:find("safezone") then
                local r = parsePvPValue(v)
                if r ~= nil then return r end
            end
        end
    end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        local main = pg:FindFirstChild("Main")
        if main then
            local pvpLbl = main:FindFirstChild("PvpDisabled")
            if pvpLbl and pvpLbl:IsA("TextLabel") and pvpLbl.Visible then
                return false
            end
            local inCombat = main:FindFirstChild("InCombat")
            if inCombat and inCombat:IsA("TextLabel") then
                local txt = tostring(inCombat.Text):lower()
                if txt:find("combat") or txt:find("battle") then return true end
            end
        end
    end
    return false
end

local function isPlayerInPvP(player)
    if not Config.RequirePvP then return true end
    if not player then return false end
    local now = os.clock()
    local c = pvpCache[player]
    if c and (now - c.time) < 0.2 then return c.value end
    local value = detectPvP(player)
    pvpCache[player] = { value = value, time = now }
    return value
end

local ISLAND_FOLDERS = {"Map", "Islands", "World", "Regions", "Locations"}

local function computeIslandName(player)
    if not Config.ShowIsland then return "" end
    local root = getRoot(player)
    if not root then return "" end
    local pos = root.Position
    for _, folderName in ipairs(ISLAND_FOLDERS) do
        local folder = Workspace:FindFirstChild(folderName)
        if folder then
            for _, island in ipairs(folder:GetChildren()) do
                local ok, name = pcall(function()
                    if island:IsA("BasePart") then
                        local lp = island.CFrame:PointToObjectSpace(pos)
                        local half = island.Size / 2
                        if math.abs(lp.X) <= half.X + 30
                        and math.abs(lp.Y) <= half.Y + 40
                        and math.abs(lp.Z) <= half.Z + 30 then
                            return island.Name
                        end
                    elseif island:IsA("Model") then
                        local cf, size = island:GetBoundingBox()
                        local lp = cf:PointToObjectSpace(pos)
                        local half = size / 2
                        if math.abs(lp.X) <= half.X + 30
                        and math.abs(lp.Y) <= half.Y + 40
                        and math.abs(lp.Z) <= half.Z + 30 then
                            return island.Name
                        end
                    end
                end)
                if ok and name then return name end
            end
        end
    end
    local bestName, bestDist = nil, math.huge
    for _, isl in ipairs(Islands) do
        local d = (pos - isl.pos).Magnitude
        if d < bestDist and d < 450 then
            bestName, bestDist = isl.name, d
        end
    end
    return bestName or "Không rõ"
end

local function getIslandName(player)
    local now = os.clock()
    local c = islandCache[player]
    if c and (now - c.time) < 1.0 then return c.value end
    local v = computeIslandName(player)
    islandCache[player] = { value = v, time = now }
    return v
end

Players.PlayerRemoving:Connect(function(p)
    levelCache[p] = nil; islandCache[p] = nil; pvpCache[p] = nil
end)

-- ========================================================
-- WEAPON SYSTEM
-- ========================================================
local function getAllTools()
    local list = {}
    local char = LocalPlayer.Character
    if char then
        for _, c in ipairs(char:GetChildren()) do
            if c:IsA("Tool") then table.insert(list, c) end
        end
    end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        for _, c in ipairs(bp:GetChildren()) do
            if c:IsA("Tool") then table.insert(list, c) end
        end
    end
    return list
end

local function classifyTool(tool)
    local n = string.lower(tool.Name)
    if n:find("sword") or n:find("kiếm") or n:find("blade")
    or n:find("cutlass") or n:find("saber") or n:find("katana")
    or n:find("bisento") or n:find("trident") or n:find("staff")
    or n:find("scythe") or n:find("axe") or n:find("hammer")
    or n:find("dark blade") or n:find("pole") or n:find("relic")
    or n:find("soul cane") then
        return "Sword"
    end
    if n:find("fruit") or n:find("trái") or n:find("gomu")
    or n:find("mera") or n:find("hie") or n:find("suna")
    or n:find("bara") or n:find("bomb") or n:find("smoke")
    or n:find("flame") or n:find("ice") or n:find("dark")
    or n:find("light") or n:find("magma") or n:find("quake")
    or n:find("string") or n:find("phoenix") or n:find("rumble")
    or n:find("paw") or n:find("gravity") or n:find("dragon")
    or n:find("blox") or n:find("spike") or n:find("spring")
    or n:find("chop") or n:find("sand") or n:find("rubber")
    or n:find("buddha") or n:find("rumble-rumble") then
        return "Fruit"
    end
    return "Melee"
end

local function getWeaponOfType(weaponType)
    for _, t in ipairs(getAllTools()) do
        if classifyTool(t) == weaponType then return t end
    end
    return nil
end

local function findToolInChar()
    local char = LocalPlayer.Character
    if not char then return nil end
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("Tool") then return c end
    end
    return nil
end

local function equipWeaponOfType(weaponType)
    local char = LocalPlayer.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local current = findToolInChar()
    if current and classifyTool(current) == weaponType then return true end
    local tool = getWeaponOfType(weaponType)
    if not tool then return false end
    local ok = pcall(function() tool.Parent = char end)
    if ok then return true end
    pcall(function() hum:EquipTool(tool) end)
    return true
end

-- ========================================================
-- ATTACK V31.3: CLICK GÓC DƯỚI + REMOTE CM1 + COMME
-- ========================================================
local function clickCornerOutside()
    if not VirtualInputManager then return end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(3, vp.Y - 3, 0, true, game, 0)
        VirtualInputManager:SendMouseButtonEvent(3, vp.Y - 3, 0, false, game, 0)
    end)
end

local function pressAttackKey()
    if not VirtualInputManager then return end
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
    end)
end

local function fireM1Remotes()
    pcall(function()
        local re = getRemote("RemoteEvent")
        if re then re:FireServer("CM1", 1) end
    end)
    pcall(function()
        local rem = getRemote("Remote")
        if rem then rem:FireServer("CM1", 1) end
    end)
    pcall(function()
        local commE = getRemote("CommE")
        if commE then
            commE:FireServer("M1")
            commE:FireServer("Attack")
        end
    end)
end

local function performAttack()
    local current = findToolInChar()
    local wType = Config.WeaponType
    if current then
        wType = classifyTool(current)
        pcall(function() current:Activate() end)
    end
    clickCornerOutside()
    fireM1Remotes()
    if wType == "Melee" or wType == "Fruit" then
        pressAttackKey()
    end
end

-- ========================================================
-- QUEST DETECT V31.3 (ĐỌC ĐÚNG TEXT TRONG MAIN.QUEST)
-- ========================================================
local function getQuestPanel()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    return main and main:FindFirstChild("Quest")
end

-- Thu thập toàn bộ text của quest hiện tại
local function getActiveQuestInfo()
    local q = getQuestPanel()
    if not q then return false, {}, "" end
    if not q.Visible then return false, {}, "" end

    local texts = {}
    for _, d in ipairs(q:GetDescendants()) do
        if d:IsA("TextLabel") then
            local t = tostring(d.Text or "")
            local tl = string.lower(t)
            if t ~= "" and tl ~= "quest" and tl ~= "nhiệm vụ" and tl ~= "nhiem vu"
            and not tl:find("reward") and not tl:find("phần thưởng")
            and not tl:find("exp") and not tl:find("$") then
                table.insert(texts, t)
            end
        end
    end
    local joined = table.concat(texts, " | ")
    return (#texts > 0), texts, joined
end

local function isSpecialQuest()
    local active, _, joined = getActiveQuestInfo()
    if not active then return false end
    local txt = normalizeString(joined)
    return txt:find("easter", 1, true) or txt:find("egg", 1, true)
        or txt:find("collect", 1, true) or txt:find("deliver", 1, true)
end

-- Trích xuất tên quái từ quest text (VD: "Tiêu diệt 6 Khỉ (0/6)" -> "Khỉ")
local function extractEnemyFromQuestText(joinedText)
    if not joinedText or joinedText == "" then return nil end

    -- Pattern tiếng Việt: Tiêu diệt X <TênQuái>
    local vi = joinedText:match("Tiêu diệt %d+ ([^%(]+)")
    if not vi then vi = joinedText:match("tiêu diệt %d+ ([^%(]+)") end
    if vi then
        vi = vi:gsub("^%s+", ""):gsub("%s+$", "")
        if vi ~= "" then return vi end
    end

    -- Pattern tiếng Anh: Defeat X <EnemyName>
    local en = joinedText:match("Defeat %d+ ([^%(]+)")
    if not en then en = joinedText:match("defeat %d+ ([^%(]+)") end
    if en then
        en = en:gsub("^%s+", ""):gsub("%s+$", "")
        if en ~= "" then return en end
    end

    -- Fallback: dò alias
    local norm = normalizeString(joinedText)
    for alias, eng in pairs(ENEMY_ALIASES) do
        local na = normalizeString(alias)
        if containsWord(norm, na) then
            return eng
        end
    end
    return nil
end

-- Lấy enemy hiện tại từ quest đang active
local function getCurrentQuestEnemy()
    local active, _, joined = getActiveQuestInfo()
    if not active then return nil end
    local enemy = extractEnemyFromQuestText(joined)
    if enemy then return enemy end
    -- Dò trong text xem có khớp enemy nào của ENEMY_ALIASES
    local norm = normalizeString(joined)
    for alias, eng in pairs(ENEMY_ALIASES) do
        if containsWord(norm, normalizeString(alias)) then
            return eng
        end
    end
    return nil
end

-- Kiểm tra quest active có phải cho enemyName không (cả Việt lẫn Anh)
local function isQuestActiveFor(enemyName)
    local active, _, joined = getActiveQuestInfo()
    if not active then return false end
    local joinedNorm = normalizeString(joined)
    local candidates = getEnemyNameCandidates(enemyName)
    for _, cand in ipairs(candidates) do
        if containsWord(joinedNorm, cand) then return true end
    end
    return false
end

local function clickUIButton(btn)
    if not btn or not VirtualInputManager then return false end
    local ok, pos = pcall(function()
        local p = btn.AbsolutePosition
        local s = btn.AbsoluteSize
        return Vector2.new(p.X + s.X / 2, p.Y + s.Y / 2)
    end)
    if not ok or not pos then return false end
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
        task.wait(0.08)
        VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
    end)
    return true
end

local function isYellowColor(c)
    return c and c.R > 0.72 and c.G > 0.55 and c.B < 0.45
end

local function hasQuestIndicator(model)
    if not model or not model.Parent then return false end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("Highlight") then
            if isYellowColor(d.FillColor) or isYellowColor(d.OutlineColor) then return true end
        elseif d:IsA("SelectionBox") then
            if isYellowColor(d.Color) then return true end
        elseif d:IsA("BasePart") then
            local n = string.lower(d.Name)
            if (n:find("circle") or n:find("ring") or n:find("aura")
               or n:find("indicator") or n:find("vong") or n:find("quest"))
               and (isYellowColor(d.Color) or isYellowColor(d.BrickColor.Color)) then
                return true
            end
        end
    end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BillboardGui") then
            for _, sub in ipairs(d:GetDescendants()) do
                if sub:IsA("TextLabel") and sub.Visible then
                    local txt = string.lower(tostring(sub.Text))
                    if (txt:find("nhiệm vụ") or txt:find("nhiem vu") or txt:find("quest"))
                    and isYellowColor(sub.TextColor3) then
                        return true
                    end
                end
            end
        elseif d:IsA("TextLabel") and d.Visible then
            local txt = string.lower(tostring(d.Text))
            if (txt:find("nhiệm vụ") or txt:find("nhiem vu") or txt:find("quest"))
            and isYellowColor(d.TextColor3) then
                return true
            end
        end
    end
    return false
end

-- Tìm NPC Quest Giver đúng đảo
local function findQuestGiverNPC(islandInfo)
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local targetPos = islandInfo and islandInfo.pos or myPos
    local best, bestDist = nil, math.huge

    local function consider(obj)
        if not obj or not obj.Parent then return end
        if not obj:IsA("Model") then return end
        if not obj:FindFirstChildOfClass("Humanoid") then return end
        local pos = getNPCPos(obj)
        if not pos then return end
        local dIsland = (pos - targetPos).Magnitude
        if dIsland > 600 then return end
        local isIndicator = hasQuestIndicator(obj)
        local nameLower = string.lower(obj.Name)
        local isNameMatch = false
        if islandInfo and QUEST_GIVERS[islandInfo.name] then
            local qg = QUEST_GIVERS[islandInfo.name]
            if nameLower:find(qg.npc, 1, true) or nameLower:find("adventure") or nameLower:find("quest") then
                isNameMatch = true
            end
        end
        if isIndicator or isNameMatch then
            local score = (isIndicator and 1000 or 0) + (isNameMatch and 500 or 0) - dIsland * 0.1
            if score > -bestDist then
                -- chọn theo score cao nhất
            end
            local dPlayer = (pos - myPos).Magnitude
            if isIndicator and dPlayer < bestDist then
                best, bestDist = obj, dPlayer
            elseif not best and isNameMatch and dPlayer < bestDist then
                best, bestDist = obj, dPlayer
            end
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder and islandInfo then
        local islandModel = mapFolder:FindFirstChild(islandInfo.name)
        if islandModel then
            for _, d in ipairs(islandModel:GetDescendants()) do
                if d:IsA("Model") then consider(d) end
            end
        end
    end
    if not best then
        local npcs = Workspace:FindFirstChild("NPCs")
        if npcs then
            for _, d in ipairs(npcs:GetDescendants()) do
                if d:IsA("Model") then consider(d) end
            end
        end
    end
    if not best then
        for _, folderName in ipairs({"Map", "Enemies"}) do
            local folder = Workspace:FindFirstChild(folderName)
            if folder then
                for _, d in ipairs(folder:GetDescendants()) do
                    if d:IsA("Model") then consider(d) end
                end
            end
        end
    end
    return best
end

-- Tương tác mở bảng nhiệm vụ NPC (đa cách + chờ)
local function interactWithNPC(npcModel)
    if not npcModel then return false end
    local pos = getNPCPos(npcModel)
    if not pos then return false end

    local anyPrompt = false
    for _, d in ipairs(npcModel:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            anyPrompt = true
            pcall(function()
                if firesignal then
                    firesignal(d.PromptButtonHoldBegan)
                    task.wait(0.08)
                    firesignal(d.PromptButtonHoldEnded)
                    firesignal(d.Triggered)
                end
            end)
            task.wait(0.15)
        elseif d:IsA("ClickDetector") then
            pcall(function()
                if fireclickdetector then fireclickdetector(d) end
            end)
            task.wait(0.15)
        end
    end

    -- Gửi phím E (Blox Fruits interact)
    if VirtualInputManager then
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            task.wait(0.08)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
    end

    -- Xoay camera tạm và click vào NPC
    if VirtualInputManager then
        local camPos = Camera.CFrame.Position
        pcall(function() Camera.CFrame = CFrame.lookAt(camPos, pos) end)
        local sp = Camera:WorldToViewportPoint(pos + Vector3.new(0, 3, 0))
        if sp.Z > 0 then
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                task.wait(0.08)
                VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
            end)
        end
    end
    return true
end

-- Chọn nút nhiệm vụ trong bảng Dialogue (khớp exact enemy, tránh Khỉ vs Khỉ đột)
local function selectQuestButtonInDialogue(targetEnemyName)
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end

    local buttons = {}
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextButton") and d.Visible then
            local txt = tostring(d.Text or "")
            local tl = string.lower(txt)
            if txt ~= "" and txt ~= "x"
            and not tl:find("chấp nhận") and not tl:find("accept")
            and not tl:find("quay lại") and not tl:find("return")
            and not tl:find("không sao") and not tl:find("close")
            and not tl:find("đóng") then
                table.insert(buttons, d)
            end
        end
    end

    if #buttons == 0 then return nil end

    local candidates = getEnemyNameCandidates(targetEnemyName)
    local bestBtn, bestScore = nil, -1

    for _, btn in ipairs(buttons) do
        local btnNorm = normalizeString(tostring(btn.Text or ""))
        local score = 0
        -- Exact match ưu tiên cao nhất (Khỉ != Khỉ đột)
        for _, cand in ipairs(candidates) do
            if btnNorm == cand then
                score = score + 500
            elseif containsWord(btnNorm, cand) then
                score = score + 100
            end
        end
        if score > bestScore then
            bestScore = score
            bestBtn = btn
        end
    end

    if bestBtn and bestScore > 0 then
        clickUIButton(bestBtn)
        print("[Quest] Chọn nút:", bestBtn.Text)
        return bestBtn
    end
    return nil
end

local function clickChapNhanButton()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return false end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextButton") and d.Visible then
            local txt = string.lower(tostring(d.Text or ""))
            if txt:find("chấp nhận") or txt:find("accept") then
                if clickUIButton(d) then
                    print("[Quest] Đã click Chấp nhận")
                    return true
                end
            end
        end
    end
    return false
end

local function clickCloseDialogButton()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return false end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextButton") and d.Visible then
            local txt = string.lower(tostring(d.Text or ""))
            if txt:find("không sao") or txt:find("quay lại") then
                if clickUIButton(d) then return true end
            end
        end
    end
    return false
end

local function abandonQuestProRemaster()
    pcall(function()
        local cr = getRemote("CommF__")
        if cr then cr:InvokeServer("AbandonQuest") end
    end)
    pcall(function()
        local commF = getRemote("CommF_")
        if commF then commF:InvokeServer("AbandonQuest") end
    end)
end

-- Nhận quest qua remote trực tiếp (Blox Fruits style + Project Remasterizado)
local function startQuestViaRemote(islandInfo)
    local qg = QUEST_GIVERS[islandInfo.name]
    if not qg then return end

    pcall(function()
        local qr = getRemote("QuestRequest")
        if qr then
            qr:InvokeServer("StartQuest", {
                Quest = islandInfo.questId or qg.npc,
                Enemy = qg.enemy,
            })
        end
    end)
    pcall(function()
        local sq = getRemote("StartQuest")
        if sq then
            sq:InvokeServer(islandInfo.questId or qg.npc, islandInfo.questNum or 1)
        end
    end)
    pcall(function()
        local commF = getRemote("CommF_")
        if commF then
            commF:InvokeServer("StartQuest", islandInfo.questId or qg.npc, islandInfo.questNum or 1)
        end
    end)
    pcall(function()
        local commF2 = getRemote("CommF__")
        if commF2 then commF2:InvokeServer("ProQuestProgress") end
    end)
end

-- Quy trình 4 bước nhận quest hoàn chỉnh
local function acceptQuestForIsland(islandInfo)
    local qg = QUEST_GIVERS[islandInfo.name]
    if not qg then return false end

    local qNPC = findQuestGiverNPC(islandInfo)
    if not qNPC then
        print("[Quest] Không tìm thấy NPC Quest Giver trên", islandInfo.name)
        startQuestViaRemote(islandInfo)
        return false
    end

    local pos = getNPCPos(qNPC)
    if not pos then return false end

    local root = getRoot(LocalPlayer)
    if root and (pos - root.Position).Magnitude > 7 then
        local offset = TELEPORT_OVERRIDES[islandInfo.name] or Vector3.new(0, 5, 0)
        teleportToPosition(pos + offset)
        task.wait(0.6)
    end

    -- Thử 2 lần: mở bảng -> chọn nút quest -> chấp nhận
    for attempt = 1, 2 do
        interactWithNPC(qNPC)
        task.wait(0.7)

        local chosen = selectQuestButtonInDialogue(qg.enemy)
        if chosen then
            task.wait(0.5)
            if clickChapNhanButton() then
                task.wait(0.4)
                local active = getActiveQuestInfo()
                if active then
                    print("[Quest] Nhận quest thành công:", qg.enemy)
                    return true
                end
            end
        end
        task.wait(0.3)
    end

    -- Fallback remote nếu UI thất bại
    startQuestViaRemote(islandInfo)
    task.wait(0.4)
    local active = getActiveQuestInfo()
    if active then
        print("[Quest] Nhận quest qua remote:", qg.enemy)
        return true
    end

    clickCloseDialogButton()
    return false
end

-- ========================================================
-- MỞ KHO ĐỒ TỪ XA
-- ========================================================
local function openInventory(allowCameraTrick)
    local npcsFolder = Workspace:FindFirstChild("NPCs")
    local storageNPC = nil
    if npcsFolder then
        for _, obj in ipairs(npcsFolder:GetChildren()) do
            local n = string.lower(obj.Name)
            if n:find("weapons storage") or n:find("kho do") or n:find("storage") then
                storageNPC = obj
                break
            end
        end
    end

    if storageNPC then
        for _, d in ipairs(storageNPC:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                pcall(function()
                    if firesignal then
                        firesignal(d.PromptButtonHoldBegan)
                        task.wait(0.05)
                        firesignal(d.PromptButtonHoldEnded)
                        firesignal(d.Triggered)
                    end
                end)
                print("[Kho Đồ] Đã trigger ProximityPrompt Weapons Storage")
                return true
            end
        end
        if allowCameraTrick and VirtualInputManager then
            local pos = storageNPC:IsA("Model") and getNPCPos(storageNPC) or (storageNPC:IsA("BasePart") and storageNPC.Position)
            if pos then
                local camPos = Camera.CFrame.Position
                pcall(function() Camera.CFrame = CFrame.lookAt(camPos, pos) end)
                local sp = Camera:WorldToViewportPoint(pos)
                if sp.Z > 0 then
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                        task.wait(0.06)
                        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
                    end)
                    return true
                end
            end
        end
    end

    pcall(function()
        local inv = getRemote("InventoryRequest")
        if inv then inv:InvokeServer("Open") end
    end)
    pcall(function()
        local inv1 = getRemote("InventoryRequest1")
        if inv1 then inv1:InvokeServer("Open") end
    end)
    return true
end

-- ========================================================
-- AUTO BUSO V31.3 (MẶC ĐỊNH BẬT)
-- ========================================================
local lastBusoTime = 0
local function autoBusoTick()
    if not Config.AutoBuso then return end
    local now = os.clock()
    if now - lastBusoTime < 1.0 then return end
    lastBusoTime = now
    local char = LocalPlayer.Character
    if not char then return end
    if char:FindFirstChild("HasBuso") then return end

    pcall(function()
        local commF = getRemote("CommF_")
        if commF then commF:InvokeServer("Buso") end
    end)
    pcall(function()
        local commF2 = getRemote("CommF__")
        if commF2 then commF2:InvokeServer("Buso") end
    end)
    pcall(function()
        local eb = getRemote("EquipBuso")
        if eb then eb:FireServer() end
    end)
    pcall(function()
        local bu = getRemote("Buso")
        if bu then bu:FireServer() end
    end)
end

-- ========================================================
-- AUTO CHEST / BOSS / STATS
-- ========================================================
local chestTarget = nil
local chestLastChange = 0

local function isChest(obj)
    local n = string.lower(obj.Name)
    return n:find("chest") or n:find("rương") or n:find("treasure")
end

local function findAllChests()
    local list = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isChest(obj) and obj:IsA("BasePart") then
            local ok = pcall(function() return obj.Position end)
            if ok then table.insert(list, { obj = obj, pos = obj.Position }) end
        elseif isChest(obj) and obj:IsA("Model") then
            local pos = getNPCPos(obj)
            if pos then table.insert(list, { obj = obj, pos = pos }) end
        end
    end
    return list
end

local function findNearestChest()
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local list = findAllChests()
    if #list == 0 then return nil end
    table.sort(list, function(a, b)
        return (a.pos - myPos).Magnitude < (b.pos - myPos).Magnitude
    end)
    return list[1]
end

local function isChestAlive(chestEntry)
    if not chestEntry or not chestEntry.obj then return false end
    return chestEntry.obj.Parent ~= nil
end

local function jumpForChest()
    if not VirtualInputManager then return end
    for i = 1, 3 do
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.15)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
        task.wait(0.2)
    end
end

local function findNearestBoss()
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local container = Workspace:FindFirstChild("Enemies")
    if not container then return nil end
    local best, bestDist = nil, math.huge
    for _, obj in ipairs(container:GetChildren()) do
        local hum = obj:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and isPureBossNPC(obj) then
            local pos = getNPCPos(obj)
            if pos then
                local d = (pos - myPos).Magnitude
                if d < bestDist then best, bestDist = obj, d end
            end
        end
    end
    return best
end

local function buyStat(statName)
    pcall(function()
        local req = getRemote("RequestAddStat")
        if req then req:FireServer(statName, 1) end
    end)
end

local function expandHitbox(model)
    if not model then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    local size = Config.HitboxExpandSize or 12
    for _, partName in ipairs({"Head", "UpperTorso", "Torso", "HumanoidRootPart"}) do
        local p = model:FindFirstChild(partName)
        if p and p:IsA("BasePart") then
            pcall(function()
                p.Size = Vector3.new(size, size, size)
                p.Transparency = 0.8
                p.CanCollide = false
            end)
        end
    end
end

-- ========================================================
-- ENEMY MODELS CACHE
-- ========================================================
local enemyModelsCache = nil
local enemyModelsCacheTime = 0

local function getAllEnemyModels(force)
    local now = os.clock()
    if not force and enemyModelsCache and (now - enemyModelsCacheTime) < 0.5 then
        local valid = {}
        for _, obj in ipairs(enemyModelsCache) do
            if obj.Parent then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    table.insert(valid, obj)
                end
            end
        end
        return valid
    end

    local list = {}
    local seen = {}
    local function addContainer(container)
        if not container then return end
        for _, obj in ipairs(container:GetChildren()) do
            if obj:IsA("Model") and not seen[obj] then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    seen[obj] = true
                    table.insert(list, obj)
                end
            end
        end
    end
    addContainer(Workspace:FindFirstChild("Enemies"))
    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, island in ipairs(mapFolder:GetChildren()) do
            if island:IsA("Model") then
                addContainer(island)
            end
        end
    end
    enemyModelsCache = list
    enemyModelsCacheTime = now
    return list
end

local function scanNormalNPCsByLevel(minLv, maxLv, playerLv)
    local results = {}
    local all = getAllEnemyModels()
    local myRoot = getRoot(LocalPlayer)
    local myPos = myRoot and myRoot.Position or Vector3.zero
    for _, obj in ipairs(all) do
        if not isBossNPC(obj) then
            local pos = getNPCPos(obj)
            if pos then
                local lvl = getNPCLevel(obj)
                if lvl and lvl >= minLv and lvl <= maxLv then
                    local lvlDiff = playerLv and math.abs(lvl - playerLv) or 0
                    local posDiff = (pos - myPos).Magnitude
                    table.insert(results, {
                        model = obj, pos = pos, level = lvl,
                        lvlDiff = lvlDiff, posDiff = posDiff,
                    })
                end
            end
        end
    end
    return results
end

-- Tìm quái theo tên enemy (cả Việt lẫn Anh), khớp chính xác để tránh Khỉ vs Khỉ đột
local function findEnemyByQuestName(enemyName)
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local candidates = getEnemyNameCandidates(enemyName)
    local all = getAllEnemyModels()

    -- Pass 1: exact match hoặc word match chuẩn
    local bestExact, bestExactDist = nil, math.huge
    local bestPartial, bestPartialDist = nil, math.huge

    for _, obj in ipairs(all) do
        local nNorm = normalizeString(obj.Name)
        local pos = getNPCPos(obj)
        if pos then
            local d = (pos - myPos).Magnitude
            local isExact = false
            local isPartial = false
            for _, cand in ipairs(candidates) do
                if nNorm == cand then
                    isExact = true
                    break
                elseif containsWord(nNorm, cand) then
                    isPartial = true
                end
            end
            -- Tránh nhầm Khỉ với Khỉ đột nếu cand là "khi"
            if isPartial and nNorm:find("khi dot", 1, true) then
                local targetIsGorilla = false
                for _, cand in ipairs(candidates) do
                    if cand:find("gorilla") or cand:find("khi dot") then targetIsGorilla = true end
                end
                if not targetIsGorilla then isPartial = false end
            end

            if isExact and d < bestExactDist then
                bestExact, bestExactDist = obj, d
            elseif isPartial and d < bestPartialDist then
                bestPartial, bestPartialDist = obj, d
            end
        end
    end

    return bestExact or bestPartial
end

-- Chọn đảo theo minLv cao nhất thỏa mãn level
local function getIslandForLevel(playerLv)
    local best, bestMin = nil, -1
    for _, isl in ipairs(Islands) do
        if isl.minLv > 0 and playerLv >= isl.minLv and playerLv <= isl.maxLv then
            if isl.minLv > bestMin then
                best, bestMin = isl, isl.minLv
            end
        end
    end
    if not best then
        for _, isl in ipairs(Islands) do
            if isl.minLv > 0 and playerLv >= isl.minLv then
                if isl.minLv > bestMin then
                    best, bestMin = isl, isl.minLv
                end
            end
        end
    end
    return best
end

-- ========================================================
-- FARM LOGIC V31.3 (TỰ ĐỘNG QUÉT QUEST ĐÃ NHẬN + FARM)
-- ========================================================
local farmTarget = nil
local farmLastAttack = 0
local farmLastEquip = 0
local fastAttackLastTime = 0
local questLastAction = 0
local questLastAccept = 0
local lastTeleportTime = 0
local lastQuestEnemyForFarm = nil
local lastFarmEnemyName = nil

local function updateAutoFarmMaxLevel()
    local now = os.clock()
    if now - questLastAction < 0.6 then return end
    questLastAction = now

    local playerLv = getPlayerLevel(LocalPlayer)
    local root = getRoot(LocalPlayer)
    if not root then return end

    -- 1. Quest sự kiện (Easter Egg...) → Abandon
    if isSpecialQuest() then
        abandonQuestProRemaster()
        farmTarget = nil
        lastQuestEnemyForFarm = nil
        lastFarmEnemyName = nil
        releaseHoverLock()
        task.wait(0.4)
        return
    end

    -- 2. KIỂM TRA QUEST ĐANG ACTIVE (kể cả nhận thủ công)
    local active, _, joined = getActiveQuestInfo()
    if active then
        local enemyFromQuest = getCurrentQuestEnemy()
        if enemyFromQuest then
            lastFarmEnemyName = enemyFromQuest

            -- Tìm quái khớp enemy của quest hiện tại
            if not farmTarget or not farmTarget.model
            or not farmTarget.model.Parent
            or not farmTarget.model:FindFirstChildOfClass("Humanoid")
            or farmTarget.model:FindFirstChildOfClass("Humanoid").Health <= 0 then
                farmTarget = nil
                local enemy = findEnemyByQuestName(enemyFromQuest)
                if enemy then
                    local pos = getNPCPos(enemy)
                    if pos then
                        farmTarget = { model = enemy, pos = pos, level = getNPCLevel(enemy) or playerLv }
                        local hoverPos = pos + Vector3.new(0, Config.HoverOffset or 9, 0)
                        teleportToPosition(hoverPos)
                        setHoverLock(enemy, hoverPos)
                        lastTeleportTime = now
                        print("[Quest Farm] TP tới quái của quest:", enemy.Name, "(quest enemy:", enemyFromQuest, ")")
                    end
                end
            end
            return
        end
    end

    -- 3. Không có quest active → tìm đảo theo level và nhận quest
    farmTarget = nil
    lastQuestEnemyForFarm = nil
    releaseHoverLock()

    local isl = getIslandForLevel(playerLv)
    if playerLv >= 750 then
        isl = findIslandByName("Fountain") or isl
    end
    if not isl or not isl.questEnemy then return end

    local qNPC = findQuestGiverNPC(isl)
    if qNPC then
        local pos = getNPCPos(qNPC)
        if pos then
            local dist = (pos - root.Position).Magnitude
            if dist > 8 then
                local offset = TELEPORT_OVERRIDES[isl.name] or Vector3.new(0, 5, 0)
                teleportToPosition(pos + offset)
                task.wait(0.4)
                return
            end
            if now - questLastAccept > 1.5 then
                questLastAccept = now
                acceptQuestForIsland(isl)
            end
        end
    else
        -- Không thấy NPC → TP về đảo
        local offset = TELEPORT_OVERRIDES[isl.name] or Vector3.new(0, 5, 0)
        if (isl.pos - root.Position).Magnitude > 80 then
            teleportToPosition(isl.pos + offset)
        end
    end
end

-- Fast Attack
task.spawn(function()
    while true do
        task.wait(0.005)
        if not (Config.AutoFarmCandy or Config.AutoFarmMaxLv) then continue end
        if not LocalPlayer.Character then continue end
        local now = os.clock()
        if now - fastAttackLastTime < 0.08 then continue end
        fastAttackLastTime = now
        performAttack()
    end
end)

-- Auto Chest
task.spawn(function()
    while true do
        task.wait(0.3)
        if not Config.AutoChest then
            chestTarget = nil
            continue
        end
        if not LocalPlayer.Character then continue end
        if chestTarget and not isChestAlive(chestTarget) then
            chestTarget = nil
            chestLastChange = os.clock()
        end
        if not chestTarget or (os.clock() - chestLastChange) > 5 then
            chestTarget = findNearestChest()
            chestLastChange = os.clock()
        end
        if chestTarget then
            local myRoot = getRoot(LocalPlayer)
            local dist = myRoot and (chestTarget.pos - myRoot.Position).Magnitude or math.huge
            if dist > 8 then
                teleportToPosition(chestTarget.pos + Vector3.new(0, 5, 0))
                task.wait(0.3)
            else
                jumpForChest()
                task.wait(0.5)
                if not isChestAlive(chestTarget) then chestTarget = nil end
            end
        end
    end
end)

-- Auto Boss
task.spawn(function()
    while true do
        task.wait(0.3)
        if not Config.AutoBoss then continue end
        if not LocalPlayer.Character then continue end
        local boss = findNearestBoss()
        if boss then
            local hum = boss:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local pos = getNPCPos(boss)
                if pos then
                    if Config.AutoHitboxFarm then expandHitbox(boss) end
                    local myRoot = getRoot(LocalPlayer)
                    local dist = myRoot and (pos - myRoot.Position).Magnitude or math.huge
                    if dist > 20 then
                        teleportToPosition(pos + Vector3.new(0, Config.HoverOffset, 0))
                    else
                        setHoverLock(boss, pos + Vector3.new(0, Config.HoverOffset, 0))
                        if Config.AutoEquipWeapon then equipWeaponOfType(Config.WeaponType) end
                        performAttack()
                    end
                end
            end
        else
            releaseHoverLock()
        end
    end
end)

-- Auto Stats
task.spawn(function()
    while true do
        task.wait(1)
        if not Config.AutoStatsEnabled then continue end
        if not LocalPlayer.Character then continue end
        if Config.StatMelee then buyStat("Melee") end
        if Config.StatSword then buyStat("Sword") end
        if Config.StatDefense then buyStat("Defense") end
        if Config.StatFruit then buyStat("Demon Fruit") end
    end
end)

-- Anti AFK
task.spawn(function()
    while true do
        task.wait(30)
        if not Config.AntiAFK then continue end
        if VirtualInputManager then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                task.wait(0.1)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            end)
        end
    end
end)

-- Auto Buso loop
task.spawn(function()
    while true do
        task.wait(0.5)
        autoBusoTick()
    end
end)

-- Auto Remote Chest
task.spawn(function()
    while true do
        task.wait(3)
        if not Config.AutoRemoteChest then continue end
        openInventory(false)
    end
end)

-- ========================================================
-- FARM LOOP CHÍNH V31.3
-- ========================================================
task.spawn(function()
    while true do
        task.wait(0.12)
        if not Config.AutoFarmCandy and not Config.AutoFarmMaxLv then
            releaseHoverLock()
            continue
        end
        if not LocalPlayer.Character then
            releaseHoverLock()
            continue
        end

        local now = os.clock()

        if Config.AutoEquipWeapon and (now - farmLastEquip) > 1 then
            farmLastEquip = now
            equipWeaponOfType(Config.WeaponType)
        end

        local playerLv = getPlayerLevel(LocalPlayer)

        if Config.AutoFarmMaxLv then
            updateAutoFarmMaxLevel()
        elseif Config.AutoFarmCandy then
            if not farmTarget or not farmTarget.model
            or not farmTarget.model.Parent
            or not farmTarget.model:FindFirstChildOfClass("Humanoid")
            or farmTarget.model:FindFirstChildOfClass("Humanoid").Health <= 0 then
                farmTarget = nil
                releaseHoverLock()
                local minLv = Config.CandyMinLevel or 5
                local maxLv = Config.CandyMaxLevel or 100
                local list = scanNormalNPCsByLevel(minLv, maxLv, playerLv)
                if #list > 0 then
                    table.sort(list, function(a, b)
                        if a.lvlDiff ~= b.lvlDiff then return a.lvlDiff < b.lvlDiff end
                        return a.posDiff < b.posDiff
                    end)
                    local chosen = list[1]
                    local hoverPos = chosen.pos + Vector3.new(0, Config.HoverOffset or 9, 0)
                    teleportToPosition(hoverPos)
                    farmTarget = chosen
                    setHoverLock(chosen.model, hoverPos)
                    lastTeleportTime = now
                    print(string.format("[Candy] TP -> %s (Lv.%s, diff=%d)",
                        chosen.model.Name, tostring(chosen.level), chosen.lvlDiff))
                end
            end
        end

        -- Đánh đòn chung
        if farmTarget and farmTarget.model and farmTarget.model.Parent then
            local hum = farmTarget.model:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                if Config.AutoHitboxFarm then expandHitbox(farmTarget.model) end
                local myRoot = getRoot(LocalPlayer)
                local npcPos = getNPCPos(farmTarget.model)
                if myRoot and npcPos then
                    local head = farmTarget.model:FindFirstChild("Head")
                    local hrp = farmTarget.model:FindFirstChild("HumanoidRootPart")
                    local height = Config.HoverOffset or 9
                    if head and hrp and head:IsA("BasePart") and hrp:IsA("BasePart") then
                        height = math.abs(head.Position.Y - hrp.Position.Y) + (Config.HoverOffset or 9)
                    end
                    local hoverPos = npcPos + Vector3.new(0, height, 0)
                    if not hoverLockActive or hoverLockTarget ~= farmTarget.model then
                        setHoverLock(farmTarget.model, hoverPos)
                    else
                        hoverLockPos = hoverPos
                    end

                    local targetHead = head and head.Position or npcPos
                    local distToHead = (targetHead - myRoot.Position).Magnitude
                    local reach = Config.M1Reach or 8.0

                    if distToHead > reach + 2 and (now - lastTeleportTime) > 0.15 then
                        teleportToPosition(hoverPos)
                        lastTeleportTime = now
                    end

                    if distToHead <= reach + 4 and now - farmLastAttack > 0.2 then
                        farmLastAttack = now
                        if Config.AutoEquipWeapon then equipWeaponOfType(Config.WeaponType) end
                        performAttack()
                    end
                end
            else
                releaseHoverLock()
                farmTarget = nil
            end
        end
    end
end)

-- ========================================================
-- FULL ESP
-- ========================================================
local BODY_PART_NAMES = {
    "Head", "Torso", "UpperTorso", "LowerTorso",
    "Left Arm", "Right Arm", "Left Leg", "Right Leg",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local bodyCache, bodyCacheTime, espBoxCache = {}, {}, {}

local function getBodyParts(player)
    local now = os.clock()
    if bodyCache[player] and (now - bodyCacheTime[player]) < 0.6 then
        local parts = bodyCache[player]
        local valid = {}
        for _, p in ipairs(parts) do
            if p and p.Parent then table.insert(valid, p) end
        end
        if #valid > 0 then return valid end
    end
    local char = player.Character
    if not char then return {} end
    local parts = {}
    for _, n in ipairs(BODY_PART_NAMES) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then table.insert(parts, p) end
    end
    bodyCache[player] = parts
    bodyCacheTime[player] = now
    return parts
end

local function getBodyCorners(char)
    local player = Players:GetPlayerFromCharacter(char)
    local parts = player and getBodyParts(player) or {}
    if #parts == 0 then
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then
            local cf = root.CFrame
            local h = Vector3.new(1, 3, 1)
            local out = {}
            for _, sx in ipairs({-1, 1}) do
                for _, sy in ipairs({-1, 1}) do
                    for _, sz in ipairs({-1, 1}) do
                        table.insert(out, (cf * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)))
                    end
                end
            end
            return out
        end
        return nil
    end
    local out = {}
    for _, p in ipairs(parts) do
        if p.Parent then
            local cf, sz = p.CFrame, p.Size
            local h = sz / 2
            for _, sx in ipairs({-1, 1}) do
                for _, sy in ipairs({-1, 1}) do
                    for _, sz2 in ipairs({-1, 1}) do
                        table.insert(out, (cf * Vector3.new(sx * h.X, sy * h.Y, sz2 * h.Z)))
                    end
                end
            end
        end
    end
    return out
end

local function projectBodyBox(char)
    if not Camera then return nil end
    local corners = getBodyCorners(char)
    if not corners then return nil end
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local anyFront = false
    for _, c in ipairs(corners) do
        local sp = Camera:WorldToViewportPoint(c)
        if sp.Z > 0 then
            anyFront = true
            if sp.X < minX then minX = sp.X end
            if sp.Y < minY then minY = sp.Y end
            if sp.X > maxX then maxX = sp.X end
            if sp.Y > maxY then maxY = sp.Y end
        end
    end
    if not anyFront then return nil end
    local rawW = maxX - minX
    local rawH = maxY - minY
    if rawW < 0.2 or rawH < 0.2 then return nil end
    local cx = (minX + maxX) / 2
    local cy = (minY + maxY) / 2
    local newW = rawW * Config.ESP_BoxScale
    local newH = rawH * Config.ESP_BoxScale
    minX = cx - newW / 2
    maxX = cx + newW / 2
    minY = cy - newH / 2
    maxY = cy + newH / 2
    if Config.ESP_LiftScale ~= 0 then
        local lift = rawH * Config.ESP_LiftScale
        minY = minY - lift
        maxY = maxY - lift
    end
    return minX, minY, maxX, maxY
end

local function getCachedBox(player)
    local c = espBoxCache[player]
    if c and (os.clock() - c.time) < 0.03 then
        return c.minX, c.minY, c.maxX, c.maxY
    end
    local char = player.Character
    if not char then return nil end
    local minX, minY, maxX, maxY = projectBodyBox(char)
    if minX then
        espBoxCache[player] = { minX = minX, minY = minY, maxX = maxX, maxY = maxY, time = os.clock() }
    end
    return minX, minY, maxX, maxY
end

local function getESPCameraAimPoint(player)
    if not Camera then return nil end
    local minX, minY, maxX, maxY = getCachedBox(player)
    if not minX then return getAimPoint(player) end
    local boxCX = (minX + maxX) / 2
    local boxH = maxY - minY
    local boxCY = minY + boxH * Config.Camera_AimHeightRatio
    local ray = Camera:ViewportPointToRay(boxCX, boxCY)
    local basePt = getAimPoint(player)
    if not basePt then return nil end
    local aimDepth = (basePt - Camera.CFrame.Position).Magnitude
    return ray.Origin + ray.Direction * aimDepth
end

local function getSkeletonPairs(char)
    local list = {}
    local function add(a, b)
        local pa = char:FindFirstChild(a)
        local pb = char:FindFirstChild(b)
        if pa and pb and pa:IsA("BasePart") and pb:IsA("BasePart") then
            table.insert(list, { pa, pb })
        end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.RigType == Enum.HumanoidRigType.R6 then
        add("Head", "Torso")
        add("Torso", "Left Arm"); add("Torso", "Right Arm")
        add("Torso", "Left Leg"); add("Torso", "Right Leg")
        add("Left Arm", "Left Leg"); add("Right Arm", "Right Leg")
    else
        add("Head", "UpperTorso"); add("UpperTorso", "LowerTorso")
        add("UpperTorso", "LeftUpperArm"); add("LeftUpperArm", "LeftLowerArm"); add("LeftLowerArm", "LeftHand")
        add("UpperTorso", "RightUpperArm"); add("RightUpperArm", "RightLowerArm"); add("RightLowerArm", "RightHand")
        add("LowerTorso", "LeftUpperLeg"); add("LeftUpperLeg", "LeftLowerLeg"); add("LeftLowerLeg", "LeftFoot")
        add("LowerTorso", "RightUpperLeg"); add("RightUpperLeg", "RightLowerLeg"); add("RightLowerLeg", "RightFoot")
    end
    return list
end

local function drawLine(parent, p1, p2, color, thickness)
    local dir = p2 - p1
    local len = dir.Magnitude
    if len < 1 then return end
    local angle = math.deg(math.atan2(dir.Y, dir.X))
    local mid = (p1 + p2) / 2
    local line = Instance.new("Frame")
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.Size = UDim2.fromOffset(len, thickness or 1.5)
    line.Position = UDim2.fromOffset(mid.X, mid.Y)
    line.BackgroundColor3 = color
    line.BorderSizePixel = 0
    line.Rotation = angle
    line.ZIndex = 4
    line.Parent = parent
end

local function isInFOV(targetPos)
    if not Camera then return false end
    if Config.AimbotFOV >= 360 then return true end
    local camCF = Camera.CFrame
    local dir = targetPos - camCF.Position
    if dir.Magnitude < 0.01 then return true end
    dir = dir.Unit
    local dot = math.clamp(camCF.LookVector:Dot(dir), -1, 1)
    local angleDeg = math.deg(math.acos(dot))
    return angleDeg <= Config.AimbotFOV / 2
end

local ESPObjects = {}

local function createESP(player)
    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.ZIndex = 5
    box.Parent = ESPContainer
    local stroke = Instance.new("UIStroke", box)
    stroke.Color = Config.ColorBox
    stroke.Thickness = 1.8
    stroke.Transparency = 0.1

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.TextColor3 = Config.ColorText
    nameLbl.TextSize = Config.ESP_TextSize
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextStrokeTransparency = 0.3
    nameLbl.TextXAlignment = Enum.TextXAlignment.Center
    nameLbl.ZIndex = 6
    nameLbl.Parent = box

    local levelLbl = Instance.new("TextLabel")
    levelLbl.BackgroundTransparency = 1
    levelLbl.TextColor3 = Config.ColorLevel
    levelLbl.TextSize = 11
    levelLbl.Font = Enum.Font.GothamBold
    levelLbl.TextStrokeTransparency = 0.3
    levelLbl.TextXAlignment = Enum.TextXAlignment.Center
    levelLbl.ZIndex = 6
    levelLbl.Parent = box

    local infoLbl = Instance.new("TextLabel")
    infoLbl.BackgroundTransparency = 1
    infoLbl.TextColor3 = Color3.fromRGB(255, 220, 120)
    infoLbl.TextSize = 10
    infoLbl.Font = Enum.Font.GothamBold
    infoLbl.TextStrokeTransparency = 0.3
    infoLbl.TextXAlignment = Enum.TextXAlignment.Center
    infoLbl.ZIndex = 6
    infoLbl.Parent = box

    local healthBg = Instance.new("Frame")
    healthBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    healthBg.BorderSizePixel = 0
    healthBg.ZIndex = 5
    healthBg.Parent = box
    local healthBar = Instance.new("Frame")
    healthBar.BackgroundColor3 = Config.ColorAlly
    healthBar.BorderSizePixel = 0
    healthBar.ZIndex = 6
    healthBar.Parent = box

    local skeleton = Instance.new("Frame")
    skeleton.Size = UDim2.new(1, 0, 1, 0)
    skeleton.BackgroundTransparency = 1
    skeleton.ZIndex = 4
    skeleton.Parent = ESPContainer
    local lineC = Instance.new("Frame")
    lineC.Size = UDim2.new(1, 0, 1, 0)
    lineC.BackgroundTransparency = 1
    lineC.ZIndex = 3
    lineC.Parent = ESPContainer

    ESPObjects[player] = {
        box = box, stroke = stroke,
        nameLbl = nameLbl, levelLbl = levelLbl, infoLbl = infoLbl,
        healthBg = healthBg, healthBar = healthBar,
        skeleton = skeleton, lineC = lineC,
    }
end

local function removeESP(player)
    local o = ESPObjects[player]
    if o then
        pcall(function() o.box:Destroy(); o.skeleton:Destroy(); o.lineC:Destroy() end)
    end
    ESPObjects[player] = nil
end

local frameCount = 0

RunService.RenderStepped:Connect(function()
    frameCount = frameCount + 1
    pcall(updateFOVCircle)
    if not Camera then return end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    local cx, cy = vp.X / 2, vp.Y / 2

    for _, player in ipairs(Players:GetPlayers()) do
        local obj = ESPObjects[player]
        if player == LocalPlayer or not Config.ESPEnabled then
            espBoxCache[player] = nil
            if obj then
                obj.box.Visible = false
                obj.skeleton.Visible = false
                for _, c in ipairs(obj.lineC:GetChildren()) do
                    if c:IsA("Frame") then c:Destroy() end
                end
            end
            continue
        end

        local char = player.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local lvl  = getPlayerLevel(player)
        local inPvP = isPlayerInPvP(player)

        local visible = char ~= nil and hum ~= nil and hum.Health > 0
        if visible and Config.ESPOnlyInFOV then
            local pt = getAimPoint(player)
            if pt and not isInFOV(pt) then visible = false end
        end

        if not visible then
            espBoxCache[player] = nil
            if obj then
                obj.box.Visible = false
                obj.skeleton.Visible = false
                for _, c in ipairs(obj.lineC:GetChildren()) do
                    if c:IsA("Frame") then c:Destroy() end
                end
            end
            continue
        end

        if not obj then
            createESP(player)
            obj = ESPObjects[player]
        end

        local minX, minY, maxX, maxY = projectBodyBox(char)
        if minX then
            espBoxCache[player] = { minX = minX, minY = minY, maxX = maxX, maxY = maxY, time = os.clock() }
        end

        if minX and Config.BoxEnabled then
            local w, h = maxX - minX, maxY - minY
            obj.box.Visible = true
            obj.box.Position = UDim2.fromOffset(minX, minY)
            obj.box.Size = UDim2.fromOffset(w, h)

            if Config.ShowName then
                obj.nameLbl.Visible = true
                obj.nameLbl.Position = UDim2.new(0, -50, 0, -20)
                obj.nameLbl.Size = UDim2.new(0, w + 100, 0, 16)
                obj.nameLbl.Text = player.Name
            else
                obj.nameLbl.Visible = false
            end

            if Config.ShowLevel then
                obj.levelLbl.Visible = true
                obj.levelLbl.Position = UDim2.new(0, -50, 0, -36)
                obj.levelLbl.Size = UDim2.new(0, w + 100, 0, 14)
                local lvlText = lvl > 0 and ("Lv. " .. tostring(lvl)) or "Lv. ?"
                obj.levelLbl.Text = lvlText
            else
                obj.levelLbl.Visible = false
            end

            local parts = {}
            if Config.ShowIsland then
                local islandText = getIslandName(player)
                if islandText ~= "" then table.insert(parts, islandText) end
            end
            if Config.ShowPvPTag then
                table.insert(parts, inPvP and "[PvP]" or "[NoPvP]")
            end
            if Config.ShowDistance then
                local myRoot = getRoot(LocalPlayer)
                if myRoot and char and char:FindFirstChild("HumanoidRootPart") then
                    local dist = (char.HumanoidRootPart.Position - myRoot.Position).Magnitude
                    table.insert(parts, string.format("%dm", math.floor(dist)))
                end
            end
            obj.infoLbl.Position = UDim2.new(0, -60, 0, h + 2)
            obj.infoLbl.Size = UDim2.new(0, w + 120, 0, 14)
            obj.infoLbl.Text = table.concat(parts, " | ")
            obj.infoLbl.TextColor3 = inPvP and Config.ColorPvP or Config.ColorNoPvP
            obj.infoLbl.Visible = true

            if Config.ShowHealth then
                local hp = hum.Health / math.max(hum.MaxHealth, 1)
                obj.healthBg.Visible = true
                obj.healthBg.Position = UDim2.new(0, 0, 1, 2)
                obj.healthBg.Size = UDim2.new(1, 0, 0, 4)
                obj.healthBar.Visible = true
                obj.healthBar.Position = UDim2.new(0, 0, 1, 2)
                obj.healthBar.Size = UDim2.new(hp, 0, 0, 4)
                obj.healthBar.BackgroundColor3 = hp > 0.5 and Config.ColorAlly or Config.ColorBox
            else
                obj.healthBg.Visible = false
                obj.healthBar.Visible = false
            end

            obj.stroke.Color = inPvP and Config.ColorPvP or Config.ColorBox
        else
            obj.box.Visible = false
        end

        if frameCount % 2 == 0 then
            for _, c in ipairs(obj.skeleton:GetChildren()) do
                if c:IsA("Frame") then c:Destroy() end
            end
            if Config.SkeletonEnabled and minX then
                obj.skeleton.Visible = true
                for _, pair in ipairs(getSkeletonPairs(char)) do
                    local p1 = Camera:WorldToViewportPoint(pair[1].Position)
                    local p2 = Camera:WorldToViewportPoint(pair[2].Position)
                    if p1.Z > 0 and p2.Z > 0 then
                        drawLine(obj.skeleton, Vector2.new(p1.X, p1.Y), Vector2.new(p2.X, p2.Y), Config.ColorSkeleton, 1.5)
                    end
                end
            else
                obj.skeleton.Visible = false
            end

            for _, c in ipairs(obj.lineC:GetChildren()) do
                if c:IsA("Frame") then c:Destroy() end
            end
            if Config.LineEnabled and minX then
                local head = char:FindFirstChild("Head") or getRoot(player)
                if head then
                    local sp = Camera:WorldToViewportPoint(head.Position)
                    if sp.Z > 0 and sp.X >= 0 and sp.X <= vp.X and sp.Y >= 0 and sp.Y <= vp.Y then
                        drawLine(obj.lineC, Vector2.new(cx, cy), Vector2.new(sp.X, sp.Y), Config.ColorLine, 1.2)
                    end
                end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(removeESP)

-- ========================================================
-- CAMERA LOCK
-- ========================================================
local camLockTarget = nil
local camLockReleaseUntil = 0

local function findClosestTargetForCamera()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getESPCameraAimPoint(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                if Config.RequirePvP and not isPlayerInPvP(p) then continue end
                local dist = (aimPt - myPos).Magnitude
                if dist <= Config.CameraLockRange then
                    if Config.AimOnlyInFOV and not isInFOV(aimPt) then continue end
                    if dist < bestDist then
                        best, bestDist = p, dist
                    end
                end
            end
        end
    end
    return best
end

RunService.RenderStepped:Connect(function()
    if not Config.CameraLockEnabled then return end
    if not LocalPlayer.Character then return end
    if screenHeld then return end
    if os.clock() < camLockReleaseUntil then return end

    local target = findClosestTargetForCamera()
    if not target then
        camLockTarget = nil
        return
    end
    camLockTarget = target

    local aimPt = getESPCameraAimPoint(target) or getAimPoint(target)
    if not aimPt then return end
    local camPos = Camera.CFrame.Position
    local lookAt = CFrame.lookAt(camPos, aimPt)
    Camera.CFrame = Camera.CFrame:Lerp(lookAt, 1 - Config.CameraSmooth)
end)

-- ========================================================
-- SILENT AIM
-- ========================================================
local aimLockTarget = nil
local aimLockUntil  = 0

local function findNearestPlayerForAim()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    local camPos = Camera.CFrame.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getESPCameraAimPoint(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                if Config.RequirePvP and not isPlayerInPvP(p) then continue end
                local myPos = myRoot and myRoot.Position or camPos
                local dist = (aimPt - myPos).Magnitude
                if isInFOV(aimPt) and dist < bestDist then
                    best, bestDist = p, dist
                end
            end
        end
    end
    return best
end

local function snapAimToTarget(target, lock)
    if not target then return nil end
    local myRoot = getRoot(LocalPlayer)
    local aimPt = getESPCameraAimPoint(target) or getAimPoint(target)
    if not myRoot or not aimPt then return nil end
    local savedCam = Camera.CFrame
    local flatPos = Vector3.new(aimPt.X, myRoot.Position.Y, aimPt.Z)
    myRoot.CFrame = CFrame.lookAt(myRoot.Position, flatPos)
    Camera.CFrame = savedCam
    if lock then
        aimLockTarget = target
        aimLockUntil  = os.clock() + Config.AimLockDuration
    end
    return aimPt
end

local function silentAimFire()
    if not Config.SilentAimEnabled then return end
    local target = findNearestPlayerForAim()
    if not target then return end
    snapAimToTarget(target, true)
end

RunService.Heartbeat:Connect(function()
    if os.clock() < aimLockUntil and aimLockTarget then
        local char = aimLockTarget.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and (not Config.RequirePvP or isPlayerInPvP(aimLockTarget)) then
            snapAimToTarget(aimLockTarget, false)
        else
            aimLockTarget = nil
        end
    end
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Z
    or input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.C
    or input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.F then
        if Config.SilentAimEnabled then
            task.spawn(function() pcall(silentAimFire) end)
        end
    end
end)

-- ========================================================
-- TELEPORT TO ISLAND
-- ========================================================
local function teleportToIsland(islandName, basePos)
    if islandName == "Sky" then
        local skyInfo = findIslandByName("Sky")
        local qnpc = findQuestGiverNPC(skyInfo or { name = "Sky", pos = basePos })
        if qnpc then
            local pos = getNPCPos(qnpc)
            if pos then
                teleportToPosition(pos + Vector3.new(0, 6, 0))
                print("[TP] Sky -> NPC Quest Giver:", qnpc.Name)
                return
            end
        end
        teleportToPosition(basePos + Vector3.new(0, 10, 0))
        return
    end
    local offset = TELEPORT_OVERRIDES[islandName] or Vector3.new(0, 5, 0)
    teleportToPosition(basePos + offset)
end

-- ========================================================
-- UI V31.3
-- ========================================================
local MainPanel
local WeaponPopup

local COLORS = {
    Bg        = Color3.fromRGB(14, 14, 18),
    Sidebar   = Color3.fromRGB(17, 17, 23),
    Card      = Color3.fromRGB(23, 23, 31),
    CardHover = Color3.fromRGB(29, 29, 39),
    Red       = Color3.fromRGB(224, 34, 44),
    RedDark   = Color3.fromRGB(120, 22, 28),
    RedSoft   = Color3.fromRGB(64, 22, 28),
    Border    = Color3.fromRGB(42, 42, 54),
    Text      = Color3.fromRGB(242, 242, 246),
    TextDim   = Color3.fromRGB(148, 148, 162),
    Green     = Color3.fromRGB(60, 230, 120),
    TrackOff  = Color3.fromRGB(46, 46, 60),
}

local function makeDrag(handle, target)
    local dragging, startPos, startTarget = false, nil, nil
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; startPos = input.Position; startTarget = target.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startPos
            target.Position = UDim2.new(
                startTarget.X.Scale, startTarget.X.Offset + d.X,
                startTarget.Y.Scale, startTarget.Y.Offset + d.Y
            )
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

local function createToggleRow(parent, icon, title, desc, state, cb)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 48)
    card.BackgroundColor3 = COLORS.Card
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
    local cStroke = Instance.new("UIStroke", card)
    cStroke.Color = COLORS.Border
    cStroke.Thickness = 1
    cStroke.Transparency = 0.45

    local iconBox = Instance.new("Frame")
    iconBox.Size = UDim2.new(0, 28, 0, 28)
    iconBox.Position = UDim2.new(0, 10, 0.5, -14)
    iconBox.BackgroundColor3 = COLORS.Sidebar
    iconBox.BorderSizePixel = 0
    iconBox.Parent = card
    Instance.new("UICorner", iconBox).CornerRadius = UDim.new(0, 6)

    local ic = Instance.new("TextLabel")
    ic.Size = UDim2.new(1, 0, 1, 0)
    ic.BackgroundTransparency = 1
    ic.Text = icon or "★"
    ic.TextColor3 = COLORS.Text
    ic.TextSize = 14
    ic.Font = Enum.Font.GothamBold
    ic.Parent = iconBox

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -110, 0, 15)
    tLbl.Position = UDim2.new(0, 46, 0, 8)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = COLORS.Text
    tLbl.TextSize = 12
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = card

    local dLbl = Instance.new("TextLabel")
    dLbl.Size = UDim2.new(1, -110, 0, 12)
    dLbl.Position = UDim2.new(0, 46, 0, 23)
    dLbl.BackgroundTransparency = 1
    dLbl.Text = desc or ""
    dLbl.TextColor3 = COLORS.TextDim
    dLbl.TextSize = 10
    dLbl.Font = Enum.Font.Gotham
    dLbl.TextXAlignment = Enum.TextXAlignment.Left
    dLbl.TextTruncate = Enum.TextTruncate.AtEnd
    dLbl.Parent = card

    local track = Instance.new("TextButton")
    track.Size = UDim2.new(0, 36, 0, 18)
    track.Position = UDim2.new(1, -46, 0.5, -9)
    track.BackgroundColor3 = state and COLORS.Red or COLORS.TrackOff
    track.BorderSizePixel = 0
    track.Text = ""
    track.AutoButtonColor = false
    track.Parent = card
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local thumb = Instance.new("Frame")
    thumb.Size = UDim2.new(0, 14, 0, 14)
    thumb.Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    thumb.BorderSizePixel = 0
    thumb.Parent = track
    Instance.new("UICorner", thumb).CornerRadius = UDim.new(1, 0)

    local s = state
    track.MouseButton1Click:Connect(function()
        s = not s
        track.BackgroundColor3 = s and COLORS.Red or COLORS.TrackOff
        if s then
            thumb:TweenPosition(UDim2.new(1, -16, 0.5, -7), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.1, true)
        else
            thumb:TweenPosition(UDim2.new(0, 2, 0.5, -7), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.1, true)
        end
        if cb then cb(s) end
    end)
    return card, track
end

local function createSliderRow(parent, icon, title, minV, maxV, defV, cb, isFloat)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 50)
    card.BackgroundColor3 = COLORS.Card
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
    local cStroke = Instance.new("UIStroke", card)
    cStroke.Color = COLORS.Border
    cStroke.Thickness = 1
    cStroke.Transparency = 0.45

    local iconBox = Instance.new("Frame")
    iconBox.Size = UDim2.new(0, 28, 0, 28)
    iconBox.Position = UDim2.new(0, 10, 0, 11)
    iconBox.BackgroundColor3 = COLORS.Sidebar
    iconBox.BorderSizePixel = 0
    iconBox.Parent = card
    Instance.new("UICorner", iconBox).CornerRadius = UDim.new(0, 6)

    local ic = Instance.new("TextLabel")
    ic.Size = UDim2.new(1, 0, 1, 0)
    ic.BackgroundTransparency = 1
    ic.Text = icon or "⚙"
    ic.TextColor3 = COLORS.Text
    ic.TextSize = 14
    ic.Font = Enum.Font.GothamBold
    ic.Parent = iconBox

    local val = defV
    local function fmt(v)
        if isFloat then return string.format("%.2f", v) end
        return string.format("%d", math.floor(v))
    end

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -120, 0, 15)
    tLbl.Position = UDim2.new(0, 46, 0, 6)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = COLORS.Text
    tLbl.TextSize = 11
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = card

    local vLbl = Instance.new("TextLabel")
    vLbl.Size = UDim2.new(0, 54, 0, 15)
    vLbl.Position = UDim2.new(1, -60, 0, 6)
    vLbl.BackgroundTransparency = 1
    vLbl.Text = fmt(val)
    vLbl.TextColor3 = COLORS.Red
    vLbl.TextSize = 11
    vLbl.Font = Enum.Font.GothamBold
    vLbl.TextXAlignment = Enum.TextXAlignment.Right
    vLbl.Parent = card

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -58, 0, 6)
    bar.Position = UDim2.new(0, 46, 0, 30)
    bar.BackgroundColor3 = COLORS.TrackOff
    bar.BorderSizePixel = 0
    bar.Parent = card
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = COLORS.Red
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local function refresh()
        local r = (val - minV) / (maxV - minV)
        fill.Size = UDim2.new(math.clamp(r, 0, 1), 0, 1, 0)
        vLbl.Text = fmt(val)
    end
    refresh()

    local dragging = false
    local function setFromInput(input)
        local absX = bar.AbsolutePosition.X
        local absW = bar.AbsoluteSize.X
        if absW <= 0 then return end
        local r = math.clamp((input.Position.X - absX) / absW, 0, 1)
        local raw = minV + r * (maxV - minV)
        if isFloat then val = raw else val = math.floor(raw) end
        refresh()
        if cb then cb(val) end
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromInput(input)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            setFromInput(input)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    return card, {
        setValue = function(v)
            if isFloat then val = math.clamp(v, minV, maxV)
            else val = math.clamp(math.floor(v), minV, maxV) end
            refresh()
            if cb then cb(val) end
        end
    }
end

local function createActionRow(parent, icon, title, desc, cb)
    local card = Instance.new("TextButton")
    card.Size = UDim2.new(1, 0, 0, 46)
    card.BackgroundColor3 = COLORS.Card
    card.BorderSizePixel = 0
    card.Text = ""
    card.AutoButtonColor = false
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
    local cStroke = Instance.new("UIStroke", card)
    cStroke.Color = COLORS.Border
    cStroke.Thickness = 1
    cStroke.Transparency = 0.45

    local iconBox = Instance.new("Frame")
    iconBox.Size = UDim2.new(0, 28, 0, 28)
    iconBox.Position = UDim2.new(0, 10, 0.5, -14)
    iconBox.BackgroundColor3 = COLORS.Sidebar
    iconBox.BorderSizePixel = 0
    iconBox.Parent = card
    Instance.new("UICorner", iconBox).CornerRadius = UDim.new(0, 6)

    local ic = Instance.new("TextLabel")
    ic.Size = UDim2.new(1, 0, 1, 0)
    ic.BackgroundTransparency = 1
    ic.Text = icon or "➜"
    ic.TextColor3 = COLORS.Text
    ic.TextSize = 14
    ic.Font = Enum.Font.GothamBold
    ic.Parent = iconBox

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -90, 0, 15)
    tLbl.Position = UDim2.new(0, 46, 0, 7)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = COLORS.Text
    tLbl.TextSize = 12
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = card

    local dLbl = Instance.new("TextLabel")
    dLbl.Size = UDim2.new(1, -90, 0, 12)
    dLbl.Position = UDim2.new(0, 46, 0, 22)
    dLbl.BackgroundTransparency = 1
    dLbl.Text = desc or ""
    dLbl.TextColor3 = COLORS.TextDim
    dLbl.TextSize = 10
    dLbl.Font = Enum.Font.Gotham
    dLbl.TextXAlignment = Enum.TextXAlignment.Left
    dLbl.TextTruncate = Enum.TextTruncate.AtEnd
    dLbl.Parent = card

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.new(0, 20, 0, 20)
    arrow.Position = UDim2.new(1, -30, 0.5, -10)
    arrow.BackgroundTransparency = 1
    arrow.Text = "›"
    arrow.TextColor3 = COLORS.Red
    arrow.TextSize = 18
    arrow.Font = Enum.Font.GothamBold
    arrow.Parent = card

    card.MouseEnter:Connect(function() card.BackgroundColor3 = COLORS.CardHover end)
    card.MouseLeave:Connect(function() card.BackgroundColor3 = COLORS.Card end)
    card.MouseButton1Click:Connect(cb)
    return card
end

local function createSectionHeader(parent, icon, title)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 22)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local ic = Instance.new("TextLabel")
    ic.Size = UDim2.new(0, 18, 0, 18)
    ic.Position = UDim2.new(0, 2, 0.5, -9)
    ic.BackgroundTransparency = 1
    ic.Text = icon
    ic.TextColor3 = COLORS.Red
    ic.TextSize = 14
    ic.Font = Enum.Font.GothamBold
    ic.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -26, 1, 0)
    lbl.Position = UDim2.new(0, 24, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = title
    lbl.TextColor3 = COLORS.Red
    lbl.TextSize = 13
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row
    return row
end

local function buildUI()
    MenuGui = Instance.new("ScreenGui")
    MenuGui.Name = "NGPHU_HUB_" .. VERSION
    MenuGui.ResetOnSpawn = false
    MenuGui.IgnoreGuiInset = true
    MenuGui.DisplayOrder = 2147483647
    MenuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    MenuGui.Parent = PlayerGui

    local NBtn = Instance.new("TextButton")
    NBtn.Name = "NBtn"
    NBtn.Size = UDim2.new(0, 40, 0, 40)
    NBtn.Position = UDim2.new(0, 14, 0, 120)
    NBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    NBtn.Text = "N"
    NBtn.TextColor3 = Color3.fromRGB(255, 55, 55)
    NBtn.TextSize = 20
    NBtn.Font = Enum.Font.GothamBlack
    NBtn.AutoButtonColor = false
    NBtn.Active = true
    NBtn.Parent = MenuGui
    Instance.new("UICorner", NBtn).CornerRadius = UDim.new(1, 0)
    local nStroke = Instance.new("UIStroke", NBtn)
    nStroke.Color = Color3.fromRGB(255, 45, 45)
    nStroke.Thickness = 2

    local PANEL_W = 560
    local PANEL_H = 340

    MainPanel = Instance.new("Frame")
    MainPanel.Name = "MainPanel"
    MainPanel.Size = UDim2.new(0, PANEL_W, 0, PANEL_H)
    MainPanel.Position = UDim2.new(0.5, -PANEL_W / 2, 0.5, -PANEL_H / 2)
    MainPanel.BackgroundColor3 = COLORS.Bg
    MainPanel.BorderSizePixel = 0
    MainPanel.Visible = false
    MainPanel.Active = true
    MainPanel.Parent = MenuGui
    Instance.new("UICorner", MainPanel).CornerRadius = UDim.new(0, 12)
    local mStroke = Instance.new("UIStroke", MainPanel)
    mStroke.Color = COLORS.Red
    mStroke.Thickness = 1.2
    mStroke.Transparency = 0.3

    local SIDEBAR_W = 140
    local Sidebar = Instance.new("Frame")
    Sidebar.Size = UDim2.new(0, SIDEBAR_W, 1, 0)
    Sidebar.BackgroundColor3 = COLORS.Sidebar
    Sidebar.BorderSizePixel = 0
    Sidebar.Parent = MainPanel
    Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 12)

    local div = Instance.new("Frame")
    div.Size = UDim2.new(0, 1, 1, -16)
    div.Position = UDim2.new(1, 0, 0, 8)
    div.BackgroundColor3 = COLORS.Border
    div.BorderSizePixel = 0
    div.Parent = Sidebar

    local logoRow = Instance.new("Frame")
    logoRow.Size = UDim2.new(1, -16, 0, 40)
    logoRow.Position = UDim2.new(0, 8, 0, 8)
    logoRow.BackgroundTransparency = 1
    logoRow.Parent = Sidebar

    local logoN = Instance.new("TextLabel")
    logoN.Size = UDim2.new(0, 32, 0, 32)
    logoN.Position = UDim2.new(0, 2, 0, 4)
    logoN.BackgroundTransparency = 1
    logoN.Text = "N"
    logoN.TextColor3 = COLORS.Red
    logoN.TextSize = 28
    logoN.Font = Enum.Font.GothamBlack
    logoN.Parent = logoRow

    local logoTitle = Instance.new("TextLabel")
    logoTitle.Size = UDim2.new(1, -38, 0, 16)
    logoTitle.Position = UDim2.new(0, 38, 0, 4)
    logoTitle.BackgroundTransparency = 1
    logoTitle.RichText = true
    logoTitle.Text = "<font color='#FFFFFF'>ngphu </font><font color='#E1232D'>Hub</font>"
    logoTitle.TextSize = 13
    logoTitle.Font = Enum.Font.GothamBold
    logoTitle.TextXAlignment = Enum.TextXAlignment.Left
    logoTitle.Parent = logoRow

    local logoSub = Instance.new("TextLabel")
    logoSub.Size = UDim2.new(1, -38, 0, 11)
    logoSub.Position = UDim2.new(0, 38, 0, 20)
    logoSub.BackgroundTransparency = 1
    logoSub.Text = VERSION .. " OFFICIAL"
    logoSub.TextColor3 = COLORS.TextDim
    logoSub.TextSize = 8
    logoSub.Font = Enum.Font.Gotham
    logoSub.TextXAlignment = Enum.TextXAlignment.Left
    logoSub.Parent = logoRow

    local NavScroll = Instance.new("ScrollingFrame")
    NavScroll.Size = UDim2.new(1, -10, 1, -104)
    NavScroll.Position = UDim2.new(0, 5, 0, 52)
    NavScroll.BackgroundTransparency = 1
    NavScroll.BorderSizePixel = 0
    NavScroll.ScrollBarThickness = 0
    NavScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    NavScroll.Parent = Sidebar
    local navLayout = Instance.new("UIListLayout")
    navLayout.Padding = UDim.new(0, 3)
    navLayout.SortOrder = Enum.SortOrder.LayoutOrder
    navLayout.Parent = NavScroll

    local userCard = Instance.new("Frame")
    userCard.Size = UDim2.new(1, -16, 0, 38)
    userCard.Position = UDim2.new(0, 8, 1, -46)
    userCard.BackgroundColor3 = COLORS.Card
    userCard.BorderSizePixel = 0
    userCard.Parent = Sidebar
    Instance.new("UICorner", userCard).CornerRadius = UDim.new(0, 8)

    local avatar = Instance.new("Frame")
    avatar.Size = UDim2.new(0, 26, 0, 26)
    avatar.Position = UDim2.new(0, 8, 0.5, -13)
    avatar.BackgroundColor3 = COLORS.Sidebar
    avatar.BorderSizePixel = 0
    avatar.Parent = userCard
    Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)
    local avTxt = Instance.new("TextLabel")
    avTxt.Size = UDim2.new(1, 0, 1, 0)
    avTxt.BackgroundTransparency = 1
    avTxt.Text = "N"
    avTxt.TextColor3 = COLORS.Red
    avTxt.TextSize = 12
    avTxt.Font = Enum.Font.GothamBlack
    avTxt.Parent = avatar

    local uName = Instance.new("TextLabel")
    uName.Size = UDim2.new(1, -44, 0, 12)
    uName.Position = UDim2.new(0, 40, 0, 5)
    uName.BackgroundTransparency = 1
    uName.Text = LocalPlayer.Name
    uName.TextColor3 = COLORS.Text
    uName.TextSize = 10
    uName.Font = Enum.Font.GothamBold
    uName.TextXAlignment = Enum.TextXAlignment.Left
    uName.Parent = userCard

    local uStatus = Instance.new("TextLabel")
    uStatus.Size = UDim2.new(1, -52, 0, 10)
    uStatus.Position = UDim2.new(0, 40, 0, 20)
    uStatus.BackgroundTransparency = 1
    uStatus.Text = "Online"
    uStatus.TextColor3 = COLORS.Green
    uStatus.TextSize = 9
    uStatus.Font = Enum.Font.Gotham
    uStatus.TextXAlignment = Enum.TextXAlignment.Left
    uStatus.Parent = userCard

    local ContentArea = Instance.new("Frame")
    ContentArea.Size = UDim2.new(1, -(SIDEBAR_W + 12), 1, -16)
    ContentArea.Position = UDim2.new(0, SIDEBAR_W + 6, 0, 8)
    ContentArea.BackgroundTransparency = 1
    ContentArea.Parent = MainPanel

    local MinBtn = Instance.new("TextButton")
    MinBtn.Size = UDim2.new(0, 24, 0, 24)
    MinBtn.Position = UDim2.new(1, -56, 0, 4)
    MinBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    MinBtn.Text = "—"
    MinBtn.TextColor3 = COLORS.Text
    MinBtn.TextSize = 12
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.AutoButtonColor = false
    MinBtn.Parent = ContentArea
    Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 5)

    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Size = UDim2.new(0, 24, 0, 24)
    CloseBtn.Position = UDim2.new(1, -28, 0, 4)
    CloseBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    CloseBtn.Text = "✕"
    CloseBtn.TextColor3 = COLORS.Text
    CloseBtn.TextSize = 12
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.AutoButtonColor = false
    CloseBtn.Parent = ContentArea
    Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 5)

    MinBtn.MouseButton1Click:Connect(function() MainPanel.Visible = false end)
    CloseBtn.MouseButton1Click:Connect(function() MainPanel.Visible = false end)

    local PageScroll = Instance.new("ScrollingFrame")
    PageScroll.Size = UDim2.new(1, 0, 1, -34)
    PageScroll.Position = UDim2.new(0, 0, 0, 30)
    PageScroll.BackgroundTransparency = 1
    PageScroll.BorderSizePixel = 0
    PageScroll.ScrollBarThickness = 3
    PageScroll.ScrollBarImageColor3 = COLORS.Red
    PageScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    PageScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    PageScroll.ScrollingDirection = Enum.ScrollingDirection.Y
    PageScroll.Parent = ContentArea

    local PageLayout = Instance.new("UIListLayout")
    PageLayout.Padding = UDim.new(0, 5)
    PageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    PageLayout.Parent = PageScroll

    local Pages = {}
    local function createPage(name)
        local p = Instance.new("Frame")
        p.Name = "Page_" .. name
        p.Size = UDim2.new(1, 0, 0, 0)
        p.AutomaticSize = Enum.AutomaticSize.Y
        p.BackgroundTransparency = 1
        p.Visible = false
        p.Parent = PageScroll
        local l = Instance.new("UIListLayout")
        l.Padding = UDim.new(0, 5)
        l.SortOrder = Enum.SortOrder.LayoutOrder
        l.Parent = p
        Pages[name] = p
        return p
    end

    local navButtons = {}
    local function setTab(tabName)
        for name, page in pairs(Pages) do
            page.Visible = (name == tabName)
        end
        for name, btn in pairs(navButtons) do
            local active = (name == tabName)
            btn.BackgroundColor3 = active and COLORS.RedSoft or Color3.fromRGB(0, 0, 0)
            btn.BackgroundTransparency = active and 0 or 1
            btn.stroke.Color = active and COLORS.Red or COLORS.Border
            btn.stroke.Transparency = active and 0.3 or 0.75
            btn.label.TextColor3 = active and Color3.fromRGB(255, 255, 255) or COLORS.TextDim
            btn.icon.TextColor3 = active and COLORS.Red or COLORS.TextDim
        end
        PageScroll.CanvasPosition = Vector2.new(0, 0)
    end

    local function addNavItem(tabName, icon, label)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 26)
        btn.BackgroundColor3 = COLORS.RedSoft
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = NavScroll
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local stroke = Instance.new("UIStroke", btn)
        stroke.Color = COLORS.Border
        stroke.Thickness = 1
        stroke.Transparency = 0.75

        local ic = Instance.new("TextLabel")
        ic.Size = UDim2.new(0, 22, 1, 0)
        ic.Position = UDim2.new(0, 4, 0, 0)
        ic.BackgroundTransparency = 1
        ic.Text = icon
        ic.TextColor3 = COLORS.TextDim
        ic.TextSize = 12
        ic.Font = Enum.Font.GothamBold
        ic.TextXAlignment = Enum.TextXAlignment.Center
        ic.Parent = btn

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -30, 1, 0)
        lbl.Position = UDim2.new(0, 28, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = label
        lbl.TextColor3 = COLORS.TextDim
        lbl.TextSize = 10
        lbl.Font = Enum.Font.GothamBold
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = btn

        navButtons[tabName] = { btn = btn, stroke = stroke, label = lbl, icon = ic }
        btn.MouseButton1Click:Connect(function() setTab(tabName) end)
        return btn
    end

    -- 1. TRANG CHỦ
    local HomePage = createPage("home")
    createSectionHeader(HomePage, "🏴‍☠️", "Projeto Remasterizado " .. VERSION)
    createActionRow(HomePage, "👁", "Mở mục Visual", "FULL ESP + Level + Health + Distance", function() setTab("visual") end)
    createActionRow(HomePage, "⚡", "Mở mục Farm", "Farm Max Level + Farm Candy", function() setTab("combat") end)
    createActionRow(HomePage, "🥊", "Mở mục PvP", "Camera Lock (mặc định TẮT)", function() setTab("pvp") end)
    createActionRow(HomePage, "🌍", "Mở mục Teleport", "13 đảo + Kho Đồ", function() setTab("move") end)
    createActionRow(HomePage, "⚙", "Mở mục Misc", "Rương / Boss / Stats / Anti AFK / Config", function() setTab("misc") end)

    -- 2. FARM
    local FarmPage = createPage("combat")
    createSectionHeader(FarmPage, "⚡", "Farm Max Level (Quest Logic Thông Minh)")
    createToggleRow(FarmPage, "⚡", "Auto Farm Max Level", "Tự nhận quest đúng đảo + farm đúng quái của quest", Config.AutoFarmMaxLv, function(v)
        Config.AutoFarmMaxLv = v
        if v then
            questLastAction = 0
            questLastAccept = 0
            farmTarget = nil
            lastQuestEnemyForFarm = nil
            lastFarmEnemyName = nil
        end
        if not v then
            releaseHoverLock()
        end
    end)

    createSectionHeader(FarmPage, "🍬", "Farm Candy (CHỈ Lv 5-100, ưu tiên quái cùng level)")
    createToggleRow(FarmPage, "🍬", "Auto Farm Candy", "Sort quái theo độ chênh level gần nhất", Config.AutoFarmCandy, function(v)
        Config.AutoFarmCandy = v
        if v then farmTarget = nil end
        if not v then releaseHoverLock() end
    end)
    createToggleRow(FarmPage, "🗡", "Tự trang bị vũ khí", "Tự cầm vũ khí khi farm", Config.AutoEquipWeapon, function(v) Config.AutoEquipWeapon = v end)
    createSliderRow(FarmPage, "🪂", "Độ Cao Bay", 5, 30, Config.HoverOffset, function(v) Config.HoverOffset = v end, true)
    createSliderRow(FarmPage, "📏", "Tầm M1", 3, 15, Config.M1Reach, function(v) Config.M1Reach = v end, true)

    createSectionHeader(FarmPage, "🗡", "Farm - Chọn Vũ Khí")
    createActionRow(FarmPage, "🗡", "Set vũ khí Farm: " .. Config.WeaponType, "Bấm để mở popup Kiếm / Melee / Fruit", function()
        if WeaponPopup then WeaponPopup.Visible = not WeaponPopup.Visible end
    end)

    -- 3. PVP
    local PvPPage = createPage("pvp")
    createSectionHeader(PvPPage, "🥊", "PvP - Camera Lock (TẮT mặc định)")
    createActionRow(PvPPage, "🔥", "BẬT TẤT CẢ TÍNH NĂNG PVP", "Bật Camera Lock + FOV + Require PvP", function()
        Config.CameraLockEnabled = true
        Config.AimOnlyInFOV = true
        Config.ShowFOVCircle = true
        Config.RequirePvP = true
        updateFOVCircle()
        print("[NGPHU HUB] Đã bật tất cả tính năng PvP")
    end)
    createToggleRow(PvPPage, "🎯", "Camera Lock", "Bật/tắt aim camera vào player gần nhất", Config.CameraLockEnabled, function(v)
        Config.CameraLockEnabled = v
        if not v then camLockTarget = nil end
    end)
    createToggleRow(PvPPage, "🎯", "Chỉ aim trong FOV", "Chỉ bám mục tiêu trong FOV", Config.AimOnlyInFOV, function(v) Config.AimOnlyInFOV = v end)
    createSliderRow(PvPPage, "◎", "Vòng FOV", 10, 360, Config.AimbotFOV, function(v)
        Config.AimbotFOV = v
        updateFOVCircle()
    end)
    createSliderRow(PvPPage, "⚡", "Tốc độ Camera Lock", 0.05, 1.0, Config.CameraSmooth, function(v) Config.CameraSmooth = v end, true)
    createSliderRow(PvPPage, "📏", "Tầm Camera Lock", 200, 2000, Config.CameraLockRange, function(v) Config.CameraLockRange = v end)
    createToggleRow(PvPPage, "⭕", "Hiển thị vòng FOV", "Bật/tắt vòng tròn FOV", Config.ShowFOVCircle, function(v)
        Config.ShowFOVCircle = v
        updateFOVCircle()
    end)
    createToggleRow(PvPPage, "🛡", "Chỉ aim PvP", "Chỉ bám mục tiêu đang PvP", Config.RequirePvP, function(v) Config.RequirePvP = v end)

    -- 4. TELEPORT
    local MovePage = createPage("move")
    createSectionHeader(MovePage, "🌍", "Teleport (" .. #Islands .. " Đảo + Kho Đồ)")
    for _, item in ipairs(Islands) do
        local desc = item.minLv > 0 and string.format("Lv %d-%d (quest: %s)", item.minLv, item.maxLv, tostring(item.questEnemy)) or "Địa điểm đặc biệt"
        createActionRow(MovePage, "🏝️", item.name, desc, function()
            teleportToIsland(item.name, item.pos)
            print("[TP] " .. item.name)
        end)
    end
    createActionRow(MovePage, "🗡", "TP đến Kho Đồ", "Teleport tới Weapons Storage", function()
        teleportToPosition(KHO_DO_POS + Vector3.new(0, 5, 0))
        print("[TP] Kho Đồ (Weapons Storage)")
    end)
    createActionRow(MovePage, "🎒", "Mở Kho Đồ Từ Xa", "Click từ xa vào Weapons Storage", function()
        openInventory(true)
    end)

    -- 5. MISC
    local MiscPage = createPage("misc")
    createSectionHeader(MiscPage, "📦", "Auto Rương / Boss")
    createToggleRow(MiscPage, "📦", "Auto Rương", "TP tới rương + nhảy nhận tiền", Config.AutoChest, function(v) Config.AutoChest = v end)
    createToggleRow(MiscPage, "🗄️", "Auto Mở Rương Kho Đồ Từ Xa", "Trigger ProximityPrompt/Remote định kỳ", Config.AutoRemoteChest, function(v) Config.AutoRemoteChest = v end)
    createToggleRow(MiscPage, "👹", "Auto Farm Boss", "CHỈ đánh NPC có tên Boss", Config.AutoBoss, function(v) Config.AutoBoss = v end)

    createSectionHeader(MiscPage, "💪", "Auto Nâng Điểm")
    createToggleRow(MiscPage, "💪", "Auto Nâng Điểm", "RequestAddStat tự động", Config.AutoStatsEnabled, function(v) Config.AutoStatsEnabled = v end)
    createToggleRow(MiscPage, "🥊", "Melee", "Tự nâng Melee", Config.StatMelee, function(v) Config.StatMelee = v end)
    createToggleRow(MiscPage, "🗡", "Sword", "Tự nâng Sword", Config.StatSword, function(v) Config.StatSword = v end)
    createToggleRow(MiscPage, "🛡", "Defense", "Tự nâng Defense", Config.StatDefense, function(v) Config.StatDefense = v end)
    createToggleRow(MiscPage, "🍎", "Fruit", "Tự nâng Fruit", Config.StatFruit, function(v) Config.StatFruit = v end)

    createSectionHeader(MiscPage, "🛡", "Anti AFK & Khác")
    createToggleRow(MiscPage, "🛡", "Anti AFK", "Chống bị kick khi treo máy", Config.AntiAFK, function(v) Config.AntiAFK = v end)
    createToggleRow(MiscPage, "📦", "Auto Hitbox Farm", "Phóng to Hitbox quái (12x12x12)", Config.AutoHitboxFarm, function(v) Config.AutoHitboxFarm = v end)
    createToggleRow(MiscPage, "🥋", "Auto Buso (Haki)", "EquipBuso định kỳ (MẶC ĐỊNH BẬT)", Config.AutoBuso, function(v) Config.AutoBuso = v end)

    createSectionHeader(MiscPage, "💾", "Config")
    createActionRow(MiscPage, "💾", "Lưu Config", "Lưu toàn bộ cài đặt hiện tại", function()
        saveConfig()
        print("[Config] Đã lưu config!")
    end)
    createActionRow(MiscPage, "📂", "Load Config Đã Lưu", "Tải lại cài đặt từ file config", function()
        local ok = loadConfig()
        if ok then
            MainPanel.Visible = false
            MainPanel.Visible = true
            print("[Config] Đã load config!")
        end
    end)

    -- 6. VISUAL
    local VisualPage = createPage("visual")
    createSectionHeader(VisualPage, "👁", "Visual - FULL ESP (All Players)")
    createToggleRow(VisualPage, "📦", "ESP", "Bật/tắt toàn bộ ESP", Config.ESPEnabled, function(v) Config.ESPEnabled = v end)
    createToggleRow(VisualPage, "🔲", "Box ESP", "Khung chữ nhật quanh nhân vật", Config.BoxEnabled, function(v) Config.BoxEnabled = v end)
    createToggleRow(VisualPage, "🦴", "Skeleton", "Xương nhân vật", Config.SkeletonEnabled, function(v) Config.SkeletonEnabled = v end)
    createToggleRow(VisualPage, "📈", "Snapline", "Đường thẳng từ tâm đến nhân vật", Config.LineEnabled, function(v) Config.LineEnabled = v end)
    createToggleRow(VisualPage, "🔢", "Hiển thị Level", "Level Player (Lv. xx)", Config.ShowLevel, function(v) Config.ShowLevel = v end)
    createToggleRow(VisualPage, "🏝️", "Hiển thị Đảo", "Tên đảo player đang đứng", Config.ShowIsland, function(v) Config.ShowIsland = v end)
    createToggleRow(VisualPage, "❤", "Hiển thị HP", "Thanh máu nhân vật", Config.ShowHealth, function(v) Config.ShowHealth = v end)
    createToggleRow(VisualPage, "📛", "Hiển thị Tên", "Tên player", Config.ShowName, function(v) Config.ShowName = v end)
    createToggleRow(VisualPage, "📏", "Hiển thị Khoảng cách", "Khoảng cách tới player (mét)", Config.ShowDistance, function(v) Config.ShowDistance = v end)
    createToggleRow(VisualPage, "⚔️", "Hiển thị PvP", "Tag [PvP] / [NoPvP]", Config.ShowPvPTag, function(v) Config.ShowPvPTag = v end)

    -- NAV ITEMS
    addNavItem("home",   "🏠", "Trang Chủ")
    addNavItem("combat", "🍬", "Farm")
    addNavItem("pvp",    "🥊", "PvP")
    addNavItem("move",   "🌍", "Teleport")
    addNavItem("misc",   "⚙", "Misc")
    addNavItem("visual", "👁", "Visual")

    -- WEAPON POPUP
    local weaponPopup = Instance.new("Frame")
    weaponPopup.Size = UDim2.new(0, 200, 0, 150)
    weaponPopup.Position = UDim2.new(0.5, 220, 0.5, -75)
    weaponPopup.BackgroundColor3 = COLORS.Bg
    weaponPopup.BorderSizePixel = 0
    weaponPopup.Visible = false
    weaponPopup.Parent = MenuGui
    Instance.new("UICorner", weaponPopup).CornerRadius = UDim.new(0, 10)
    local wpStroke = Instance.new("UIStroke", weaponPopup)
    wpStroke.Color = COLORS.Red
    wpStroke.Thickness = 1
    wpStroke.Transparency = 0.3

    local wpTitle = Instance.new("TextLabel")
    wpTitle.Size = UDim2.new(1, 0, 0, 28)
    wpTitle.Position = UDim2.new(0, 0, 0, 6)
    wpTitle.BackgroundTransparency = 1
    wpTitle.Text = "Chọn Vũ Khí Farm"
    wpTitle.TextColor3 = COLORS.Red
    wpTitle.TextSize = 12
    wpTitle.Font = Enum.Font.GothamBold
    wpTitle.Parent = weaponPopup

    local function addWeaponBtn(txt, value, yPos)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -20, 0, 28)
        b.Position = UDim2.new(0, 10, 0, yPos)
        b.BackgroundColor3 = COLORS.Card
        b.Text = txt
        b.TextColor3 = COLORS.Text
        b.TextSize = 11
        b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        b.Parent = weaponPopup
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(function()
            Config.WeaponType = value
            print("[Weapon] Đã chọn: " .. value)
            weaponPopup.Visible = false
        end)
    end

    addWeaponBtn("🗡 Kiếm (Sword)", "Sword", 38)
    addWeaponBtn("🥊 Melee (Đấm tay)", "Melee", 70)
    addWeaponBtn("🍎 Fruit (Trái Ác Quỷ)", "Fruit", 102)

    WeaponPopup = weaponPopup

    setTab("home")
    makeDrag(logoRow, MainPanel)

    local dragN, startN, targetN = false, nil, nil
    NBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragN = true; startN = input.Position; targetN = NBtn.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragN and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startN
            if d.Magnitude > 4 then
                NBtn.Position = UDim2.new(targetN.X.Scale, targetN.X.Offset + d.X,
                    targetN.Y.Scale, targetN.Y.Offset + d.Y)
            end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then dragN = false end
    end)

    local nStart = nil
    NBtn.MouseButton1Down:Connect(function() nStart = NBtn.Position end)
    NBtn.MouseButton1Click:Connect(function()
        if nStart then
            local moved = math.abs(NBtn.Position.X.Offset - nStart.X.Offset) > 10
                or math.abs(NBtn.Position.Y.Offset - nStart.Y.Offset) > 10
            if not moved then
                MainPanel.Visible = not MainPanel.Visible
            end
            nStart = nil
        end
    end)
end

pcall(buildUI)
updateFOVCircle()

print("✅ NGPHU HUB " .. VERSION .. " - OFFICIAL FULL CODE đã load!")
print("   - Auto Buso MẶC ĐỊNH BẬT, Auto Farm Max Level MẶC ĐỊNH TẮT")
print("   - Đọc đúng quest text từ Main.Quest (không nhầm 'QUEST')")
print("   - Tự farm đúng quái của quest hiện tại (kể cả nhận thủ công)")
print("   - Quest 4 bước: NPC -> Chọn nút quest -> Chấp nhận + fallback remote")
print("   - HoverOffset = 9, Ice TP +18, Sky TP tới NPC")
print("   - Nút Lưu Config & Load Config trong mục Misc")
