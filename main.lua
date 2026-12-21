--[[
    ========================================================
    🛠️ NGPHU HUB V26.0 - PROJETO REMASTERIZADO EDITION
    ========================================================
    - Chạy đúng trên Projeto Remasterizado (log thật)
    - Quest Logic: CommF__(ProQuestProgress) + QuestRequest(StartQuest, table)
    - Bảng đảo + quái + tọa độ THẬT từ log
    - Auto Farm Level: Quest Giver → nhận quest → bay trên đầu quái
    - Random Fruit: BFRandom(Buy), TestingEvent(CandyFruit/Candy, Buy)
    - Add Stats: RequestAddStat
    - Buso: EquipBuso / BusoRequest
    - Set Vũ Khí: popup Kiếm / Melee / Fruit
    - Fast Attack 0.01s chỉ chạy khi Farm bật
    - Camera Lock bật/tắt, chỉ aim trong FOV, ESP All
    - Misc: Auto Rương, Auto Boss, Auto Stats, Anti AFK, Shop
    - Đã xoá Auto Haki phím J tự động
    ========================================================
]]

local Players          = game:GetService("Players")
local Workspace        = game:GetService("Workspace")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage= game:GetService("ReplicatedStorage")

local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

-- Dọn GUI cũ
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

local VERSION = "V26.0"
local CFG_FILE = "NGPHU_HUB_V26.cfg"

-- ========================================================
-- CONFIG
-- ========================================================
local Config = {
    ESPEnabled      = true,
    BoxEnabled      = true,
    SkeletonEnabled = true,
    LineEnabled     = true,
    ShowLevel       = true,
    ShowIsland      = true,
    ShowFOVCircle   = true,

    AimbotFOV        = 120,
    CameraLockEnabled = true,
    CameraSmooth      = 0.35,
    CameraReleaseDelay = 0.5,
    CameraLockRange   = 800,
    RequirePvP        = false,
    AimOnlyInFOV      = true,

    -- FARM
    AutoFarmCandy     = false,
    AutoFarmMaxLv     = false,
    CandyMinLevel     = 5,
    CandyMaxLevel     = 200,
    AutoEquipWeapon   = true,
    WeaponType        = "Sword",
    M1Reach           = 6.0,
    HoverOffset       = 4.5,

    -- EXTRAS
    BuyRaceReroll     = false,
    BuyX2Exp          = false,
    AutoRandomCandy   = false,
    AutoRandomFruit   = false,
    AutoBuso          = false,

    -- CHEST / BOSS
    AutoChest         = false,
    AutoBoss          = false,

    -- STATS
    AutoStatsEnabled  = false,
    StatMelee         = true,
    StatSword         = true,
    StatDefense       = true,
    StatFruit         = false,

    -- ANTI AFK
    AntiAFK           = false,

    -- MISC
    AutoHitboxFarm    = true,
    HitboxExpandSize  = 12,

    ESP_BoxScale   = 1.0,
    ESP_LiftScale  = 0.0,
    Camera_AimHeightRatio = 0.7,

    ColorBox      = Color3.fromRGB(255, 60, 60),
    ColorAlly     = Color3.fromRGB(70, 255, 160),
    ColorSkeleton = Color3.fromRGB(255, 255, 255),
    ColorLine     = Color3.fromRGB(255, 255, 0),
    ColorText     = Color3.fromRGB(255, 255, 255),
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

-- ========================================================
-- BẢNG ĐẢO THẬT TỪ LOG (Projeto Remasterizado)
-- ========================================================
local Islands = {
    { name = "Windmill",         pos = Vector3.new(1068.1, 34.5, 1442.7),  minLv = 1,   maxLv = 10,  questEnemy = "Bandit" },
    { name = "Jungle",           pos = Vector3.new(-1368.7, 62.2, -56.9),  minLv = 10,  maxLv = 40,  questEnemy = "Monkey" },
    { name = "Pirate",           pos = Vector3.new(-1087.8, 44.6, 4148.4), minLv = 40,  maxLv = 60,  questEnemy = "Pirate" },
    { name = "Desert",           pos = Vector3.new(1216.3, 32.1, 4366.7),  minLv = 60,  maxLv = 90,  questEnemy = "Desert Bandit" },
    { name = "Ice",              pos = Vector3.new(1254.0, 7.1, -1464.8),  minLv = 90,  maxLv = 120, questEnemy = "Snow Bandit" },
    { name = "MarineBase",       pos = Vector3.new(-4934.1, 165.4, 4324.1),minLv = 120, maxLv = 150, questEnemy = "Chief Petty Officer" },
    { name = "Sky",              pos = Vector3.new(-5017.7, 357.8, -2391.3),minLv = 150,maxLv = 190, questEnemy = "Sky Bandit" },
    { name = "Colosseum",        pos = Vector3.new(-1650.8, 56.7, -3169.9),minLv = 190, maxLv = 250, questEnemy = "Toga Warrior" },
    { name = "Magma",            pos = Vector3.new(-5563.2, 118.4, 8656.6),minLv = 250, maxLv = 350, questEnemy = "Military Soldier" },
    { name = "Fishmen",          pos = Vector3.new(61376.1, 143.5, 1415.8),minLv = 350, maxLv = 450, questEnemy = "Fishman Warrior" },
    { name = "SkyArea1",         pos = Vector3.new(-4662.9, 907.1, -1777.5),minLv = 450,maxLv = 575, questEnemy = "God's Guard" },
    { name = "SkyArea2",         pos = Vector3.new(-7822.0, 5645.8, -1457.7),minLv=575,maxLv = 700, questEnemy = "Shanda" },
    { name = "Fountain",         pos = Vector3.new(5713.7, 281.5, 4392.4), minLv = 700, maxLv = 750, questEnemy = "Galley Pirate" },
    { name = "Town",             pos = Vector3.new(-832.4, 34.7, 1621.5),  minLv = 0,   maxLv = 0,   questEnemy = nil },
    { name = "MarineStart",      pos = Vector3.new(-2942.4, -47.7, 2022.6),minLv = 0,   maxLv = 0,   questEnemy = nil },
    { name = "Prison",           pos = Vector3.new(5271.3, 69.8, 747.9),   minLv = 0,   maxLv = 0,   questEnemy = nil },
    { name = "MobBoss",          pos = Vector3.new(-2833.5, 36.9, 5464.9), minLv = 0,   maxLv = 0,   questEnemy = nil },
    { name = "TeleportSpawn",    pos = Vector3.new(32463.2, -7.5, 91.5),   minLv = 0,   maxLv = 0,   questEnemy = nil },
    { name = "WaterBase-Plane",  pos = Vector3.new(-1144.5, -60.0, 1636.9),minLv = 0,   maxLv = 0,   questEnemy = nil },
}

local FullIslands = {}
for _, item in ipairs(Islands) do
    FullIslands[item.name] = CFrame.new(item.pos)
end

local FULL_CODES = {
    "sorryForError",
    "sorryForError2",
    "THUNDERFRUIT",
    "NEWUPDATE",
    "RELEASE",
    "SHUTDOWNFIX2",
    "SHUTDOWNFIX1",
}

-- ========================================================
-- REMOTE HELPERS (Projeto Remasterizado)
-- ========================================================
local function getRemote(name)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        return remotes:FindFirstChild(name)
    end
    return nil
end

local function invokeRemote(name, ...)
    local r = getRemote(name)
    if r and r:IsA("RemoteFunction") then
        return r:InvokeServer(...)
    end
end

local function fireRemote(name, ...)
    local r = getRemote(name)
    if r and r:IsA("RemoteEvent") then
        r:FireServer(...)
    end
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
fovCircle.Visible = true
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
-- THEO DÕI CHẠM + XOAY NỬA PHẢI
-- ========================================================
local MenuGui
local screenHeldRight = false
local screenRotatingRight = false
local activeTouchesRight = 0
local lastTouchPos = nil
local lastTouchMoveTime = 0
local ROTATE_THRESHOLD = 8
local RELEASE_DELAY_AFTER_ROTATE = 0.1

local function isPointInOurGui(x, y)
    if not MenuGui then return false end
    local ok, objs = pcall(function() return UserInputService:GetGuiObjectsAtPosition(x, y) end)
    if not ok or not objs then return false end
    for _, obj in ipairs(objs) do
        if obj:IsDescendantOf(MenuGui) then return true end
    end
    return false
end

local function isRightHalf(x, y)
    if not Camera then return false end
    local vp = Camera.ViewportSize
    if vp.X <= 0 then return false end
    return x >= vp.X / 2
end

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        local x, y = input.Position.X, input.Position.Y
        if not isPointInOurGui(x, y) and isRightHalf(x, y) then
            activeTouchesRight = activeTouchesRight + 1
            screenHeldRight = true
            lastTouchPos = Vector2.new(x, y)
        end
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseMovement then
        if screenHeldRight and lastTouchPos then
            local cur = Vector2.new(input.Position.X, input.Position.Y)
            local delta = (cur - lastTouchPos).Magnitude
            if delta > ROTATE_THRESHOLD then
                screenRotatingRight = true
                lastTouchMoveTime = os.clock()
                lastTouchPos = cur
            end
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeTouchesRight = math.max(0, activeTouchesRight - 1)
        if activeTouchesRight == 0 then
            screenHeldRight = false
            screenRotatingRight = false
            lastTouchPos = nil
        end
    end
end)

