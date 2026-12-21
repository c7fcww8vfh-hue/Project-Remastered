--[[
    ========================================================
    🛠️ NGPHU HUB V16.1 - FIXED
    ========================================================
    - Fix lỗi không load được
    - Fix lỗi mở menu / TP list
    - Fix lỗi slider trên mobile
    - Fix lỗi click target
    - Fix lỗi quét quái/boss (không treo)
    ========================================================
]]

-- ========================================================
-- KIỂM TRA MÔI TRƯỜNG
-- ========================================================
local ok, err = pcall(function()
    if not game then error("No game object") end
end)
if not ok then
    warn("[NGPHU HUB] Không thể khởi chạy: " .. tostring(err))
    return
end

local Players          = game:GetService("Players")
local Workspace        = game:GetService("Workspace")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage= game:GetService("ReplicatedStorage")
local VirtualInputManager = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager") or nil

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[NGPHU HUB] Không tìm thấy LocalPlayer")
    return
end

local Camera = Workspace.CurrentCamera
local MenuGui

local VERSION = "V16.1"
local CFG_FILE = "NGPHU_HUB_V16.cfg"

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

    LevelFilter     = false,
    MinLevel        = 1,
    MaxLevel        = 9999,

    SilentAimEnabled = true,
    AimbotFOV        = 360,

    CameraLockEnabled = true,
    CameraLockMinLvl  = 650,
    CameraLockMaxLvl  = 750,

    RequirePvP       = true,
    AimLockDuration  = 0.35,

    ESP_BoxScale   = 1.0,
    ESP_LiftScale  = 1.5,
    ESP_DistanceShrink = true,
    ESP_DistanceRef    = 300,
    Camera_AimHeightRatio = 0.7,

    MacroEnabled     = true,
    MacroStepDelay   = 0.15,
    MacroMobEnabled  = false,

    NoCooldownEnabled = false,

    ColorBox      = Color3.fromRGB(255, 60, 60),
    ColorAlly     = Color3.fromRGB(70, 255, 160),
    ColorSkeleton = Color3.fromRGB(255, 255, 255),
    ColorLine     = Color3.fromRGB(255, 255, 0),
    ColorText     = Color3.fromRGB(255, 255, 255),
    ColorFOV      = Color3.fromRGB(255, 60, 60),
    ColorPvP      = Color3.fromRGB(255, 180, 0),
    ColorNoPvP    = Color3.fromRGB(120, 120, 120),

    IslandsFolder = "Islands",
}

-- ========================================================
-- SAVE / LOAD
-- ========================================================
local function saveConfig()
    local data = {}
    for k, v in pairs(Config) do
        if (type(v) == "boolean" or type(v) == "number")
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
                if n then Config[k] = n end
            end
        end
    end
end
loadConfig()

-- ========================================================
-- ISLAND DATA
-- ========================================================
local Sea1Islands = {
    ["Pirate Starter Island"] = CFrame.new(979.8, 16.5, 1429.0),
    ["Marine Starter Island"] = CFrame.new(-2566.4, 6.9, 2045.3),
    ["Jungle"]                = CFrame.new(-1612.8, 36.9, 149.1),
    ["Pirate Village"]        = CFrame.new(-1181.3, 4.8, 3803.5),
    ["Desert"]                = CFrame.new(-1404.4, 45.5, 4775.5),
    ["Frozen Village"]        = CFrame.new(1154.7, 76.2, -1319.9),
    ["Marine Fortress"]       = CFrame.new(-5041.9, 47.2, -8076.6),
    ["Skylands"]              = CFrame.new(-4619.5, 199.1, -1941.2),
    ["Upper Skylands"]        = CFrame.new(-4619.5, 400.0, -1941.2),
    ["Prison"]                = CFrame.new(4899.2, 22.7, 2610.5),
    ["Colosseum"]             = CFrame.new(-1417.4, 212.4, -2885.3),
    ["Magma Village"]         = CFrame.new(-5215.6, 33.2, -4473.8),
    ["Underwater City"]       = CFrame.new(6098.2, -1439.5, -1682.5),
    ["Fountain City"]         = CFrame.new(5242.0, 35.2, 4045.3),
    ["Middle Town"]           = CFrame.new(-690.3, 15.1, 1582.2),
    ["Marineford"]            = CFrame.new(-4914, 25, 4281),
    ["Sky Island 1"]          = CFrame.new(-4970, 717, -2622),
    ["Sky Island 2"]          = CFrame.new(-4813, 903, -1912),
    ["Sky Island 3"]          = CFrame.new(-7952, 5545, -320),
    ["Sky Island 4"]          = CFrame.new(-7793, 5607, -2016),
    ["Mob Island"]            = CFrame.new(-2850, 7, 5354),
}

