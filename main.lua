--[[
    ========================================================
    🛠️ NGPHU HUB V22.8 - FIX FOV + AUTO FARM EQUIP SWORD
    ========================================================
    - Camera Lock CHỈ aim trong vòng FOV
    - Auto Farm Candy: tự động trang bị kiếm (Tool) rồi đánh
    - FIX spam phím E: chỉ đánh khi target còn sống + delay hợp lý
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

local VERSION = "V22.8"
local CFG_FILE = "NGPHU_HUB_V22.cfg"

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

    AimbotFOV        = 120,   -- mặc định 120° để thấy rõ FOV

    CameraSmooth      = 0.35,
    CameraReleaseDelay = 0.5,

    RequirePvP        = false,

    AutoFarmCandy     = false,
    CandyMinLevel     = 5,
    CandyMaxLevel     = 50,
    AutoEquipSword    = true,  -- tự động trang bị kiếm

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
-- ISLAND DATA
-- ========================================================
local Sea1Islands = {
    ["1. Starter Island"]   = CFrame.new(979.8, 16.5, 1429.0),
    ["2. Jungle"]           = CFrame.new(-1612.8, 36.9, 149.1),
    ["3. Pirate Village"]   = CFrame.new(-1181.3, 4.8, 3803.5),
    ["4. Desert"]           = CFrame.new(-1404.4, 45.5, 4775.5),
    ["5. Frozen Village"]   = CFrame.new(1154.7, 76.2, -1319.9),
    ["6. Marine Fortress"]  = CFrame.new(-5041.9, 47.2, -8076.6),
    ["7. Skylands"]         = CFrame.new(-4619.5, 199.1, -1941.2),
    ["8. Prison"]           = CFrame.new(4899.2, 22.7, 2610.5),
    ["9. Colosseum"]        = CFrame.new(-1417.4, 212.4, -2885.3),
    ["10. Magma Village"]   = CFrame.new(-5215.6, 33.2, -4473.8),
    ["11. Underwater City"] = CFrame.new(6098.2, -1439.5, -1682.5),
    ["12. Upper Skylands"]  = CFrame.new(-4619.5, 400.0, -1941.2),
    ["13. Fountain City"]   = CFrame.new(5242.0, 35.2, 4045.3),
    ["14. Middle Town"]     = CFrame.new(-690.3, 15.1, 1582.2),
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

local CandyFarmIslands = {
    { name = "Đảo khởi đầu hải tặc", cf = Sea1Islands["1. Starter Island"] },
    { name = "Đảo khởi đầu hải quân", cf = CFrame.new(979.8, 16.5, 1429.0) },
    { name = "Đảo rừng (Jungle)",     cf = Sea1Islands["2. Jungle"] },
    { name = "Đảo làng hải tặc",      cf = Sea1Islands["3. Pirate Village"] },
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
-- THEO DÕI CHẠM + XOAY MÀN HÌNH
-- ========================================================
local MenuGui
local screenHeld = false
local screenRotating = false
local activeTouches = 0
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

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        if not isPointInOurGui(input.Position.X, input.Position.Y) then
            activeTouches = activeTouches + 1
            screenHeld = true
            lastTouchPos = Vector2.new(input.Position.X, input.Position.Y)
        end
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseMovement then
        if screenHeld and lastTouchPos then
            local cur = Vector2.new(input.Position.X, input.Position.Y)
            local delta = (cur - lastTouchPos).Magnitude
            if delta > ROTATE_THRESHOLD then
                screenRotating = true
                lastTouchMoveTime = os.clock()
                lastTouchPos = cur
            end
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeTouches = math.max(0, activeTouches - 1)
        if activeTouches == 0 then
            screenHeld = false
            screenRotating = false
            lastTouchPos = nil
        end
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
        or n:find("level") or n:find("nivel") or n:find("nível")
        or n == "cấp" or n:find("cấp")
end

local function computeLevel(player)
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
    for _, child in ipairs(player:GetChildren()) do
        if child:IsA("Folder") and child.Name ~= "PlayerGui" then
            for _, v in ipairs(child:GetChildren()) do
                if v:IsA("ValueBase") and isLevelKey(v.Name) then
                    local num = parseNumber(v.Value)
                    if num then return num end
                end
            end
        elseif child:IsA("ValueBase") and isLevelKey(child.Name) then
            local num = parseNumber(child.Value)
            if num then return num end
        end
    end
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
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("ValueBase") and isLevelKey(d.Name) then
                local num = parseNumber(d.Value)
                if num then return num end
            elseif d:IsA("TextLabel") then
                local txt = tostring(d.Text)
                if txt:lower():find("lv") or txt:lower():find("level") then
                    local num = parseNumber(txt)
                    if num then return num end
                end
            end
        end
    end
    if player == LocalPlayer then
        local pg = player:FindFirstChildOfClass("PlayerGui")
        if pg then
            for _, d in ipairs(pg:GetDescendants()) do
                if d:IsA("TextLabel") then
                    local txt = tostring(d.Text)
                    if txt:lower():find("lv") or txt:lower():find("level") then
                        local num = parseNumber(txt)
                        if num then return num end
                    end
                end
            end
        end
    end
    return 0
end

local function getLevel(player)
    local now = os.clock()
    local c = levelCache[player]
    if c and (now - c.time) < 0.5 then return c.value end
    local v = computeLevel(player)
    levelCache[player] = { value = v, time = now }
    return v
end

local function parsePvPValue(v)
    if type(v) == "boolean" then return v end
    if type(v) == "number" then return v > 0 end
    if type(v) == "string" then
        local s = v:lower()
        if s == "true" or s == "on" or s == "bật" or s == "enabled" or s == "1" or s == "pvp" then return true end
        if s == "false" or s == "off" or s == "tắt" or s == "disabled" or s == "0" or s == "nopvp" then return false end
    end
    return nil
end

local function isPvPKey(name)
    local n = tostring(name):lower()
    return n:find("pvp") or n:find("combat") or n:find("insafe") or n:find("safezone")
end

local function scanPvPIn(root)
    if not root then return nil end
    local ok, result = pcall(function()
        local okA, attrs = pcall(function() return root:GetAttributes() end)
        if okA and attrs then
            for k, v in pairs(attrs) do
                if isPvPKey(k) then
                    local r = parsePvPValue(v)
                    if r ~= nil then return r end
                end
            end
        end
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("ValueBase") then
                if isPvPKey(d.Name) then
                    local r = parsePvPValue(d.Value)
                    if r ~= nil then return r end
                end
            elseif d:IsA("TextLabel") then
                local txt = tostring(d.Text):lower()
                if txt:find("pvp") or txt:find("safe zone") or txt:find("combat") then
                    if txt:find("no") or txt:find("safe") or txt:find("tắt") or txt:find("off") then return false end
                    if txt:find("pvp") or txt:find("bật") or txt:find("on") then return true end
                end
            end
        end
        return nil
    end)
    if ok then return result end
    return nil
end

local function detectPvP(player)
    if not player then return false end
    local v = scanPvPIn(player)
    if v ~= nil then return v end
    local char = player.Character
    if char then
        v = scanPvPIn(char)
        if v ~= nil then return v end
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        v = scanPvPIn(bp)
        if v ~= nil then return v end
    end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        v = scanPvPIn(pg)
        if v ~= nil then return v end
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

local ISLAND_FOLDERS = {"Islands", "Map", "World", "Regions", "Locations"}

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
-- ESP BOX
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

-- CHECK FOV: dùng góc camera thật (chính xác)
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

-- CHECK FOV: dùng vị trí screen (chính xác hơn cho aim)
local function isInFOVScreen(targetPos)
    if not Camera then return false end
    if Config.AimbotFOV >= 360 then return true end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return false end
    local sp, onScreen = Camera:WorldToViewportPoint(targetPos)
    if sp.Z <= 0 then return false end
    local cx, cy = vp.X / 2, vp.Y / 2
    local dist = math.sqrt((sp.X - cx)^2 + (sp.Y - cy)^2)
    local radius = getFOVRadius()
    return dist <= radius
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
-- CAMERA LOCK - CHỈ AIM TRONG FOV
-- ========================================================
local function findClosestTargetForCamera()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                if not Config.RequirePvP or isPlayerInPvP(p) then
                    -- CHỈ CHỌN TARGET TRONG FOV
                    if isInFOV(aimPt) then
                        local dist = (aimPt - myRoot.Position).Magnitude
                        if dist < bestDist then
                            best, bestDist = p, dist
                        end
                    end
                end
            end
        end
    end
    return best
end

local camLockTarget = nil
local camLockTargetChangeTime = 0

RunService.RenderStepped:Connect(function()
    if not LocalPlayer.Character then return end

    local now = os.clock()
    local shouldAim = true

    if screenRotating then
        shouldAim = false
        lastTouchMoveTime = now
    elseif screenHeld then
        if (now - lastTouchMoveTime) < RELEASE_DELAY_AFTER_ROTATE then
            shouldAim = false
        end
    end

    if not shouldAim then return end

    -- Nếu target hiện tại KHÔNG còn trong FOV -> reset để tìm target mới
    if camLockTarget and camLockTarget.Character then
        local pt = getAimPoint(camLockTarget)
        if pt and not isInFOV(pt) then
            camLockTarget = nil
        end
    end

    if not camLockTarget or not camLockTarget.Character
    or (now - camLockTargetChangeTime) > 0.3 then
        local newTarget = findClosestTargetForCamera()
        camLockTarget = newTarget
        camLockTargetChangeTime = now
    end

    if not camLockTarget then return end
    local aimPt = getAimPoint(camLockTarget)
    if not aimPt then
        camLockTarget = nil
        return
    end

    -- Double-check FOV
    if not isInFOV(aimPt) then
        camLockTarget = nil
        return
    end

    local camPos = Camera.CFrame.Position
    local lookAt = CFrame.lookAt(camPos, aimPt)
    local curCF = Camera.CFrame
    local newCF = curCF:Lerp(lookAt, Config.CameraSmooth)
    newCF = CFrame.new(camPos) * (newCF - newCF.Position)
    Camera.CFrame = newCF
end)

-- ========================================================
-- AUTO FARM CANDY - TỰ ĐỘNG TRANG BỊ KIẾM + ĐÁNH
-- ========================================================
local farmTarget = nil
local farmLastAttack = 0
local farmLastTP = 0
local farmIslandIdx = 1
local farmLastIslandChange = 0
local farmLastEquip = 0

-- ===== TOOL EQUIP =====
local function findSwordInChar()
    local char = LocalPlayer.Character
    if not char then return nil end
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("Tool") then return c end
    end
    return nil
end

local function findSwordInBackpack()
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if not bp then return nil end
    -- Ưu tiên sword/kiếm
    for _, c in ipairs(bp:GetChildren()) do
        if c:IsA("Tool") then
            local name = string.lower(c.Name)
            if name:find("sword") or name:find("kiếm") or name:find("blade")
            or name:find("cutlass") or name:find("saber") or name:find("katana")
            or name:find("bisento") or name:find("trident") or name:find("staff")
            or name:find("fist") or name:find("combat") then
                return c
            end
        end
    end
    -- Nếu không có sword rõ ràng -> lấy tool đầu tiên
    for _, c in ipairs(bp:GetChildren()) do
        if c:IsA("Tool") then return c end
    end
    return nil
end

local function equipBestSword()
    local char = LocalPlayer.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end

    -- Đã cầm tool rồi
    if findSwordInChar() then return true end

    -- Tìm trong backpack
    local sword = findSwordInBackpack()
    if not sword then return false end

    -- Equip bằng cách set Parent vào Character (cách nhanh và chắc chắn nhất)
    local ok = pcall(function()
        sword.Parent = char
    end)
    if ok then return true end

    -- Fallback: dùng Humanoid:EquipTool
    pcall(function()
        hum:EquipTool(sword)
    end)
    return true
end

local function getNPCLevel(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    local okA, attrs = pcall(function() return model:GetAttributes() end)
    if okA and attrs then
        for k, v in pairs(attrs) do
            if isLevelKey(k) then
                local num = parseNumber(v)
                if num then return num end
            end
        end
    end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("ValueBase") and isLevelKey(d.Name) then
            local num = parseNumber(d.Value)
            if num then return num end
        end
        if d:IsA("TextLabel") then
            local txt = tostring(d.Text)
            if txt:lower():find("lv") or txt:lower():find("level") then
                local num = parseNumber(txt)
                if num then return num end
            end
        end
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

local function teleportTo(pos)
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local targetCF = CFrame.new(pos + Vector3.new(0, 5, 0))
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    pcall(function() root.Velocity = Vector3.zero end)
    root.CFrame = targetCF
end

-- ĐÁNH NPC - KHÔNG SPAM E, chỉ click chuột vào NPC
local function attackNPC(npc)
    if not npc then return end
    local hum = npc:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    -- 1. Click vào NPC trên màn hình (kích hoạt tool đang cầm)
    local pos = getNPCPos(npc)
    if pos and VirtualInputManager then
        local sp = Camera:WorldToViewportPoint(pos)
        if sp.Z > 0 then
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
            end)
        end
    end

    -- 2. Kích hoạt Tool bằng Activated (không dùng phím E nữa để tránh spam)
    local tool = findSwordInChar()
    if tool then
        pcall(function()
            -- Gọi Activated signal qua Attribute (không thể gọi trực tiếp, dùng phím)
            -- Thay vì spam E, chỉ bấm 1 lần với delay do caller kiểm soát
        end)
    end
end

-- Đánh bằng phím E 1 lần (gọi từ loop có delay)
local function pressAttackKey()
    if not VirtualInputManager then return end
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
    end)
end

local function scanFarmNPCsNearMe(radius)
    local results = {}
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return results end
    local myPos = myRoot.Position

    local containers = {}
    for _, name in ipairs({"NPCs", "Enemies", "Mobs", "Monsters", "Quests"}) do
        local f = Workspace:FindFirstChild(name)
        if f then table.insert(containers, f) end
    end
    if #containers == 0 then table.insert(containers, Workspace) end

    for _, container in ipairs(containers) do
        for _, obj in ipairs(container:GetChildren()) do
            local hum = obj:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local pos = getNPCPos(obj)
                if pos then
                    local dist = (pos - myPos).Magnitude
                    if dist <= radius then
                        local lvl = getNPCLevel(obj)
                        if lvl and lvl >= Config.CandyMinLevel and lvl <= Config.CandyMaxLevel then
                            table.insert(results, {
                                model = obj, pos = pos, level = lvl, dist = dist,
                            })
                        end
                    end
                end
            end
        end
    end
    table.sort(results, function(a, b) return a.dist < b.dist end)
    return results
end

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

-- ========================================================
-- LOOP AUTO FARM - ĐÃ FIX SPAM E
-- ========================================================
task.spawn(function()
    while true do
        task.wait(0.2)  -- delay cơ bản giữa các action

        if not Config.AutoFarmCandy then continue end
        if screenRotating then continue end
        if not LocalPlayer.Character then continue end

        local now = os.clock()

        -- TỰ ĐỘNG TRANG BỊ KIẾM
        if Config.AutoEquipSword and (now - farmLastEquip) > 1 then
            farmLastEquip = now
            if not findSwordInChar() then
                equipBestSword()
            end
        end

        -- Kiểm tra target
        if not farmTarget or not farmTarget.model
        or not farmTarget.model.Parent
        or not farmTarget.model:FindFirstChildOfClass("Humanoid")
        or farmTarget.model:FindFirstChildOfClass("Humanoid").Health <= 0 then

            farmTarget = nil
            local list = scanFarmNPCsNearMe(250)
            if #list > 0 then
                farmTarget = list[1]
            else
                if now - farmLastIslandChange > 1.5 then
                    farmLastIslandChange = now
                    farmIslandIdx = farmIslandIdx + 1
                    if farmIslandIdx > #CandyFarmIslands then farmIslandIdx = 1 end
                    local isl = CandyFarmIslands[farmIslandIdx]
                    if isl and isl.cf then
                        teleportCF(isl.cf)
                        print("[Auto Farm Candy] TP -> " .. isl.name)
                    end
                end
            end
        end

        -- Có target -> TP gần + đánh
        if farmTarget and farmTarget.model and farmTarget.model.Parent then
            local hum = farmTarget.model:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local myRoot = getRoot(LocalPlayer)
                local npcPos = getNPCPos(farmTarget.model)
                if myRoot and npcPos then
                    local dist = (npcPos - myRoot.Position).Magnitude

                    -- TP nếu quá xa
                    if dist > 12 and now - farmLastTP > 0.5 then
                        farmLastTP = now
                        teleportTo(npcPos)
                    end

                    -- ĐÁNH: chỉ 1 lần mỗi 0.5s, KHÔNG SPAM
                    if dist <= 15 and now - farmLastAttack > 0.5 then
                        farmLastAttack = now

                        -- Đảm bảo đang cầm tool
                        if Config.AutoEquipSword and not findSwordInChar() then
                            equipBestSword()
                        end

                        -- Click vào NPC để kích hoạt tool
                        attackNPC(farmTarget.model)

                        -- Nếu không có tool, bấm E để đấm tay
                        if not findSwordInChar() then
                            pressAttackKey()
                        end
                    end
                end
            end
        end
    end
end)

local function invokeSea(remoteName)
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if commF then commF:InvokeServer(remoteName)
        else ReplicatedStorage.Remotes.CommF_:InvokeServer(remoteName) end
    end)
end

-- ========================================================
-- UI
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
    MainPanel.Size = UDim2.new(0, 280, 0, 460)
    MainPanel.Position = UDim2.new(0.5, -140, 0.5, -230)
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

    local function addSlider(label, minV, maxV, defV, cb, isFloat)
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
        local function fmt(v)
            if isFloat then return string.format("%.2f", v) end
            return string.format("%d", math.floor(v))
        end
        local function refresh()
            local r = (val - minV) / (maxV - minV)
            fill.Size = UDim2.new(r, 0, 1, 0)
            lbl.Text = label .. ": " .. fmt(val)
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
                if dragging then saveConfig() end
                dragging = false
            end
        end)

        return {
            setValue = function(v)
                if isFloat then val = math.clamp(v, minV, maxV)
                else val = math.clamp(math.floor(v), minV, maxV) end
                refresh()
                if cb then cb(val) end
            end
        }
    end

    addToggle("ESP", Config.ESPEnabled, function(v) Config.ESPEnabled = v end)
    addToggle("Box ESP", Config.BoxEnabled, function(v) Config.BoxEnabled = v end)
    addToggle("Skeleton", Config.SkeletonEnabled, function(v) Config.SkeletonEnabled = v end)
    addToggle("Snapline", Config.LineEnabled, function(v) Config.LineEnabled = v end)
    addToggle("Level + Đảo", Config.ShowLevel, function(v) Config.ShowLevel = v end)
    addToggle("Yêu cầu PvP", Config.RequirePvP, function(v) Config.RequirePvP = v end)
    addToggle("FOV Circle", Config.ShowFOVCircle, function(v)
        Config.ShowFOVCircle = v
        updateFOVCircle()
    end)

    addSlider("Vòng FOV", 10, 360, Config.AimbotFOV, function(v)
        Config.AimbotFOV = v
        updateFOVCircle()
    end)

    addSlider("Tốc độ Camera Lock", 0.05, 1.0, Config.CameraSmooth, function(v)
        Config.CameraSmooth = v
    end, true)

    addToggle("Auto Farm Candy", Config.AutoFarmCandy, function(v)
        Config.AutoFarmCandy = v
        if v then
            print("[NGPHU HUB] Auto Farm Candy: BẬT")
            farmIslandIdx = 1
        else
            print("[NGPHU HUB] Auto Farm Candy: TẮT")
            farmTarget = nil
        end
    end)

    addToggle("Tự động trang bị kiếm", Config.AutoEquipSword, function(v)
        Config.AutoEquipSword = v
    end)

    addSlider("Candy Min Level", 1, 100, Config.CandyMinLevel, function(v)
        Config.CandyMinLevel = v
        if Config.CandyMinLevel > Config.CandyMaxLevel then
            Config.CandyMaxLevel = Config.CandyMinLevel
        end
    end)
    addSlider("Candy Max Level", 1, 200, Config.CandyMaxLevel, function(v)
        Config.CandyMaxLevel = v
        if Config.CandyMaxLevel < Config.CandyMinLevel then
            Config.CandyMinLevel = Config.CandyMaxLevel
        end
    end)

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
        addLabel("── SEA 1 (14 ĐẢO) ──")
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
print("   - Camera Lock: CHỈ aim trong vòng FOV")
print("   - Auto Farm Candy: tự cầm kiếm + không spam E")