-- ========================================================
-- CACHE & HELPERS
-- ========================================================
local bodyCache, bodyCacheTime, espBoxCache = {}, {}, {}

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

local function getPlayerLevel(player)
    -- Từ leaderstats
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        local lvl = ls:FindFirstChild("Level")
        if lvl then return lvl.Value end
    end
    -- Từ attribute
    local lvl = player:GetAttribute("Level")
    if lvl then return lvl end
    return 0
end

local function getBeli(player)
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        local beli = ls:FindFirstChild("Beli")
        if beli then return beli.Value end
    end
    return 0
end

local function getNPCLevel(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    -- Từ attributes
    local lvl = model:GetAttribute("Level")
    if lvl then return lvl end
    -- Từ name (đoán)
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

local function getNPCPos(model)
    local hrp = model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("Head")
    if hrp and hrp:IsA("BasePart") then return hrp.Position end
    return nil
end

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

local function scanAllNPCsByLevel(minLv, maxLv)
    local results = {}
    for _, containerName in ipairs({"NPCs", "Enemies", "Mobs", "Monsters"}) do
        local container = Workspace:FindFirstChild(containerName)
        if container then
            for _, obj in ipairs(container:GetChildren()) do
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local pos = getNPCPos(obj)
                    if pos then
                        local lvl = getNPCLevel(obj)
                        if lvl and lvl >= minLv and lvl <= maxLv then
                            table.insert(results, { model = obj, pos = pos, level = lvl })
                        end
                    end
                end
            end
        end
    end
    return results
end

local function smartTeleportToIsland(islandInfo)
    if islandInfo.minLv and islandInfo.minLv > 0 then
        local npcs = scanAllNPCsByLevel(islandInfo.minLv, islandInfo.maxLv)
        if #npcs > 0 then
            table.sort(npcs, function(a, b)
                return (a.pos - islandInfo.pos).Magnitude < (b.pos - islandInfo.pos).Magnitude
            end)
            local chosen = npcs[1]
            teleportToPosition(chosen.pos + Vector3.new(0, 5, 0))
            print(string.format("[Teleport] %s -> %s (Lv.%d)", islandInfo.name, chosen.model.Name, chosen.level))
            return true
        end
    end
    teleportToPosition(islandInfo.pos + Vector3.new(0, 5, 0))
    print("[Teleport] " .. islandInfo.name .. " (fallback)")
    return false
end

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
-- M1 CLICK Ở GÓC TRÁI TRÀN MÉP
-- ========================================================
local function clickLeftEdgeM1()
    if not VirtualInputManager then return end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    local x = 6
    local y = vp.Y * 0.50
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
        VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
    end)
end

local function pressAttackKey()
    if not VirtualInputManager then return end
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
    end)
end

local function performAttack()
    local current = findToolInChar()
    local wType = Config.WeaponType
    if current then wType = classifyTool(current) end
    if wType == "Sword" then
        clickLeftEdgeM1()
    elseif wType == "Melee" then
        clickLeftEdgeM1()
        pressAttackKey()
    elseif wType == "Fruit" then
        pressAttackKey()
    else
        clickLeftEdgeM1()
    end
end

-- ========================================================
-- QUEST LOGIC (Projeto Remasterizado)
-- ========================================================
local function isQuestGiverNPC(model)
    local name = string.lower(model.Name)
    return name:find("quest giver") or name:find("questgiver")
        or name:find("quest") or name:find("nhiệm vụ")
        or name:find("job") or name:find("giver")
end

