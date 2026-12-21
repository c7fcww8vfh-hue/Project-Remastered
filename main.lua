--[[
    ========================================================
    🛠️ NGPHU HUB V19 - CLEAN (NO MACRO, NO PC LOCK)
    ========================================================
    - Taskbar ngang thu gọn / pop-up
    - ESP full map (không cần trong vòng FOV)
    - Aim + Camera Lock mượt, tự click target
    - Teleport 14 đảo Sea 1 + Sea 2/3
    - Không còn Macro, không còn PC Lock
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

local VERSION = "V19"
local CFG_FILE = "NGPHU_HUB_V19.cfg"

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

    ESPOnlyInFOV    = false,     -- 🔥 ESP full map không phụ thuộc FOV
    LevelFilter     = false,
    MinLevel        = 1,
    MaxLevel        = 9999,

    SilentAimEnabled = true,
    ClickOnSkill     = true,     -- 🔥 Tự click khi dùng chiêu
    ClickCooldown    = 0.06,
    AimbotFOV        = 360,
    AimbotPriority   = "screen", -- "screen" (gần tâm) hoặc "distance"

    CameraLockEnabled = true,
    CameraSmooth      = 10,
    RequirePvP        = true,
    AimLockDuration   = 0.35,

    ESP_BoxScale   = 0.5,
    ESP_LiftScale  = 0.75,
    ESP_DistanceShrink = true,
    ESP_DistanceRef    = 300,
    Camera_AimHeightRatio = 0.7,

    NoCooldownEnabled = false,

    TaskbarMinimized = false,

    ColorBox      = Color3.fromRGB(255, 60, 60),
    ColorAlly     = Color3.fromRGB(70, 255, 160),
    ColorSkeleton = Color3.fromRGB(255, 255, 255),
    ColorLine     = Color3.fromRGB(255, 255, 0),
    ColorText     = Color3.fromRGB(255, 255, 255),
    ColorFOV      = Color3.fromRGB(255, 60, 60),
    ColorPvP      = Color3.fromRGB(255, 180, 0),
    ColorNoPvP    = Color3.fromRGB(120, 120, 120),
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
-- ISLAND DATA (14 SEA 1 + SEA 2/3)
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
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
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

local function updateFOVCircle()
    if not Camera then return end
    if not Config.ShowFOVCircle then
        fovCircle.Visible = false
        return
    end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    local minDim = math.min(vp.X, vp.Y)
    local radius = (Config.AimbotFOV / 360) * (minDim * 0.75)
    fovCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
    fovCircle.Visible = true
end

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

local function computeLevel(player)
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

local function getLevel(player)
    local now = os.clock()
    local c = levelCache[player]
    if c and (now - c.time) < 1.0 then return c.value end
    local v = computeLevel(player)
    levelCache[player] = { value = v, time = now }
    return v
end

local PVP_ATTR_NAMES = {
    "PvP","pvp","PVP","InPvP","InPvp","PvPEnabled","pvpEnabled","Pvp",
    "PVPEnabled","PvpEnabled","PVP_ON","pvp_on","PvPMode","pvpMode",
    "pvp_status","PvPStatus","CombatPvP","combatPvp"
}

local function scanPvPValues(root)
    if not root then return nil end
    local ok, result = pcall(function()
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("ValueBase") then
                local n = tostring(d.Name):lower()
                if n:find("pvp") then
                    if d:IsA("BoolValue") then return d.Value
                    elseif d:IsA("StringValue") then
                        local s = tostring(d.Value):lower()
                        if s == "true" or s == "on" or s == "bật" or s == "enabled" or s == "1" then return true end
                        if s == "false" or s == "off" or s == "tắt" or s == "disabled" or s == "0" then return false end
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
    if c and (now - c.time) < 0.4 then return c.value end
    local value = detectPvPDetailed(player)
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
-- ESP BOX CACHE
-- ========================================================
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
            local pos, sz = p.Position, p.Size
            local half = sz / 2
            minV = Vector3.new(math.min(minV.X, pos.X - half.X), math.min(minV.Y, pos.Y - half.Y), math.min(minV.Z, pos.Z - half.Z))
            maxV = Vector3.new(math.max(maxV.X, pos.X + half.X), math.max(maxV.Y, pos.Y + half.Y), math.max(maxV.Z, pos.Z + half.Z))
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

local function getCachedBox(player)
    local c = espBoxCache[player]
    if c and (os.clock() - c.time) < 0.05 then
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

local function getESPCenter(player)
    if not Camera then return nil end
    local minX, minY, maxX, maxY = getCachedBox(player)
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
    local camPos = Camera.CFrame.Position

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
        if visible and Config.LevelFilter then
            if lvl < Config.MinLevel or lvl > Config.MaxLevel then visible = false end
        end
        -- ESP full map: chỉ ẩn nếu bật ESPOnlyInFOV và ngoài FOV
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
                        drawLine(obj.skeleton, Vector2.new(p1.X, p1.Y), Vector2.new(p2.X, p2.Y), Config.ColorSkeleton, 1.5)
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
                    if sp.Z > 0 then
                        -- Không giới hạn FOV khi vẽ snapline nếu ESP full map
                        if not Config.ESPOnlyInFOV or isInFOV(head.Position) then
                            drawLine(obj.lineC, Vector2.new(cx, cy), Vector2.new(sp.X, sp.Y), Config.ColorLine, 1.2)
                        end
                    end
                end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(removeESP)

-- ========================================================
-- AIM + CLICK + CAMERA LOCK
-- ========================================================
local aimLockTarget = nil
local aimLockUntil  = 0
local lastClickTime = 0

local function getCandidateScore(player, aimPt)
    if not Camera then return math.huge end
    local vp = Camera.ViewportSize
    local sp = Camera:WorldToViewportPoint(aimPt)
    local screenDist = math.sqrt((sp.X - vp.X / 2) ^ 2 + (sp.Y - vp.Y / 2) ^ 2)
    local myRoot = getRoot(LocalPlayer)
    local worldDist = myRoot and (aimPt - myRoot.Position).Magnitude or 0
    if Config.AimbotPriority == "distance" then
        return worldDist, screenDist
    end
    -- ưu tiên gần tâm màn hình, sau đó gần nhân vật
    return screenDist, worldDist
end

local function findBestTarget(useFOV)
    if not Camera then return nil end
    local best, bestScore = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getAimPoint(p)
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
                    if not useFOV or isInFOV(aimPt) then
                        local score = getCandidateScore(p, aimPt)
                        if score < bestScore then
                            best, bestScore = p, score
                        end
                    end
                end
            end
        end
    end
    return best
end

local function snapAimToEntity(target, lock)
    if not target or not Camera then return nil end
    local myRoot = getRoot(LocalPlayer)
    local aimPt = getAimPoint(target)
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

local function clickAt(x, y)
    local now = os.clock()
    if (now - lastClickTime) < Config.ClickCooldown then return end
    lastClickTime = now
    if VirtualInputManager then
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
            task.wait(0.03)
            VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
        end)
    end
    pcall(function()
        if mousemoverel then mousemoverel(x, y) end
        if mouse1click then mouse1click() end
    end)
end

local function clickEntity(target)
    if not target or not Camera then return end
    local aimPt = getAimPoint(target)
    if not aimPt then return end
    local sp, on = Camera:WorldToViewportPoint(aimPt)
    if sp.Z > 0 then
        clickAt(sp.X, sp.Y)
    end
end

local function silentAimFire()
    if not Config.SilentAimEnabled then return end
    local target = findBestTarget(true)
    if not target then
        print("[NGPHU HUB] Không có target trong FOV")
        return
    end
    local aimPt = snapAimToEntity(target, true)
    if aimPt then
        if Config.ClickOnSkill then clickEntity(target) end
        print(string.format("[NGPHU HUB ✅ AIM] %s | %s",
            target.Name, isPlayerInPvP(target) and "PVP" or "NoPvP"))
    end
end

RunService.Heartbeat:Connect(function()
    if os.clock() < aimLockUntil and aimLockTarget then
        local char = aimLockTarget.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and (not Config.RequirePvP or isPlayerInPvP(aimLockTarget)) then
            snapAimToEntity(aimLockTarget, false)
        else
            aimLockTarget = nil
        end
    end
end)

-- Camera Lock mượt theo dt
RunService.RenderStepped:Connect(function(dt)
    if not Config.CameraLockEnabled then return end
    if not Camera or not LocalPlayer.Character then return end
    local target = findBestTarget(true)
    if not target then return end
    local aimPt = getESPCameraAimPoint(target) or getAimPoint(target)
    if not aimPt then return end
    local camPos = Camera.CFrame.Position
    local goal = CFrame.lookAt(camPos, aimPt)
    local alpha = math.clamp(dt * Config.CameraSmooth, 0, 1)
    Camera.CFrame = Camera.CFrame:Lerp(goal, alpha)
end)

-- Hook __namecall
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
                    if method == "Activate" or lower == "comme_" or lower == "commf_"
                    or lower:find("skill") or lower:find("attack") or lower:find("weapon") or lower:find("fruit") then
                        silentAimFire()
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end)
end)

