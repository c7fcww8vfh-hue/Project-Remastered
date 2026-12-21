--[[
    ========================================================
    🛠️ NGPHU HUB V28.1 - FIXED THEO LOG THỰC TẾ
    ========================================================
    - Island data lấy từ log: Map/Windmill, Jungle, Pirate...
    - Quest remote: CommF_ / CommE / QuestRequest / TestingEvent
    - PvP detect qua attribute + PvpDisabled label
    - Level fallback = 0 (game không có leaderstats Level)
    - Camera Lock V16.4 + nhả khi giữ màn hình
    - ESP Box/Skeleton/Snapline khớp R6/R15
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

local VERSION = "V28.1"
local CFG_FILE = "NGPHU_HUB_V28.cfg"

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
    ESPOnlyInFOV    = false,

    LevelFilter     = false,
    MinLevel        = 1,
    MaxLevel        = 9999,

    SilentAimEnabled  = true,
    AimbotFOV         = 360,
    AimbotPriority    = "screen",

    CameraLockEnabled = false,
    CameraLockRange   = 450,
    CameraSmooth      = 0.25,

    RequirePvP        = false,   -- FIX: game này PvP attribute không rõ, mặc định TẮT
    AimLockDuration   = 0.35,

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

local function loadConfig()
    local content
    pcall(function()
        if isfile and isfile(CFG_FILE) and readfile then
            content = readfile(CFG_FILE)
        end
    end)
    if not content then return end
    for line in content:gmatch("[^\n]+") do
        local k, v = line:match("^([^=]+)=(.+)$")
        if k and v then
            if v == "true" then Config[k] = true
            elseif v == "false" then Config[k] = false
            else
                local n = tonumber(v)
                if n then Config[k] = n else Config[k] = v end
            end
        end
    end
end
loadConfig()

-- ========================================================
-- ISLAND DATA (TỪ LOG THỰC TẾ - FOLDER "Map")
-- ========================================================
local Sea1Islands = {
    ["Windmill"]       = CFrame.new(1068.1, 34.5, 1442.7),
    ["Jungle"]         = CFrame.new(-1368.7, 62.2, -56.9),
    ["Pirate"]         = CFrame.new(-1087.8, 44.6, 4148.4),
    ["Ice"]            = CFrame.new(1254.0, 7.1, -1464.8),
    ["Desert"]         = CFrame.new(1216.3, 32.1, 4366.7),
    ["Colosseum"]      = CFrame.new(-1650.8, 56.7, -3169.9),
    ["Prison"]         = CFrame.new(5271.3, 69.8, 747.9),
    ["Town"]           = CFrame.new(-832.4, 34.7, 1621.5),
    ["Fountain"]       = CFrame.new(5713.7, 281.5, 4392.4),
    ["MarineStart"]    = CFrame.new(-2942.4, -47.7, 2022.6),
    ["Magma"]          = CFrame.new(-5563.2, 118.4, 8656.6),
    ["MobBoss"]        = CFrame.new(-2833.5, 36.9, 5464.9),
    ["Fishmen"]        = CFrame.new(61376.1, 143.5, 1415.8),
    ["TeleportSpawn"]  = CFrame.new(32463.2, -7.5, 91.5),
    ["SkyArea1"]       = CFrame.new(-4662.9, 907.1, -1777.5),
    ["Sky"]            = CFrame.new(-5017.7, 357.8, -2391.3),
    ["SkyArea2"]       = CFrame.new(-7822.0, 5645.8, -1457.7),
    ["MarineBase"]     = CFrame.new(-4934.1, 165.4, 4324.1),
    ["WaterBase-Plane"]= CFrame.new(-1144.5, -60.0, 1636.9),
}

local Sea2Islands = {
    ["Kingdom of Rose"] = CFrame.new(-2035.8, 51.2, -6329.1),
    ["Green Zone"]      = CFrame.new(-2441.3, 63.4, -7073.2),
    ["Graveyard"]       = CFrame.new(-3187.0, 24.9, -10062.0),
    ["Snow Mountain"]   = CFrame.new(2247.7, 62.5, -7370.4),
    ["Hot and Cold"]    = CFrame.new(2800.0, 40.0, -5900.0),
    ["Cursed Ship"]     = CFrame.new(922.5, 125.3, -14191.0),
    ["Ice Castle"]      = CFrame.new(2814.2, 80.7, -9632.7),
    ["Forgotten Island"]= CFrame.new(-3086.2, 0.5, -6800.0),
}

local Sea3Islands = {
    ["Port Town"]       = CFrame.new(-275.5, 17.3, 3403.5),
    ["Hydra Island"]    = CFrame.new(5822.0, 20.0, 3708.0),
    ["Great Tree"]      = CFrame.new(2370.0, 40.0, 2810.0),
    ["Floating Turtle"] = CFrame.new(-7998.0, 50.0, 4700.0),
    ["Castle on Sea"]   = CFrame.new(6098.0, 20.0, -2225.0),
    ["Haunted Castle"]  = CFrame.new(-9512.0, 60.0, 6100.0),
    ["Sea of Treats"]   = CFrame.new(-1300.0, 20.0, -12000.0),
    ["Tiki Outpost"]    = CFrame.new(1500.0, 20.0, -12000.0),
}

local AllIslands = {}
for name, cf in pairs(Sea1Islands) do AllIslands[name] = cf end
for name, cf in pairs(Sea2Islands) do AllIslands[name] = cf end
for name, cf in pairs(Sea3Islands) do AllIslands[name] = cf end

local SeaRemotes = {
    ["🚢 Sea 1 (Main)"]      = "TravelMain",
    ["🚢 Sea 2 (Dressrosa)"] = "TravelDressrosa",
    ["🚢 Sea 3 (Zou)"]       = "TravelZou",
}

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
-- THEO DÕI GIỮ MÀN HÌNH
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

-- ========================================================
-- FIX LEVEL: game này KHÔNG có leaderstats Level
-- → fallback về attribute "Level" trên player nếu có, còn không trả 0
-- ========================================================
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
    -- 1. leaderstats (game này chỉ có Bounty/Honor, nhưng vẫn check)
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") and isLevelKey(v.Name) then
                local num = parseNumber(v.Value)
                if num then return num end
            end
        end
    end

    -- 2. Player attributes
    local okAttr, attrs = pcall(function() return player:GetAttributes() end)
    if okAttr and attrs then
        for k, v in pairs(attrs) do
            if isLevelKey(k) then
                local num = parseNumber(v)
                if num then return num end
            end
        end
    end

    -- 3. Character attributes
    local char = player.Character
    if char then
        local okCAttr, cAttrs = pcall(function() return char:GetAttributes() end)
        if okCAttr and cAttrs then
            for k, v in pairs(cAttrs) do
                if isLevelKey(k) then
                    local num = parseNumber(v)
                    if num then return num end
                end
            end
        end
    end

    return 0  -- game không có level → 0
end

local function getLevel(player)
    local now = os.clock()
    local c = levelCache[player]
    if c and (now - c.time) < 0.5 then return c.value end
    local v = computeLevel(player)
    levelCache[player] = { value = v, time = now }
    return v
end

-- ========================================================
-- FIX PVP: dùng attribute + PvpDisabled TextLabel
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

local function isPvPKey(name)
    local n = tostring(name):lower()
    return n:find("pvp") or n:find("combat") or n:find("insafe") or n:find("safezone")
end

local function detectPvP(player)
    -- 1. Player attribute
    local okAttr, attrs = pcall(function() return player:GetAttributes() end)
    if okAttr and attrs then
        for k, v in pairs(attrs) do
            if isPvPKey(k) then
                local r = parsePvPValue(v)
                if r ~= nil then return r end
            end
        end
    end

    -- 2. PlayerGui.Main.PvpDisabled
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        local main = pg:FindFirstChild("Main")
        if main then
            local pvpLbl = main:FindFirstChild("PvpDisabled")
            if pvpLbl and pvpLbl:IsA("TextLabel") then
                local txt = tostring(pvpLbl.Text):lower()
                -- PvpDisabled hiện = đang TẮT PvP
                if pvpLbl.Visible then
                    return false
                end
            end
            -- InCombat label
            local inCombat = main:FindFirstChild("InCombat")
            if inCombat and inCombat:IsA("TextLabel") then
                local txt = tostring(inCombat.Text):lower()
                if txt:find("combat") or txt:find("battle") then return true end
            end
        end
    end

    -- 3. Character attributes
    local char = player.Character
    if char then
        local okCAttr, cAttrs = pcall(function() return char:GetAttributes() end)
        if okCAttr and cAttrs then
            for k, v in pairs(cAttrs) do
                if isPvPKey(k) then
                    local r = parsePvPValue(v)
                    if r ~= nil then return r end
                end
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

-- ========================================================
-- FIX ISLAND: dùng folder "Map" của game này
-- ========================================================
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

    -- fallback: so khoảng cách với AllIslands
    local bestName, bestDist = nil, math.huge
    for name, cf in pairs(AllIslands) do
        local d = (pos - cf.Position).Magnitude
        if d < bestDist and d < 450 then
            bestName, bestDist = name, d
        end
    end
    return bestName or ""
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
    levelCache[p] = nil; islandCache[p] = nil
    bodyCache[p] = nil; bodyCacheTime[p] = nil
    espBoxCache[p] = nil; pvpCache[p] = nil
end)

-- ========================================================
-- ESP BOX KHỚP SKELETON
-- ========================================================
local BODY_PART_NAMES = {
    "Head", "Torso", "UpperTorso", "LowerTorso",
    "Left Arm", "Right Arm", "Left Leg", "Right Leg",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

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
        if p and p:IsA("BasePart") then
            table.insert(parts, p)
        end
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
        local sp, on = Camera:WorldToViewportPoint(c)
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
    if not minX then return nil end
    local boxCX = (minX + maxX) / 2
    local boxH = maxY - minY
    local boxCY = minY + boxH * Config.Camera_AimHeightRatio
    local ray = Camera:ViewportPointToRay(boxCX, boxCY)
    local basePt = getAimPoint(player)
    if not basePt then return nil end
    local aimDepth = (basePt - Camera.CFrame.Position).Magnitude
    return ray.Origin + ray.Direction * aimDepth
end

-- ========================================================
-- SKELETON / LINE / FOV
-- ========================================================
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

-- ========================================================
-- ESP OBJECTS
-- ========================================================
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
    nameLbl.TextSize = 13
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextStrokeTransparency = 0.3
    nameLbl.TextXAlignment = Enum.TextXAlignment.Center
    nameLbl.ZIndex = 6
    nameLbl.Parent = box
    local infoLbl = Instance.new("TextLabel")
    infoLbl.BackgroundTransparency = 1
    infoLbl.TextColor3 = Color3.fromRGB(255, 220, 120)
    infoLbl.TextSize = 11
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
        box = box, stroke = stroke, nameLbl = nameLbl, infoLbl = infoLbl,
        healthBg = healthBg, healthBar = healthBar, skeleton = skeleton, lineC = lineC,
    }
end

local function removeESP(player)
    local o = ESPObjects[player]
    if o then
        pcall(function() o.box:Destroy(); o.skeleton:Destroy(); o.lineC:Destroy() end)
    end
    ESPObjects[player] = nil
end

-- ========================================================
-- RENDER ESP
-- ========================================================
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
        local lvl  = getLevel(player)
        local inPvP = isPlayerInPvP(player)

        local visible = char ~= nil and hum ~= nil and hum.Health > 0
        if visible and Config.LevelFilter and lvl > 0 then
            if lvl < Config.MinLevel or lvl > Config.MaxLevel then visible = false end
        end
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

            obj.nameLbl.Position = UDim2.new(0, -50, 0, -20)
            obj.nameLbl.Size = UDim2.new(0, w + 100, 0, 16)
            obj.nameLbl.Text = player.Name

            local parts = {}
            if Config.ShowLevel then
                table.insert(parts, lvl > 0 and ("Lv." .. tostring(lvl)) or "Lv.?")
            end
            local islandText = Config.ShowIsland and getIslandName(player) or ""
            if islandText ~= "" then table.insert(parts, islandText) end
            table.insert(parts, inPvP and "[PvP]" or "[NoPvP]")
            obj.infoLbl.Position = UDim2.new(0, -60, 0, h + 2)
            obj.infoLbl.Size = UDim2.new(0, w + 120, 0, 14)
            obj.infoLbl.Text = table.concat(parts, " | ")
            obj.infoLbl.TextColor3 = inPvP and Config.ColorPvP or Config.ColorNoPvP

            local hp = hum.Health / math.max(hum.MaxHealth, 1)
            obj.healthBg.Visible = true
            obj.healthBg.Position = UDim2.new(0, 0, 1, 2)
            obj.healthBg.Size = UDim2.new(1, 0, 0, 4)
            obj.healthBar.Visible = true
            obj.healthBar.Position = UDim2.new(0, 0, 1, 2)
            obj.healthBar.Size = UDim2.new(hp, 0, 0, 4)
            obj.healthBar.BackgroundColor3 = hp > 0.5 and Config.ColorAlly or Config.ColorBox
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
                    local p1, on1 = Camera:WorldToViewportPoint(pair[1].Position)
                    local p2, on2 = Camera:WorldToViewportPoint(pair[2].Position)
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
-- AIM & CAMERA LOCK
-- ========================================================
local aimLockTarget = nil
local aimLockUntil  = 0

local function findNearestPlayer()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    local camPos = Camera.CFrame.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getESPCameraAimPoint(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                local passFilter = true
                local lvl = getLevel(p)
                if Config.LevelFilter and lvl > 0 then
                    passFilter = (lvl >= Config.MinLevel and lvl <= Config.MaxLevel)
                end
                if passFilter and Config.RequirePvP then
                    passFilter = isPlayerInPvP(p)
                end
                if passFilter then
                    local myPos = myRoot and myRoot.Position or camPos
                    local dist = (aimPt - myPos).Magnitude
                    if isInFOV(aimPt) and dist < bestDist then
                        best, bestDist = p, dist
                    end
                end
            end
        end
    end
    return best, bestDist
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

local function clickTarget(target)
    if not target then return end
    if not VirtualInputManager then return end
    local aimPt = getESPCameraAimPoint(target) or getAimPoint(target)
    if not aimPt then return end
    local sp, on = Camera:WorldToViewportPoint(aimPt)
    if sp.Z <= 0 then return end
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
        task.wait(0.05)
        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
    end)
end

local function silentAimFire()
    if not Config.SilentAimEnabled then return end
    local target = findNearestPlayer()
    if not target then return end
    local aimPt = snapAimToTarget(target, true)
    if aimPt then
        clickTarget(target)
    end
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

local function findClosestTargetForCamera()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getESPCameraAimPoint(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                if not Config.RequirePvP or isPlayerInPvP(p) then
                    local dist = (aimPt - myRoot.Position).Magnitude
                    if dist <= Config.CameraLockRange and isInFOV(aimPt) and dist < bestDist then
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
    if screenHeld then return end
    if not LocalPlayer.Character then return end
    local target = findClosestTargetForCamera()
    if not target then return end
    local aimPt = getESPCameraAimPoint(target) or getAimPoint(target)
    if not aimPt then return end
    local camPos = Camera.CFrame.Position
    local lookAt = CFrame.lookAt(camPos, aimPt)
    Camera.CFrame = Camera.CFrame:Lerp(lookAt, 0.25)
end)

-- ========================================================
-- HOOK REMOTE AIM (FIX THEO LOG: CommE / Remote / SkillState)
-- ========================================================
pcall(function()
    if not hookmetamethod then return end
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        local result = oldNamecall(self, ...)
        if Config.SilentAimEnabled and method then
            local ok, name = pcall(function() return self.Name end)
            if ok and name then
                local lower = tostring(name):lower()
                -- Hook CommE (Dodge/Geppo/DoubleJump) + Remote (skill) + SkillState
                if (method == "FireServer" or method == "InvokeServer")
                and (lower == "comme" or lower == "remote" or lower == "skillstate"
                    or lower:find("skill") or lower:find("attack") or lower:find("weapon") or lower:find("fruit")) then
                    task.spawn(function()
                        pcall(silentAimFire)
                    end)
                end
            end
        end
        return result
    end)
end)