local function findQuestGiverNPC(islandInfo)
    local containers = {}
    for _, name in ipairs({"NPCs", "Quests", "Quest", "Interactables"}) do
        local f = Workspace:FindFirstChild(name)
        if f then table.insert(containers, f) end
    end
    if #containers == 0 then table.insert(containers, Workspace) end

    local bestNPC, bestDist = nil, math.huge
    for _, container in ipairs(containers) do
        for _, obj in ipairs(container:GetChildren()) do
            if obj:FindFirstChildOfClass("Humanoid") and isQuestGiverNPC(obj) then
                local pos = getNPCPos(obj)
                if pos then
                    local dIsland = (pos - islandInfo.pos).Magnitude
                    if dIsland < 400 and dIsland < bestDist then
                        bestNPC, bestDist = obj, dIsland
                    end
                end
            end
        end
    end
    return bestNPC
end

-- Kiểm tra quest đang active
local function isQuestActiveFor(enemyName)
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    local questGui = main and main:FindFirstChild("Quest")
    if not questGui then return false end
    local container = questGui:FindFirstChild("Container")
    if container then
        local qt = container:FindFirstChild("QuestTitle")
        if qt then
            local title = qt:FindFirstChild("Title")
            if title then
                local txt = string.lower(tostring(title.Text or ""))
                if txt:find(string.lower(enemyName)) then
                    return true
                end
            end
        end
    end
    return false
end

-- Nhận Quest qua QuestRequest (Projeto Remasterizado)
local function startQuestProRemaster(enemyName, questData)
    pcall(function()
        local qr = getRemote("QuestRequest")
        if qr then
            local data = questData or { Enemy = enemyName, Quest = enemyName }
            qr:InvokeServer("StartQuest", data)
            print("[Quest] StartQuest: " .. tostring(enemyName))
        end
    end)
    -- Fallback: click nút Chấp nhận
    pcall(function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if not pg then return end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextButton") then
                local t = string.lower(tostring(d.Text or ""))
                if t:find("chấp nhận") or t:find("accept") then
                    d.MouseButton1Click:Fire()
                    break
                end
            end
        end
    end)
end

local function abandonQuestProRemaster()
    pcall(function()
        local cr = getRemote("CommF__")
        if cr then
            cr:InvokeServer("AbandonQuest")
        end
    end)
end

-- ========================================================
-- MAGIC ELF / COUSIN / KHO ĐỒ
-- ========================================================
local function isMagicElf(obj)
    local n = string.lower(obj.Name)
    return n:find("magic elf") or n:find("blox fruit dealer's cousin")
        or n:find("reroll") or n:find("random")
end

local function findMagicElf()
    local npcs = Workspace:FindFirstChild("NPCs")
    if not npcs then return nil end
    for _, obj in ipairs(npcs:GetChildren()) do
        if obj:FindFirstChildOfClass("Humanoid") and isMagicElf(obj) then
            return obj
        end
    end
    return nil
end

local function findKhoDo()
    local npcs = Workspace:FindFirstChild("NPCs")
    if not npcs then return nil end
    for _, obj in ipairs(npcs:GetChildren()) do
        local n = string.lower(obj.Name)
        if n:find("weapons storage") or n:find("kho") or n:find("storage") then
            return obj
        end
    end
    return nil
end

-- ========================================================
-- AUTO CHEST (Quét toàn Workspace)
-- ========================================================
local function isChest(obj)
    local n = string.lower(obj.Name)
    return n:find("chest") or n:find("rương") or n:find("treasure")
end

local function findNearestChest()
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local best, bestDist = nil, math.huge

    -- Quét toàn bộ Workspace (không chỉ folder Chests)
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isChest(obj) then
            local pos = getNPCPos(obj)
            if not pos and obj:IsA("BasePart") then pos = obj.Position end
            if pos then
                local d = (pos - myPos).Magnitude
                if d < bestDist then
                    best, bestDist = obj, d
                end
            end
        end
    end
    return best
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

-- ========================================================
-- AUTO BOSS
-- ========================================================
local function isBossNPC(obj)
    local n = string.lower(obj.Name)
    return n:find("boss") or n:find("king") or n:find("admiral")
        or n:find("warden") or n:find("lord") or n:find("god")
        or n:find("yeti") or n:find("wysper") or n:find("cyborg")
        or n:find("bobby") or n:find("the saw") or n:find("thunder god")
        or n:find("mob leader") or n:find("fishman lord")
        or n:find("chief warden") or n:find("galley captain")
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
        if hum and hum.Health > 0 and isBossNPC(obj) then
            local pos = getNPCPos(obj)
            if pos then
                local d = (pos - myPos).Magnitude
                if d < bestDist then
                    best, bestDist = obj, d
                end
            end
        end
    end
    return best
end

-- ========================================================
-- AUTO STATS (RequestAddStat)
-- ========================================================
local function buyStat(statName)
    pcall(function()
        local req = getRemote("RequestAddStat")
        if req then
            req:FireServer(statName, 1)
        end
    end)
end

-- ========================================================
-- AUTO HITBOX FARM
-- ========================================================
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
-- RANDOM FRUIT / CANDY (Projeto Remasterizado)
-- ========================================================
local function randomFruitFullChoice()
    pcall(function()
        -- BFRandom (Projeto Remasterizado)
        local bfr = getRemote("BFRandom")
        if bfr then
            bfr:InvokeServer("Info")
            task.wait(0.1)
            bfr:InvokeServer("Buy")
        end
        -- TestingEvent CandyFruit
        local te = getRemote("TestingEvent")
        if te then
            te:InvokeServer("CandyFruit", "Check")
            task.wait(0.1)
            te:InvokeServer("CandyFruit", "Buy", 1, 1)
            task.wait(0.1)
            te:InvokeServer("Candy", "Check")
            te:InvokeServer("Candy", "Buy", 1, 1)
        end
        -- RandomFruitRequest
        local rfr = getRemote("RandomFruitRequest")
        if rfr then
            rfr:InvokeServer()
        end
    end)
end

local function randomCandyFullChoice()
    pcall(function()
        local te = getRemote("TestingEvent")
        if te then
            te:InvokeServer("Candy", "Check")
            task.wait(0.1)
            te:InvokeServer("Candy", "Buy", 1, 1)
        end
    end)
end

-- ========================================================
-- MAIN FARM LOOPS
-- ========================================================
local farmTarget = nil
local farmLastAttack = 0
local farmLastTP = 0
local farmLastEquip = 0
local farmIslandIdx = 1
local farmLastIslandChange = 0
local fastAttackLastTime = 0