-- Input + Tool hooks
local MenuGui
local function isPointInOurGui(x, y)
    if not MenuGui then return false end
    local ok, objs = pcall(function() return UserInputService:GetGuiObjectsAtPosition(x, y) end)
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
                local target = findBestTarget(true)
                if target then snapAimToEntity(target, true) end
            end
        end
    end
    if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Z
    or input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.C
    or input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.F then
        if Config.SilentAimEnabled then silentAimFire() end
    end
end)

local function hookToolAim(tool)
    if not tool:IsA("Tool") then return end
    if not tool:GetAttribute("NGPHU_AimTool") then
        tool:SetAttribute("NGPHU_AimTool", true)
        tool.Activated:Connect(function()
            if Config.SilentAimEnabled then silentAimFire() end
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
            if Config.SilentAimEnabled then silentAimFire() end
        end)
        d.Activated:Connect(function()
            if Config.SilentAimEnabled then silentAimFire() end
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
-- NO COOLDOWN
-- ========================================================
local noCooldownConns = {}
local function clearNoCooldown()
    for _, conn in ipairs(noCooldownConns) do pcall(function() conn:Disconnect() end) end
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
            if cd and cd:IsA("NumberValue") then pcall(function() cd.Value = 0 end) end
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
                        if cd and cd:IsA("NumberValue") then pcall(function() cd.Value = 0 end) end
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

local function invokeSea(remoteName)
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if commF then commF:InvokeServer(remoteName)
        else ReplicatedStorage.Remotes.CommF_:InvokeServer(remoteName) end
    end)