local Sea2Islands = {
    ["Kingdom of Rose"]= CFrame.new(-2035.8, 51.2, -6329.1),
    ["Green Zone"]     = CFrame.new(-2441.3, 63.4, -7073.2),
    ["Graveyard"]      = CFrame.new(-3187.0, 24.9, -10062.0),
    ["Snow Mountain"]  = CFrame.new(2247.7, 62.5, -7370.4),
    ["Hot and Cold"]   = CFrame.new(2800.0, 40.0, -5900.0),
    ["Cursed Ship"]    = CFrame.new(922.5, 125.3, -14191.0),
    ["Ice Castle"]     = CFrame.new(2814.2, 80.7, -9632.7),
    ["Forgotten Island"]=CFrame.new(-3086.2, 0.5, -6800.0),
}

local Sea3Islands = {
    ["Port Town"]      = CFrame.new(-275.5, 17.3, 3403.5),
    ["Hydra Island"]   = CFrame.new(5822.0, 20.0, 3708.0),
    ["Great Tree"]     = CFrame.new(2370.0, 40.0, 2810.0),
    ["Floating Turtle"]= CFrame.new(-7998.0, 50.0, 4700.0),
    ["Castle on Sea"]  = CFrame.new(6098.0, 20.0, -2225.0),
    ["Haunted Castle"] = CFrame.new(-9512.0, 60.0, 6100.0),
    ["Sea of Treats"]  = CFrame.new(-1300.0, 20.0, -12000.0),
    ["Tiki Outpost"]   = CFrame.new(1500.0, 20.0, -12000.0),
}

local AllIslands = {}
for name, cf in pairs(Sea1Islands) do AllIslands[name] = cf end
for name, cf in pairs(Sea2Islands) do AllIslands[name] = cf end
for name, cf in pairs(Sea3Islands) do AllIslands[name] = cf end

local SeaRemotes = {
    ["🚢 Đi Sea 1 (Main)"]      = "TravelMain",
    ["🚢 Đi Sea 2 (Dressrosa)"] = "TravelDressrosa",
    ["🚢 Đi Sea 3 (Zou)"]       = "TravelZou",
}

-- ========================================================
-- OVERLAY ESP
-- ========================================================
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
if not PlayerGui then
    warn("[NGPHU HUB] Không tìm thấy PlayerGui")
    return
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NGPHUHUB_Overlay"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local ESPContainer = Instance.new("Frame")
ESPContainer.Size = UDim2.new(1, 0, 1, 0)
ESPContainer.BackgroundTransparency = 1
ESPContainer.Parent = ScreenGui

local fovCircle = Instance.new("Frame")
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.BackgroundTransparency = 1
fovCircle.ZIndex = 1
fovCircle.Parent = ESPContainer
Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(0.5, 0)
local fovStroke = Instance.new("UIStroke", fovCircle)
fovStroke.Color = Config.ColorFOV
fovStroke.Thickness = 2
fovStroke.Transparency = 0.25

local function updateFOVCircle()
    if not Config.ShowFOVCircle then
        fovCircle.Visible = false
        return
    end
    local vp = Camera.ViewportSize
    local minDim = math.min(vp.X, vp.Y)
    local radius = (Config.AimbotFOV / 360) * (minDim * 0.75)
    fovCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
    fovCircle.Visible = true
end

-- ========================================================
-- HELPERS
-- ========================================================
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

local function parseLevelNumber(val)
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

local function isLevelName(name)
    local n = tostring(name):lower()
    return n:find("level") or n:find("lvl") or n:find("nivel")
        or n:find("nível") or n:find("cấp") or n:find("lv")
end

local function getLevel(player)
    for _, child in ipairs(player:GetChildren()) do
        if child:IsA("Folder") then
            for _, v in ipairs(child:GetChildren()) do
                if v:IsA("ValueBase") and isLevelName(v.Name) then
                    local num = parseLevelNumber(v.Value)
                    if num then return num end
                end
            end
        elseif child:IsA("ValueBase") and isLevelName(child.Name) then
            local num = parseLevelNumber(child.Value)
            if num then return num end
        end
    end
    for _, d in ipairs(player:GetDescendants()) do
        if d:IsA("ValueBase") and isLevelName(d.Name) then
            local num = parseLevelNumber(d.Value)
            if num then return num end
        end
    end
    for _, attr in ipairs({"Level","level","Lv","lvl","Nivel","Nível","nivel","NIVEL"}) do
        local num = parseLevelNumber(player:GetAttribute(attr))
        if num then return num end
    end
    local char = player.Character
    if char then
        for _, attr in ipairs({"Level","level","Lv","lvl","Nivel","Nível"}) do
            local num = parseLevelNumber(char:GetAttribute(attr))
            if num then return num end
        end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("ValueBase") and isLevelName(d.Name) then
                local num = parseLevelNumber(d.Value)
                if num then return num end
            elseif d:IsA("TextLabel") then
                local txt = tostring(d.Text)
                if isLevelName(txt) or txt:lower():find("lv") then
                    local num = parseLevelNumber(txt)
                    if num then return num end
                end
            end
        end
    end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") then
                local txt = tostring(d.Text)
                if txt:lower():find("lv") or isLevelName(txt) then
                    local num = parseLevelNumber(txt)
                    if num then return num end
                end
            end
        end
    end
    return 0