local questPhase = "idle"
local questCurrentIsland = nil
local questLastAction = 0
local questLastAccept = 0

local function scanFarmNPCsNearMe(radius, minLv, maxLv)
    local results = {}
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return results end
    local myPos = myRoot.Position
    for _, containerName in ipairs({"Enemies", "Mobs", "Monsters"}) do
        local container = Workspace:FindFirstChild(containerName)
        if container then
            for _, obj in ipairs(container:GetChildren()) do
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 and not isQuestGiverNPC(obj) and not isMagicElf(obj) then
                    local pos = getNPCPos(obj)
                    if pos then
                        local dist = (pos - myPos).Magnitude
                        if dist <= radius then
                            local lvl = getNPCLevel(obj)
                            if lvl and lvl >= minLv and lvl <= maxLv then
                                table.insert(results, {
                                    model = obj, pos = pos, level = lvl, dist = dist,
                                })
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(results, function(a, b) return a.dist < b.dist end)
    return results
end

local function findNPCAnywhere(minLv, maxLv)
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local best, bestDist = nil, math.huge
    for _, containerName in ipairs({"Enemies", "Mobs", "Monsters"}) do
        local container = Workspace:FindFirstChild(containerName)
        if container then
            for _, obj in ipairs(container:GetChildren()) do
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local pos = getNPCPos(obj)
                    if pos then
                        local lvl = getNPCLevel(obj)
                        if lvl and lvl >= minLv and lvl <= maxLv then
                            local d = (pos - myPos).Magnitude
                            if d < bestDist then
                                best, bestDist = obj, d
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function getIslandForLevel(playerLv)
    for _, isl in ipairs(Islands) do
        if isl.minLv > 0 and playerLv >= isl.minLv and playerLv <= isl.maxLv then
            return isl
        end
    end
    return nil
end

local function updateAutoFarmMaxLevel()
    local now = os.clock()
    if now - questLastAction < 1.0 then return end
    questLastAction = now

    local playerLv = getPlayerLevel(LocalPlayer)
    local root = getRoot(LocalPlayer)
    if not root then return end

    local isl = getIslandForLevel(playerLv)
    if not isl or not isl.questEnemy then return end

    local active = isQuestActiveFor(isl.questEnemy)

    -- Nếu đang có quest SAI quái -> Abandon
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    local questGui = main and main:FindFirstChild("Quest")
    if questGui and questGui.Visible and not active then
        abandonQuestProRemaster()
        task.wait(0.3)
        return
    end

    -- Nếu CHƯA có quest đúng -> TP tới Quest Giver -> StartQuest
    if not active then
        local qNPC = findQuestGiverNPC(isl)
        if qNPC then
            local pos = getNPCPos(qNPC)
            if pos then
                local dist = (pos - root.Position).Magnitude
                if dist > 6 then
                    teleportToPosition(pos + Vector3.new(0, 5, 0))
                    return
                end
                if now - questLastAccept > 1.5 then
                    questLastAccept = now
                    startQuestProRemaster(isl.questEnemy)
                end
            end
        else
            smartTeleportToIsland(isl)
            return
        end
        return
    end

    -- Đã có quest đúng -> Farm quái có tên khớp
    if not farmTarget or not farmTarget.model
    or not farmTarget.model.Parent
    or not farmTarget.model:FindFirstChildOfClass("Humanoid")
    or farmTarget.model:FindFirstChildOfClass("Humanoid").Health <= 0 then

        farmTarget = nil
        local container = Workspace:FindFirstChild("Enemies")
        if container then
            local best, bestDist = nil, math.huge
            for _, obj in ipairs(container:GetChildren()) do
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 and string.find(string.lower(obj.Name), string.lower(isl.questEnemy)) then
                    local pos = getNPCPos(obj)
                    if pos then
                        local d = (pos - root.Position).Magnitude
                        if d < bestDist then
                            best, bestDist = obj, d
                        end
                    end
                end
            end
            if best then
                local pos = getNPCPos(best)
                farmTarget = { model = best, pos = pos, level = getNPCLevel(best) or playerLv, dist = 0 }
            end
        end
    end
end

-- ========================================================
-- SIÊU CẤP FAST ATTACK (chỉ chạy khi Farm bật)
-- ========================================================
task.spawn(function()
    while true do
        task.wait(0.005)
        if not (Config.AutoFarmCandy or Config.AutoFarmMaxLv) then
            continue
        end
        if not LocalPlayer.Character then continue end
        local now = os.clock()
        if now - fastAttackLastTime < 0.01 then continue end
        fastAttackLastTime = now
        performAttack()
    end
end)