end

-- ========================================================
-- UI: MENU + TASKBAR + TELEPORT
-- ========================================================
local PCWindow, TPMenu, Taskbar, MiniBtn, buildTPList, refreshTaskbar, FOVSlider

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

local function buildFullUI()
    MenuGui = Instance.new("ScreenGui")
    MenuGui.Name = "NGPHU_HUB_" .. VERSION
    MenuGui.ResetOnSpawn = false
    MenuGui.IgnoreGuiInset = true
    MenuGui.DisplayOrder = 2147483647
    MenuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    MenuGui.Parent = PlayerGui

    -- ===== CỬA SỔ MENU PC =====
    PCWindow = Instance.new("Frame")
    PCWindow.Name = "PCWindow"
    PCWindow.Size = UDim2.new(0, 600, 0, 360)
    PCWindow.Position = UDim2.new(0.5, -300, 0.5, -180)
    PCWindow.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    PCWindow.BorderSizePixel = 0
    PCWindow.Visible = false
    PCWindow.Active = true
    PCWindow.Parent = MenuGui
    Instance.new("UICorner", PCWindow).CornerRadius = UDim.new(0, 10)
    local pcStroke = Instance.new("UIStroke", PCWindow)
    pcStroke.Color = Color3.fromRGB(0, 140, 255)
    pcStroke.Thickness = 1.5

    local PCHeader = Instance.new("Frame")
    PCHeader.Size = UDim2.new(1, 0, 0, 36)
    PCHeader.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
    PCHeader.BorderSizePixel = 0
    PCHeader.Active = true
    PCHeader.Parent = PCWindow
    Instance.new("UICorner", PCHeader).CornerRadius = UDim.new(0, 10)

    local PCTitle = Instance.new("TextLabel")
    PCTitle.Size = UDim2.new(1, -80, 1, 0)
    PCTitle.Position = UDim2.new(0, 12, 0, 0)
    PCTitle.BackgroundTransparency = 1
    PCTitle.Text = "NGPHU HUB " .. VERSION
    PCTitle.TextColor3 = Color3.fromRGB(0, 170, 255)
    PCTitle.TextSize = 14
    PCTitle.Font = Enum.Font.GothamBold
    PCTitle.TextXAlignment = Enum.TextXAlignment.Left
    PCTitle.Parent = PCHeader

    local PCMin = Instance.new("TextButton")
    PCMin.Size = UDim2.new(0, 28, 0, 28)
    PCMin.Position = UDim2.new(1, -68, 0, 4)
    PCMin.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
    PCMin.Text = "—"
    PCMin.TextColor3 = Color3.fromRGB(255, 255, 255)
    PCMin.TextSize = 18
    PCMin.Font = Enum.Font.GothamBold
    PCMin.AutoButtonColor = false
    PCMin.Parent = PCHeader
    Instance.new("UICorner", PCMin).CornerRadius = UDim.new(0, 6)

    local PCClose = Instance.new("TextButton")
    PCClose.Size = UDim2.new(0, 28, 0, 28)
    PCClose.Position = UDim2.new(1, -34, 0, 4)
    PCClose.BackgroundColor3 = Color3.fromRGB(190, 50, 50)
    PCClose.Text = "×"
    PCClose.TextColor3 = Color3.fromRGB(255, 255, 255)
    PCClose.TextSize = 18
    PCClose.Font = Enum.Font.GothamBold
    PCClose.AutoButtonColor = false
    PCClose.Parent = PCHeader
    Instance.new("UICorner", PCClose).CornerRadius = UDim.new(0, 6)

    PCMin.MouseButton1Click:Connect(function()
        PCWindow.Visible = false
        if refreshTaskbar then refreshTaskbar() end
    end)
    PCClose.MouseButton1Click:Connect(function()
        PCWindow.Visible = false
        if refreshTaskbar then refreshTaskbar() end
    end)

    local LeftCol = Instance.new("ScrollingFrame")
    LeftCol.Size = UDim2.new(0.5, -8, 1, -44)
    LeftCol.Position = UDim2.new(0, 6, 0, 40)
    LeftCol.BackgroundTransparency = 1
    LeftCol.BorderSizePixel = 0
    LeftCol.ScrollBarThickness = 4
    LeftCol.ScrollBarImageColor3 = Color3.fromRGB(0, 170, 255)
    LeftCol.CanvasSize = UDim2.new(0, 0, 0, 0)
    LeftCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
    LeftCol.Parent = PCWindow

    local L1 = Instance.new("UIListLayout")
    L1.Padding = UDim.new(0, 5)
    L1.SortOrder = Enum.SortOrder.LayoutOrder
    L1.Parent = LeftCol

    local RightCol = Instance.new("ScrollingFrame")
    RightCol.Size = UDim2.new(0.5, -8, 1, -44)
    RightCol.Position = UDim2.new(0.5, 2, 0, 40)
    RightCol.BackgroundTransparency = 1
    RightCol.BorderSizePixel = 0
    RightCol.ScrollBarThickness = 4
    RightCol.ScrollBarImageColor3 = Color3.fromRGB(0, 170, 255)
    RightCol.CanvasSize = UDim2.new(0, 0, 0, 0)
    RightCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
    RightCol.Parent = PCWindow

    local L2 = Instance.new("UIListLayout")
    L2.Padding = UDim.new(0, 5)
    L2.SortOrder = Enum.SortOrder.LayoutOrder
    L2.Parent = RightCol

    local function addToggle(parent, label, state, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -6, 0, 32)
        b.BackgroundColor3 = state and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(50, 50, 65)
        b.Text = label .. (state and " : BẬT" or " : TẮT")
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextSize = 12
        b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        b.Parent = parent
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        local s = state
        b.MouseButton1Click:Connect(function()
            s = not s
            b.Text = label .. (s and " : BẬT" or " : TẮT")
            b.BackgroundColor3 = s and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(50, 50, 65)
            if cb then cb(s) end
            saveConfig()
            if refreshTaskbar then refreshTaskbar() end
        end)
    end

    local function addButton(parent, label, color, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -6, 0, 32)
        b.BackgroundColor3 = color
        b.Text = label
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextSize = 12
        b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        b.Parent = parent
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(cb)
    end

    local function addSlider(parent, label, minV, maxV, defV, cb)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -6, 0, 44)
        row.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
        row.BorderSizePixel = 0
        row.Parent = parent
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -12, 0, 16)
        lbl.Position = UDim2.new(0, 6, 0, 2)
        lbl.BackgroundTransparency = 1
        lbl.Text = label .. ": " .. tostring(defV)
        lbl.TextColor3 = Color3.fromRGB(255, 220, 120)
        lbl.TextSize = 11
        lbl.Font = Enum.Font.GothamBold
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -12, 0, 10)
        bar.Position = UDim2.new(0, 6, 0, 26)
        bar.BackgroundColor3 = Color3.fromRGB(55, 55, 80)
        bar.BorderSizePixel = 0
        bar.Parent = row
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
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
            row = row,
            setValue = function(v)
                v = math.clamp(math.floor(v), minV, maxV)
                val = v
                refresh()
                if cb then cb(val) end
            end
        }
    end

    -- Cột trái
    addToggle(LeftCol, "📦 ESP Full Map", Config.ESPEnabled, function(v) Config.ESPEnabled = v end)
    addToggle(LeftCol, "🧊 Box ESP", Config.BoxEnabled, function(v) Config.BoxEnabled = v end)
    addToggle(LeftCol, "🦴 Skeleton", Config.SkeletonEnabled, function(v) Config.SkeletonEnabled = v end)
    addToggle(LeftCol, "📏 Snapline", Config.LineEnabled, function(v) Config.LineEnabled = v end)
    addToggle(LeftCol, "👁️ ESP chỉ trong FOV", Config.ESPOnlyInFOV, function(v) Config.ESPOnlyInFOV = v end)
    addToggle(LeftCol, "⭕ FOV Circle", Config.ShowFOVCircle, function(v)
        Config.ShowFOVCircle = v
        updateFOVCircle()
    end)
    addToggle(LeftCol, "🎯 Silent Aim", Config.SilentAimEnabled, function(v) Config.SilentAimEnabled = v end)
    addToggle(LeftCol, "🖱️ Click khi dùng chiêu", Config.ClickOnSkill, function(v) Config.ClickOnSkill = v end)
    addToggle(LeftCol, "🛡️ Yêu cầu PvP", Config.RequirePvP, function(v) Config.RequirePvP = v end)
    addToggle(LeftCol, "📷 Camera Lock", Config.CameraLockEnabled, function(v) Config.CameraLockEnabled = v end)

    FOVSlider = addSlider(LeftCol, "🎯 Vòng FOV", 10, 360, Config.AimbotFOV, function(v)
        Config.AimbotFOV = v
        updateFOVCircle()
    end)

    local fovBtns = Instance.new("Frame")
    fovBtns.Size = UDim2.new(1, -6, 0, 30)
    fovBtns.BackgroundTransparency = 1
    fovBtns.Parent = LeftCol

    local btnMinus = Instance.new("TextButton")
    btnMinus.Size = UDim2.new(0.5, -3, 1, 0)
    btnMinus.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
    btnMinus.Text = "-10°"
    btnMinus.TextColor3 = Color3.fromRGB(255, 255, 255)
    btnMinus.TextSize = 12
    btnMinus.Font = Enum.Font.GothamBold
    btnMinus.AutoButtonColor = false
    btnMinus.Parent = fovBtns
    Instance.new("UICorner", btnMinus).CornerRadius = UDim.new(0, 6)

    local btnPlus = Instance.new("TextButton")
    btnPlus.Size = UDim2.new(0.5, -3, 1, 0)
    btnPlus.Position = UDim2.new(0.5, 3, 0, 0)
    btnPlus.BackgroundColor3 = Color3.fromRGB(0, 150, 90)
    btnPlus.Text = "+10°"
    btnPlus.TextColor3 = Color3.fromRGB(255, 255, 255)
    btnPlus.TextSize = 12
    btnPlus.Font = Enum.Font.GothamBold
    btnPlus.AutoButtonColor = false
    btnPlus.Parent = fovBtns
    Instance.new("UICorner", btnPlus).CornerRadius = UDim.new(0, 6)

    btnMinus.MouseButton1Click:Connect(function()
        if FOVSlider then FOVSlider.setValue(Config.AimbotFOV - 10) end
    end)
    btnPlus.MouseButton1Click:Connect(function()
        if FOVSlider then FOVSlider.setValue(Config.AimbotFOV + 10) end
    end)

    -- Cột phải
    addToggle(RightCol, "⚡ No Cooldown", Config.NoCooldownEnabled, function(v)
        Config.NoCooldownEnabled = v
        if v then hookAllTools() else clearNoCooldown() end
    end)
    addButton(RightCol, "⚡ BẮN SILENT AIM + CLICK", Color3.fromRGB(255, 140, 0), function()
        silentAimFire()
    end)
    addButton(RightCol, "🏝️ TELEPORT ALL ĐẢO", Color3.fromRGB(70, 120, 200), function()
        if TPMenu then
            TPMenu.Visible = not TPMenu.Visible
            if TPMenu.Visible and buildTPList then buildTPList() end
            if refreshTaskbar then refreshTaskbar() end
        end
    end)
    addButton(RightCol, "💾 LƯU CONFIG", Color3.fromRGB(0, 130, 170), function()
        saveConfig()
        print("[NGPHU HUB] Đã lưu config")
    end)
    addButton(RightCol, "❌ ĐÓNG MENU", Color3.fromRGB(180, 50, 50), function()
        PCWindow.Visible = false
        if refreshTaskbar then refreshTaskbar() end
    end)

    makeDrag(PCHeader, PCWindow)

    -- ===== TELEPORT MENU =====
    TPMenu = Instance.new("Frame")
    TPMenu.Name = "TPMenu"
    TPMenu.Size = UDim2.new(0, 270, 0, 470)
    TPMenu.Position = UDim2.new(0.5, 310, 0.5, -235)
    TPMenu.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    TPMenu.BorderSizePixel = 0
    TPMenu.Visible = false
    TPMenu.Active = true
    TPMenu.Parent = MenuGui
    Instance.new("UICorner", TPMenu).CornerRadius = UDim.new(0, 10)
    local tpStroke = Instance.new("UIStroke", TPMenu)
    tpStroke.Color = Color3.fromRGB(70, 120, 200)
    tpStroke.Thickness = 1.5

    local TPHeader = Instance.new("Frame")
    TPHeader.Size = UDim2.new(1, 0, 0, 36)
    TPHeader.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
    TPHeader.BorderSizePixel = 0
    TPHeader.Active = true
    TPHeader.Parent = TPMenu
    Instance.new("UICorner", TPHeader).CornerRadius = UDim.new(0, 10)

    local TPTitle = Instance.new("TextLabel")
    TPTitle.Size = UDim2.new(1, -44, 1, 0)
    TPTitle.Position = UDim2.new(0, 10, 0, 0)
    TPTitle.BackgroundTransparency = 1
    TPTitle.Text = "🏝️ TELEPORT ALL ĐẢO"
    TPTitle.TextColor3 = Color3.fromRGB(70, 160, 255)
    TPTitle.TextSize = 12
    TPTitle.Font = Enum.Font.GothamBold
    TPTitle.TextXAlignment = Enum.TextXAlignment.Left
    TPTitle.Parent = TPHeader

    local TPCloseBtn = Instance.new("TextButton")
    TPCloseBtn.Size = UDim2.new(0, 28, 0, 28)
    TPCloseBtn.Position = UDim2.new(1, -34, 0, 4)
    TPCloseBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 50)
    TPCloseBtn.Text = "×"
    TPCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    TPCloseBtn.TextSize = 18
    TPCloseBtn.Font = Enum.Font.GothamBold
    TPCloseBtn.AutoButtonColor = false
    TPCloseBtn.Active = true
    TPCloseBtn.ZIndex = 20
    TPCloseBtn.Parent = TPHeader
    Instance.new("UICorner", TPCloseBtn).CornerRadius = UDim.new(0, 6)

    local TPScroll = Instance.new("ScrollingFrame")
    TPScroll.Size = UDim2.new(1, -8, 1, -44)
    TPScroll.Position = UDim2.new(0, 4, 0, 40)
    TPScroll.BackgroundTransparency = 1
    TPScroll.BorderSizePixel = 0
    TPScroll.ScrollBarThickness = 4
    TPScroll.ScrollBarImageColor3 = Color3.fromRGB(70, 160, 255)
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

    local function addSectionLabel(text, color)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -8, 0, 20)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.TextColor3 = color or Color3.fromRGB(255, 200, 80)
        lbl.TextSize = 10
        lbl.Font = Enum.Font.GothamBold
        lbl.Parent = TPScroll
    end

    buildTPList = function()
        for _, c in ipairs(TPScroll:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
        end
        addSectionLabel("── SEA REMOTES ──", Color3.fromRGB(120, 255, 180))
        for label, remote in pairs(SeaRemotes) do
            addTPItem(label, Color3.fromRGB(0, 130, 170), function() invokeSea(remote) end)
        end
        addSectionLabel("── SEA 1 (14 ĐẢO) ──", Color3.fromRGB(255, 200, 80))
        local sea1Names = {}
        for name, _ in pairs(Sea1Islands) do table.insert(sea1Names, name) end
        table.sort(sea1Names)
        for _, name in ipairs(sea1Names) do
            local cf = Sea1Islands[name]
            addTPItem("🏝️ " .. name, Color3.fromRGB(45, 45, 60), function()
                teleportCF(cf)
                print("[NGPHU HUB TP] -> " .. name)
            end)
        end
        addSectionLabel("── SEA 2 ──", Color3.fromRGB(255, 200, 80))
        local sea2Names = {}
        for name, _ in pairs(Sea2Islands) do table.insert(sea2Names, name) end
        table.sort(sea2Names)
        for _, name in ipairs(sea2Names) do
            local cf = Sea2Islands[name]
            addTPItem("🏝️ " .. name, Color3.fromRGB(45, 45, 60), function() teleportCF(cf) end)
        end
        addSectionLabel("── SEA 3 ──", Color3.fromRGB(255, 200, 80))
        local sea3Names = {}
        for name, _ in pairs(Sea3Islands) do table.insert(sea3Names, name) end
        table.sort(sea3Names)
        for _, name in ipairs(sea3Names) do
            local cf = Sea3Islands[name]
            addTPItem("🏝️ " .. name, Color3.fromRGB(45, 45, 60), function() teleportCF(cf) end)
        end
        addSectionLabel("── ĐÓNG MENU ──", Color3.fromRGB(255, 100, 100))
        addTPItem("❌ ĐÓNG MENU TELEPORT", Color3.fromRGB(180, 50, 50), function()
            TPMenu.Visible = false
            if refreshTaskbar then refreshTaskbar() end
        end)
    end

    TPCloseBtn.MouseButton1Click:Connect(function()
        TPMenu.Visible = false
        if refreshTaskbar then refreshTaskbar() end
    end)
    makeDrag(TPHeader, TPMenu)

    -- ===== TASKBAR NGANG + POP-UP =====
    Taskbar = Instance.new("Frame")
    Taskbar.Name = "Taskbar"
    Taskbar.Size = UDim2.new(0, 360, 0, 52)
    Taskbar.Position = UDim2.new(0, 10, 1, -62)
    Taskbar.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    Taskbar.BorderSizePixel = 0
    Taskbar.Active = true
    Taskbar.ZIndex = 30
    Taskbar.Parent = MenuGui
    Instance.new("UICorner", Taskbar).CornerRadius = UDim.new(0, 10)
    local tbStroke = Instance.new("UIStroke", Taskbar)
    tbStroke.Color = Color3.fromRGB(0, 140, 255)
    tbStroke.Thickness = 1.2

    local DragHandle = Instance.new("TextButton")
    DragHandle.Size = UDim2.new(0, 32, 0, 44)
    DragHandle.Position = UDim2.new(0, 4, 0, 4)
    DragHandle.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
    DragHandle.Text = "≡"
    DragHandle.TextColor3 = Color3.fromRGB(200, 200, 220)
    DragHandle.TextSize = 20
    DragHandle.Font = Enum.Font.GothamBold
    DragHandle.AutoButtonColor = false
    DragHandle.Active = true
    DragHandle.Parent = Taskbar
    Instance.new("UICorner", DragHandle).CornerRadius = UDim.new(0, 6)

    local MinTask = Instance.new("TextButton")
    MinTask.Size = UDim2.new(0, 32, 0, 44)
    MinTask.Position = UDim2.new(0, 40, 0, 4)
    MinTask.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
    MinTask.Text = "–"
    MinTask.TextColor3 = Color3.fromRGB(255, 255, 255)
    MinTask.TextSize = 20
    MinTask.Font = Enum.Font.GothamBold
    MinTask.AutoButtonColor = false
    MinTask.Active = true
    MinTask.Parent = Taskbar
    Instance.new("UICorner", MinTask).CornerRadius = UDim.new(0, 6)

    local BtnN = Instance.new("TextButton")
    BtnN.Size = UDim2.new(0, 44, 0, 44)
    BtnN.Position = UDim2.new(0, 76, 0, 4)
    BtnN.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    BtnN.Text = "N"
    BtnN.TextColor3 = Color3.fromRGB(255, 60, 60)
    BtnN.TextSize = 22
    BtnN.Font = Enum.Font.GothamBlack
    BtnN.AutoButtonColor = false
    BtnN.Parent = Taskbar
    Instance.new("UICorner", BtnN).CornerRadius = UDim.new(0, 8)

    local BtnESP = Instance.new("TextButton")
    BtnESP.Size = UDim2.new(0, 44, 0, 44)
    BtnESP.Position = UDim2.new(0, 124, 0, 4)
    BtnESP.BackgroundColor3 = Color3.fromRGB(0, 150, 90)
    BtnESP.Text = "ESP"
    BtnESP.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnESP.TextSize = 11
    BtnESP.Font = Enum.Font.GothamBold
    BtnESP.AutoButtonColor = false
    BtnESP.Parent = Taskbar
    Instance.new("UICorner", BtnESP).CornerRadius = UDim.new(0, 8)

    local BtnAIM = Instance.new("TextButton")
    BtnAIM.Size = UDim2.new(0, 44, 0, 44)
    BtnAIM.Position = UDim2.new(0, 172, 0, 4)
    BtnAIM.BackgroundColor3 = Color3.fromRGB(0, 150, 90)
    BtnAIM.Text = "AIM"
    BtnAIM.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnAIM.TextSize = 11
    BtnAIM.Font = Enum.Font.GothamBold
    BtnAIM.AutoButtonColor = false
    BtnAIM.Parent = Taskbar
    Instance.new("UICorner", BtnAIM).CornerRadius = UDim.new(0, 8)

    local BtnTP = Instance.new("TextButton")
    BtnTP.Size = UDim2.new(0, 44, 0, 44)
    BtnTP.Position = UDim2.new(0, 220, 0, 4)
    BtnTP.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    BtnTP.Text = "TP"
    BtnTP.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnTP.TextSize = 12
    BtnTP.Font = Enum.Font.GothamBold
    BtnTP.AutoButtonColor = false
    BtnTP.Parent = Taskbar
    Instance.new("UICorner", BtnTP).CornerRadius = UDim.new(0, 8)

    local BtnCam = Instance.new("TextButton")
    BtnCam.Size = UDim2.new(0, 44, 0, 44)
    BtnCam.Position = UDim2.new(0, 268, 0, 4)
    BtnCam.BackgroundColor3 = Color3.fromRGB(0, 150, 90)
    BtnCam.Text = "📷"
    BtnCam.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnCam.TextSize = 16
    BtnCam.Font = Enum.Font.GothamBold
    BtnCam.AutoButtonColor = false
    BtnCam.Parent = Taskbar
    Instance.new("UICorner", BtnCam).CornerRadius = UDim.new(0, 8)

    local BtnFOV = Instance.new("TextButton")
    BtnFOV.Size = UDim2.new(0, 44, 0, 44)
    BtnFOV.Position = UDim2.new(0, 316, 0, 4)
    BtnFOV.BackgroundColor3 = Color3.fromRGB(0, 150, 90)
    BtnFOV.Text = "⭕"
    BtnFOV.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnFOV.TextSize = 18
    BtnFOV.Font = Enum.Font.GothamBold
    BtnFOV.AutoButtonColor = false
    BtnFOV.Parent = Taskbar
    Instance.new("UICorner", BtnFOV).CornerRadius = UDim.new(0, 8)

    -- Nút mini khi thu gọn taskbar
    MiniBtn = Instance.new("TextButton")
    MiniBtn.Size = UDim2.new(0, 54, 0, 54)
    MiniBtn.Position = UDim2.new(0, 10, 1, -64)
    MiniBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    MiniBtn.Text = "N"
    MiniBtn.TextColor3 = Color3.fromRGB(255, 60, 60)
    MiniBtn.TextSize = 26
    MiniBtn.Font = Enum.Font.GothamBlack
    MiniBtn.AutoButtonColor = false
    MiniBtn.Visible = false
    MiniBtn.ZIndex = 30
    MiniBtn.Parent = MenuGui
    Instance.new("UICorner", MiniBtn).CornerRadius = UDim.new(1, 0)
    local miniStroke = Instance.new("UIStroke", MiniBtn)
    miniStroke.Color = Color3.fromRGB(0, 140, 255)
    miniStroke.Thickness = 2

    refreshTaskbar = function()
        BtnN.BackgroundColor3 = (PCWindow and PCWindow.Visible) and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(30, 30, 40)
        BtnESP.BackgroundColor3 = Config.ESPEnabled and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(60, 60, 70)
        BtnAIM.BackgroundColor3 = Config.SilentAimEnabled and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(60, 60, 70)
        BtnTP.BackgroundColor3 = (TPMenu and TPMenu.Visible) and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(60, 60, 70)
        BtnCam.BackgroundColor3 = Config.CameraLockEnabled and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(60, 60, 70)
        BtnFOV.BackgroundColor3 = Config.ShowFOVCircle and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(60, 60, 70)

        Taskbar.Visible = not Config.TaskbarMinimized
        MiniBtn.Visible = Config.TaskbarMinimized
    end

    MinTask.MouseButton1Click:Connect(function()
        Config.TaskbarMinimized = true
        saveConfig()
        refreshTaskbar()
    end)

    MiniBtn.MouseButton1Click:Connect(function()
        Config.TaskbarMinimized = false
        saveConfig()
        refreshTaskbar()
    end)

    BtnN.MouseButton1Click:Connect(function()
        PCWindow.Visible = not PCWindow.Visible
        if PCWindow.Visible and FOVSlider then
            FOVSlider.setValue(Config.AimbotFOV)
        end
        refreshTaskbar()
    end)

    BtnESP.MouseButton1Click:Connect(function()
        Config.ESPEnabled = not Config.ESPEnabled
        saveConfig()
        refreshTaskbar()
    end)

    BtnAIM.MouseButton1Click:Connect(function()
        Config.SilentAimEnabled = not Config.SilentAimEnabled
        saveConfig()
        refreshTaskbar()
    end)

    BtnTP.MouseButton1Click:Connect(function()
        if TPMenu then
            TPMenu.Visible = not TPMenu.Visible
            if TPMenu.Visible and buildTPList then buildTPList() end
            refreshTaskbar()
        end
    end)

    BtnCam.MouseButton1Click:Connect(function()
        Config.CameraLockEnabled = not Config.CameraLockEnabled
        saveConfig()
        refreshTaskbar()
    end)

    BtnFOV.MouseButton1Click:Connect(function()
        Config.ShowFOVCircle = not Config.ShowFOVCircle
        updateFOVCircle()
        saveConfig()
        refreshTaskbar()
    end)

    makeDrag(DragHandle, Taskbar)
    makeDrag(MiniBtn, MiniBtn)

    refreshTaskbar()

    task.delay(0.8, function()
        pcall(function()
            PCWindow.Visible = true
            buildTPList()
            refreshTaskbar()
        end)
    end)
end

pcall(buildFullUI)
updateFOVCircle()
hookGuiButtons()

print("✅ NGPHU HUB " .. VERSION .. " đã load!")
print("   - Taskbar có nút – để thu gọn thành nút N nổi")
print("   - Đã bỏ hoàn toàn Macro + PC Lock")
print("   - ESP chạy toàn map, chỉ Aim lọc FOV nếu FOV < 360")
print("   - Aim + Click + Camera Lock đã cải tiến")