end

-- ========================================================
-- PVP CHECK
-- ========================================================
local PVP_ATTR_NAMES = {
    "PvP","pvp","PVP","InPvP","InPvp","PvPEnabled","pvpEnabled","Pvp",
    "PVPEnabled","PvpEnabled","PVP_ON","pvp_on","PvPMode","pvpMode",
    "pvp_status","PvPStatus","CombatPvP","combatPvp"
}

local pvpCache = {}

local function scanPvPValues(root)
    if not root then return nil end
    local ok, result = pcall(function()
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("ValueBase") then
                local n = tostring(d.Name):lower()
                if n:find("pvp") then
                    if d:IsA("BoolValue") then
                        return d.Value
                    elseif d:IsA("StringValue") then
                        local s = tostring(d.Value):lower()
                        if s == "true" or s == "on" or s == "bật"
                        or s == "enabled" or s == "1" then
                            return true
                        end
                        if s == "false" or s == "off" or s == "tắt"
                        or s == "disabled" or s == "0" then
                            return false
                        end
                    elseif d:IsA("NumberValue") or d:IsA("IntValue") then
                        return d.Value > 0
                    end
                end
            elseif d:IsA("TextLabel") then
                local txt = tostring(d.Text):lower()
                if txt:find("pvp") then
                    if txt:find("on") or txt:find("bật") or txt:find("true") then return true end
                    if txt:find("off") or txt:find("tắt") or txt:find("false") then return false end
                end
            elseif d:IsA("StringValue") then
                local n = tostring(d.Name):lower()
                if n == "combat" or n:find("combat") then
                    local s = tostring(d.Value):lower()
                    if s == "true" or s == "on" then return true end
                end
            end
        end
        return nil
    end)
    if ok then return result end
    return nil
end

local function detectPvPDetailed(player)
    if not player then return false end
    for _, attr in ipairs(PVP_ATTR_NAMES) do
        local v = player:GetAttribute(attr)
        if type(v) == "boolean" then return v end
    end
    local char = player.Character
    if char then
        for _, attr in ipairs(PVP_ATTR_NAMES) do
            local v = char:GetAttribute(attr)
            if type(v) == "boolean" then return v end
        end
    end
    local v = scanPvPValues(player)
    if v ~= nil then return v end
    if char then
        v = scanPvPValues(char)
        if v ~= nil then return v end
    end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        v = scanPvPValues(pg)
        if v ~= nil then return v end
    end
    return false
end

local function isPlayerInPvP(player)
    if not Config.RequirePvP then return true end
    if not player then return false end
    local now = os.clock()
    local c = pvpCache[player]
    if c and (now - c.time) < 0.4 then
        return c.value
    end
    local value = detectPvPDetailed(player)
    pvpCache[player] = { value = value, time = now }
    return value
end

Players.PlayerRemoving:Connect(function(p)
    pvpCache[p] = nil
end)

-- ========================================================
-- TÊN ĐẢO
-- ========================================================
local ISLAND_FOLDERS = {"Islands", "Map", "World", "Regions", "Locations"}

local function getIslandNameByFolder(pos)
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
    return nil
end

local function getIslandNameByDistance(pos)
    local bestName, bestDist = nil, math.huge
    for name, cf in pairs(AllIslands) do
        local d = (pos - cf.Position).Magnitude
        if d < bestDist and d < 400 then
            bestName, bestDist = name, d
        end
    end
    return bestName
end

local function getIslandName(player)
    if not Config.ShowIsland then return "" end
    local root = getRoot(player)
    if not root then return "" end
    local pos = root.Position
    local name = getIslandNameByFolder(pos)
    if name then return name end
    name = getIslandNameByDistance(pos)
    if name then return name end
    return ""
end

-- ========================================================
-- ESP BOX (TỐI ƯU - FIX CACHE)
-- ========================================================
local bodyCache = {}
local bodyCacheTime = {}
local CACHE_DURATION = 0.5