-- Input hooks
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Z
    or input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.C
    or input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.F then
        task.spawn(function()
            pcall(silentAimFire)
        end)
    end
end)

local function hookTool(tool)
    if not tool:IsA("Tool") then return end
    if not tool:GetAttribute("NGPHU_Hook") then
        tool:SetAttribute("NGPHU_Hook", true)
        tool.Activated:Connect(function()
            task.spawn(function()
                pcall(silentAimFire)
            end)
        end)
    end
end

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("Tool") then hookTool(c) end
    end
    char.ChildAdded:Connect(function(c)
        if c:IsA("Tool") then hookTool(c) end
    end)
end)

if LocalPlayer.Character then
    for _, c in ipairs(LocalPlayer.Character:GetChildren()) do
        if c:IsA("Tool") then hookTool(c) end
    end
    LocalPlayer.Character.ChildAdded:Connect(function(c)
        if c:IsA("Tool") then hookTool(c) end
    end)
end

-- ========================================================
-- TELEPORT + QUEST REMOTE (FIX THEO LOG)
-- ========================================================
local function teleportCF(cf)
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum  = char:FindFirstChildOfClass("Humanoid")
    if not root then return end
    local targetCF = CFrame.new(cf.Position + Vector3.new(0, 5, 0))
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    pcall(function() root.Velocity = Vector3.zero end)
    root.CFrame = targetCF
    if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
    task.delay(0.1, function()
        local c = LocalPlayer.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r then
            pcall(function() r.AssemblyLinearVelocity = Vector3.zero end)
            pcall(function() r.Velocity = Vector3.zero end)
            r.CFrame = targetCF
        end
    end)