-- Auto Chest
task.spawn(function()
    while true do
        task.wait(0.3)
        if not Config.AutoChest then continue end
        if not LocalPlayer.Character then continue end
        local chest = findNearestChest()
        if chest then
            local pos = getNPCPos(chest)
            if not pos and chest:IsA("BasePart") then pos = chest.Position end
            if pos then
                local myRoot = getRoot(LocalPlayer)
                local dist = myRoot and (pos - myRoot.Position).Magnitude or math.huge
                if dist > 8 then
                    teleportToPosition(pos + Vector3.new(0, 5, 0))
                    task.wait(0.3)
                end
                jumpForChest()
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
                    if dist > 12 then
                        teleportToPosition(pos + Vector3.new(0, Config.HoverOffset or 4.5, 0))
                    else
                        if Config.AutoEquipWeapon then equipWeaponOfType(Config.WeaponType) end
                        performAttack()
                    end
                end
            end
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

-- Auto Buso
task.spawn(function()
    while true do
        task.wait(5)
        if not Config.AutoBuso then continue end
        if not LocalPlayer.Character then continue end
        pcall(function()
            local eb = getRemote("EquipBuso")
            if eb then eb:FireServer() end
        end)
    end
end)

-- Auto Reroll / Random Candy / Fruit
task.spawn(function()
    while true do
        task.wait(3)
        if not Config.BuyRaceReroll and not Config.BuyX2Exp and not Config.AutoRandomCandy and not Config.AutoRandomFruit then
            continue
        end
        if not LocalPlayer.Character then continue end

        if Config.AutoRandomFruit then
            randomFruitFullChoice()
        end

        local elf = findMagicElf()
        if elf then
            local pos = getNPCPos(elf)
            if pos then
                local myRoot = getRoot(LocalPlayer)
                local dist = myRoot and (pos - myRoot.Position).Magnitude or math.huge
                if dist > 10 then
                    teleportToPosition(pos + Vector3.new(0, 5, 0))
                    task.wait(0.4)
                end
                if VirtualInputManager then
                    local sp = Camera:WorldToViewportPoint(pos)
                    if sp.Z > 0 then
                        pcall(function()
                            VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                            VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
                        end)
                    end
                end
                task.wait(0.3)
                local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                if pg then
                    for _, d in ipairs(pg:GetDescendants()) do
                        if d:IsA("TextButton") or d:IsA("TextLabel") then
                            local t = string.lower(tostring(d.Text or ""))
                            local clickIt = false
                            if Config.BuyRaceReroll and (t:find("thông số hoàn tiền") or t:find("reroll race") or t:find("làm lại cuộc đua")) then
                                clickIt = true
                            end
                            if Config.BuyX2Exp and (t:find("2x exp") or t:find("x2 exp")) then
                                clickIt = true
                            end
                            if Config.AutoRandomCandy and (t:find("random") or t:find("ngẫu nhiên")) then
                                clickIt = true
                            end
                            if clickIt and VirtualInputManager then
                                local absPos = d.AbsolutePosition
                                local absSize = d.AbsoluteSize
                                local x = absPos.X + absSize.X / 2
                                local y = absPos.Y + absSize.Y / 2
                                pcall(function()
                                    VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
                                    VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
                                end)
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- Farm Loop
task.spawn(function()
    while true do
        task.wait(0.15)
        if not Config.AutoFarmCandy and not Config.AutoFarmMaxLv then continue end
        if screenRotatingRight then continue end
        if not LocalPlayer.Character then continue end

        local now = os.clock()

        if Config.AutoEquipWeapon and (now - farmLastEquip) > 1 then
            farmLastEquip = now
            equipWeaponOfType(Config.WeaponType)
        end

        if Config.AutoFarmMaxLv then
            updateAutoFarmMaxLevel()
        end

        local minLv = Config.CandyMinLevel
        local maxLv = Config.CandyMaxLevel
        if Config.AutoFarmMaxLv then
            local playerLv = getPlayerLevel(LocalPlayer)
            if playerLv >= 750 then
                minLv = 620
                maxLv = 750
            else
                minLv = math.max(1, playerLv - 5)
                maxLv = playerLv + 30
            end
        end

        if not farmTarget or not farmTarget.model
        or not farmTarget.model.Parent
        or not farmTarget.model:FindFirstChildOfClass("Humanoid")
        or farmTarget.model:FindFirstChildOfClass("Humanoid").Health <= 0 then

            farmTarget = nil
            local list = scanFarmNPCsNearMe(300, minLv, maxLv)
            if #list > 0 then
                farmTarget = list[1]
            else
                local anywhere = findNPCAnywhere(minLv, maxLv)
                if anywhere then
                    local pos = getNPCPos(anywhere)
                    if pos then
                        local lvl = getNPCLevel(anywhere) or 0
                        teleportToPosition(pos + Vector3.new(0, Config.HoverOffset or 4.5, 0))
                        print(string.format("[Farm Candy] TP bãi quái -> %s (Lv.%d)", anywhere.Name, lvl))
                        farmTarget = { model = anywhere, pos = pos, level = lvl, dist = 0 }
                    end
                else
                    if not Config.AutoFarmMaxLv then
                        if now - farmLastIslandChange > 1.5 then
                            farmLastIslandChange = now
                            farmIslandIdx = farmIslandIdx + 1
                            if farmIslandIdx > #Islands then farmIslandIdx = 1 end
                            local isl = Islands[farmIslandIdx]
                            if isl and isl.minLv > 0 and isl.minLv <= maxLv then
                                smartTeleportToIsland(isl)
                            end
                        end
                    end
                end
            end
        end

        if farmTarget and farmTarget.model and farmTarget.model.Parent then
            local hum = farmTarget.model:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                if Config.AutoHitboxFarm then expandHitbox(farmTarget.model) end
                local myRoot = getRoot(LocalPlayer)
                local npcPos = getNPCPos(farmTarget.model)
                if myRoot and npcPos then
                    local head = farmTarget.model:FindFirstChild("Head")
                    local hrp = farmTarget.model:FindFirstChild("HumanoidRootPart")
                    local height = 5
                    if head and hrp and head:IsA("BasePart") and hrp:IsA("BasePart") then
                        height = math.abs(head.Position.Y - hrp.Position.Y) + (Config.HoverOffset or 4.5)
                    end
                    local hoverPos = npcPos + Vector3.new(0, height, 0)

                    local targetHead = head and head.Position or npcPos
                    local distToHead = (targetHead - myRoot.Position).Magnitude
                    local reach = Config.M1Reach or 6.0

                    if distToHead > reach + 2 then
                        teleportToPosition(hoverPos)
                    end

                    if distToHead <= reach + 3 and now - farmLastAttack > 0.25 then
                        farmLastAttack = now
                        if Config.AutoEquipWeapon then equipWeaponOfType(Config.WeaponType) end
                        performAttack()
                    end
                end
            end
        end
    end
end)

-- ========================================================
-- UI V26.0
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

local function createWelcomeBanner(parent)
    local banner = Instance.new("Frame")
    banner.Size = UDim2.new(1, 0, 0, 56)
    banner.BackgroundColor3 = Color3.fromRGB(26, 16, 20)
    banner.BorderSizePixel = 0
    banner.Parent = parent
    Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 8)
    local bStroke = Instance.new("UIStroke", banner)
    bStroke.Color = COLORS.Red
    bStroke.Thickness = 1
    bStroke.Transparency = 0.4

    local stripes = Instance.new("Frame")
    stripes.Size = UDim2.new(0, 90, 1, 0)
    stripes.Position = UDim2.new(1, -90, 0, 0)
    stripes.BackgroundTransparency = 1
    stripes.Parent = banner
    for i = 1, 3 do
        local s = Instance.new("Frame")
        s.Size = UDim2.new(0, 18, 1.4, 0)
        s.Position = UDim2.new(0, 10 + (i - 1) * 22, -0.2, 0)
        s.BackgroundColor3 = COLORS.Red
        s.BackgroundTransparency = 0.2 + (i - 1) * 0.15
        s.BorderSizePixel = 0
        s.Rotation = 20
        s.Parent = stripes
    end

    local crown = Instance.new("TextLabel")
    crown.Size = UDim2.new(0, 32, 0, 32)
    crown.Position = UDim2.new(0, 10, 0.5, -16)
    crown.BackgroundTransparency = 1
    crown.Text = "👑"
    crown.TextSize = 22
    crown.Parent = banner

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -60, 0, 16)
    t.Position = UDim2.new(0, 48, 0, 10)
    t.BackgroundTransparency = 1
    t.Text = "Chào mừng đến với ngphu Hub!"
    t.TextColor3 = COLORS.Text
    t.TextSize = 12
    t.Font = Enum.Font.GothamBold
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = banner

    local d = Instance.new("TextLabel")
    d.Size = UDim2.new(1, -60, 0, 13)
    d.Position = UDim2.new(0, 48, 0, 29)
    d.BackgroundTransparency = 1
    d.Text = "Sử dụng menu để trải nghiệm game tốt hơn nhé!"
    d.TextColor3 = COLORS.TextDim
    d.TextSize = 10
    d.Font = Enum.Font.Gotham
    d.TextXAlignment = Enum.TextXAlignment.Left
    d.Parent = banner
    return banner