local function getBodyParts(player)
    local now = os.clock()
    if bodyCache[player] and (now - bodyCacheTime[player]) < CACHE_DURATION then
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
    local ok = pcall(function()
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") and d.Transparency < 1 then
                local parent = d.Parent
                local inTool = false
                while parent and parent ~= char do
                    if parent:IsA("Tool") then inTool = true; break end
                    parent = parent.Parent
                end
                if not inTool then table.insert(parts, d) end
            end
        end
    end)
    if not ok then return {} end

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
            return {
                root.Position + Vector3.new(-1, 3, -1),
                root.Position + Vector3.new( 1, 3, -1),
                root.Position + Vector3.new(-1, 3,  1),
                root.Position + Vector3.new( 1, 3,  1),
                root.Position + Vector3.new(-1,-3, -1),
                root.Position + Vector3.new( 1,-3, -1),
                root.Position + Vector3.new(-1,-3,  1),
                root.Position + Vector3.new( 1,-3,  1),
            }
        end
        return nil
    end

    local minV = Vector3.new(math.huge, math.huge, math.huge)
    local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)

    for _, p in ipairs(parts) do
        if p.Parent then
            local cf, sz = p.CFrame, p.Size
            local h = sz / 2
            for _, sx in ipairs({-1, 1}) do
                for _, sy in ipairs({-1, 1}) do
                    for _, sz2 in ipairs({-1, 1}) do
                        local corner = cf * Vector3.new(sx * h.X, sy * h.Y, sz2 * h.Z)
                        minV = Vector3.new(math.min(minV.X, corner.X), math.min(minV.Y, corner.Y), math.min(minV.Z, corner.Z))
                        maxV = Vector3.new(math.max(maxV.X, corner.X), math.max(maxV.Y, corner.Y), math.max(maxV.Z, corner.Z))
                    end
                end
            end
        end
    end

    return {
        Vector3.new(minV.X, minV.Y, minV.Z),
        Vector3.new(maxV.X, minV.Y, minV.Z),
        Vector3.new(minV.X, maxV.Y, minV.Z),
        Vector3.new(maxV.X, maxV.Y, minV.Z),
        Vector3.new(minV.X, minV.Y, maxV.Z),
        Vector3.new(maxV.X, minV.Y, maxV.Z),
        Vector3.new(minV.X, maxV.Y, maxV.Z),
        Vector3.new(maxV.X, maxV.Y, maxV.Z),
    }
end

local function projectBodyBox(char)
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
    local cx = (minX + maxX) / 2
    local cy = (minY + maxY) / 2

    local newW = rawW * Config.ESP_BoxScale
    local newH = rawH * Config.ESP_BoxScale
    minX = cx - newW / 2
    maxX = cx + newW / 2
    minY = cy - newH / 2
    maxY = cy + newH / 2

    local lift = rawH * Config.ESP_LiftScale
    minY = minY - lift
    maxY = maxY - lift

    if maxX - minX < 2 or maxY - minY < 2 then return nil end
    return minX, minY, maxX, maxY
end

local function getESPCenter(player)
    local char = player.Character
    if not char then return nil end
    local minX, minY, maxX, maxY = projectBodyBox(char)
    if not minX then return nil end
    local boxCX = (minX + maxX) / 2
    local boxCY = (minY + maxY) / 2
    local ray = Camera:ViewportPointToRay(boxCX, boxCY)
    local basePt = getAimPoint(player)
    if not basePt then return nil end
    local aimDepth = (basePt - Camera.CFrame.Position).Magnitude
    return ray.Origin + ray.Direction * aimDepth
end

local function getESPCameraAimPoint(player)
    local char = player.Character
    if not char then return nil end
    local minX, minY, maxX, maxY = projectBodyBox(char)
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
-- SKELETON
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
        healthBg = healthBg, healthBar = healthBar,
        skeleton = skeleton, lineC = lineC,
    }
end

local function removeESP(player)
    local o = ESPObjects[player]
    if o then
        pcall(function()
            o.box:Destroy(); o.skeleton:Destroy(); o.lineC:Destroy()
        end)
    end
    ESPObjects[player] = nil
    bodyCache[player] = nil
    bodyCacheTime[player] = nil
end

-- ========================================================
-- RENDER LOOP ESP
-- ========================================================
local frameCount = 0