end

local function getRemotes()
    local rs = ReplicatedStorage
    local remotesFolder = rs:FindFirstChild("Remotes")
    if remotesFolder then return remotesFolder end
    return rs
end

local function invokeSea(remoteName)
    pcall(function()
        local remotes = getRemotes()
        local commF = remotes:FindFirstChild("CommF_")
        if commF then commF:InvokeServer(remoteName) end
    end)
end

-- ========================================================
-- FIX QUEST: dùng đúng remote theo log
-- CommF_ : ProQuestProgress / DressrosaQuestProgress
-- QuestRequest: StartQuest, table
-- TestingEvent: (CandyFruit, Check/Buy, ...)
-- ========================================================
local function startQuest()
    pcall(function()
        local remotes = getRemotes()
        local qr = remotes:FindFirstChild("QuestRequest")
        if qr then
            -- Gửi StartQuest với table rỗng (server tự pick quest hiện tại)
            qr:InvokeServer("StartQuest", {})
            print("[NGPHU] QuestRequest StartQuest OK")
            return
        end
        -- fallback CommF_
        local commF = remotes:FindFirstChild("CommF_")
        if commF then
            commF:InvokeServer("ProQuestProgress")
            print("[NGPHU] CommF_ ProQuestProgress OK")
        end
    end)