end

local function createWeaponPopup(parent, title, options, onSelect)
    local popup = Instance.new("Frame")
    popup.Name = "WeaponPopup"
    popup.Size = UDim2.new(0, 240, 0, 170)
    popup.Position = UDim2.new(0.5, -120, 0.5, -85)
    popup.BackgroundColor3 = COLORS.Bg
    popup.BorderSizePixel = 0
    popup.Active = true
    popup.Visible = false
    popup.ZIndex = 20
    popup.Parent = parent
    Instance.new("UICorner", popup).CornerRadius = UDim.new(0, 10)
    local pStroke = Instance.new("UIStroke", popup)
    pStroke.Color = COLORS.Red
    pStroke.Thickness = 1.2
    pStroke.Transparency = 0.25

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 30)
    header.BackgroundColor3 = COLORS.Sidebar
    header.BorderSizePixel = 0
    header.Parent = popup
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

    local hLbl = Instance.new("TextLabel")
    hLbl.Size = UDim2.new(1, -36, 1, 0)
    hLbl.Position = UDim2.new(0, 10, 0, 0)
    hLbl.BackgroundTransparency = 1
    hLbl.Text = title
    hLbl.TextColor3 = COLORS.Red
    hLbl.TextSize = 12
    hLbl.Font = Enum.Font.GothamBold
    hLbl.TextXAlignment = Enum.TextXAlignment.Left
    hLbl.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 22, 0, 22)
    closeBtn.Position = UDim2.new(1, -26, 0, 4)
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = COLORS.Text
    closeBtn.TextSize = 12
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.AutoButtonColor = false
    closeBtn.Parent = header
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 5)
    closeBtn.MouseButton1Click:Connect(function() popup.Visible = false end)

    local listFrame = Instance.new("Frame")
    listFrame.Size = UDim2.new(1, -12, 1, -40)
    listFrame.Position = UDim2.new(0, 6, 0, 34)
    listFrame.BackgroundTransparency = 1
    listFrame.Parent = popup
    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 4)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = listFrame

    for _, opt in ipairs(options) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 36)
        btn.BackgroundColor3 = COLORS.Card
        btn.BorderSizePixel = 0
        btn.Text = opt.icon .. "  " .. opt.label
        btn.TextColor3 = COLORS.Text
        btn.TextSize = 12
        btn.Font = Enum.Font.GothamBold
        btn.AutoButtonColor = false
        btn.Parent = listFrame
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local bStroke = Instance.new("UIStroke", btn)
        bStroke.Color = COLORS.Border
        bStroke.Thickness = 1
        bStroke.Transparency = 0.5
        btn.MouseEnter:Connect(function() btn.BackgroundColor3 = COLORS.CardHover end)
        btn.MouseLeave:Connect(function() btn.BackgroundColor3 = COLORS.Card end)
        btn.MouseButton1Click:Connect(function()
            onSelect(opt.value)
            popup.Visible = false
        end)
    end

    return popup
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
    local PANEL_H = 320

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

    -- SIDEBAR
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
    logoSub.Text = "Play Better. Enjoy More."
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
    local uStroke = Instance.new("UIStroke", userCard)
    uStroke.Color = COLORS.Border
    uStroke.Thickness = 1
    uStroke.Transparency = 0.45

    local avatar = Instance.new("Frame")
    avatar.Size = UDim2.new(0, 26, 0, 26)
    avatar.Position = UDim2.new(0, 8, 0.5, -13)
    avatar.BackgroundColor3 = COLORS.Sidebar
    avatar.BorderSizePixel = 0
    avatar.Parent = userCard
    Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)
    local avStroke = Instance.new("UIStroke", avatar)
    avStroke.Color = COLORS.Red
    avStroke.Thickness = 1.5
    avStroke.Transparency = 0.3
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
    uName.Text = "ngphu"
    uName.TextColor3 = COLORS.Text
    uName.TextSize = 10
    uName.Font = Enum.Font.GothamBold
    uName.TextXAlignment = Enum.TextXAlignment.Left
    uName.Parent = userCard

    local statusDot = Instance.new("Frame")
    statusDot.Size = UDim2.new(0, 6, 0, 6)
    statusDot.Position = UDim2.new(0, 40, 0, 23)
    statusDot.BackgroundColor3 = COLORS.Green
    statusDot.BorderSizePixel = 0
    statusDot.Parent = userCard
    Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

    local uStatus = Instance.new("TextLabel")
    uStatus.Size = UDim2.new(1, -52, 0, 10)
    uStatus.Position = UDim2.new(0, 50, 0, 20)
    uStatus.BackgroundTransparency = 1
    uStatus.Text = "Online"
    uStatus.TextColor3 = COLORS.Green
    uStatus.TextSize = 9
    uStatus.Font = Enum.Font.Gotham
    uStatus.TextXAlignment = Enum.TextXAlignment.Left
    uStatus.Parent = userCard

    -- CONTENT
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
        btn.MouseButton1Click:Connect(function()
            setTab(tabName)
        end)
        return btn
    end

    -- 1. TRANG CHỦ
    local HomePage = createPage("home")
    createWelcomeBanner(HomePage)
    createSectionHeader(HomePage, "🏴‍☠️", "Projeto Remasterizado")
    createActionRow(HomePage, "🍬", "Mở mục Farm", "Auto Farm Candy / Max Level", function() setTab("combat") end)
    createActionRow(HomePage, "🥊", "Mở mục PvP", "Camera Lock & aim", function() setTab("pvp") end)
    createActionRow(HomePage, "🌍", "Mở mục Teleport", "19 đảo + Kho Đồ", function() setTab("move") end)
    createActionRow(HomePage, "⚙", "Mở mục Misc", "Auto Rương / Boss / Stats / Anti AFK", function() setTab("misc") end)

    -- 2. FARM
    local FarmPage = createPage("combat")
    createSectionHeader(FarmPage, "🍬", "Farm - Auto Candy (Lv 5-200)")
    createToggleRow(FarmPage, "🍬", "Auto Farm Candy", "Tự TP bãi quái + Siêu Cấp Fast Attack", Config.AutoFarmCandy, function(v) Config.AutoFarmCandy = v end)
    createToggleRow(FarmPage, "🗡", "Tự trang bị vũ khí", "Tự cầm vũ khí khi farm", Config.AutoEquipWeapon, function(v) Config.AutoEquipWeapon = v end)
    createSliderRow(FarmPage, "⬇", "Candy Min Level", 1, 200, Config.CandyMinLevel, function(v) Config.CandyMinLevel = v end)
    createSliderRow(FarmPage, "⬆", "Candy Max Level", 5, 750, Config.CandyMaxLevel, function(v) Config.CandyMaxLevel = v end)
    createSliderRow(FarmPage, "📏", "Tầm M1", 3, 15, Config.M1Reach, function(v) Config.M1Reach = v end, true)
    createSliderRow(FarmPage, "🪂", "Độ Cao Bay", 1, 15, Config.HoverOffset, function(v) Config.HoverOffset = v end, true)

    createSectionHeader(FarmPage, "🛒", "Farm - Reroll / X2 EXP / Random Fruit")
    createToggleRow(FarmPage, "🔄", "Mua Reroll Tộc", "Tự tìm Magic Elf & Reroll Race", Config.BuyRaceReroll, function(v) Config.BuyRaceReroll = v end)
    createToggleRow(FarmPage, "⭐", "X2 EXP", "Tự tìm Magic Elf & mua 2x EXP", Config.BuyX2Exp, function(v) Config.BuyX2Exp = v end)
    createToggleRow(FarmPage, "🎲", "Auto Random Candy", "Tự tìm NPC & Random", Config.AutoRandomCandy, function(v) Config.AutoRandomCandy = v end)
    createToggleRow(FarmPage, "🍎", "Auto Random Fruit", "BFRandom(Buy) + TestingEvent(CandyFruit)", Config.AutoRandomFruit, function(v) Config.AutoRandomFruit = v end)

    createSectionHeader(FarmPage, "⚡", "Farm - Max Level (Quest Logic)")
    createToggleRow(FarmPage, "⚡", "Auto Farm Max Level", "TP Quest NPC -> StartQuest -> Farm", Config.AutoFarmMaxLv, function(v)
        Config.AutoFarmMaxLv = v
        if v then
            questPhase = "idle"
            questCurrentIsland = nil
        end
    end)

    createSectionHeader(FarmPage, "🗡", "Farm - Chọn Vũ Khí")
    createActionRow(FarmPage, "🗡", "Set vũ khí Farm: " .. Config.WeaponType, "Bấm để mở danh sách Kiếm / Melee / Fruit", function()
        if WeaponPopup then WeaponPopup.Visible = not WeaponPopup.Visible end
    end)

    -- 3. PVP
    local PvPPage = createPage("pvp")
    createSectionHeader(PvPPage, "🥊", "PvP - Camera Lock")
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
    createToggleRow(PvPPage, "🎯", "Chỉ aim trong FOV", "Chỉ bám mục tiêu nằm trong vòng FOV", Config.AimOnlyInFOV, function(v) Config.AimOnlyInFOV = v end)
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
    createSectionHeader(MovePage, "🌍", "Teleport Projeto Remasterizado (" .. #Islands .. " Đảo)")
    for _, item in ipairs(Islands) do
        local label = item.name
        local desc = item.minLv > 0 and string.format("Lv %d - %d (quest: %s)", item.minLv, item.maxLv, tostring(item.questEnemy)) or "Địa điểm đặc biệt"
        createActionRow(MovePage, "🏝️", label, desc, function()
            smartTeleportToIsland(item)
        end)
    end
    createActionRow(MovePage, "🗡", "Kho Vũ Khí (Weapons Storage)", "TP tới Kho Đồ để đổi vũ khí", function()
        local kho = findKhoDo()
        if kho then
            local pos = getNPCPos(kho)
            if pos then
                teleportToPosition(pos + Vector3.new(0, 5, 0))
                task.wait(0.4)
                if VirtualInputManager then
                    local sp = Camera:WorldToViewportPoint(pos)
                    if sp.Z > 0 then
                        pcall(function()
                            VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                            VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
                        end)
                    end
                end
            end
        else
            print("[Kho Đồ] Không tìm thấy Weapons Storage")
        end
    end)

    -- 5. MISC
    local MiscPage = createPage("misc")
    createSectionHeader(MiscPage, "📦", "Auto Rương / Boss")
    createToggleRow(MiscPage, "📦", "Auto Rương", "TP tới rương + nhảy vài lần nhận tiền", Config.AutoChest, function(v) Config.AutoChest = v end)
    createToggleRow(MiscPage, "👹", "Auto Farm Boss", "Tìm Boss TP tới & đánh", Config.AutoBoss, function(v) Config.AutoBoss = v end)

    createSectionHeader(MiscPage, "💪", "Auto Nâng Điểm")
    createToggleRow(MiscPage, "💪", "Auto Nâng Điểm", "Tự dùng điểm vào các stat được chọn", Config.AutoStatsEnabled, function(v) Config.AutoStatsEnabled = v end)
    createToggleRow(MiscPage, "🥊", "Melee", "Tự nâng Melee", Config.StatMelee, function(v) Config.StatMelee = v end)
    createToggleRow(MiscPage, "🗡", "Sword", "Tự nâng Sword", Config.StatSword, function(v) Config.StatSword = v end)
    createToggleRow(MiscPage, "🛡", "Defense", "Tự nâng Defense", Config.StatDefense, function(v) Config.StatDefense = v end)
    createToggleRow(MiscPage, "🍎", "Fruit", "Tự nâng Demon Fruit", Config.StatFruit, function(v) Config.StatFruit = v end)

    createSectionHeader(MiscPage, "🛡", "Anti AFK & Khác")
    createToggleRow(MiscPage, "🛡", "Anti AFK", "Chống bị kick khi treo máy", Config.AntiAFK, function(v) Config.AntiAFK = v end)
    createToggleRow(MiscPage, "📦", "Auto Hitbox Farm", "Tự phóng to Hitbox quái để dễ đánh", Config.AutoHitboxFarm, function(v) Config.AutoHitboxFarm = v end)
    createToggleRow(MiscPage, "🥋", "Auto Buso (Haki)", "Tự bật Buso định kỳ", Config.AutoBuso, function(v) Config.AutoBuso = v end)

    -- 6. VISUAL (ESP ALL)
    local VisualPage = createPage("visual")
    createSectionHeader(VisualPage, "👁", "Visual - ESP (All)")
    createToggleRow(VisualPage, "📦", "ESP", "Bật/tắt toàn bộ ESP", Config.ESPEnabled, function(v) Config.ESPEnabled = v end)
    createToggleRow(VisualPage, "🔲", "Box ESP", "Khung chữ nhật quanh nhân vật", Config.BoxEnabled, function(v) Config.BoxEnabled = v end)
    createToggleRow(VisualPage, "🦴", "Skeleton", "Xương nhân vật", Config.SkeletonEnabled, function(v) Config.SkeletonEnabled = v end)
    createToggleRow(VisualPage, "📈", "Snapline", "Đường thẳng từ tâm đến nhân vật", Config.LineEnabled, function(v) Config.LineEnabled = v end)
    createToggleRow(VisualPage, "🔢", "Level + Đảo", "Hiển thị level và tên đảo", Config.ShowLevel, function(v) Config.ShowLevel = v end)

    -- 7. PLAYER
    local PlayerPage = createPage("player")
    createSectionHeader(PlayerPage, "👤", "Player")
    local emptyPlayer = Instance.new("TextLabel")
    emptyPlayer.Size = UDim2.new(1, 0, 0, 64)
    emptyPlayer.BackgroundColor3 = COLORS.Card
    emptyPlayer.Text = "Chưa có tính năng Player.\nSẽ cập nhật sau!"
    emptyPlayer.TextColor3 = COLORS.TextDim
    emptyPlayer.TextSize = 10
    emptyPlayer.Font = Enum.Font.Gotham
    emptyPlayer.Parent = PlayerPage
    Instance.new("UICorner", emptyPlayer).CornerRadius = UDim.new(0, 7)

    -- 8. GAME
    local GamePage = createPage("game")
    createSectionHeader(GamePage, "🎮", "Game - Nhập Code")
    createActionRow(GamePage, "🔑", "Nhập Full Code", "Gửi toàn bộ 7 mã cùng lúc", function()
        for _, code in ipairs(FULL_CODES) do
            pcall(function()
                local codesRemote = getRemote("CODES")
                if codesRemote then
                    codesRemote:InvokeServer(code)
                end
            end)
            task.wait(0.3)
        end
        print("[NGPHU HUB] Đã nhập Full Code: " .. table.concat(FULL_CODES, ", "))
    end)
    createActionRow(GamePage, "💾", "Lưu Config", "Lưu toàn bộ cài đặt hiện tại", function()
        saveConfig()
        print("[NGPHU HUB] Đã lưu config")
    end)
    createActionRow(GamePage, "❌", "Đóng Menu", "Ẩn bảng menu hiện tại", function()
        MainPanel.Visible = false
    end)

    -- 9. THÔNG TIN
    local InfoPage = createPage("info")
    createSectionHeader(InfoPage, "ℹ", "Thông Tin")
    local infoLbl = Instance.new("TextLabel")
    infoLbl.Size = UDim2.new(1, 0, 0, 110)
    infoLbl.BackgroundColor3 = COLORS.Card
    infoLbl.RichText = true
    infoLbl.Text = string.format(
        "<font color='#E1232D'><b>NGPHU HUB %s</b></font>\n" ..
        "• Projeto Remasterizado Edition\n" ..
        "• Quest Logic: CommF__(ProQuestProgress) + QuestRequest\n" ..
        "• Bảng đảo + quái + tọa độ THẬT từ log\n" ..
        "• BFRandom(Buy) + TestingEvent(CandyFruit) + RequestAddStat\n" ..
        "• EquipBuso / BusoRequest\n" ..
        "• Farm Max Lv: bay trên đầu quái vừa tầm M1\n" ..
        "• Set Vũ Khí Farm: Kiếm / Melee / Fruit\n" ..
        "• Hitbox to 12x12x12 giúp M1 dính chắc",
        VERSION
    )
    infoLbl.TextColor3 = COLORS.Text
    infoLbl.TextSize = 10
    infoLbl.Font = Enum.Font.Gotham
    infoLbl.TextWrapped = true
    infoLbl.Parent = InfoPage
    Instance.new("UICorner", infoLbl).CornerRadius = UDim.new(0, 7)

    -- NAV ITEMS
    addNavItem("home",   "🏠", "Trang Chủ")
    addNavItem("combat", "🍬", "Farm")
    addNavItem("pvp",    "🥊", "PvP")
    addNavItem("move",   "🌍", "Teleport")
    addNavItem("misc",   "⚙", "Misc")
    addNavItem("visual", "👁", "Visual")
    addNavItem("player", "👤", "Player")
    addNavItem("game",   "🎮", "Game")
    addNavItem("info",   "ℹ", "Thông Tin")

    -- WEAPON POPUP
    WeaponPopup = createWeaponPopup(MenuGui, "Chọn Vũ Khí Farm", {
        { icon = "🗡", label = "Kiếm (Sword)", value = "Sword" },
        { icon = "🥊", label = "Melee (Đấm tay)", value = "Melee" },
        { icon = "🍎", label = "Fruit (Trái Ác Quỷ)", value = "Fruit" },
    }, function(value)
        Config.WeaponType = value
        print("[NGPHU HUB] Đã chọn vũ khí Farm: " .. value)
        saveConfig()
    end)

    setTab("home")
    makeDrag(logoRow, MainPanel)

    -- Nút N kéo + toggle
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

print("✅ NGPHU HUB " .. VERSION .. " - Projeto Remasterizado đã load!")
print("   - Quest Logic: CommF__(ProQuestProgress) + QuestRequest(StartQuest)")
print("   - Bảng đảo + quái + tọa độ THẬT từ log")
print("   - BFRandom(Buy) + TestingEvent(CandyFruit) + RequestAddStat")
print("   - EquipBuso / BusoRequest")
print("   - Farm Max Lv: bay trên đầu quái vừa tầm M1")
print("   - Set Vũ Khí Farm: Kiếm / Melee / Fruit")