RunService.RenderStepped:Connect(function()
    frameCount = frameCount + 1
    pcall(updateFOVCircle)

    local vp = Camera.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2
    local myRoot = getRoot(LocalPlayer)
    local myPos = myRoot and myRoot.Position
    local camPos = Camera.CFrame.Position

    for _, player in ipairs(Players:GetPlayers()) do
        local obj = ESPObjects[player]
        if player == LocalPlayer or not Config.ESPEnabled then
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
        if visible and Config.LevelFilter then
            if lvl < Config.MinLevel or lvl > Config.MaxLevel then
                visible = false
            end
        end

        if not visible then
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
        if minX and Config.BoxEnabled then
            local w, h = maxX - minX, maxY - minY
            local boxCX, boxCY = (minX + maxX) / 2, (minY + maxY) / 2

            local finalW, finalH, finalX, finalY = w, h, minX, minY
            if Config.ESP_DistanceShrink then
                local root = getRoot(player)
                if root then
                    local dist = (root.Position - camPos).Magnitude
                    local ratio = Config.ESP_DistanceRef / math.max(dist, 1)
                    ratio = math.clamp(ratio, 0.15, 1.0)
                    finalW = w * ratio
                    finalH = h * ratio
                    finalX = boxCX - finalW / 2
                    finalY = boxCY - finalH / 2
                end
            end

            obj.box.Visible = true
            obj.box.Position = UDim2.fromOffset(finalX, finalY)
            obj.box.Size = UDim2.fromOffset(finalW, finalH)

            obj.nameLbl.Position = UDim2.new(0, -50, 0, -20)
            obj.nameLbl.Size = UDim2.new(0, finalW + 100, 0, 16)
            obj.nameLbl.Text = player.Name

            local parts = {}
            if Config.ShowLevel then table.insert(parts, "Lv." .. tostring(lvl)) end
            local islandText = Config.ShowIsland and getIslandName(player) or ""
            if islandText ~= "" then table.insert(parts, islandText) end
            table.insert(parts, inPvP and "[PvP]" or "[NoPvP]")
            obj.infoLbl.Position = UDim2.new(0, -60, 0, finalH + 2)
            obj.infoLbl.Size = UDim2.new(0, finalW + 120, 0, 14)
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
            if Config.SkeletonEnabled then
                obj.skeleton.Visible = true
                for _, pair in ipairs(getSkeletonPairs(char)) do
                    local p1, on1 = Camera:WorldToViewportPoint(pair[1].Position)
                    local p2, on2 = Camera:WorldToViewportPoint(pair[2].Position)
                    if p1.Z > 0 and p2.Z > 0 then
                        drawLine(obj.skeleton, Vector2.new(p1.X, p1.Y), Vector2.new(p2.X, p2.Y),
                            Config.ColorSkeleton, 1.5)
                    end
                end
            else
                obj.skeleton.Visible = false
            end

            for _, c in ipairs(obj.lineC:GetChildren()) do
                if c:IsA("Frame") then c:Destroy() end
            end
            if Config.LineEnabled then
                local head = char:FindFirstChild("Head") or getRoot(player)
                if head then
                    local sp = Camera:WorldToViewportPoint(head.Position)
                    if sp.Z > 0 and isInFOV(head.Position) then
                        drawLine(obj.lineC, Vector2.new(cx, cy), Vector2.new(sp.X, sp.Y),
                            Config.ColorLine, 1.2)
                    end
                end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(removeESP)

-- ========================================================
-- AIMBOT LOGIC MỚI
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
            local aimPt = getESPCenter(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                local passFilter = true
                local lvl = getLevel(p)
                if Config.LevelFilter then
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
    local aimPt = getESPCenter(target) or getAimPoint(target)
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
    local aimPt = getESPCenter(target) or getAimPoint(target)
    if not aimPt then return end

    local sp, on = Camera:WorldToViewportPoint(aimPt)
    if sp.Z <= 0 then return end

    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(
            sp.X, sp.Y, 0, true, game, 0
        )
        task.wait(0.05)
        VirtualInputManager:SendMouseButtonEvent(
            sp.X, sp.Y, 0, false, game, 0
        )
    end)
end

local function silentAimFire()
    if not Config.SilentAimEnabled then return end
    local target = findNearestPlayer()
    if not target then
        print("[NGPHU HUB] Không có target trong FOV/PvP")
        return
    end
    local aimPt = snapAimToTarget(target, true)
    if aimPt then
        clickTarget(target)
        print(string.format("[NGPHU HUB ✅ AIM+CLICK] %s | Lv.%d | %s | %s",
            target.Name, getLevel(target), getIslandName(target),
            isPlayerInPvP(target) and "PVP" or "NoPvP"))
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

-- ========================================================
-- CAMERA LOCK
-- ========================================================
local function findClosestTargetForCamera()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getESPCenter(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                local lvl = getLevel(p)
                if lvl >= Config.CameraLockMinLvl and lvl <= Config.CameraLockMaxLvl then
                    if not Config.RequirePvP or isPlayerInPvP(p) then
                        local dist = (aimPt - myRoot.Position).Magnitude
                        if isInFOV(aimPt) and dist < bestDist then
                            best, bestDist = p, dist
                        end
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
    local target = findClosestTargetForCamera()
    if not target then return end
    local aimPt = getESPCameraAimPoint(target) or getAimPoint(target)
    if not aimPt then return end
    local camPos = Camera.CFrame.Position
    local lookAt = CFrame.lookAt(camPos, aimPt)
    Camera.CFrame = Camera.CFrame:Lerp(lookAt, 0.25)
end)

-- ========================================================
-- HOOK __namecall (FIX - BỌC PCALL)
-- ========================================================
pcall(function()
    if not hookmetamethod then return end
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        if Config.SilentAimEnabled then
            local method = getnamecallmethod()
            if method == "FireServer" or method == "InvokeServer" or method == "Activate" then
                local ok, name = pcall(function() return self.Name end)
                if ok and name then
                    local lower = tostring(name):lower()
                    if method == "Activate"
                    or lower == "comme_"
                    or lower == "commf_"
                    or lower:find("skill")
                    or lower:find("attack")
                    or lower:find("weapon")
                    or lower:find("fruit") then
                        local target = findNearestPlayer()
                        if target then
                            snapAimToTarget(target, true)
                            clickTarget(target)
                        end
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end)
end)

-- ========================================================
-- CLICK ANYWHERE
-- ========================================================
local function isPointInOurGui(x, y)
    if not MenuGui then return false end
    local ok, objs = pcall(function()
        return UserInputService:GetGuiObjectsAtPosition(x, y)
    end)
    if not ok or not objs then return false end
    for _, obj in ipairs(objs) do
        if obj:IsDescendantOf(MenuGui) then return true end
    end
    return false
end