end

local function checkQuestProgress()
    pcall(function()
        local remotes = getRemotes()
        local commF = remotes:FindFirstChild("CommF_")
        if commF then commF:InvokeServer("ProQuestProgress") end
        local commF2 = remotes:FindFirstChild("CommF__2")
        if commF2 then commF2:InvokeServer("DressrosaQuestProgress") end
    end)
end

-- ========================================================
-- UI REDZ STYLE V28.1
-- ========================================================
local MainPanel, TPMenu, buildTPList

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
    NBtn.Size = UDim2.new(0, 46, 0, 46)
    NBtn.Position = UDim2.new(0, 16, 0, 120)
    NBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    NBtn.Text = "N"
    NBtn.TextColor3 = Color3.fromRGB(255, 55, 55)
    NBtn.TextSize = 24
    NBtn.Font = Enum.Font.GothamBlack
    NBtn.AutoButtonColor = false
    NBtn.Active = true
    NBtn.Parent = MenuGui
    Instance.new("UICorner", NBtn).CornerRadius = UDim.new(1, 0)
    local nStroke = Instance.new("UIStroke", NBtn)
    nStroke.Color = Color3.fromRGB(255, 45, 45)
    nStroke.Thickness = 2

    MainPanel = Instance.new("Frame")
    MainPanel.Name = "MainPanel"
    MainPanel.Size = UDim2.new(0, 280, 0, 420)
    MainPanel.Position = UDim2.new(0.5, -140, 0.5, -210)
    MainPanel.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
    MainPanel.BorderSizePixel = 0
    MainPanel.Visible = false
    MainPanel.Active = true
    MainPanel.Parent = MenuGui
    Instance.new("UICorner", MainPanel).CornerRadius = UDim.new(0, 10)
    local mStroke = Instance.new("UIStroke", MainPanel)
    mStroke.Color = Color3.fromRGB(200, 35, 35)
    mStroke.Thickness = 1.5
    mStroke.Transparency = 0.2

    local Header = Instance.new("Frame")
    Header.Size = UDim2.new(1, 0, 0, 38)
    Header.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
    Header.BorderSizePixel = 0
    Header.Active = true
    Header.Parent = MainPanel
    Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 10)

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -76, 1, 0)
    Title.Position = UDim2.new(0, 14, 0, 0)
    Title.BackgroundTransparency = 1
    Title.Text = "NGPHU HUB " .. VERSION
    Title.TextColor3 = Color3.fromRGB(255, 70, 70)
    Title.TextSize = 14
    Title.Font = Enum.Font.GothamBold
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = Header

    local MinBtn = Instance.new("TextButton")
    MinBtn.Size = UDim2.new(0, 28, 0, 28)
    MinBtn.Position = UDim2.new(1, -66, 0, 5)
    MinBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    MinBtn.Text = "—"
    MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    MinBtn.TextSize = 16
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.AutoButtonColor = false
    MinBtn.Parent = Header
    Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Size = UDim2.new(0, 28, 0, 28)
    CloseBtn.Position = UDim2.new(1, -34, 0, 5)
    CloseBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    CloseBtn.Text = "×"
    CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    CloseBtn.TextSize = 18
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.AutoButtonColor = false
    CloseBtn.Parent = Header
    Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

    MinBtn.MouseButton1Click:Connect(function() MainPanel.Visible = false end)
    CloseBtn.MouseButton1Click:Connect(function() MainPanel.Visible = false end)

    local Scroll = Instance.new("ScrollingFrame")
    Scroll.Size = UDim2.new(1, -8, 1, -46)
    Scroll.Position = UDim2.new(0, 4, 0, 42)
    Scroll.BackgroundTransparency = 1
    Scroll.BorderSizePixel = 0
    Scroll.ScrollBarThickness = 4
    Scroll.ScrollBarImageColor3 = Color3.fromRGB(255, 70, 70)
    Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    Scroll.Parent = MainPanel

    local Layout = Instance.new("UIListLayout")
    Layout.Padding = UDim.new(0, 5)
    Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Layout.Parent = Scroll

    local function addSection(text)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -8, 0, 22)
        lbl.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        lbl.BorderSizePixel = 0
        lbl.Text = "── " .. text .. " ──"
        lbl.TextColor3 = Color3.fromRGB(255, 100, 100)
        lbl.TextSize = 11
        lbl.Font = Enum.Font.GothamBold
        lbl.Parent = Scroll
        Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 4)
        return lbl
    end

    local function addToggle(label, state, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -8, 0, 34)
        b.BackgroundColor3 = state and Color3.fromRGB(180, 35, 35) or Color3.fromRGB(40, 40, 50)
        b.Text = label .. (state and "  [BẬT]" or "  [TẮT]")
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextSize = 12
        b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        b.Parent = Scroll
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        local s = state
        b.MouseButton1Click:Connect(function()
            s = not s
            b.Text = label .. (s and "  [BẬT]" or "  [TẮT]")
            b.BackgroundColor3 = s and Color3.fromRGB(180, 35, 35) or Color3.fromRGB(40, 40, 50)
            if cb then cb(s) end
            saveConfig()
        end)
        return b
    end

    local function addButton(label, color, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -8, 0, 34)
        b.BackgroundColor3 = color
        b.Text = label
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextSize = 12
        b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        b.Parent = Scroll
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(cb)
        return b
    end

    local function addSlider(label, minV, maxV, defV, cb)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 44)
        row.BackgroundColor3 = Color3.fromRGB(26, 26, 34)
        row.BorderSizePixel = 0
        row.Parent = Scroll
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -12, 0, 16)
        lbl.Position = UDim2.new(0, 6, 0, 2)
        lbl.BackgroundTransparency = 1
        lbl.Text = label .. ": " .. tostring(defV)
        lbl.TextColor3 = Color3.fromRGB(255, 210, 100)
        lbl.TextSize = 11
        lbl.Font = Enum.Font.GothamBold
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -12, 0, 10)
        bar.Position = UDim2.new(0, 6, 0, 26)
        bar.BackgroundColor3 = Color3.fromRGB(55, 55, 70)
        bar.BorderSizePixel = 0
        bar.Parent = row
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = Color3.fromRGB(220, 45, 45)
        fill.BorderSizePixel = 0
        fill.Parent = bar
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        local val = defV
        local function refresh()
            local r = (val - minV) / (maxV - minV)
            fill.Size = UDim2.new(r, 0, 1, 0)
            lbl.Text = label .. ": " .. string.format("%d", val)
        end
        refresh()

        local dragging = false
        local function setFromInput(input)
            local absX = bar.AbsolutePosition.X
            local absW = bar.AbsoluteSize.X
            if absW <= 0 then return end
            local r = math.clamp((input.Position.X - absX) / absW, 0, 1)
            val = math.floor(minV + r * (maxV - minV))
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
                if dragging then saveConfig() end
                dragging = false
            end
        end)

        return {
            setValue = function(v)
                v = math.clamp(math.floor(v), minV, maxV)
                val = v
                refresh()
                if cb then cb(val) end
            end
        }
    end

    -- ========================================================
    -- MENU ITEMS V28.1
    -- ========================================================
    addSection("ESP")
    addToggle("ESP", Config.ESPEnabled, function(v) Config.ESPEnabled = v end)
    addToggle("Box ESP", Config.BoxEnabled, function(v) Config.BoxEnabled = v end)
    addToggle("Skeleton", Config.SkeletonEnabled, function(v) Config.SkeletonEnabled = v end)
    addToggle("Snapline", Config.LineEnabled, function(v) Config.LineEnabled = v end)
    addToggle("Level + Đảo", Config.ShowLevel, function(v) Config.ShowLevel = v end)
    addToggle("Chỉ trong FOV", Config.ESPOnlyInFOV, function(v) Config.ESPOnlyInFOV = v end)

    addSection("AIM / CAMERA")
    addToggle("Silent Aim", Config.SilentAimEnabled, function(v) Config.SilentAimEnabled = v end)
    addToggle("Camera Lock", Config.CameraLockEnabled, function(v) Config.CameraLockEnabled = v end)
    addToggle("Yêu cầu PvP", Config.RequirePvP, function(v) Config.RequirePvP = v end)
    addToggle("FOV Circle", Config.ShowFOVCircle, function(v)
        Config.ShowFOVCircle = v
        updateFOVCircle()
    end)

    local fovSlider = addSlider("Vòng FOV", 10, 360, Config.AimbotFOV, function(v)
        Config.AimbotFOV = v
        updateFOVCircle()
    end)

    addSection("QUEST / FARM")
    addButton("Nhận Quest (StartQuest)", Color3.fromRGB(40, 120, 90), function()
        startQuest()
    end)
    addButton("Check Quest Progress", Color3.fromRGB(50, 100, 180), function()
        checkQuestProgress()
        print("[NGPHU] Đã check quest progress")
    end)
    addButton("Auto Quest Loop (5s)", Color3.fromRGB(120, 80, 40), function()
        -- Bật/tắt auto quest
        if _G._NGPHU_AUTOQUEST then
            _G._NGPHU_AUTOQUEST = false
            print("[NGPHU] Tắt auto quest")
        else
            _G._NGPHU_AUTOQUEST = true
            print("[NGPHU] Bật auto quest loop")
            task.spawn(function()
                while _G._NGPHU_AUTOQUEST do
                    pcall(checkQuestProgress)
                    task.wait(2)
                    pcall(startQuest)
                    task.wait(3)
                end
            end)
        end
    end)

    addSection("TELEPORT")
    addButton("Teleport All Đảo", Color3.fromRGB(50, 100, 180), function()
        if TPMenu then
            TPMenu.Visible = not TPMenu.Visible
            if TPMenu.Visible and buildTPList then buildTPList() end
        end
    end)
    addButton("Lưu Config", Color3.fromRGB(40, 120, 90), function()
        saveConfig()
        print("[NGPHU HUB] Đã lưu config")
    end)
    addButton("Đóng Menu", Color3.fromRGB(160, 45, 45), function()
        MainPanel.Visible = false
    end)

    makeDrag(Header, MainPanel)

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
                if MainPanel.Visible and fovSlider then
                    fovSlider.setValue(Config.AimbotFOV)
                end
            end
            nStart = nil
        end
    end)

    -- ===== TELEPORT SUB-MENU =====
    TPMenu = Instance.new("Frame")
    TPMenu.Name = "TPMenu"
    TPMenu.Size = UDim2.new(0, 250, 0, 460)
    TPMenu.Position = UDim2.new(0.5, 160, 0.5, -230)
    TPMenu.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
    TPMenu.BorderSizePixel = 0
    TPMenu.Visible = false
    TPMenu.Active = true
    TPMenu.Parent = MenuGui
    Instance.new("UICorner", TPMenu).CornerRadius = UDim.new(0, 10)
    local tpStroke = Instance.new("UIStroke", TPMenu)
    tpStroke.Color = Color3.fromRGB(200, 35, 35)
    tpStroke.Thickness = 1.5
    tpStroke.Transparency = 0.2

    local TPHeader = Instance.new("Frame")
    TPHeader.Size = UDim2.new(1, 0, 0, 36)
    TPHeader.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
    TPHeader.BorderSizePixel = 0
    TPHeader.Active = true
    TPHeader.Parent = TPMenu
    Instance.new("UICorner", TPHeader).CornerRadius = UDim.new(0, 10)

    local TPTitle = Instance.new("TextLabel")
    TPTitle.Size = UDim2.new(1, -44, 1, 0)
    TPTitle.Position = UDim2.new(0, 10, 0, 0)
    TPTitle.BackgroundTransparency = 1
    TPTitle.Text = "TELEPORT ALL ĐẢO"
    TPTitle.TextColor3 = Color3.fromRGB(255, 70, 70)
    TPTitle.TextSize = 13
    TPTitle.Font = Enum.Font.GothamBold
    TPTitle.TextXAlignment = Enum.TextXAlignment.Left
    TPTitle.Parent = TPHeader

    local TPClose = Instance.new("TextButton")
    TPClose.Size = UDim2.new(0, 28, 0, 28)
    TPClose.Position = UDim2.new(1, -34, 0, 4)
    TPClose.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    TPClose.Text = "×"
    TPClose.TextColor3 = Color3.fromRGB(255, 255, 255)
    TPClose.TextSize = 18
    TPClose.Font = Enum.Font.GothamBold
    TPClose.AutoButtonColor = false
    TPClose.Parent = TPHeader
    Instance.new("UICorner", TPClose).CornerRadius = UDim.new(0, 6)

    local TPScroll = Instance.new("ScrollingFrame")
    TPScroll.Size = UDim2.new(1, -8, 1, -44)
    TPScroll.Position = UDim2.new(0, 4, 0, 40)
    TPScroll.BackgroundTransparency = 1
    TPScroll.BorderSizePixel = 0
    TPScroll.ScrollBarThickness = 4
    TPScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 70, 70)
    TPScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    TPScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    TPScroll.Parent = TPMenu

    local TPLayout = Instance.new("UIListLayout")
    TPLayout.Padding = UDim.new(0, 4)
    TPLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TPLayout.Parent = TPScroll

    local function addTPItem(text, color, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -8, 0, 28)
        btn.BackgroundColor3 = color
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextSize = 11
        btn.Font = Enum.Font.Gotham
        btn.AutoButtonColor = false
        btn.Parent = TPScroll
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        btn.MouseButton1Click:Connect(cb)
    end

    local function addLabel(text, color)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -8, 0, 20)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.TextColor3 = color or Color3.fromRGB(255, 190, 80)
        lbl.TextSize = 10
        lbl.Font = Enum.Font.GothamBold
        lbl.Parent = TPScroll
    end

    buildTPList = function()
        for _, c in ipairs(TPScroll:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
        end
        addLabel("── SEA REMOTES ──", Color3.fromRGB(120, 255, 180))
        for label, remote in pairs(SeaRemotes) do
            addTPItem(label, Color3.fromRGB(0, 130, 170), function() invokeSea(remote) end)
        end
        addLabel("── SEA 1 (MAP) ──")
        local sea1 = {}
        for name, _ in pairs(Sea1Islands) do table.insert(sea1, name) end
        table.sort(sea1)
        for _, name in ipairs(sea1) do
            local cf = Sea1Islands[name]
            addTPItem("🏝️ " .. name, Color3.fromRGB(40, 40, 50), function()
                teleportCF(cf)
                print("[NGPHU HUB TP] -> " .. name)
            end)
        end
        addLabel("── SEA 2 ──")
        local sea2 = {}
        for name, _ in pairs(Sea2Islands) do table.insert(sea2, name) end
        table.sort(sea2)
        for _, name in ipairs(sea2) do
            local cf = Sea2Islands[name]
            addTPItem("🏝️ " .. name, Color3.fromRGB(40, 40, 50), function() teleportCF(cf) end)
        end
        addLabel("── SEA 3 ──")
        local sea3 = {}
        for name, _ in pairs(Sea3Islands) do table.insert(sea3, name) end
        table.sort(sea3)
        for _, name in ipairs(sea3) do
            local cf = Sea3Islands[name]
            addTPItem("🏝️ " .. name, Color3.fromRGB(40, 40, 50), function() teleportCF(cf) end)
        end
        addLabel("── ĐÓNG ──", Color3.fromRGB(255, 100, 100))
        addTPItem("❌ ĐÓNG TELEPORT", Color3.fromRGB(160, 45, 45), function()
            TPMenu.Visible = false
        end)
    end

    TPClose.MouseButton1Click:Connect(function() TPMenu.Visible = false end)
    makeDrag(TPHeader, TPMenu)
end

pcall(buildUI)
updateFOVCircle()

print("✅ NGPHU HUB " .. VERSION .. " đã load!")
print("   - Island data: Map/Windmill, Jungle, Pirate... (đúng theo log)")
print("   - Quest: CommF_ ProQuestProgress / QuestRequest StartQuest")
print("   - PvP: detect qua attribute + PvpDisabled label")
print("   - Camera Lock: nhả khi giữ màn hình")