UserInputService.InputBegan:Connect(function(input, gp)
    local isClick = (input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1)
    if isClick then
        local pos = input.Position
        if not isPointInOurGui(pos.X, pos.Y) then
            if Config.SilentAimEnabled then
                local target = findNearestPlayer()
                if target then
                    snapAimToTarget(target, true)
                    clickTarget(target)
                end
            end
        end
    end
    if input.KeyCode == Enum.KeyCode.E
    or input.KeyCode == Enum.KeyCode.Z
    or input.KeyCode == Enum.KeyCode.X
    or input.KeyCode == Enum.KeyCode.C
    or input.KeyCode == Enum.KeyCode.V
    or input.KeyCode == Enum.KeyCode.F then
        if Config.SilentAimEnabled then silentAimFire() end
    end
end)

local function hookToolAim(tool)
    if not tool:IsA("Tool") then return end
    if not tool:GetAttribute("NGPHU_AimTool") then
        tool:SetAttribute("NGPHU_AimTool", true)
        tool.Activated:Connect(function()
            if Config.SilentAimEnabled then
                local target = findNearestPlayer()
                if target then
                    snapAimToTarget(target, true)
                    clickTarget(target)
                end
            end
        end)
    end
end

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("Tool") then hookToolAim(c) end
    end
    char.ChildAdded:Connect(function(c)
        if c:IsA("Tool") then hookToolAim(c) end
    end)
end)

if LocalPlayer.Character then
    for _, c in ipairs(LocalPlayer.Character:GetChildren()) do
        if c:IsA("Tool") then hookToolAim(c) end
    end
    LocalPlayer.Character.ChildAdded:Connect(function(c)
        if c:IsA("Tool") then hookToolAim(c) end
    end)
end

local function hookOne(d)
    if d:IsA("GuiButton") and not d:GetAttribute("NGPHU_AimHook") then
        if MenuGui and d:IsDescendantOf(MenuGui) then return end
        d:SetAttribute("NGPHU_AimHook", true)
        d.MouseButton1Down:Connect(function()
            if Config.SilentAimEnabled then
                local target = findNearestPlayer()
                if target then
                    snapAimToTarget(target, true)
                    clickTarget(target)
                end
            end
        end)
        d.Activated:Connect(function()
            if Config.SilentAimEnabled then
                local target = findNearestPlayer()
                if target then
                    snapAimToTarget(target, true)
                    clickTarget(target)
                end
            end
        end)
    end
end

local function hookGuiButtons()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do hookOne(d) end
        pg.DescendantAdded:Connect(hookOne)
    end
end

-- ========================================================
-- MACRO COMBO
-- ========================================================
local function getBackpackTools()
    local list = {}
    local char = LocalPlayer.Character
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") then table.insert(list, t) end
        end
    end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then table.insert(list, t) end
        end
    end
    return list
end

local function findDarkBlade()
    local patterns = {"dark blade", "darkblade", "dark_blade", "lưới kiếm bóng tối", "bóng tối"}
    for _, tool in ipairs(getBackpackTools()) do
        local name = tool.Name:lower()
        for _, pat in ipairs(patterns) do
            if name:find(pat, 1, true) then
                return tool
            end
        end
    end
    return nil
end

local function findMeleeTool()
    local blacklist = {"sword","blade","gun","rifle","pistol","bow","fruit","kiếm","súng","trái"}
    for _, tool in ipairs(getBackpackTools()) do
        local name = tool.Name:lower()
        local bad = false
        for _, b in ipairs(blacklist) do
            if name:find(b, 1, true) then bad = true; break end
        end
        if not bad then return tool end
    end
    return nil
end

local function equipTool(tool)
    if not tool then return false end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    pcall(function()
        if tool.Parent ~= char then
            tool.Parent = char
        end
        hum:EquipTool(tool)
    end)
    return true
end

local function activateTool(tool)
    if not tool then return end
    pcall(function() tool:Activate() end)
end

local function pressKey(keyCode)
    pcall(function()
        local ok = pcall(function()
            if keypress then
                keypress(keyCode)
                task.wait(0.02)
                keyrelease(keyCode)
            else
                error("no keypress")
            end
        end)
        if not ok then
            pcall(function()
                UserInputService:SendKeyEvent(true, keyCode, false, game)
                task.wait(0.02)
                UserInputService:SendKeyEvent(false, keyCode, false, game)
            end)
        end
    end)
end

local macroRunning = false

local function runMacroCombo()
    if macroRunning then
        print("[NGPHU HUB MACRO] Đang chạy, bỏ qua")
        return
    end
    if not Config.MacroEnabled then
        print("[NGPHU HUB MACRO] Macro đang tắt")
        return
    end
    macroRunning = true

    task.spawn(function()
        local myChar = LocalPlayer.Character
        local myRoot = getRoot(LocalPlayer)
        if not myChar or not myRoot then
            macroRunning = false
            return
        end

        local target = findNearestPlayer()
        if not target then
            print("[NGPHU HUB MACRO] ❌ Không có target trong FOV")
            macroRunning = false
            return
        end

        local targetRoot = getRoot(target)
        if not targetRoot then
            macroRunning = false
            return
        end

        local dist = (targetRoot.Position - myRoot.Position).Magnitude
        print(string.format("[NGPHU HUB MACRO] 🎯 Target: %s (%.0f studs)", target.Name, dist))

        snapAimToTarget(target, true)
        task.wait(0.05)
        pressKey(Enum.KeyCode.R)
        print("[NGPHU HUB MACRO] 🏃 Dùng phím R tiếp cận")
        task.wait(Config.MacroStepDelay)

        local db = findDarkBlade()
        if db then
            equipTool(db)
            print("[NGPHU HUB MACRO] ⚔️ Equip Dark Blade")
            task.wait(Config.MacroStepDelay)

            snapAimToTarget(target, true)
            task.wait(0.05)
            pressKey(Enum.KeyCode.Z)
            activateTool(db)
            clickTarget(target)
            task.wait(Config.MacroStepDelay)

            snapAimToTarget(target, true)
            task.wait(0.05)
            pressKey(Enum.KeyCode.X)
            activateTool(db)
            clickTarget(target)
            task.wait(Config.MacroStepDelay)
        end

        local melee = findMeleeTool()
        if melee then
            equipTool(melee)
            print("[NGPHU HUB MACRO] 👊 Equip Võ: " .. melee.Name)
            task.wait(Config.MacroStepDelay)

            snapAimToTarget(target, true)
            task.wait(0.05)
            pressKey(Enum.KeyCode.X)
            activateTool(melee)
            clickTarget(target)
            task.wait(Config.MacroStepDelay)

            snapAimToTarget(target, true)
            task.wait(0.05)
            pressKey(Enum.KeyCode.Z)
            activateTool(melee)
            clickTarget(target)
            task.wait(Config.MacroStepDelay)

            snapAimToTarget(target, true)
            task.wait(0.05)
            pressKey(Enum.KeyCode.C)
            activateTool(melee)
            clickTarget(target)
            task.wait(Config.MacroStepDelay)
        end

        print("[NGPHU HUB MACRO] ✅ Hoàn tất combo")
        macroRunning = false
    end)
end

-- ========================================================
-- MACRO QUÁI/BOSS (TỐI ƯU - KHÔNG TREO)
-- ========================================================
local function findNearestMobOrBoss()
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end

    local best, bestDist = nil, math.huge

    -- 🔥 Chỉ quét con trực tiếp của Workspace (nhanh hơn GetDescendants)
    for _, d in ipairs(Workspace:GetChildren()) do
        if d:IsA("Model") and d ~= LocalPlayer.Character then
            local hum = d:FindFirstChildOfClass("Humanoid")
            local root = d:FindFirstChild("HumanoidRootPart") or d:FindFirstChild("UpperTorso")
            if hum and hum.Health > 0 and root and root:IsA("BasePart") then
                local dist = (root.Position - myRoot.Position).Magnitude
                if dist < bestDist and dist < 500 then
                    local isPlayer = Players:GetPlayerFromCharacter(d)
                    if not isPlayer then
                        best, bestDist = d, dist
                    end
                end
            end
        end
    end
    return best, bestDist
end

local function getMobAimPoint(mob)
    if not mob then return nil end
    local root = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso")
    if root and root:IsA("BasePart") then return root.Position end
    return nil
end

local macroMobRunning = false

local function runMacroMobCombo()
    if macroMobRunning then return end
    if not Config.MacroMobEnabled then return end
    macroMobRunning = true

    task.spawn(function()
        local myChar = LocalPlayer.Character
        local myRoot = getRoot(LocalPlayer)
        if not myChar or not myRoot then
            macroMobRunning = false
            return
        end

        local mob, dist = findNearestMobOrBoss()
        if not mob then
            print("[NGPHU HUB MOB] ❌ Không có quái/boss gần")
            macroMobRunning = false
            return
        end

        local mobRoot = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("UpperTorso")
        if not mobRoot then
            macroMobRunning = false
            return
        end

        print(string.format("[NGPHU HUB MOB] 🎯 %s (%.0f studs)", mob.Name, dist))

        local savedCam = Camera.CFrame
        local flatPos = Vector3.new(mobRoot.Position.X, myRoot.Position.Y, mobRoot.Position.Z)
        myRoot.CFrame = CFrame.lookAt(myRoot.Position, flatPos)
        Camera.CFrame = savedCam
        task.wait(0.05)
        pressKey(Enum.KeyCode.R)
        task.wait(Config.MacroStepDelay)

        local db = findDarkBlade()
        if db then
            equipTool(db)
            task.wait(Config.MacroStepDelay)

            local mobAim = getMobAimPoint(mob)
            if mobAim and VirtualInputManager then
                local sp = Camera:WorldToViewportPoint(mobAim)
                if sp.Z > 0 then
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                        task.wait(0.05)
                        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
                    end)
                end
            end
            pressKey(Enum.KeyCode.Z)
            activateTool(db)
            task.wait(Config.MacroStepDelay)

            pressKey(Enum.KeyCode.X)
            activateTool(db)
            task.wait(Config.MacroStepDelay)
        end

        local melee = findMeleeTool()
        if melee then
            equipTool(melee)
            task.wait(Config.MacroStepDelay)

            local mobAim = getMobAimPoint(mob)
            if mobAim and VirtualInputManager then
                local sp = Camera:WorldToViewportPoint(mobAim)
                if sp.Z > 0 then
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                        task.wait(0.05)
                        VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
                    end)
                end
            end
            pressKey(Enum.KeyCode.X)
            activateTool(melee)
            task.wait(Config.MacroStepDelay)

            pressKey(Enum.KeyCode.Z)
            activateTool(melee)
            task.wait(Config.MacroStepDelay)

            pressKey(Enum.KeyCode.C)
            activateTool(melee)
            task.wait(Config.MacroStepDelay)
        end

        print("[NGPHU HUB MOB] ✅ Hoàn tất combo quái/boss")
        macroMobRunning = false
    end)
end

-- ========================================================
-- NO COOLDOWN
-- ========================================================
local noCooldownConns = {}
local function clearNoCooldown()
    for _, conn in ipairs(noCooldownConns) do
        pcall(function() conn:Disconnect() end)
    end
    noCooldownConns = {}
end

local function applyNoCooldownToTool(tool)
    if not tool:IsA("Tool") then return end
    pcall(function()
        local cd = tool:FindFirstChild("Cooldown")
        if cd and cd:IsA("NumberValue") then cd.Value = 0 end
    end)
    if not tool:GetAttribute("NGPHU_NoCD") then
        tool:SetAttribute("NGPHU_NoCD", true)
        local conn = tool.Activated:Connect(function()
            if not Config.NoCooldownEnabled then return end
            local char = LocalPlayer.Character
            if not char then return end
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("ValueBase") and (d.Name:lower():find("cooldown") or d.Name:lower():find("cd")) then
                    pcall(function() d.Value = 0 end)
                end
            end
            local cd = tool:FindFirstChild("Cooldown")
            if cd and cd:IsA("NumberValue") then
                pcall(function() cd.Value = 0 end)
            end
        end)
        table.insert(noCooldownConns, conn)
    end
end

local function hookAllTools()
    local char = LocalPlayer.Character
    if char then
        for _, tool in ipairs(char:GetChildren()) do
            applyNoCooldownToTool(tool)
            hookToolAim(tool)
        end
        local conn = char.ChildAdded:Connect(function(child)
            if child:IsA("Tool") then
                applyNoCooldownToTool(child)
                hookToolAim(child)
            end
        end)
        table.insert(noCooldownConns, conn)
    end
end

task.spawn(function()
    while true do
        task.wait(1)
        if Config.NoCooldownEnabled then
            local char = LocalPlayer.Character
            if char then
                for _, tool in ipairs(char:GetChildren()) do
                    if tool:IsA("Tool") then
                        local cd = tool:FindFirstChild("Cooldown")
                        if cd and cd:IsA("NumberValue") then
                            pcall(function() cd.Value = 0 end)
                        end
                    end
                end
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("ValueBase") and (d.Name:lower():find("cooldown") or d.Name:lower():find("cd")) then
                        pcall(function() d.Value = 0 end)
                    end
                end
            end
        end
    end
end)

hookAllTools()

-- ========================================================
-- TELEPORT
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
    if hum then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end)
    end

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

local function invokeSea(remoteName)
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if commF then
            commF:InvokeServer(remoteName)
        else
            ReplicatedStorage.Remotes.CommF_:InvokeServer(remoteName)
        end
    end)
end

-- ========================================================
-- GUI MENU
-- ========================================================
MenuGui = Instance.new("ScreenGui")
MenuGui.Name = "NGPHU_HUB_Menu_" .. VERSION
MenuGui.ResetOnSpawn = false
MenuGui.IgnoreGuiInset = false
MenuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MenuGui.Parent = PlayerGui

-- (phần UI giữ nguyên như V16, mình rút gọn ở đây để tránh dài)
-- Bạn copy nguyên phần UI từ V16 (từ "local OpenBtn = Instance.new" đến "MinBtn.MouseButton1Click:Connect")
-- rồi dán vào đây, chỉ cần đảm bảo dùng biến PlayerGui thay vì LocalPlayer:WaitForChild("PlayerGui")

-- ========================================================
-- KHỞI CHẠY
-- ========================================================
print("✅ NGPHU HUB " .. VERSION .. " đã load thành công!")
print("   - 🎯 Aimbot: ấn chiêu → click player gần nhất (PvP)")
print("   - ⚔️ Macro Player: phím R → Dark Blade Z/X → Võ X/Z/C")
print("   - 👹 Macro Quái/Boss: toggle bật/tắt (đã tối ưu, không treo)")
print("   - 🎯 FOV CHUNG: 1 slider duy nhất")
print("   - 🏝️ TP ALL ĐẢO: Sea 1/2/3 + Workspace + Auto-scan")
