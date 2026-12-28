--[[
    ========================================================
    🛠️ NGPHU HUB V32.1 - AUTO QUEST + FLY FARM + CANDY FARM + FULL BLOX FRUITS
    ========================================================
    - FIX TRIỆT ĐỂ Auto Farm Max Level (Nhận Quest -> Tự Bay -> Đánh -> Xong Quest -> Nhận Tiếp):
        + Fix kẹt isDialogueOpen() sau khi nhận quest (không còn khóa vòng farm/đánh)
        + Tự đóng bảng thoại còn sót khi đã nhận quest thành công
        + Fix getActiveQuestInfo() không còn bỏ sót dòng chữ chứa Exp/Reward/Beli/$
        + Hỗ trợ tên quái số nhiều/số ít (Bandits/Bandit, Snowmen/Snowman...) + VI/EN/PT
        + Nhớ quest gần nhất & tự fallback nếu text quest đổi format
        + Quét quái mở rộng (Enemies, Mobs, Entities, Map recursive, bỏ qua NPC/Player)
        + Tự bay sang đảo chứa quái nếu chưa thấy quái trong map / chờ respawn
        + Tắt bấm phím E khi đánh thường (tránh tương tác nhầm NPC Quest)
    - Di chuyển mượt kiểu Hub nổi tiếng: Tween Fly (tốc độ chỉnh được) / Instant TP + NoClip + Chống rơi
    - Gom Quái (Bring Mob) + Chọn vị trí farm (Above / Behind / Below)
    - Fast Attack + Auto Skill (Z/X/C/V) + Auto Farm Gần Nhất (Nearest Mob)
    - TRẢ LẠI TAB RIÊNG "🍬 Farm Candy" với đầy đủ tùy chọn (Min/Max Lv, bỏ Boss, gom quái, đảo tự động, Magic Elf)
    - Tính năng Blox Fruits đầy đủ: Auto Ken, Auto Grab Fruit, Random Fruit (Gacha), Auto Store Fruit,
      Chest ESP, Quest NPC ESP, Walk On Water, WalkSpeed/JumpPower/Infinite Jump,
      Auto Stats (kèm số điểm/lần + Gun), Redeem Codes, FPS Boost, Rejoin, Server Hop, Anti-AFK (Idled)
    - ESP Trái Ác Quỷ: KHÔNG BOX, chỉ Tên + Khoảng cách (m)
    - UI Live Status + Refresh đồng bộ khi Load Config
    ========================================================
]]

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService        = game:GetService("GuiService")
local _V = {} -- V32.0 namespace (keeps top-level locals well under Luau 200 limit)
_V.TweenService      = game:GetService("TweenService")
_V.Lighting          = game:GetService("Lighting")
_V.HttpService       = game:GetService("HttpService")

local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)
_V.VirtualUser = nil
pcall(function() _V.VirtualUser = game:GetService("VirtualUser") end)
_V.TeleportService = nil
pcall(function() _V.TeleportService = game:GetService("TeleportService") end)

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

local VERSION = "V32.1"
local CFG_FILE = "NGPHU_HUB_V32.cfg"

-- [V32.1] P1: chống load 2 lần trong cùng session (trước đây dán 2 lần -> 2 GUI,
-- 2 bộ vòng lặp 0.12s, 2 ESP, 2 lần tween -> giật gấp đôi)
if getgenv then
    if getgenv().NGPHU_HUB_LOADED then
        print("[NGPHU] Hub da chay trong session nay, bo qua load lan 2.")
        return
    end
    getgenv().NGPHU_HUB_LOADED = true
end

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
    ShowHealth      = true,
    ShowName        = true,
    ShowDistance    = true,
    ShowPvPTag      = true,

    -- FRUIT / CHEST / NPC ESP
    FruitESPEnabled    = true,
    FruitShowName      = true,
    FruitShowDistance  = true,
    FruitNotifier      = true,
    AutoGrabFruit      = false,
    AutoStoreFruit     = false,
    ChestESPEnabled    = false,
    QuestNPCESP        = false,
    MobESPEnabled      = false,   -- [V32.1] P8

    ShowFOVCircle      = false,
    AimbotFOV          = 120,
    CameraLockEnabled  = false,
    CameraSmooth       = 0.35,
    CameraReleaseDelay = 0.5,
    CameraLockRange    = 800,
    RequirePvP         = false,
    AimOnlyInFOV       = false,
    AimMode            = "Off",   -- [V32.1.1] "Off" | "180" | "360"
    AimRangeStuds      = 500,     -- [V32.1.1] tam aim cho 180/360
    SkillAimEnabled    = false,   -- [V32.1.1] xoay nguoi truoc khi bam Z/X/C/V/M1
    ESPOnlyInFOV       = false,

    SilentAimEnabled      = false,
    AimLockDuration       = 0.35,
    Camera_AimHeightRatio = 0.7,

    -- FARM & QUEST
    AutoFarmMaxLv        = false,
    AutoSkipSpecialQuest = true,
    AutoFarmNearest      = false,
    AutoFarmCandy        = false,
    CandyMinLevel        = 5,
    CandyMaxLevel        = 150,
    CandySkipBoss        = true,
    CandyRoamIslands     = true,
    AutoCandyShop        = false,

    -- MOVEMENT & COMBAT (Blox Fruits style)
    TravelMode        = "Tween", -- "Tween" | "Instant"
    TweenSpeed        = 280,
    FarmPosition      = "Above", -- "Above" | "Behind" | "Below"
    BringMob          = true,
    BringMobRange     = 250,
    FastAttack        = true,
    AttackDelay       = 0.08,
    UseEKeyAttack     = false,
    AutoSkillZ        = false,
    AutoSkillX        = false,
    AutoSkillC        = false,
    AutoSkillV        = false,

    AutoEquipWeapon   = true,
    WeaponType        = "Sword",
    M1Reach           = 10.0,
    HoverOffset       = 10.0,

    -- CHARACTER & UTILITIES
    NoClip            = false,
    WalkOnWater       = false,
    InfiniteJump      = false,
    WalkSpeedEnabled  = false,
    WalkSpeed         = 50,
    JumpPowerEnabled  = false,
    JumpPower         = 80,

    AutoBuso          = true,
    AutoKen           = false,
    AutoRemoteChest   = false,
    AutoChest         = false,
    AutoBoss          = false,

    AutoStatsEnabled  = false,
    StatAmount        = 1,
    StatMelee         = true,
    StatSword         = true,
    StatDefense       = true,
    StatGun           = false,
    StatFruit         = false,

    AntiAFK           = true,
    AutoHitboxFarm    = true,
    HitboxExpandSize  = 14,
    AutoLoadConfig    = false,

    ESP_BoxScale   = 1.0,
    ESP_LiftScale  = 0.0,
    ESP_TextSize   = 13,
    ESPStep        = 2,     -- [V32.1.1] ESP cap nhat moi N frame (2 = nua tai nguyen)
    TPInstantDist  = 220,   -- [V32.1.1] xa hon N stud -> TP thang, khong tween

    ColorBox      = Color3.fromRGB(255, 60, 60),
    ColorAlly     = Color3.fromRGB(70, 255, 160),
    ColorSkeleton = Color3.fromRGB(255, 255, 255),
    ColorLine     = Color3.fromRGB(255, 255, 0),
    ColorText     = Color3.fromRGB(255, 255, 255),
    ColorLevel    = Color3.fromRGB(255, 220, 120),
    ColorFOV      = Color3.fromRGB(255, 60, 60),
    ColorPvP      = Color3.fromRGB(255, 180, 0),
    ColorNoPvP    = Color3.fromRGB(140, 140, 140),
    ColorFruit    = Color3.fromRGB(255, 180, 0),
    ColorFruitTxt = Color3.fromRGB(255, 220, 120),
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

-- ========================================================
-- ENEMY ALIASES (VIỆT ↔ ANH ↔ PORTUGUÊS)
-- ========================================================
local ENEMY_ALIASES = {
    ["Khỉ"] = "Monkey", ["Khi"] = "Monkey", ["Con khỉ"] = "Monkey", ["Monkey"] = "Monkey", ["Monkeys"] = "Monkey", ["Macaco"] = "Monkey", ["Macacos"] = "Monkey",
    ["Khỉ đột"] = "Gorilla", ["Khi dot"] = "Gorilla", ["Gorilla"] = "Gorilla", ["Gorillas"] = "Gorilla", ["Gorila"] = "Gorilla", ["Gorilas"] = "Gorilla",
    ["Vua Gorilla"] = "The Gorilla King", ["Vua khi dot"] = "The Gorilla King", ["The Gorilla King"] = "The Gorilla King", ["Gorilla King"] = "The Gorilla King", ["Rei Gorila"] = "The Gorilla King",
    ["Cướp"] = "Bandit", ["Cuop"] = "Bandit", ["Tên cướp"] = "Bandit", ["Bandit"] = "Bandit", ["Bandits"] = "Bandit", ["Bandido"] = "Bandit", ["Bandidos"] = "Bandit",
    ["Cướp biển"] = "Pirate", ["Cuop bien"] = "Pirate", ["Hải tặc"] = "Pirate", ["Pirate"] = "Pirate", ["Pirates"] = "Pirate", ["Pirata"] = "Pirate", ["Piratas"] = "Pirate",
    ["Cướp sa mạc"] = "Desert Bandit", ["Desert Bandit"] = "Desert Bandit", ["Desert Bandits"] = "Desert Bandit", ["Bandido do Deserto"] = "Desert Bandit",
    ["Sĩ quan sa mạc"] = "Desert Officer", ["Desert Officer"] = "Desert Officer", ["Desert Officers"] = "Desert Officer", ["Oficial do Deserto"] = "Desert Officer",
    ["Cướp tuyết"] = "Snow Bandit", ["Snow Bandit"] = "Snow Bandit", ["Snow Bandits"] = "Snow Bandit", ["Bandido da Neve"] = "Snow Bandit",
    ["Người tuyết"] = "Snowman", ["Snowman"] = "Snowman", ["Snowmen"] = "Snowman", ["Boneco de Neve"] = "Snowman",
    ["Yeti"] = "Yeti",
    ["Hạ sĩ quan"] = "Chief Petty Officer", ["Chief Petty Officer"] = "Chief Petty Officer", ["Chief Petty Officers"] = "Chief Petty Officer",
    ["Phó đô đốc"] = "Vice Admiral", ["Vice Admiral"] = "Vice Admiral",
    ["Cướp trời"] = "Sky Bandit", ["Sky Bandit"] = "Sky Bandit", ["Sky Bandits"] = "Sky Bandit", ["Bandido do Ceu"] = "Sky Bandit",
    ["Chúa tể bóng tối"] = "Dark Master", ["Dark Master"] = "Dark Master", ["Dark Masters"] = "Dark Master",
    ["Đấu sĩ"] = "Gladiator", ["Gladiator"] = "Gladiator", ["Gladiators"] = "Gladiator", ["Gladiador"] = "Gladiator",
    ["Chiến binh Toga"] = "Toga Warrior", ["Toga Warrior"] = "Toga Warrior", ["Toga Warriors"] = "Toga Warrior",
    ["Lính quân đội"] = "Military Soldier", ["Military Soldier"] = "Military Soldier", ["Military Soldiers"] = "Military Soldier",
    ["Gián điệp quân đội"] = "Military Spy", ["Military Spy"] = "Military Spy", ["Military Spies"] = "Military Spy",
    ["Đô đốc Magma"] = "Magma Admiral", ["Magma Admiral"] = "Magma Admiral",
    ["Chiến binh người cá"] = "Fishman Warrior", ["Fishman Warrior"] = "Fishman Warrior", ["Fishman Warriors"] = "Fishman Warrior",
    ["Lính người cá"] = "Fishman Commando", ["Fishman Commando"] = "Fishman Commando", ["Fishman Commandos"] = "Fishman Commando",
    ["Lãnh chúa người cá"] = "Fishman Lord", ["Fishman Lord"] = "Fishman Lord",
    ["Vệ binh của Chúa"] = "God's Guard", ["God's Guard"] = "God's Guard", ["Gods Guard"] = "God's Guard", ["God's Guards"] = "God's Guard",
    ["Shanda"] = "Shanda", ["Shandas"] = "Shanda",
    ["Đội hoàng gia"] = "Royal Squad", ["Royal Squad"] = "Royal Squad", ["Royal Squads"] = "Royal Squad",
    ["Lính hoàng gia"] = "Royal Soldier", ["Royal Soldier"] = "Royal Soldier", ["Royal Soldiers"] = "Royal Soldier",
    ["Wysper"] = "Wysper",
    ["Thần Sấm"] = "Thunder God", ["Thunder God"] = "Thunder God",
    ["Hải tặc Galley"] = "Galley Pirate", ["Galley Pirate"] = "Galley Pirate", ["Galley Pirates"] = "Galley Pirate",
    ["Thuyền trưởng Galley"] = "Galley Captain", ["Galley Captain"] = "Galley Captain", ["Galley Captains"] = "Galley Captain",
    ["Cyborg"] = "Cyborg",
    ["Prisoner"] = "Prisoner", ["Prisoners"] = "Prisoner", ["Tù nhân"] = "Prisoner",
    ["Warden"] = "Warden", ["Chief Warden"] = "Chief Warden",
    ["Tù nhân nguy hiểm"] = "Dangerous Prisoner", ["Dangerous Prisoner"] = "Dangerous Prisoner", ["Dangerous Prisoners"] = "Dangerous Prisoner",
    ["Bobby"] = "Bobby", ["Mob Leader"] = "Mob Leader",
    ["The Saw"] = "The Saw", ["Brute"] = "Brute", ["Brutes"] = "Brute",
    ["Candy Pirate"] = "Candy Pirate", ["Candy Rebel"] = "Candy Rebel", ["Snow Demon"] = "Snow Demon",
}

-- ========================================================
-- ISLAND DATA
-- ========================================================
local Islands = {
    { name = "Windmill",   pos = Vector3.new(1068.1, 34.5, 1442.7),   minLv = 1,   maxLv = 10,  questEnemy = "Bandit",              questId = "BanditQuest1",   questNum = 1, enemies = {"Bandit"} },
    { name = "Jungle",     pos = Vector3.new(-1368.7, 62.2, -56.9),   minLv = 10,  maxLv = 40,  questEnemy = "Monkey",              questId = "MonkeyQuest",    questNum = 1, enemies = {"Monkey", "Gorilla", "The Gorilla King"} },
    { name = "Pirate",     pos = Vector3.new(-1087.8, 44.6, 4148.4),  minLv = 40,  maxLv = 60,  questEnemy = "Pirate",              questId = "PirateQuest",    questNum = 1, enemies = {"Pirate", "Brute", "Bobby"} },
    { name = "Desert",     pos = Vector3.new(1216.3, 32.1, 4366.7),   minLv = 60,  maxLv = 90,  questEnemy = "Desert Bandit",       questId = "DesertQuest",    questNum = 1, enemies = {"Desert Bandit", "Desert Officer"} },
    { name = "Ice",        pos = Vector3.new(1254.0, 7.1, -1464.8),   minLv = 90,  maxLv = 120, questEnemy = "Snow Bandit",         questId = "SnowQuest",      questNum = 1, enemies = {"Snow Bandit", "Snowman", "Yeti"} },
    { name = "MarineBase", pos = Vector3.new(-4934.1, 165.4, 4324.1), minLv = 120, maxLv = 150, questEnemy = "Chief Petty Officer", questId = "MarineQuest2",   questNum = 1, enemies = {"Chief Petty Officer", "Vice Admiral"} },
    { name = "Sky",        pos = Vector3.new(-5017.7, 357.8, -2391.3),minLv = 150, maxLv = 190, questEnemy = "Sky Bandit",          questId = "SkyQuest",       questNum = 1, enemies = {"Sky Bandit", "Dark Master"} },
    { name = "Colosseum",  pos = Vector3.new(-1650.8, 56.7, -3169.9), minLv = 190, maxLv = 250, questEnemy = "Toga Warrior",        questId = "ColosseumQuest", questNum = 1, enemies = {"Toga Warrior", "Gladiator", "Prisoner", "Dangerous Prisoner"} },
    { name = "Magma",      pos = Vector3.new(-5563.2, 118.4, 8656.6), minLv = 250, maxLv = 350, questEnemy = "Military Soldier",    questId = "MagmaQuest",     questNum = 1, enemies = {"Military Soldier", "Military Spy", "Magma Admiral"} },
    { name = "Fishmen",    pos = Vector3.new(61376.1, 143.5, 1415.8), minLv = 350, maxLv = 450, questEnemy = "Fishman Warrior",     questId = "FishmanQuest",   questNum = 1, enemies = {"Fishman Warrior", "Fishman Commando", "Fishman Lord"} },
    { name = "SkyArea1",   pos = Vector3.new(-4662.9, 907.1, -1777.5),minLv = 450, maxLv = 575, questEnemy = "God's Guard",         questId = "SkyQuest",       questNum = 2, enemies = {"God's Guard"} },
    { name = "SkyArea2",   pos = Vector3.new(-7822.0, 5645.8, -1457.7),minLv = 575,maxLv = 700, questEnemy = "Shanda",              questId = "SkyQuest",       questNum = 3, enemies = {"Shanda", "Royal Squad", "Royal Soldier", "Wysper", "Thunder God"} },
    { name = "Fountain",   pos = Vector3.new(5713.7, 281.5, 4392.4),  minLv = 700, maxLv = 750, questEnemy = "Galley Pirate",       questId = "FountainQuest",  questNum = 1, enemies = {"Galley Pirate", "Galley Captain", "Cyborg"} },

    -- ===== [V32.1] P9: SEA 3 (Lv 750+) - KHUNG CHỜ TOẠ ĐỘ =====
    -- placeholder = true -> getIslandForLevel() bỏ qua, hub tự fallback Fountain,
    -- KHÔNG bay sai chỗ khi pos còn Vector3.new(0,0,0).
    -- Đứng tại mỗi đảo trong game rồi chạy snippet capture (xem cuối file) để lấy pos
    -- thật, điền pos + minLv/maxLv/questEnemy/questId thật, rồi xoá placeholder = true.
    { name = "PortTown",       pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
    { name = "Hydra",          pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
    { name = "GreatTree",      pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
    { name = "CastleOnTheSea", pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
    { name = "HauntedCastle",  pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
    { name = "SeaOfTreats",    pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
    { name = "TikiOutpost",    pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
    { name = "FloatingTurtle", pos = Vector3.new(0, 0, 0), minLv = 0, maxLv = 0, questEnemy = "", questId = "", questNum = 1, enemies = {}, placeholder = true },
}

local KHO_DO_POS = Vector3.new(-673.2, 6.4, 1606.6)

local QUEST_GIVERS = {
    ["Windmill"]   = { npc = "bandit quest giver",    enemy = "Bandit" },
    ["Jungle"]     = { npc = "adventurer",            enemy = "Monkey" },
    ["Pirate"]     = { npc = "pirate adventurer",     enemy = "Pirate" },
    ["Desert"]     = { npc = "desert adventurer",     enemy = "Desert Bandit" },
    ["Ice"]        = { npc = "villager",              enemy = "Snow Bandit" },
    ["MarineBase"] = { npc = "marine",                enemy = "Chief Petty Officer" },
    ["Sky"]        = { npc = "sky adventurer",        enemy = "Sky Bandit" },
    ["Colosseum"]  = { npc = "colosseum quest giver", enemy = "Toga Warrior" },
    ["Magma"]      = { npc = "the mayor",             enemy = "Military Soldier" },
    ["Fishmen"]    = { npc = "king neptune",          enemy = "Fishman Warrior" },
    ["SkyArea1"]   = { npc = "sky quest giver",       enemy = "God's Guard" },
    ["SkyArea2"]   = { npc = "sky quest giver 2",     enemy = "Shanda" },
    ["Fountain"]   = { npc = "freezeburg quest giver",enemy = "Galley Pirate" },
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

-- ========================================================
-- FRUIT FILTER (V31.7: CHỈ ĐỒ VẬT CÓ CHỮ "FRUIT" DƯỚI ĐẤT)
-- ========================================================
local FRUIT_EXCLUDE = {
    "spawn", "dealer", "shop", "cousin", "seller", "vendor",
    "store", "blox", "sign", "label", "gui", "billboard",
    "npc", "enemy", "boss", "quest", "portal", "chest",
    "dark blade", "santa hat", "sword", "gun", "accessory",
}

local function isGroundFruitObject(obj)
    if not obj or not obj.Parent then return false end
    if not (obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart")) then
        return false
    end

    local nameLower = string.lower(tostring(obj.Name))
    -- Bắt buộc phải có chữ "fruit"
    if not nameLower:find("fruit", 1, true) then return false end

    -- Loại trừ các tên không phải trái dưới đất
    for _, ex in ipairs(FRUIT_EXCLUDE) do
        if nameLower:find(ex, 1, true) then return false end
    end

    -- Không có Humanoid (loại boss/NPC)
    if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
        return false
    end

    -- Không nằm trong Character / Backpack
    local p = obj
    while p and p ~= Workspace do
        if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then
            return false
        end
        if p.Name == "Backpack" then return false end
        p = p.Parent
    end

    -- Không nằm trong NPCs / Enemies
    p = obj.Parent
    while p and p ~= Workspace do
        local pn = string.lower(p.Name)
        if pn == "npcs" or pn == "enemies" or pn == "characters" then
            return false
        end
        p = p.Parent
    end

    return true
end

local function getFruitPosition(obj)
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") or obj:IsA("Tool") then
        local hp = obj:FindFirstChild("Handle") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
        if hp then return hp.Position end
    end
    return nil
end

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

local FruitESPContainer = Instance.new("Frame")
FruitESPContainer.Size = UDim2.new(1, 0, 1, 0)
FruitESPContainer.BackgroundTransparency = 1
FruitESPContainer.ZIndex = 2
FruitESPContainer.Parent = OverlayGui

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

local function estimateNPCLevel(model)
    local lvl = getNPCLevel(model)
    if lvl then return lvl end
    local pos = getNPCPos(model)
    if not pos then return nil end
    local bestIsland, bestDist = nil, math.huge
    for _, isl in ipairs(Islands) do
        if isl.minLv <= 100 then
            local d = (pos - isl.pos).Magnitude
            if d < bestDist and d < 500 then
                bestIsland, bestDist = isl, d
            end
        end
    end
    if bestIsland then
        return math.floor((bestIsland.minLv + math.min(bestIsland.maxLv, 100)) / 2)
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

-- ========================================================
-- FRUIT SCAN & VISUAL (V31.7: KHÔNG BOX, CHỈ TÊN + DIST)
-- ========================================================
local fruitCache = {}
local fruitVisuals = {}

local function scanFruitsForce()
    local list = {}
    local seen = {}
    local ok = pcall(function()
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if isGroundFruitObject(obj) then
                -- Tránh trùng nếu BasePart nằm trong Tool/Model đã lấy
                local parentIsFruit = false
                local p = obj.Parent
                while p and p ~= Workspace do
                    if isGroundFruitObject(p) then
                        parentIsFruit = true
                        break
                    end
                    p = p.Parent
                end
                if not parentIsFruit and not seen[obj] then
                    local pos = getFruitPosition(obj)
                    if pos then
                        seen[obj] = true
                        table.insert(list, { obj = obj, pos = pos, name = obj.Name })
                    end
                end
            end
        end
    end)
    if ok then return list end
    return fruitCache
end

local function createFruitVisual()
    -- V31.7: KHÔNG BOX, chỉ Text Tên + Khoảng cách
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.ZIndex = 7
    holder.Size = UDim2.new(0, 120, 0, 30)
    holder.Parent = FruitESPContainer

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.new(1, 0, 0, 14)
    nameLbl.Position = UDim2.new(0, 0, 0, 0)
    nameLbl.TextColor3 = Config.ColorFruitTxt
    nameLbl.TextSize = 13
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextStrokeTransparency = 0.25
    nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Center
    nameLbl.ZIndex = 8
    nameLbl.Parent = holder

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Size = UDim2.new(1, 0, 0, 13)
    distLbl.Position = UDim2.new(0, 0, 0, 15)
    distLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    distLbl.TextSize = 11
    distLbl.Font = Enum.Font.GothamBold
    distLbl.TextStrokeTransparency = 0.25
    distLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    distLbl.TextXAlignment = Enum.TextXAlignment.Center
    distLbl.ZIndex = 8
    distLbl.Parent = holder

    return { holder = holder, nameLbl = nameLbl, distLbl = distLbl }
end

local function destroyFruitVisual(vis)
    if vis and vis.holder then
        pcall(function() vis.holder:Destroy() end)
    end
end

task.spawn(function()
    while true do
        task.wait(0.8)
        if not Config.FruitESPEnabled then
            fruitCache = {}
            continue
        end
        local ok, res = pcall(scanFruitsForce)
        if ok and res then
            fruitCache = res
        end
    end
end)

-- ========================================================
-- TELEPORT + TWEEN FLY + NOCLIP + HOVER LOCK (V32.0)
-- ========================================================
local isAcceptingQuest = false
local isDialogueOpen = function() return false end
_V.hasActiveQuestFlag = false
_V.farmStatusText = "Đang chờ..."
_V.activeQuestDisplayText = "Chưa có quest"

local hoverLockActive = false
local hoverLockTarget = nil
local hoverLockPos = nil
local hoverLastTP = 0
local HOVER_TP_INTERVAL = 0.08

_V.currentTween = nil
_V.currentTweenTarget = nil
_V.isFlying = false
_V.bodyVel = nil

function _V.stopTween()
    if _V.currentTween then
        pcall(function() _V.currentTween:Cancel() end)
        _V.currentTween = nil
    end
    _V.currentTweenTarget = nil
    _V.isFlying = false
end

function _V.ensureBodyVelocity(root)
    if not root or not root.Parent then return nil end
    if _V.bodyVel and _V.bodyVel.Parent == root then
        return _V.bodyVel
    end
    if _V.bodyVel then
        pcall(function() _V.bodyVel:Destroy() end)
        _V.bodyVel = nil
    end
    local existing = root:FindFirstChild("NGPHU_BV")
    if existing then existing:Destroy() end
    local ok, bv = pcall(function()
        local b = Instance.new("BodyVelocity")
        b.Name = "NGPHU_BV"
        b.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        b.Velocity = Vector3.zero
        b.Parent = root
        return b
    end)
    if ok then
        _V.bodyVel = bv
        return bv
    end
    return nil
end

function _V.clearBodyVelocity()
    if _V.bodyVel then
        pcall(function() _V.bodyVel:Destroy() end)
        _V.bodyVel = nil
    end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then
        local existing = root:FindFirstChild("NGPHU_BV")
        if existing then pcall(function() existing:Destroy() end) end
    end
end

function _V.getFarmOffsetVector(targetModel)
    local offset = Config.HoverOffset or 10
    local mode = Config.FarmPosition or "Above"
    local npcPos = targetModel and getNPCPos(targetModel) or nil
    if not npcPos then
        return Vector3.new(0, offset, 0)
    end
    if mode == "Below" then
        return Vector3.new(0, -math.max(offset, 6), 0)
    elseif mode == "Behind" then
        local hrp = targetModel:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then
            return (-hrp.CFrame.LookVector * math.max(offset, 6)) + Vector3.new(0, 2, 0)
        end
        return Vector3.new(0, 2, offset)
    end
    -- Above (tính theo chiều cao Head so với HRP để luôn ở trên đầu quái)
    local head = targetModel:FindFirstChild("Head")
    local hrp = targetModel:FindFirstChild("HumanoidRootPart")
    local height = offset
    if head and hrp and head:IsA("BasePart") and hrp:IsA("BasePart") then
        height = math.abs(head.Position.Y - hrp.Position.Y) + offset
    end
    return Vector3.new(0, height, 0)
end

function _V.getHoverCFrame(targetModel)
    local npcPos = getNPCPos(targetModel)
    if not npcPos then return nil end
    local pos = npcPos + _V.getFarmOffsetVector(targetModel)
    local mode = Config.FarmPosition or "Above"
    if mode == "Above" then
        return CFrame.new(pos) * CFrame.Angles(math.rad(-90), 0, 0)
    elseif mode == "Below" then
        return CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0)
    end
    return CFrame.lookAt(pos, npcPos)
end

-- [V32.1.1] P12: TP that su. Truoc day chi ghi CFrame 1 lan roi de vat ly/anti-fall
-- keo nguoc lai, hover-lock cung ghi de CFrame -> "bam TP khong di chuyen".
local TP_REASSERT_FRAMES = 3

local function teleportToPosition(pos)
    _V.stopTween()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum  = char:FindFirstChildOfClass("Humanoid")
    if not root then return end
    pcall(function() _V.clearBodyVelocity() end)
    -- nha hover-lock de no khong ghi de CFrame ve vi tri quai
    hoverLockActive = false
    hoverLockTarget = nil
    hoverLockPos = nil
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    pcall(function() root.Velocity = Vector3.zero end)
    root.CFrame = CFrame.new(pos)
    if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
    -- ghi lai CFrame vai frame de thang luc vat ly keo lai
    local n = 0
    local conn
    conn = RunService.Heartbeat:Connect(function()
        local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not r or n >= TP_REASSERT_FRAMES then
            if conn then conn:Disconnect() end
            return
        end
        n = n + 1
        pcall(function() r.AssemblyLinearVelocity = Vector3.zero end)
        r.CFrame = CFrame.new(pos)
    end)
    return true
end

function _V.travelToPosition(pos, forceInstant)
    local char = LocalPlayer.Character
    if not char then return false end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local dist = (pos - root.Position).Magnitude

    -- [V32.1.1] P12: xa hon TPInstantDist thi TP thang. Truoc day moi khoang cach deu
    -- tao tween 10-45s, vat ly keo nguoc -> cam giac "teleport hong".
    if forceInstant or Config.TravelMode == "Instant" or dist <= 30
        or dist > (Config.TPInstantDist or 220) then
        teleportToPosition(pos)
        return true
    end

    -- Nếu đang tween đúng gần điểm đích rồi thì không tạo tween mới (tránh giật)
    if _V.isFlying and _V.currentTweenTarget and (_V.currentTweenTarget - pos).Magnitude < 18 then
        return true
    end

    _V.stopTween()
    _V.ensureBodyVelocity(root)
    local speed = math.max(Config.TweenSpeed or 280, 60)
    local duration = math.clamp(dist / speed, 0.08, 45)
    local goalCF = CFrame.new(pos)
    _V.currentTweenTarget = pos
    _V.isFlying = true

    local ok, tw = pcall(function()
        local t = _V.TweenService:Create(
            root,
            TweenInfo.new(duration, Enum.EasingStyle.Linear),
            { CFrame = goalCF }
        )
        t:Play()
        return t
    end)
    if ok and tw then
        _V.currentTween = tw
        tw.Completed:Connect(function()
            if _V.currentTween == tw then
                _V.currentTween = nil
                _V.currentTweenTarget = nil
                _V.isFlying = false
            end
        end)
        return true
    else
        teleportToPosition(pos)
        return true
    end
end

function _V.waitTravelToPosition(pos, timeout, stopDist)
    stopDist = stopDist or 12
    local t0 = os.clock()
    local maxWait = timeout or 20
    _V.travelToPosition(pos, false)
    while os.clock() - t0 < maxWait do
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then break end
        if (pos - root.Position).Magnitude <= stopDist then
            _V.stopTween()
            teleportToPosition(pos)
            return true
        end
        if not _V.isFlying then
            _V.travelToPosition(pos, false)
        end
        task.wait(0.08)
    end
    _V.stopTween()
    local root = getRoot(LocalPlayer)
    if root and (pos - root.Position).Magnitude > stopDist then
        teleportToPosition(pos)
    end
    return true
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
    if not _V.isFlying then
        _V.clearBodyVelocity()
    end
end

-- Auto NoClip khi đang bay / farm / Auto Boss / Auto Chest / bật NoClip
-- [V32.1] P2: cache BasePart cua nhan vat. Truoc day moi frame vat ly deu
-- goi char:GetDescendants() (co the hang tram Instance/frame) -> tut FPS khi farm.
local noClipParts = {}
local function refreshNoClipCache(char)
    noClipParts = {}
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            table.insert(noClipParts, p)
        end
    end
end
LocalPlayer.CharacterAdded:Connect(refreshNoClipCache)
if LocalPlayer.Character then refreshNoClipCache(LocalPlayer.Character) end

RunService.Stepped:Connect(function()
    local needNoClip = Config.NoClip or _V.isFlying or hoverLockActive
        or Config.AutoFarmMaxLv or Config.AutoFarmCandy or Config.AutoFarmNearest
        or Config.AutoBoss or Config.AutoChest or Config.AutoGrabFruit
    if not needNoClip then return end
    for i = 1, #noClipParts do
        local p = noClipParts[i]
        if p.Parent and p.CanCollide then
            p.CanCollide = false
        end
    end
end)

-- Hover lock loop thống nhất (không còn đánh nhau với farm loop / Tween Fly)
task.spawn(function()
    while true do
        task.wait(0.05)
        if not hoverLockActive or isAcceptingQuest then continue end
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
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then continue end

        local hoverCF = _V.getHoverCFrame(hoverLockTarget)
        if not hoverCF then continue end
        local dist = (hoverCF.Position - root.Position).Magnitude

        if dist > 45 and Config.TravelMode == "Tween" then
            _V.travelToPosition(hoverCF.Position, false)
            continue
        end

        if _V.currentTween then _V.stopTween() end   -- [V32.1.1] P15: chi stop khi dang tween
        _V.ensureBodyVelocity(root)
        local now = os.clock()
        if now - hoverLastTP >= HOVER_TP_INTERVAL then
            hoverLastTP = now
            hoverLockPos = hoverCF.Position
            pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
            pcall(function() root.Velocity = Vector3.zero end)
            root.CFrame = hoverCF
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
    if n:find("gun") or n:find("flintlock") or n:find("slingshot")
    or n:find("musket") or n:find("cannon") or n:find("rifle")
    or n:find("bazooka") or n:find("bizarre") or n:find("kabucha")
    or n:find("acidum") or n:find("serpent") or n:find("soul guitar") then
        return "Gun"
    end
    if n:find("sword") or n:find("kiếm") or n:find("blade")
    or n:find("cutlass") or n:find("saber") or n:find("katana")
    or n:find("bisento") or n:find("trident") or n:find("staff")
    or n:find("scythe") or n:find("axe") or n:find("hammer")
    or n:find("dark blade") or n:find("pole") or n:find("relic")
    or n:find("soul cane") or n:find("yoru") or n:find("rengoku")
    or n:find("shisui") or n:find("saddi") or n:find("wando")
    or n:find("ttk") or n:find("cdk") or n:find("tushita")
    or n:find("yama") or n:find("shark") or n:find("wardens") then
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
    or n:find("buddha") or n:find("venom") or n:find("dough")
    or n:find("shadow") or n:find("leopard") or n:find("kitsune")
    or n:find("control") or n:find("spirit") or n:find("mammoth")
    or n:find("portal") or n:find("diamond") or n:find("love")
    or n:find("spider") or n:find("barrier") or n:find("spin") then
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
    if not tool then
        -- Fallback sang bất kỳ vũ khí Melee/Sword nào nếu không có đúng loại
        tool = getWeaponOfType("Melee") or getWeaponOfType("Sword")
        if not tool then return false end
    end
    local ok = pcall(function() tool.Parent = char end)
    if ok then return true end
    pcall(function() hum:EquipTool(tool) end)
    return true
end

-- ========================================================
-- ATTACK V32.0 (FIX KHÔNG SPAM PHÍM E VÀO NPC QUEST)
-- ========================================================
local function clickAttackSafe()
    if not VirtualInputManager then return end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(2, vp.Y - 2, 0, true, game, 0)
        VirtualInputManager:SendMouseButtonEvent(2, vp.Y - 2, 0, false, game, 0)
    end)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(1, vp.Y + 10, 0, true, game, 0)
        VirtualInputManager:SendMouseButtonEvent(1, vp.Y + 10, 0, false, game, 0)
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
    if current then
        pcall(function() current:Activate() end)
    end
    clickAttackSafe()
    fireM1Remotes()
    -- CHỈ nhấn phím E nếu người dùng chủ động bật UseEKeyAttack (tránh tương tác nhầm NPC Quest)
    if Config.UseEKeyAttack then
        pressAttackKey()
    end
end

_V.lastSkillCast = 0
function _V.castAutoSkills()
    if not (Config.AutoSkillZ or Config.AutoSkillX or Config.AutoSkillC or Config.AutoSkillV) then return end
    if not VirtualInputManager then return end
    local now = os.clock()
    if now - _V.lastSkillCast < 0.75 then return end
    _V.lastSkillCast = now
    -- [V32.1.1] P10: Skill Aim - xoay nguoi vao player muc tieu truoc khi bam chieu
    if Config.SkillAimEnabled and _V.snapAimNearest then
        local okAim = pcall(_V.snapAimNearest, true)
        if okAim then task.wait(0.05) end
    end
    local keys = {}
    if Config.AutoSkillZ then table.insert(keys, Enum.KeyCode.Z) end
    if Config.AutoSkillX then table.insert(keys, Enum.KeyCode.X) end
    if Config.AutoSkillC then table.insert(keys, Enum.KeyCode.C) end
    if Config.AutoSkillV then table.insert(keys, Enum.KeyCode.V) end
    for _, kc in ipairs(keys) do
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, kc, false, game)
            task.wait(0.04)
            VirtualInputManager:SendKeyEvent(false, kc, false, game)
        end)
    end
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
-- AUTO BUSO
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

_V.lastKenTime = 0
function _V.autoKenTick()
    if not Config.AutoKen then return end
    local now = os.clock()
    if now - _V.lastKenTime < 2.0 then return end
    _V.lastKenTime = now
    pcall(function()
        local commE = getRemote("CommE")
        if commE then commE:FireServer("Ken", true) end
    end)
    pcall(function()
        local commF = getRemote("CommF_")
        if commF then commF:InvokeServer("KenTalk", "Buy") end
    end)
end

function _V.randomFruitGacha()
    local ok = false
    pcall(function()
        local commF = getRemote("CommF_")
        if commF then
            commF:InvokeServer("Cousin", "Buy")
            ok = true
        end
    end)
    pcall(function()
        local commF2 = getRemote("CommF__")
        if commF2 then
            commF2:InvokeServer("Cousin", "Buy")
            ok = true
        end
    end)
    print(ok and "[Fruit] Đã gửi yêu cầu Random Fruit (Gacha)!" or "[Fruit] Không tìm thấy remote Cousin/Gacha")
    return ok
end

function _V.storeFruitsInInventory()
    local count = 0
    local commF = getRemote("CommF_") or getRemote("CommF__")
    for _, tool in ipairs(getAllTools()) do
        local ln = string.lower(tool.Name)
        if ln:find("fruit", 1, true) and not ln:find("permanent", 1, true) then
            local cleanName = tool.Name:gsub("%s*[Ff]ruit%s*", "")
            local hyphenName = cleanName .. "-" .. cleanName
            if commF then
                pcall(function() commF:InvokeServer("StoreFruit", hyphenName, tool) end)
                pcall(function() commF:InvokeServer("StoreFruit", tool.Name, tool) end)
                count = count + 1
            end
        end
    end
    return count
end

function _V.triggerCandyShopNPC()
    local candidates = {}
    local function scanFolder(folder)
        if not folder then return end
        for _, obj in ipairs(folder:GetDescendants()) do
            if obj:IsA("Model") then
                local ln = string.lower(obj.Name)
                if ln:find("magic elf", 1, true) or ln:find("candy", 1, true)
                or ln:find("santa", 1, true) or ln:find("elf", 1, true)
                or ln:find("present", 1, true) or ln:find("noel", 1, true) then
                    table.insert(candidates, obj)
                end
            end
        end
    end
    scanFolder(Workspace:FindFirstChild("NPCs"))
    scanFolder(Workspace:FindFirstChild("Map"))
    if #candidates > 0 then
        local npc = candidates[1]
        local pos = getNPCPos(npc)
        if pos then
            _V.travelToPosition(pos + Vector3.new(0, 3, 0), false)
            task.wait(0.4)
        end
        for _, d in ipairs(npc:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                pcall(function()
                    if fireproximityprompt then fireproximityprompt(d, 0) end
                end)
            elseif d:IsA("ClickDetector") then
                pcall(function()
                    if fireclickdetector then fireclickdetector(d) end
                end)
            end
        end
        print("[Candy] Đã tương tác NPC sự kiện:", npc.Name)
        return true
    end
    pcall(function()
        local commF = getRemote("CommF_")
        if commF then
            commF:InvokeServer("Candies", "Check")
            commF:InvokeServer("Candies", "Buy", "1")
        end
    end)
    print("[Candy] Không thấy Magic Elf gần đây (đã thử remote Candies).")
    return false
end

function _V.redeemAllCodes()
    local codes = {
        "SUB2GAMERROBOT_EXP1", "SUB2GAMERROBOT_RESET1", "KITT_RESET",
        "Sub2CaptainMaui", "SUB2FER999", "Enyu_is_Pro", "Magicbus",
        "JCWK", "Starcodeheo", "Bluxxy", "fudd10_v2", "FUDD10",
        "BIGNEWS", "THEGREATACE", "Sub2OfficialNoobie", "StrawHatMaine",
        "TantaiGaming", "Axiore", "Sub2Daigrock", "Sub2NoobMaster123",
        "Sub2UncleKizaru", "Bignews", "FIGHT4FRUIT", "EARN_FRUITS",
        "ADMIN_TROLL", "CHANDLER", "SECRET_ADMIN", "KITT_GAMING",
    }
    local redeem = getRemote("Redeem")
    local commF = getRemote("CommF_")
    local sent = 0
    -- [V32.1] P5: 28 code x 0.08s bi rate-limit -> phan lon tra "Invalid".
    -- Gion 0.6s + dedupe code trung de Blox Fruits kip xu ly.
    local done = {}
    for _, code in ipairs(codes) do
        local key = string.lower(code)
        if not done[key] then
            done[key] = true
            if redeem then
                pcall(function() redeem:InvokeServer(code) end)
                sent = sent + 1
            elseif commF then
                pcall(function() commF:InvokeServer("Redeem", code) end)
                sent = sent + 1
            end
            task.wait(0.6)
        end
    end
    print(string.format("[Codes] Đã thử nhập %d code Blox Fruits!", sent))
end

_V.fpsBoostApplied = false
_V.fpsBoostBackup = {}
_V.fpsBoostLightingBackup = nil

function _V.applyFPSBoost()
    if _V.fpsBoostApplied then
        print("[FPS] Đã bật FPS Boost trước đó.")
        return
    end
    _V.fpsBoostApplied = true
    _V.fpsBoostBackup = {}
    -- [V32.1] P3: backup truoc khi pha map, de con duong khoi phuc khong can rejoin
    pcall(function()
        _V.fpsBoostLightingBackup = {
            GlobalShadows = _V.Lighting.GlobalShadows,
            FogEnd = _V.Lighting.FogEnd,
        }
        _V.Lighting.GlobalShadows = false
        _V.Lighting.FogEnd = 9e9
        for _, v in ipairs(_V.Lighting:GetDescendants()) do
            if v:IsA("BlurEffect") or v:IsA("SunRaysEffect")
            or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect")
            or v:IsA("DepthOfFieldEffect") then
                table.insert(_V.fpsBoostBackup, { kind = "effect", obj = v, enabled = v.Enabled })
                v.Enabled = false
            end
        end
        for _, v in ipairs(Workspace:GetDescendants()) do
            if v:IsA("BasePart") then
                table.insert(_V.fpsBoostBackup, {
                    kind = "part", obj = v,
                    material = v.Material, reflectance = v.Reflectance, shadow = v.CastShadow,
                })
                v.Material = Enum.Material.SmoothPlastic
                v.Reflectance = 0
                v.CastShadow = false
            elseif v:IsA("Decal") or v:IsA("Texture") then
                table.insert(_V.fpsBoostBackup, { kind = "decal", obj = v, transparency = v.Transparency })
                v.Transparency = 1
            elseif v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Fire") or v:IsA("Smoke") then
                table.insert(_V.fpsBoostBackup, { kind = "effect", obj = v, enabled = v.Enabled })
                v.Enabled = false
            end
        end
        pcall(function()
            local s = settings()
            if s and s.Rendering then s.Rendering.QualityLevel = Enum.QualityLevel.Level01 end
        end)
    end)
    print(string.format("[FPS] ✅ Đã bật FPS Boost / Giảm lag! (%d đối tượng đã backup)", #_V.fpsBoostBackup))
end

function _V.restoreFPSBoost()
    if not _V.fpsBoostApplied then
        print("[FPS] FPS Boost chưa bật, không cần khôi phục.")
        return
    end
    local n = 0
    for _, b in ipairs(_V.fpsBoostBackup or {}) do
        pcall(function()
            if not b.obj or not b.obj.Parent then return end
            if b.kind == "part" then
                b.obj.Material = b.material
                b.obj.Reflectance = b.reflectance
                b.obj.CastShadow = b.shadow
            elseif b.kind == "decal" then
                b.obj.Transparency = b.transparency
            else
                b.obj.Enabled = b.enabled
            end
            n = n + 1
        end)
    end
    pcall(function()
        local bk = _V.fpsBoostLightingBackup
        if bk then
            _V.Lighting.GlobalShadows = bk.GlobalShadows
            _V.Lighting.FogEnd = bk.FogEnd
        end
    end)
    _V.fpsBoostBackup = {}
    _V.fpsBoostLightingBackup = nil
    _V.fpsBoostApplied = false
    print(string.format("[FPS] ♻ Đã khôi phục %d đối tượng về trạng thái gốc.", n))
end

function _V.rejoinServer()
    if not _V.TeleportService then
        print("[Server] TeleportService không khả dụng.")
        return
    end
    pcall(function()
        _V.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
    end)
end

function _V.serverHop()
    if not _V.TeleportService then
        print("[Server] TeleportService không khả dụng.")
        return
    end
    task.spawn(function()
        local ok, err = pcall(function()
            local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
            local body = game:HttpGet(url)
            local data = _V.HttpService:JSONDecode(body)
            if data and data.data then
                -- [V32.1] P6: truoc day random 1 server va loai bo server trong (playing > 0)
                -- -> hay vao server gan full / tranh server trong. Gio cham diem: uu tien
                -- server trong, sau do server con nhieu cho nhat.
                local best, bestScore
                for _, srv in ipairs(data.data) do
                    if srv.id ~= game.JobId
                    and type(srv.playing) == "number" and type(srv.maxPlayers) == "number"
                    and srv.playing < srv.maxPlayers then
                        local free = srv.maxPlayers - srv.playing
                        local score = free * 10 + (srv.playing == 0 and 50 or 0)
                        if not bestScore or score > bestScore then
                            best, bestScore = srv.id, score
                        end
                    end
                end
                if best then
                    print("[Server] Đang chuyển sang server:", best)
                    _V.TeleportService:TeleportToPlaceInstance(game.PlaceId, best, LocalPlayer)
                    return
                end
            end
            _V.TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
        if not ok then
            warn("[Server] Lỗi Server Hop:", err)
        end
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

local function buyStat(statName, amt)
    local amount = math.max(1, math.floor(amt or Config.StatAmount or 1))
    pcall(function()
        local req = getRemote("RequestAddStat")
        if req then req:FireServer(statName, amount) end
    end)
    pcall(function()
        local commF = getRemote("CommF_")
        if commF then commF:InvokeServer("AddPoint", statName, amount) end
    end)
end

local function expandHitbox(model)
    if not model then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    -- [V32.1] P7: truoc day ghi Size lai moi tick 0.12s -> giat + ton network.
    -- Gio chi gian 1 lan / model, respawn model moi thi attribute tu mat.
    if model:GetAttribute("NGPHU_HB") then return end
    model:SetAttribute("NGPHU_HB", true)
    local size = Config.HitboxExpandSize or 14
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
-- ENEMY MODELS CACHE (V32.0: QUÉT MỞ RỘNG + LOẠI PLAYER/NPC SHOP)
-- ========================================================
local enemyModelsCache = nil
local enemyModelsCacheTime = 0

function _V.isPlayerCharacterModel(model)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character == model then return true end
    end
    return false
end

function _V.isFriendlyUtilityNPC(model)
    if not model then return true end
    local n = string.lower(tostring(model.Name))
    if n:find("quest giver", 1, true) or n:find("adventurer", 1, true)
    or n:find("dealer", 1, true) or n:find("shop", 1, true)
    or n:find("storage", 1, true) or n:find("cousin", 1, true)
    or n:find("robotmega", 1, true) or n:find("editor", 1, true)
    or n:find("villager", 1, true) or n:find("the mayor", 1, true)
    or n:find("king neptune", 1, true) or n:find("magic elf", 1, true)
    or n:find("santa", 1, true) or n:find("experienced captain", 1, true)
    or n:find("spawn", 1, true) or n:find("set home", 1, true)
    or n:find("boat", 1, true) or n:find("luxury", 1, true)
    or n:find("blacksmith", 1, true) or n:find("ability teacher", 1, true)
    or n:find("master of", 1, true) or n:find("fruit remover", 1, true)
    or n:find("stat refund", 1, true) or n:find("plokster", 1, true) then
        return true
    end
    return false
end

local function getAllEnemyModels(force)
    local now = os.clock()
    if not force and enemyModelsCache and (now - enemyModelsCacheTime) < 0.4 then
        local valid = {}
        for _, obj in ipairs(enemyModelsCache) do
            if obj and obj.Parent then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    table.insert(valid, obj)
                end
            end
        end
        if #valid > 0 then
            return valid
        end
    end

    local list = {}
    local seen = {}
    local function tryAddModel(obj)
        if not obj or not obj:IsA("Model") or seen[obj] then return end
        if _V.isPlayerCharacterModel(obj) or _V.isFriendlyUtilityNPC(obj) then return end
        local hum = obj:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            seen[obj] = true
            table.insert(list, obj)
        end
    end

    local function addContainer(container)
        if not container then return end
        for _, obj in ipairs(container:GetChildren()) do
            tryAddModel(obj)
        end
    end

    -- Quét tất cả folder chứa quái phổ biến
    for _, folderName in ipairs({"Enemies", "Mobs", "Entities", "EnemiesFolder", "Monsters", "Spawns"}) do
        addContainer(Workspace:FindFirstChild(folderName))
    end

    -- Quét sâu trong Workspace.Map (hỗ trợ cả Map.<Island>.Enemies / Mobs / direct Model)
    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, island in ipairs(mapFolder:GetChildren()) do
            if island:IsA("Model") or island:IsA("Folder") then
                addContainer(island)
                for _, subName in ipairs({"Enemies", "Mobs", "Spawns", "Entities", "Monsters"}) do
                    addContainer(island:FindFirstChild(subName))
                end
            end
        end
    end

    -- Dự phòng cuối cùng: nếu chưa thấy quái nào, kiểm tra trực tiếp trong Workspace
    if #list == 0 then
        addContainer(Workspace)
    end

    enemyModelsCache = list
    enemyModelsCacheTime = now
    return list
end

_V.lastBringTime = 0
function _V.bringMobsNearTarget(targetModel)
    if not Config.BringMob or not targetModel or not targetModel.Parent then return end
    if isBossNPC(targetModel) then return end
    local now = os.clock()
    if now - _V.lastBringTime < 0.35 then return end   -- [V32.1.1] P15: 0.15 -> 0.35
    _V.lastBringTime = now

    local targetPos = getNPCPos(targetModel)
    if not targetPos then return end
    local range = Config.BringMobRange or 250
    local targetName = string.lower(tostring(targetModel.Name))

    pcall(function()
        if sethiddenproperty then
            sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
        end
    end)

    for _, obj in ipairs(getAllEnemyModels()) do
        if obj ~= targetModel and obj.Parent and not isBossNPC(obj) then
            if string.lower(tostring(obj.Name)) == targetName then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and hrp and hrp:IsA("BasePart") then
                    local d = (hrp.Position - targetPos).Magnitude
                    if d <= range and d > 4 then
                        pcall(function()
                            hrp.CFrame = CFrame.new(targetPos)
                            hrp.CanCollide = false
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.Velocity = Vector3.zero
                            hum.WalkSpeed = 0
                            hum.JumpPower = 0
                            local anim = hum:FindFirstChildOfClass("Animator")
                            if anim then anim:Destroy() end
                        end)
                        if Config.AutoHitboxFarm then
                            expandHitbox(obj)
                        end
                    end
                end
            end
        end
    end
end

function _V.findNearestMob(skipBoss)
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local best, bestDist = nil, math.huge
    for _, obj in ipairs(getAllEnemyModels()) do
        if not (skipBoss and isBossNPC(obj)) then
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

local function scanCandyNPCs()
    local minLv = Config.CandyMinLevel or 5
    local maxLv = Config.CandyMaxLevel or 150
    local playerLv = getPlayerLevel(LocalPlayer)
    local results = {}
    local all = getAllEnemyModels()
    local myRoot = getRoot(LocalPlayer)
    local myPos = myRoot and myRoot.Position or Vector3.zero

    for _, obj in ipairs(all) do
        if not (Config.CandySkipBoss and isBossNPC(obj)) then
            local pos = getNPCPos(obj)
            if pos then
                local lvl = estimateNPCLevel(obj)
                if lvl and lvl >= minLv and lvl <= maxLv then
                    local lvlDiff = math.abs(lvl - playerLv)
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

-- ========================================================
-- STRING NORMALIZE + WORD MATCH (VIỆT ↔ ANH ↔ PT)
-- ========================================================
local function normalizeString(s)
    local str = tostring(s or "")
    local map = {
        {"Á","a"},{"À","a"},{"Ả","a"},{"Ã","a"},{"Ạ","a"},{"Ă","a"},{"Ắ","a"},{"Ằ","a"},{"Ẳ","a"},{"Ẵ","a"},{"Ặ","a"},{"Â","a"},{"Ấ","a"},{"Ầ","a"},{"Ẩ","a"},{"Ẫ","a"},{"Ậ","a"},
        {"á","a"},{"à","a"},{"ả","a"},{"ã","a"},{"ạ","a"},{"ă","a"},{"ắ","a"},{"ằ","a"},{"ẳ","a"},{"ẵ","a"},{"ặ","a"},{"â","a"},{"ấ","a"},{"ầ","a"},{"ẩ","a"},{"ẫ","a"},{"ậ","a"},
        {"É","e"},{"È","e"},{"Ẻ","e"},{"Ẽ","e"},{"Ẹ","e"},{"Ê","e"},{"Ế","e"},{"Ề","e"},{"Ể","e"},{"Ễ","e"},{"Ệ","e"},
        {"é","e"},{"è","e"},{"ẻ","e"},{"ẽ","e"},{"ẹ","e"},{"ê","e"},{"ế","e"},{"ề","e"},{"ể","e"},{"ễ","e"},{"ệ","e"},
        {"Í","i"},{"Ì","i"},{"Ỉ","i"},{"Ĩ","i"},{"Ị","i"},
        {"í","i"},{"ì","i"},{"ỉ","i"},{"ĩ","i"},{"ị","i"},
        {"Ó","o"},{"Ò","o"},{"Ỏ","o"},{"Õ","o"},{"Ọ","o"},{"Ô","o"},{"Ố","o"},{"Ồ","o"},{"Ổ","o"},{"Ỗ","o"},{"Ộ","o"},{"Ơ","o"},{"Ớ","o"},{"Ờ","o"},{"Ở","o"},{"Ỡ","o"},{"Ợ","o"},
        {"ó","o"},{"ò","o"},{"ỏ","o"},{"õ","o"},{"ọ","o"},{"ô","o"},{"ố","o"},{"ồ","o"},{"ổ","o"},{"ỗ","o"},{"ộ","o"},{"ơ","o"},{"ớ","o"},{"ờ","o"},{"ở","o"},{"ỡ","o"},{"ợ","o"},
        {"Ú","u"},{"Ù","u"},{"Ủ","u"},{"Ũ","u"},{"Ụ","u"},{"Ư","u"},{"Ứ","u"},{"Ừ","u"},{"Ử","u"},{"Ữ","u"},{"Ự","u"},
        {"ú","u"},{"ù","u"},{"ủ","u"},{"ũ","u"},{"ụ","u"},{"ư","u"},{"ứ","u"},{"ừ","u"},{"ử","u"},{"ữ","u"},{"ự","u"},
        {"Ý","y"},{"Ỳ","y"},{"Ỷ","y"},{"Ỹ","y"},{"Ỵ","y"},
        {"ý","y"},{"ỳ","y"},{"ỷ","y"},{"ỹ","y"},{"ỵ","y"},
        {"Đ","d"},{"đ","d"},
        {"Ç","c"},{"ç","c"},
    }
    for _, pair in ipairs(map) do
        str = str:gsub(pair[1], pair[2])
    end
    str = string.lower(str)
    str = str:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return str
end

local function containsWord(haystack, needle)
    if not haystack or not needle or needle == "" then return false end
    local escaped = needle:gsub("([^%w])", "%%%1")
    local pattern = "%f[%w]" .. escaped .. "%f[%W]"
    local ok, res = pcall(function() return haystack:find(pattern) end)
    return ok and res ~= nil
end

local function isGorillaPhrase(normText)
    if not normText then return false end
    return normText:find("gorilla", 1, true) ~= nil
        or normText:find("gorila", 1, true) ~= nil
        or normText:find("khi dot", 1, true) ~= nil
end

function _V.singularizeEnemyName(norm)
    if not norm or norm == "" then return norm end
    local s = norm
    s = s:gsub("snowmen$", "snowman")
    s = s:gsub("spies$", "spy")
    s = s:gsub("wolves$", "wolf")
    if #s > 4 and s:sub(-1) == "s" and not s:sub(-2):match("ss") then
        s = s:sub(1, -2)
    end
    return s
end

local function getEnemyNameCandidates(enemyName)
    local list = {}
    local seen = {}
    local function push(val)
        local n = normalizeString(val)
        if n ~= "" and not seen[n] then
            seen[n] = true
            table.insert(list, n)
        end
        local sing = _V.singularizeEnemyName(n)
        if sing and sing ~= "" and not seen[sing] then
            seen[sing] = true
            table.insert(list, sing)
        end
    end
    local target = normalizeString(enemyName)
    local targetSing = _V.singularizeEnemyName(target)
    push(target)
    local canonical = targetSing
    for alias, eng in pairs(ENEMY_ALIASES) do
        local na = normalizeString(alias)
        if na == target or _V.singularizeEnemyName(na) == targetSing then
            canonical = _V.singularizeEnemyName(normalizeString(eng))
            push(eng)
            break
        end
    end
    for alias, eng in pairs(ENEMY_ALIASES) do
        local ne = normalizeString(eng)
        if ne == canonical or _V.singularizeEnemyName(ne) == canonical then
            push(alias)
        end
    end
    return list
end

-- ========================================================
-- QUEST & DIALOGUE ENGINE V31.8 (FIX KẸT BƯỚC 1 CLICK NPC)
-- ========================================================
local function isGuiActuallyVisible(obj)
    if not obj or not obj.Parent then return false end
    if obj:IsA("GuiObject") then
        if not obj.Visible then return false end
        local sz = obj.AbsoluteSize
        if sz.X <= 2 or sz.Y <= 2 then return false end
    end
    local cur = obj.Parent
    while cur do
        if cur:IsA("ScreenGui") then
            return cur.Enabled
        elseif cur:IsA("GuiObject") then
            if not cur.Visible then return false end
        end
        cur = cur.Parent
    end
    return false
end

local function getGuiObjectText(obj)
    if not obj then return "" end
    local parts = {}
    local seen = {}
    local function addText(t)
        local s = tostring(t or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if s ~= "" and not seen[s] then
            seen[s] = true
            table.insert(parts, s)
        end
    end
    if obj:IsA("TextButton") or obj:IsA("TextLabel") or obj:IsA("TextBox") then
        addText(obj.Text)
    end
    for _, d in ipairs(obj:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then
            addText(d.Text)
        end
    end
    return table.concat(parts, " ")
end

local function getGuiInsetFor(guiObj)
    if not guiObj then return Vector2.zero end
    local sg = guiObj:FindFirstAncestorOfClass("ScreenGui")
    if sg and sg.IgnoreGuiInset then return Vector2.zero end
    local ok, inset = pcall(function() return GuiService:GetGuiInset() end)
    if ok and inset then return inset end
    return Vector2.zero
end

local function clickUIButton(btn, preferPhysical)
    if not btn or not btn.Parent then return false end

    local function trySignals()
        local fired = false
        if firesignal then
            for _, sigName in ipairs({"MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up"}) do
                local okSig, sig = pcall(function() return btn[sigName] end)
                if okSig and sig then
                    local okF = pcall(function() firesignal(sig) end)
                    if okF and (sigName == "MouseButton1Click" or sigName == "Activated") then
                        fired = true
                    end
                end
            end
        end
        if not fired and getconnections then
            for _, sigName in ipairs({"MouseButton1Click", "Activated"}) do
                local okSig, sig = pcall(function() return btn[sigName] end)
                if okSig and sig then
                    local okC, conns = pcall(function() return getconnections(sig) end)
                    if okC and conns then
                        for _, conn in ipairs(conns) do
                            local okFire = pcall(function()
                                if conn.Fire then conn:Fire()
                                elseif conn.Function then conn.Function() end
                            end)
                            if okFire then fired = true end
                        end
                    end
                end
            end
        end
        return fired
    end

    local function tryPhysical()
        if not VirtualInputManager then return false end
        local ok, pos = pcall(function()
            local inset = getGuiInsetFor(btn)
            local p = btn.AbsolutePosition
            local s = btn.AbsoluteSize
            return Vector2.new(p.X + s.X / 2 + inset.X, p.Y + s.Y / 2 + inset.Y)
        end)
        if not ok or not pos then return false end
        local okClick = pcall(function()
            VirtualInputManager:SendMouseMoveEvent(pos.X, pos.Y, game)
            task.wait(0.03)
            VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
            task.wait(0.07)
            VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
        end)
        return okClick
    end

    if preferPhysical then
        if tryPhysical() then return true end
        return trySignals()
    else
        if trySignals() then return true end
        return tryPhysical()
    end
end

-- [V32.1.1] P11: tim panel quest bang NUT ABANDON (dau hieu manh nhat, khong phu thuoc
-- ten Frame/ngon ngu). Truoc day chi do theo path Main.Quest -> game doi UI la mat quest.
local function isAbandonText(txt)
    local t = string.lower(tostring(txt or ""))
    if t == "" then return false end
    return t:find("abandon", 1, true) ~= nil
        or t:find("cancelar", 1, true) ~= nil
        or t:find("huy", 1, true) ~= nil
        or t:find("放弃", 1, true) ~= nil
end

local function panelFromAbandonButton(pg)
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiButton") and isAbandonText(d.Text) then
            local p, guard = d.Parent, 0
            while p and p ~= pg and guard < 6 do
                guard = guard + 1
                if p:IsA("Frame") or p:IsA("CanvasGroup") or p:IsA("ImageLabel") then
                    local labels = 0
                    for _, c in ipairs(p:GetDescendants()) do
                        if c:IsA("TextLabel") and c.Visible then labels = labels + 1 end
                    end
                    if labels >= 2 and isGuiActuallyVisible(p) then
                        return p
                    end
                end
                p = p.Parent
            end
        end
    end
    return nil
end

local function getQuestPanel()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local fromBtn = panelFromAbandonButton(pg)
    if fromBtn then return fromBtn end
    local main = pg:FindFirstChild("Main")
    if main then
        local q = main:FindFirstChild("Quest")
        if q then return q end
        for _, child in ipairs(main:GetChildren()) do
            local n = string.lower(child.Name)
            if not n:find("ngphu", 1, true)
            and (n == "questframe" or n == "activequest" or n == "questui" or n == "questpanel")
            and (child:IsA("Frame") or child:IsA("CanvasGroup") or child:IsA("ImageLabel")) then
                return child
            end
        end
    end
    for _, sg in ipairs(pg:GetChildren()) do
        if sg:IsA("ScreenGui") and not sg.Name:find("NGPHU") then
            local q = sg:FindFirstChild("Quest", true)
            if q and (q:IsA("Frame") or q:IsA("CanvasGroup") or q:IsA("ImageLabel")) and isGuiActuallyVisible(q) then
                return q
            end
        end
    end
    return nil
end

function _V.isPureRewardLine(tl, rawLine)
    if tl == "" or tl == "quest" or tl == "nhiem vu" or tl == "missao" or tl == "x" then
        return true
    end
    -- Nếu dòng chứa hành động diệt quái hoặc số đếm quest (vd: 0/5) thì KHÔNG BAO GIỜ bỏ
    if tl:find("defeat", 1, true) or tl:find("kill", 1, true) or tl:find("tieu diet", 1, true)
    or tl:find("derrote", 1, true) or tl:find("mate", 1, true) or tl:find("%d+%s*/%s*%d+") then
        return false
    end
    if rawLine:match("^%s*%$") or rawLine:match("^%s*%+%s*%d+") then
        return true
    end
    if tl:match("^reward") or tl:match("^phan thuong") or tl:match("^recompensa")
    or tl:match("^exp%s*[:%d]") or tl:match("^experience") or tl:match("^beli") or tl:match("^money") then
        return true
    end
    return false
end

local function getActiveQuestInfo()
    local q = getQuestPanel()
    if not q or not isGuiActuallyVisible(q) then return false, {}, "", nil, nil end

    local abandonBtn = q:FindFirstChild("Abandon")
    local texts = {}
    local curCount, maxCount = nil, nil
    for _, d in ipairs(q:GetDescendants()) do
        if d:IsA("TextLabel") and d.Visible then
            if abandonBtn and d:IsDescendantOf(abandonBtn) then continue end
            local raw = tostring(d.Text or "")
            for line in (raw .. "\n"):gmatch("([^\n]*)\n") do
                local t = line:gsub("^%s+", ""):gsub("%s+$", "")
                if t ~= "" then
                    local tl = normalizeString(t)
                    local c, m = t:match("(%d+)%s*/%s*(%d+)")
                    if c and m then
                        curCount = tonumber(c)
                        maxCount = tonumber(m)
                    end
                    if not _V.isPureRewardLine(tl, t) then
                        table.insert(texts, t)
                    end
                end
            end
        end
    end
    local joined = table.concat(texts, " | ")
    return (#texts > 0), texts, joined, curCount, maxCount
end

local function isSpecialQuest(joinedOverride)
    local active, joined
    if joinedOverride ~= nil then
        active = (joinedOverride ~= "")
        joined = joinedOverride
    else
        active, _, joined = getActiveQuestInfo()
    end
    if not active then return false end
    local txt = normalizeString(joined)
    return txt:find("easter", 1, true) ~= nil
        or txt:find("egg", 1, true) ~= nil
        or txt:find("collect", 1, true) ~= nil
        or txt:find("deliver", 1, true) ~= nil
        or txt:find("coletar", 1, true) ~= nil
end

local function extractEnemyFromQuestText(joinedText)
    if not joinedText or joinedText == "" then return nil end

    local cleanJoined = joinedText:gsub("\n", " | ")
    local patterns = {
        "[Tt]iêu%s+diệt%s*:?%s*%d+%s+([^%(%[|%-%:%\n]+)",
        "[Tt]iêu%s+diệt%s*:?%s*%d+%s*/%s*%d+%s+([^%(%[|%-%:%\n]+)",
        "[Dd]efeat%s*:?%s*%d+%s*/%s*%d+%s+([^%(%[|%-%:%\n]+)",
        "[Dd]efeat%s*:?%s*%d+%s+([^%(%[|%-%:%\n]+)",
        "[Dd]errote%s*:?%s*%d+%s+([^%(%[|%-%:%\n]+)",
        "[Mm]ate%s*:?%s*%d+%s+([^%(%[|%-%:%\n]+)",
        "[Kk]ill%s*:?%s*%d+%s+([^%(%[|%-%:%\n]+)",
    }
    for _, pat in ipairs(patterns) do
        local m = cleanJoined:match(pat)
        if m then
            m = m:gsub("%d+%s*/%s*%d+", ""):gsub("^%s+", ""):gsub("%s+$", "")
            m = m:gsub("[%.,!%?]+$", "")
            if m ~= "" then
                -- Cố gắng map về tên chuẩn tiếng Anh nếu có trong alias
                local mNorm = _V.singularizeEnemyName(normalizeString(m))
                for alias, eng in pairs(ENEMY_ALIASES) do
                    local na = _V.singularizeEnemyName(normalizeString(alias))
                    if na == mNorm then
                        return eng
                    end
                end
                return m
            end
        end
    end

    local norm = normalizeString(cleanJoined)
    local bestEng, bestLen = nil, 0
    for alias, eng in pairs(ENEMY_ALIASES) do
        local na = normalizeString(alias)
        if na ~= "" and containsWord(norm, na) then
            if isGorillaPhrase(norm) and (na == "khi" or na == "monkey" or na == "monkeys" or na == "macaco") then
                -- tránh nhầm Khỉ với Khỉ đột
            elseif #na > bestLen then
                bestLen = #na
                bestEng = eng
            end
        end
    end
    return bestEng
end

local function getCurrentQuestEnemy(joinedOverride)
    if joinedOverride ~= nil then
        if joinedOverride == "" then return nil end
        return extractEnemyFromQuestText(joinedOverride)
    end
    local active, _, joined = getActiveQuestInfo()
    if not active then return nil end
    return extractEnemyFromQuestText(joined)
end

local function isQuestActiveFor(enemyName)
    local active, _, joined = getActiveQuestInfo()
    if not active or not enemyName then return false end
    local joinedNorm = normalizeString(joined)
    local targetNorm = normalizeString(enemyName)
    local targetIsGorilla = isGorillaPhrase(targetNorm)
    local candidates = getEnemyNameCandidates(enemyName)
    for _, cand in ipairs(candidates) do
        if containsWord(joinedNorm, cand) then
            if not targetIsGorilla and isGorillaPhrase(joinedNorm) and (cand == "khi" or cand == "monkey" or cand == "macaco") then
                -- không khớp nhầm Khỉ với Khỉ đột
            else
                return true
            end
        end
    end
    return false
end

local function getDialogueContainers()
    local list = {}
    local seen = {}
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return list end
    local main = pg:FindFirstChild("Main")
    if not main then return list end

    local function addIfVisible(obj)
        if obj and not seen[obj] and isGuiActuallyVisible(obj) then
            seen[obj] = true
            table.insert(list, obj)
        end
    end

    addIfVisible(main:FindFirstChild("Dialogue"))
    addIfVisible(main:FindFirstChild("Confirm"))

    for _, child in ipairs(main:GetChildren()) do
        if not seen[child] and (child:IsA("Frame") or child:IsA("ImageLabel") or child:IsA("CanvasGroup")) then
            local n = string.lower(child.Name)
            if not n:find("ngphu", 1, true)
            and n ~= "quest"
            and (n:find("dialog", 1, true) or n:find("confirm", 1, true)
                or n:find("questselect", 1, true) or n:find("questframe", 1, true)
                or n:find("questgui", 1, true) or n:find("npctalk", 1, true)) then
                addIfVisible(child)
            end
        end
    end
    return list
end

-- FIX V32.0: chỉ coi là đang mở dialogue nếu thực sự có nút bấm hoặc text hiển thị
isDialogueOpen = function()
    for _, container in ipairs(getDialogueContainers()) do
        for _, d in ipairs(container:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiActuallyVisible(d) then
                return true
            end
        end
        local txt = getGuiObjectText(container)
        if txt ~= "" and #txt > 2 then
            return true
        end
    end
    return false
end

local function getDialogueVisibleButtons()
    local buttons = {}
    local seen = {}
    for _, container in ipairs(getDialogueContainers()) do
        for _, d in ipairs(container:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and not seen[d] then
                if isGuiActuallyVisible(d) then
                    seen[d] = true
                    table.insert(buttons, d)
                end
            end
        end
    end
    return buttons
end

local function getDialogueText()
    local parts = {}
    for _, container in ipairs(getDialogueContainers()) do
        local t = getGuiObjectText(container)
        if t ~= "" then table.insert(parts, t) end
    end
    return table.concat(parts, " | ")
end

local function isCancelButtonText(normText, btnNameLower)
    if normText == "x" or btnNameLower == "cancel" or btnNameLower == "close"
    or btnNameLower == "back" or btnNameLower == "no" or btnNameLower == "exit" then
        return true
    end
    local cancelKeywords = {
        "khong sao", "quay lai", "huy bo", "huy", "dong", "thoat", "bo qua",
        "nevermind", "never mind", "cancel", "close", "back", "return",
        "decline", "no thanks", "leave", "bye", "exit", "ignore",
        "deixa pra la", "voltar", "cancelar", "fechar", "sair", "nao",
    }
    for _, kw in ipairs(cancelKeywords) do
        if normText == kw or containsWord(normText, kw) then
            return true
        end
    end
    if normText == "no" or normText == "khong" then return true end
    return false
end

local function isAcceptButtonText(normText, btnNameLower)
    if btnNameLower == "confirm" or btnNameLower == "accept" or btnNameLower == "yes"
    or btnNameLower == "ok" or btnNameLower == "okay" or btnNameLower == "start" then
        return true
    end
    if normText == "nhan" then return true end
    local acceptKeywords = {
        "chap nhan", "dong y", "nhan nhiem vu", "nhan quest", "nhan ngay", "bat dau",
        "accept", "confirm", "start quest", "take quest", "take", "start",
        "yes", "okay", "ok", "sure", "agree", "i'll do it", "got it",
        "aceitar", "confirmar", "comecar", "pegar", "sim",
    }
    for _, kw in ipairs(acceptKeywords) do
        if normText == kw or containsWord(normText, kw) then
            return true
        end
    end
    return false
end

local function isContinueButtonText(normText, btnNameLower)
    if btnNameLower == "next" or btnNameLower == "continue" or btnNameLower == "talk" then
        return true
    end
    local nextKeywords = {
        "tiep tuc", "tiep", "noi chuyen", "xem nhiem vu", "nhiem vu",
        "continue", "next", "talk", "interact", "quests", "quest", "what do you have",
        "continuar", "proximo", "falar", "missoes", "missao",
    }
    for _, kw in ipairs(nextKeywords) do
        if normText == kw or containsWord(normText, kw) then
            return true
        end
    end
    return false
end

local function scoreQuestOptionButton(btn, targetEnemyName, playerLv, islandInfo)
    local rawText = getGuiObjectText(btn)
    local norm = normalizeString(rawText)
    local nameLower = string.lower(btn.Name or "")
    local score = 0

    local candidates = getEnemyNameCandidates(targetEnemyName)
    local targetIsGorilla = isGorillaPhrase(normalizeString(targetEnemyName))
    for _, cand in ipairs(candidates) do
        if norm == cand then
            score = score + 500
        elseif containsWord(norm, cand) then
            if not targetIsGorilla and isGorillaPhrase(norm) and (cand == "khi" or cand == "monkey" or cand == "macaco") then
                score = score - 200
            else
                score = score + 180
            end
        end
    end

    local lvlReq = tonumber(rawText:match("[Ll]evel%s*[Rr]equired%s*:?%s*(%d+)"))
        or tonumber(rawText:match("[Ll][Vv]%.?%s*(%d+)"))
        or tonumber(rawText:match("[Cc]ấp%s*(%d+)"))
    if lvlReq then
        if playerLv >= lvlReq then
            score = score + 120 + (lvlReq * 0.1)
        else
            score = score - 500
        end
    end

    if islandInfo and islandInfo.questNum then
        if nameLower == ("option" .. tostring(islandInfo.questNum)) then
            score = score + 15
        end
    end

    return score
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
            if (n:find("circle", 1, true) or n:find("ring", 1, true) or n:find("aura", 1, true)
                or n:find("indicator", 1, true) or n:find("vong", 1, true) or n:find("quest", 1, true))
               and (isYellowColor(d.Color) or isYellowColor(d.BrickColor.Color)) then
                return true
            end
        elseif d:IsA("TextLabel") and d.Visible then
            local txt = normalizeString(d.Text)
            if (txt:find("nhiem vu", 1, true) or txt:find("quest", 1, true) or txt:find("missao", 1, true))
               and isYellowColor(d.TextColor3) then
                return true
            end
        end
    end
    return false
end

local function findQuestGiverNPC(islandInfo, maxDistFromAnchor)
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local targetPos = islandInfo and islandInfo.pos or myPos
    local distLimit = maxDistFromAnchor or 700
    local qg = islandInfo and QUEST_GIVERS[islandInfo.name] or nil
    local best, bestScore = nil, -math.huge

    local function consider(obj)
        if not obj or not obj.Parent then return end
        if not obj:IsA("Model") then return end
        if not obj:FindFirstChildOfClass("Humanoid") then return end
        local nameLower = string.lower(obj.Name)
        -- Bỏ qua NPC shop / dealer / kho đồ
        if nameLower:find("dealer", 1, true) or nameLower:find("shop", 1, true)
        or nameLower:find("storage", 1, true) or nameLower:find("spawn", 1, true)
        or nameLower:find("cousin", 1, true) or nameLower:find("editor", 1, true)
        or nameLower:find("robotmega", 1, true) or nameLower:find("santa", 1, true)
        or nameLower:find("experienced captain", 1, true) then
            return
        end
        local pos = getNPCPos(obj)
        if not pos then return end
        local dIsland = (pos - targetPos).Magnitude
        if dIsland > distLimit then return end

        local isIndicator = hasQuestIndicator(obj)
        local isExactName = qg and nameLower:find(qg.npc, 1, true) ~= nil
        local isGenericName = nameLower:find("quest giver", 1, true) ~= nil
            or nameLower:find("adventurer", 1, true) ~= nil
            or nameLower:find("adventure", 1, true) ~= nil
            or nameLower:find("quest", 1, true) ~= nil

        if not (isIndicator or isExactName or isGenericName) then return end

        local dPlayer = (pos - myPos).Magnitude
        local score = (isIndicator and 1000 or 0)
            + (isExactName and 500 or 0)
            + (isGenericName and 200 or 0)
            - dIsland * 0.1
            - dPlayer * 0.02
        if score > bestScore then
            bestScore = score
            best = obj
        end
    end

    local npcs = Workspace:FindFirstChild("NPCs")
    if npcs then
        for _, d in ipairs(npcs:GetDescendants()) do
            if d:IsA("Model") then consider(d) end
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
    if not best and mapFolder then
        for _, d in ipairs(mapFolder:GetDescendants()) do
            if d:IsA("Model") then consider(d) end
        end
    end
    return best
end

local function waitForDialogue(timeout)
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 0.6) do
        if isDialogueOpen() then return true end
        task.wait(0.08)
    end
    return isDialogueOpen()
end

-- Bước 1: Mở bảng thoại NPC (dừng ngay khi bảng Dialogue đã mở để không bấm đóng)
local function interactWithNPC(npcModel)
    if isDialogueOpen() then return true end
    if not npcModel then return false end
    local pos = getNPCPos(npcModel)
    if not pos then return false end

    -- 1a. ProximityPrompt
    for _, d in ipairs(npcModel:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            pcall(function()
                if fireproximityprompt then
                    fireproximityprompt(d, 0)
                end
            end)
            if waitForDialogue(0.45) then return true end
            pcall(function()
                if firesignal then
                    firesignal(d.PromptButtonHoldBegan)
                    task.wait(0.08)
                    firesignal(d.PromptButtonHoldEnded)
                    firesignal(d.Triggered)
                end
            end)
            if waitForDialogue(0.5) then return true end
        end
    end

    -- 1b. ClickDetector
    for _, d in ipairs(npcModel:GetDescendants()) do
        if d:IsA("ClickDetector") then
            pcall(function()
                if fireclickdetector then fireclickdetector(d) end
            end)
            if waitForDialogue(0.5) then return true end
        end
    end

    -- 1c. Phím E (tương tác NPC)
    if VirtualInputManager then
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            task.wait(0.08)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
        if waitForDialogue(0.5) then return true end
    end

    -- 1d. Xoay camera tạm & click trực tiếp vào NPC
    if VirtualInputManager then
        local oldCamCF = Camera.CFrame
        pcall(function()
            Camera.CFrame = CFrame.lookAt(oldCamCF.Position, pos + Vector3.new(0, 1.5, 0))
        end)
        task.wait(0.05)
        local sp, onScreen = Camera:WorldToViewportPoint(pos + Vector3.new(0, 2.0, 0))
        if sp.Z > 0 and onScreen then
            pcall(function()
                VirtualInputManager:SendMouseMoveEvent(sp.X, sp.Y, game)
                task.wait(0.03)
                VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                task.wait(0.08)
                VirtualInputManager:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
            end)
        end
        task.wait(0.08)
        pcall(function() Camera.CFrame = oldCamCF end)
        if waitForDialogue(0.6) then return true end
    end

    return isDialogueOpen()
end

-- Bước 2..N: Tự động bấm xuyên suốt các bước hội thoại cho tới khi nhận được Quest
local function runDialogueSteps(islandInfo, targetEnemyName, playerLv)
    local lastStateKey = nil
    local sameStateCount = 0

    for step = 1, 8 do
        if getActiveQuestInfo() then
            return true
        end

        if not isDialogueOpen() then
            if not waitForDialogue(0.35) then
                break
            end
        end

        local buttons = getDialogueVisibleButtons()
        if #buttons == 0 then
            task.wait(0.25)
            buttons = getDialogueVisibleButtons()
            if #buttons == 0 then break end
        end

        local dlgText = getDialogueText()
        local btnSigs = {}
        local debugBtns = {}
        for _, b in ipairs(buttons) do
            local bt = getGuiObjectText(b)
            table.insert(btnSigs, b.Name .. ":" .. bt)
            table.insert(debugBtns, string.format("%s(%s)=%q", b.Name, b.ClassName, bt))
        end
        local stateKey = dlgText .. "|" .. table.concat(btnSigs, ";")

        local preferPhysical = false
        if stateKey == lastStateKey then
            sameStateCount = sameStateCount + 1
            if sameStateCount >= 1 then preferPhysical = true end
            if sameStateCount >= 3 then
                print("[Quest] Dừng: bảng thoại không đổi sau 3 lần bấm.")
                break
            end
        else
            lastStateKey = stateKey
            sameStateCount = 0
            print(string.format("[Quest] Bước thoại %d (%d nút): %s", step, #buttons, table.concat(debugBtns, " | ")))
        end

        -- Phân loại nút
        local pureAcceptBtns = {}
        local acceptBtns = {}
        local continueBtns = {}
        local questCandidates = {}
        local optionByNum = nil
        local nonCancelBtns = {}

        for _, btn in ipairs(buttons) do
            local rawText = getGuiObjectText(btn)
            local norm = normalizeString(rawText)
            local nameLower = string.lower(btn.Name or "")
            if isCancelButtonText(norm, nameLower) then
                continue
            end
            table.insert(nonCancelBtns, btn)
            local qScore = scoreQuestOptionButton(btn, targetEnemyName, playerLv, islandInfo)
            if isAcceptButtonText(norm, nameLower) then
                table.insert(acceptBtns, { btn = btn, text = rawText, score = qScore })
                if qScore < 100 then
                    table.insert(pureAcceptBtns, { btn = btn, text = rawText })
                end
            end
            if isContinueButtonText(norm, nameLower) then
                table.insert(continueBtns, { btn = btn, text = rawText })
            end
            if qScore > 0 then
                table.insert(questCandidates, { btn = btn, text = rawText, score = qScore })
            end
            if islandInfo and islandInfo.questNum and nameLower == ("option" .. tostring(islandInfo.questNum)) then
                optionByNum = { btn = btn, text = rawText }
            end
        end

        local chosenBtn, chosenRole, chosenText = nil, nil, ""
        table.sort(questCandidates, function(a, b) return a.score > b.score end)
        table.sort(acceptBtns, function(a, b) return a.score > b.score end)

        -- Ưu tiên 1: nút Chấp nhận / Confirm / Accept / Yes thuần (không chứa tên quái)
        if #pureAcceptBtns > 0 then
            chosenBtn = pureAcceptBtns[1].btn
            chosenText = pureAcceptBtns[1].text
            chosenRole = "Chấp nhận/Confirm"
        -- Ưu tiên 2: chọn nút quest đúng tên quái / đủ LevelRequired
        elseif #questCandidates > 0 and questCandidates[1].score >= 100 then
            chosenBtn = questCandidates[1].btn
            chosenText = questCandidates[1].text
            chosenRole = "Chọn Quest"
        -- Ưu tiên 3: nút chứa từ khóa Nhận (nếu chưa khớp trên)
        elseif #acceptBtns > 0 then
            chosenBtn = acceptBtns[1].btn
            chosenText = acceptBtns[1].text
            chosenRole = "Chấp nhận"
        -- Ưu tiên 4: nút Tiếp tục / Nói chuyện / Quests
        elseif #continueBtns > 0 then
            chosenBtn = continueBtns[1].btn
            chosenText = continueBtns[1].text
            chosenRole = "Tiếp tục"
        -- Ưu tiên 4: nút Option<questNum> hoặc nút không phải Cancel duy nhất
        elseif optionByNum then
            chosenBtn = optionByNum.btn
            chosenText = optionByNum.text
            chosenRole = "Option" .. tostring(islandInfo.questNum)
        elseif #nonCancelBtns == 1 then
            chosenBtn = nonCancelBtns[1]
            chosenText = getGuiObjectText(chosenBtn)
            chosenRole = "Nút duy nhất"
        end

        if not chosenBtn then
            print("[Quest] Không xác định được nút phù hợp trong Dialogue.")
            break
        end

        print(string.format("[Quest] Bấm [%s] (%s): %q (physical=%s)",
            chosenRole, chosenBtn.Name, chosenText, tostring(preferPhysical)))
        clickUIButton(chosenBtn, preferPhysical)
        task.wait(0.45)

        if getActiveQuestInfo() then
            return true
        end
    end

    return (getActiveQuestInfo() == true)
end

local function clickCloseDialogButton()
    for _, btn in ipairs(getDialogueVisibleButtons()) do
        local norm = normalizeString(getGuiObjectText(btn))
        if isCancelButtonText(norm, string.lower(btn.Name or "")) then
            if clickUIButton(btn, false) then return true end
        end
    end
    pcall(function()
        local cd = getRemote("CloseDialog")
        if cd and cd:IsA("RemoteEvent") then cd:FireServer() end
    end)
    return false
end

local function abandonQuestProRemaster()
    local q = getQuestPanel()
    if q then
        local abandonBtn = q:FindFirstChild("Abandon")
        if abandonBtn and abandonBtn:IsA("GuiButton") and isGuiActuallyVisible(abandonBtn) then
            clickUIButton(abandonBtn, false)
            task.wait(0.25)
        end
    end
    pcall(function()
        local cr = getRemote("CommF__")
        if cr then cr:InvokeServer("AbandonQuest") end
    end)
    pcall(function()
        local commF = getRemote("CommF_")
        if commF then commF:InvokeServer("AbandonQuest") end
    end)
    pcall(function()
        local qr = getRemote("QuestRequest")
        if qr then qr:InvokeServer("AbandonQuest") end
    end)
end

-- Resolver bảng QuestData thật từ ReplicatedStorage (log game: QuestRequest("StartQuest", table))
local cachedQuestData = nil
local questDataAttempted = false

local function getQuestDataModule()
    if questDataAttempted then return cachedQuestData end
    questDataAttempted = true
    local mod = ReplicatedStorage:FindFirstChild("QuestData")
    if mod and mod:IsA("ModuleScript") then
        local ok, data = pcall(require, mod)
        if ok and type(data) == "table" then
            cachedQuestData = data
            print("[Quest] Đã nạp thành công ReplicatedStorage.QuestData")
        end
    end
    return cachedQuestData
end

local function findQuestDataEntry(islandInfo, targetEnemyName, playerLv)
    local qd = getQuestDataModule()
    if not qd then return nil end

    local candidates = getEnemyNameCandidates(targetEnemyName)
    local targetIsGorilla = isGorillaPhrase(normalizeString(targetEnemyName))
    local questIdNorm = normalizeString(islandInfo and islandInfo.questId or "")
    local visited = {}
    local bestEntry, bestScore = nil, -math.huge

    local function inspect(tbl, keyPath, depth)
        if depth > 6 or type(tbl) ~= "table" or visited[tbl] then return end
        visited[tbl] = true

        local stringBlob = ""
        local lvlReq = nil
        local hasField = false
        for k, v in pairs(tbl) do
            local lk = string.lower(tostring(k))
            if type(v) == "string" then
                if lk:find("enemy", 1, true) or lk:find("mob", 1, true) or lk:find("target", 1, true)
                or lk:find("name", 1, true) or lk:find("title", 1, true) or lk:find("quest", 1, true)
                or lk:find("task", 1, true) or lk:find("id", 1, true) then
                    stringBlob = stringBlob .. " " .. v
                    hasField = true
                end
            elseif type(v) == "number" then
                if lk:find("level", 1, true) or lk == "lv" or lk:find("req", 1, true) then
                    lvlReq = v
                    hasField = true
                end
            elseif type(v) == "table" then
                if lk == "task" then
                    for tk, _ in pairs(v) do
                        stringBlob = stringBlob .. " " .. tostring(tk)
                    end
                    hasField = true
                end
            end
        end

        if hasField and stringBlob ~= "" then
            local blobNorm = normalizeString(stringBlob .. " " .. keyPath)
            local score = 0
            local matchedEnemy = false
            for _, cand in ipairs(candidates) do
                if containsWord(blobNorm, cand) then
                    if not targetIsGorilla and isGorillaPhrase(blobNorm) and (cand == "khi" or cand == "monkey" or cand == "macaco") then
                        score = score - 200
                    else
                        matchedEnemy = true
                        score = score + 200
                    end
                end
            end
            if questIdNorm ~= "" and blobNorm:find(questIdNorm, 1, true) then
                score = score + 100
            end
            if lvlReq then
                if playerLv >= lvlReq then
                    score = score + 80 + (lvlReq * 0.05)
                else
                    score = score - 400
                end
            end
            if (matchedEnemy or (questIdNorm ~= "" and blobNorm:find(questIdNorm, 1, true))) and score > bestScore then
                bestScore = score
                bestEntry = tbl
            end
        end

        for k, v in pairs(tbl) do
            if type(v) == "table" then
                inspect(v, keyPath .. "." .. tostring(k), depth + 1)
            end
        end
    end

    inspect(qd, "QuestData", 0)
    if bestScore > 0 then
        return bestEntry
    end
    return nil
end

local function startQuestViaRemote(islandInfo, targetEnemyName, playerLv)
    local qr = getRemote("QuestRequest")
    if qr then
        local qEntry = findQuestDataEntry(islandInfo, targetEnemyName, playerLv)
        if qEntry then
            print("[Quest] Gọi QuestRequest('StartQuest', <QuestData entry>)...")
            pcall(function() qr:InvokeServer("StartQuest", qEntry) end)
            task.wait(0.4)
            if getActiveQuestInfo() then return true end
        end

        local fallbackPayload = {
            Quest = islandInfo and islandInfo.questId or targetEnemyName,
            Enemy = targetEnemyName,
            Name = targetEnemyName,
            LevelReq = islandInfo and islandInfo.minLv or 1,
        }
        pcall(function() qr:InvokeServer("StartQuest", fallbackPayload) end)
        task.wait(0.35)
        if getActiveQuestInfo() then return true end

        if islandInfo and islandInfo.questId then
            pcall(function() qr:InvokeServer("StartQuest", islandInfo.questId, islandInfo.questNum or 1) end)
            task.wait(0.35)
            if getActiveQuestInfo() then return true end
        end
    end

    local sq = getRemote("StartQuest")
    if sq and islandInfo and islandInfo.questId then
        pcall(function() sq:InvokeServer(islandInfo.questId, islandInfo.questNum or 1) end)
        task.wait(0.35)
        if getActiveQuestInfo() then return true end
    end

    local commF = getRemote("CommF_")
    if commF and islandInfo and islandInfo.questId then
        pcall(function() commF:InvokeServer("StartQuest", islandInfo.questId, islandInfo.questNum or 1) end)
        task.wait(0.35)
        if getActiveQuestInfo() then return true end
    end

    return false
end

_V.lastAcceptedQuestEnemy = nil
_V.lastAcceptedIsland = nil

function _V.findIslandByEnemy(enemyName)
    if not enemyName or enemyName == "" then return nil end
    local candidates = getEnemyNameCandidates(enemyName)
    local targetIsGorilla = isGorillaPhrase(normalizeString(enemyName))
    for _, isl in ipairs(Islands) do
        local list = isl.enemies or { isl.questEnemy }
        for _, en in ipairs(list) do
            if en then
                local enNorm = normalizeString(en)
                for _, cand in ipairs(candidates) do
                    if enNorm == cand or containsWord(enNorm, cand) then
                        if not targetIsGorilla and isGorillaPhrase(enNorm) and (cand == "khi" or cand == "monkey" or cand == "macaco") then
                            -- tránh nhầm Khỉ với Khỉ đột
                        else
                            return isl
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function acceptQuestForIsland(islandInfo)
    if not islandInfo then return false end
    local qg = QUEST_GIVERS[islandInfo.name]
    local targetEnemy = (qg and qg.enemy) or islandInfo.questEnemy
    if not targetEnemy then return false end

    if isAcceptingQuest then return false end
    isAcceptingQuest = true
    _V.stopTween()
    releaseHoverLock()
    _V.farmStatusText = "Đang đi nhận quest (" .. islandInfo.name .. ")..."

    local success = false
    local okRun, errRun = pcall(function()
        local playerLv = getPlayerLevel(LocalPlayer)
        local active, _, joined = getActiveQuestInfo()
        if active and not isSpecialQuest(joined) then
            local curEnemy = getCurrentQuestEnemy(joined)
            if isQuestActiveFor(targetEnemy) or curEnemy then
                _V.lastAcceptedQuestEnemy = curEnemy or targetEnemy
                _V.lastAcceptedIsland = _V.findIslandByEnemy(_V.lastAcceptedQuestEnemy) or islandInfo
                print("[Quest] Đã có sẵn quest:", joined, "-> mục tiêu:", _V.lastAcceptedQuestEnemy)
                clickCloseDialogButton()
                success = true
                return
            end
        end

        local offset = TELEPORT_OVERRIDES[islandInfo.name] or Vector3.new(0, 4, 0)
        local qNPC = findQuestGiverNPC(islandInfo)
        if not qNPC then
            _V.farmStatusText = "Đang bay tới đảo " .. islandInfo.name .. " để gặp NPC..."
            print("[Quest] Chưa thấy NPC trên " .. islandInfo.name .. ", bay tới đảo để load...")
            _V.waitTravelToPosition(islandInfo.pos + offset, 25, 16)
            task.wait(0.6)
            qNPC = findQuestGiverNPC(islandInfo)
        end

        if qNPC then
            local pos = getNPCPos(qNPC)
            local root = getRoot(LocalPlayer)
            if pos and root and (pos - root.Position).Magnitude > 8 then
                _V.farmStatusText = "Đang bay tới NPC " .. qNPC.Name .. "..."
                _V.waitTravelToPosition(pos + Vector3.new(0, 3, 0), 20, 7)
                task.wait(0.45)
            end

            for attempt = 1, 2 do
                _V.farmStatusText = string.format("Đang mở thoại NPC (%d/2)...", attempt)
                print(string.format("[Quest] Thử #%d tương tác NPC: %s (đảo %s)", attempt, qNPC.Name, islandInfo.name))
                local opened = interactWithNPC(qNPC)
                if opened then
                    if runDialogueSteps(islandInfo, targetEnemy, playerLv) then
                        local _, _, newJoined = getActiveQuestInfo()
                        _V.lastAcceptedQuestEnemy = getCurrentQuestEnemy(newJoined) or targetEnemy
                        _V.lastAcceptedIsland = _V.findIslandByEnemy(_V.lastAcceptedQuestEnemy) or islandInfo
                        print("[Quest] ✅ Nhận quest thành công qua Dialogue:", _V.lastAcceptedQuestEnemy)
                        clickCloseDialogButton()
                        success = true
                        return
                    end
                else
                    print("[Quest] Chưa mở được bảng thoại từ", qNPC.Name)
                end
                task.wait(0.25)
            end
        else
            print("[Quest] Không tìm thấy NPC Quest Giver trên", islandInfo.name)
        end

        -- Fallback remote chuẩn: QuestRequest("StartQuest", QuestData entry)
        _V.farmStatusText = "Đang thử nhận quest qua remote..."
        if startQuestViaRemote(islandInfo, targetEnemy, playerLv) then
            local _, _, newJoined = getActiveQuestInfo()
            _V.lastAcceptedQuestEnemy = getCurrentQuestEnemy(newJoined) or targetEnemy
            _V.lastAcceptedIsland = _V.findIslandByEnemy(_V.lastAcceptedQuestEnemy) or islandInfo
            print("[Quest] ✅ Nhận quest thành công qua remote QuestRequest:", _V.lastAcceptedQuestEnemy)
            clickCloseDialogButton()
            success = true
            return
        end

        clickCloseDialogButton()
    end)

    isAcceptingQuest = false
    if not okRun then
        warn("[Quest] Lỗi khi nhận quest:", errRun)
    end
    if success then
        -- Reset timer để vòng farm lập tức bay đi tìm quái ngay tick tiếp theo!
        _V.questAcceptedAt = os.clock()
        _V.questPanelSeen = false
        _V.questPanelLastSeen = nil
        questLastAction = 0
        task.wait(0.15)
        if isDialogueOpen() then
            clickCloseDialogButton()
        end
    end
    return success
end

local function findEnemyByQuestName(enemyName, forceRefresh)
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end
    local myPos = myRoot.Position
    local candidates = getEnemyNameCandidates(enemyName)
    local targetIsGorilla = isGorillaPhrase(normalizeString(enemyName))
    local all = getAllEnemyModels(forceRefresh)

    local bestExact, bestExactDist = nil, math.huge
    local bestPartial, bestPartialDist = nil, math.huge

    local function checkTextMatch(textNorm)
        local isExact, isPartial = false, false
        local textSing = _V.singularizeEnemyName(textNorm)
        for _, cand in ipairs(candidates) do
            if textNorm == cand or textSing == cand then
                isExact = true
                break
            elseif containsWord(textNorm, cand) or containsWord(textSing, cand) then
                if not targetIsGorilla and isGorillaPhrase(textNorm) and (cand == "khi" or cand == "monkey" or cand == "macaco") then
                    -- tránh nhầm Khỉ với Khỉ đột
                else
                    isPartial = true
                end
            end
        end
        return isExact, isPartial
    end

    for _, obj in ipairs(all) do
        local pos = getNPCPos(obj)
        if pos then
            local d = (pos - myPos).Magnitude
            local isExact, isPartial = checkTextMatch(normalizeString(obj.Name))

            -- Nếu tên model chưa khớp, kiểm tra thêm tên trên BillboardGui (một số map đặt tên quái trên đầu)
            if not isExact and not isPartial then
                for _, desc in ipairs(obj:GetDescendants()) do
                    if desc:IsA("TextLabel") and desc.Visible and desc.Text ~= "" then
                        local e, p = checkTextMatch(normalizeString(desc.Text))
                        if e then isExact = true; break end
                        if p then isPartial = true end
                    end
                end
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

local function getIslandForLevel(playerLv)
    local best, bestMin = nil, -1
    for _, isl in ipairs(Islands) do
        if isl.minLv > 0 and not isl.placeholder and playerLv >= isl.minLv and playerLv <= isl.maxLv then
            if isl.minLv > bestMin then best, bestMin = isl, isl.minLv end
        end
    end
    if not best then
        for _, isl in ipairs(Islands) do
            if isl.minLv > 0 and not isl.placeholder and playerLv >= isl.minLv then
                if isl.minLv > bestMin then best, bestMin = isl, isl.minLv end
            end
        end
    end
    return best
end

local function getNearestIslandToPlayer(maxDist)
    local root = getRoot(LocalPlayer)
    if not root then return nil end
    local best, bestDist = nil, maxDist or math.huge
    for _, isl in ipairs(Islands) do
        local d = (isl.pos - root.Position).Magnitude
        if d < bestDist then
            best, bestDist = isl, d
        end
    end
    return best
end

-- ========================================================
-- FARM CANDY & AUTO QUEST STATE (V32.0)
-- ========================================================
local farmTarget = nil
_V.bossTarget = nil
local farmLastAttack = 0
local farmLastEquip = 0
local fastAttackLastTime = 0
local lastTeleportTime = 0
local questLastAction = 0
local questLastAccept = 0
_V.lastIslandFlyForEnemy = 0
_V.candyRoamIndex = 1
_V.lastCandyRoamTime = 0
_V.lastAutoCandyShop = 0

function _V.isTargetAlive(entry)
    if not entry or not entry.model or not entry.model.Parent then return false end
    local hum = entry.model:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0
end

function _V.engageFarmTarget(model, level, label)
    local pos = getNPCPos(model)
    if not pos then return false end
    farmTarget = { model = model, pos = pos, level = level or 0 }
    local hoverCF = _V.getHoverCFrame(model)
    local hoverPos = hoverCF and hoverCF.Position or (pos + Vector3.new(0, Config.HoverOffset or 10, 0))
    setHoverLock(model, hoverPos)
    _V.travelToPosition(hoverPos, false)
    lastTeleportTime = os.clock()
    if label then print(label) end
    return true
end

local function updateAutoFarmMaxLevel()
    if isAcceptingQuest then return end
    local now = os.clock()
    -- [V32.1] P4: quest su kien truoc day dung task.wait(0.35) ngay trong tick 0.12s
    -- -> chan ca vong farm. Gio dung timer, khong block.
    if _V.skipSpecialNextAt and now < _V.skipSpecialNextAt then return end
    if now - questLastAction < 0.35 then return end
    questLastAction = now

    local playerLv = getPlayerLevel(LocalPlayer)
    local root = getRoot(LocalPlayer)
    if not root then return end

    local active, _, joined, curCount, maxCount = getActiveQuestInfo()

    -- [V32.1.1] P11: neu doc panel that bai (game doi UI/ngon ngu) van coi la dang co quest
    -- -> hub tiep tuc bay toi quai va danh, khong dung yen o NPC nhu truoc.
    if active then
        _V.questPanelSeen = true
        _V.questPanelLastSeen = now
    elseif _V.questPanelSeen and _V.questPanelLastSeen and (now - _V.questPanelLastSeen) > 30 then
        _V.questPanelSeen = false
    end
    if not active and _V.lastAcceptedQuestEnemy and not _V.questPanelSeen
        and _V.questAcceptedAt and (now - _V.questAcceptedAt) < 90 then
        active = true
        joined = _V.lastAcceptedQuestEnemy
        _V.questFallbackMode = true
    else
        _V.questFallbackMode = false
    end

    -- Phát hiện quest vừa hoàn thành -> reset lập tức để bay về nhận quest mới
    if _V.hasActiveQuestFlag and not active then
        print("[Quest] ✅ Đã hoàn thành quest! Đang quay lại nhận quest tiếp theo...")
        farmTarget = nil
        _V.lastAcceptedQuestEnemy = nil
        _V.questAcceptedAt = nil
        _V.questPanelSeen = false
        _V.questPanelLastSeen = nil
        releaseHoverLock()
        _V.stopTween()
        questLastAccept = 0
    end
    _V.hasActiveQuestFlag = active

    if active then
        if curCount and maxCount then
            _V.activeQuestDisplayText = string.format("%s (%d/%d)", joined, curCount, maxCount)
        else
            _V.activeQuestDisplayText = joined
        end

        if isSpecialQuest(joined) then
            if Config.AutoSkipSpecialQuest then
                _V.farmStatusText = "Đang hủy quest sự kiện..."
                print("[Quest] Đang giữ quest sự kiện -> tự động hủy")
                abandonQuestProRemaster()
                farmTarget = nil
                _V.lastAcceptedQuestEnemy = nil
                releaseHoverLock()
                _V.hasActiveQuestFlag = false
                questLastAccept = 0
                _V.skipSpecialNextAt = os.clock() + 0.35
            else
                _V.farmStatusText = "Đang giữ quest sự kiện (bật Auto Skip để hủy)"
            end
            return
        end

        -- Nếu vẫn còn dialogue treo sau khi đã có quest -> đóng gọn lại 1 lần để không chặn farm
        if isDialogueOpen() then
            clickCloseDialogButton()
        end

        -- Xác định quái mục tiêu (có fallback sang quest vừa nhận hoặc quái theo đảo level)
        local islForLv = getIslandForLevel(playerLv)
        local enemyFromQuest = getCurrentQuestEnemy(joined)
            or _V.lastAcceptedQuestEnemy
            or (islForLv and islForLv.questEnemy)

        if enemyFromQuest then
            _V.lastAcceptedQuestEnemy = enemyFromQuest
            if not _V.isTargetAlive(farmTarget) then
                farmTarget = nil
                local enemy = findEnemyByQuestName(enemyFromQuest, false)
                if not enemy then
                    enemy = findEnemyByQuestName(enemyFromQuest, true)
                end

                if enemy then
                    _V.farmStatusText = "Đang bay tới quái: " .. enemy.Name
                    _V.engageFarmTarget(enemy, getNPCLevel(enemy) or playerLv,
                        string.format("[Quest Farm] ✈ Bay tới quái: %s (quest: %s)", enemy.Name, enemyFromQuest))
                else
                    -- Không thấy quái quanh đây -> bay tới đảo của quái để load/chờ respawn
                    releaseHoverLock()
                    local targetIsl = _V.findIslandByEnemy(enemyFromQuest) or _V.lastAcceptedIsland or islForLv
                    if targetIsl then
                        local offset = TELEPORT_OVERRIDES[targetIsl.name] or Vector3.new(0, 18, 0)
                        local spawnWaitPos = targetIsl.pos + offset
                        local distToIsl = (spawnWaitPos - root.Position).Magnitude
                        if distToIsl > 180 and (now - _V.lastIslandFlyForEnemy) > 1.5 then
                            _V.lastIslandFlyForEnemy = now
                            _V.farmStatusText = string.format("Đang bay sang đảo %s tìm %s...", targetIsl.name, enemyFromQuest)
                            print(string.format("[Quest Farm] Chưa thấy %s -> bay sang đảo %s", enemyFromQuest, targetIsl.name))
                            _V.travelToPosition(spawnWaitPos, false)
                        else
                            _V.farmStatusText = "Đang chờ quái respawn: " .. enemyFromQuest
                        end
                    else
                        -- [V32.1.1] P11: khong tim ra quai dung ten quest -> farm quai gan nhat
                        local nearMob = _V.findNearestMob(true)
                        if nearMob then
                            _V.farmStatusText = "Không thấy " .. enemyFromQuest .. " -> farm quái gần nhất: " .. nearMob.Name
                            _V.engageFarmTarget(nearMob, getNPCLevel(nearMob) or playerLv,
                                string.format("[Quest Fallback] Farm gần nhất: %s", nearMob.Name))
                        else
                            _V.farmStatusText = "Không tìm thấy quái: " .. enemyFromQuest
                        end
                    end
                end
            else
                _V.farmStatusText = string.format("Đang farm: %s (Quest: %s)", farmTarget.model.Name, enemyFromQuest)
            end
            return
        end
    else
        _V.activeQuestDisplayText = "Chưa có quest"
    end

    -- Chưa có quest -> reset mục tiêu cũ & bay tới đảo nhận quest mới
    farmTarget = nil
    releaseHoverLock()

    local isl = getIslandForLevel(playerLv)
    -- [V32.1] P9: chỉ fallback Fountain khi CHƯA có đảo Sea 3 hợp lệ (placeholder),
    -- trước đây Lv>=750 luôn bị ép về Fountain -> farm quest exp ~0
    if playerLv >= 750 and (not isl or isl.placeholder) then
        isl = findIslandByName("Fountain") or isl
    end
    if not isl or not isl.questEnemy then
        _V.farmStatusText = "Không xác định được đảo phù hợp (Lv." .. tostring(playerLv) .. ")"
        return
    end

    if now - questLastAccept > 1.8 then
        questLastAccept = now
        _V.farmStatusText = "Chuẩn bị nhận quest đảo " .. isl.name .. "..."
        acceptQuestForIsland(isl)
    end
end

-- ========================================================
-- FAST ATTACK + AUTO SKILL LOOP (CHỈ ĐÁNH KHI ĐÃ Ở GẦN MỤC TIÊU)
-- ========================================================
task.spawn(function()
    while true do
        local delay = math.clamp(Config.AttackDelay or 0.08, 0.03, 0.5)
        task.wait(Config.FastAttack and delay or 0.25)
        if not (Config.AutoFarmCandy or Config.AutoFarmMaxLv or Config.AutoFarmNearest or Config.AutoBoss) then continue end
        if isAcceptingQuest then continue end
        if not _V.hasActiveQuestFlag and isDialogueOpen() then continue end
        local char = LocalPlayer.Character
        local myRoot = getRoot(LocalPlayer)
        if not char or not myRoot then continue end

        local activeTarget = nil
        if Config.AutoBoss and _V.bossTarget and _V.bossTarget.Parent then
            activeTarget = _V.bossTarget
        elseif _V.isTargetAlive(farmTarget) then
            activeTarget = farmTarget.model
        end
        if not activeTarget then continue end

        local targetPos = getNPCPos(activeTarget)
        if not targetPos then continue end
        local reach = (Config.M1Reach or 10) + (Config.HoverOffset or 10) + 8
        if (targetPos - myRoot.Position).Magnitude <= reach then
            performAttack()
            _V.castAutoSkills()
        end
    end
end)

-- AUTO CHEST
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
        if not chestTarget or (os.clock() - chestLastChange) > 6 then
            chestTarget = findNearestChest()
            chestLastChange = os.clock()
        end
        if chestTarget then
            local myRoot = getRoot(LocalPlayer)
            local dist = myRoot and (chestTarget.pos - myRoot.Position).Magnitude or math.huge
            if dist > 10 then
                _V.travelToPosition(chestTarget.pos + Vector3.new(0, 4, 0), false)
                task.wait(0.25)
            else
                jumpForChest()
                task.wait(0.45)
                if not isChestAlive(chestTarget) then chestTarget = nil end
            end
        end
    end
end)

-- AUTO BOSS
task.spawn(function()
    while true do
        task.wait(0.25)
        if not Config.AutoBoss then
            _V.bossTarget = nil
            continue
        end
        if not LocalPlayer.Character then continue end
        local boss = findNearestBoss()
        if boss then
            local hum = boss:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local pos = getNPCPos(boss)
                if pos then
                    _V.bossTarget = boss
                    if Config.AutoHitboxFarm then expandHitbox(boss) end
                    local hoverCF = _V.getHoverCFrame(boss)
                    local hoverPos = hoverCF and hoverCF.Position or (pos + Vector3.new(0, Config.HoverOffset or 10, 0))
                    setHoverLock(boss, hoverPos)
                    _V.travelToPosition(hoverPos, false)
                    if Config.AutoEquipWeapon then equipWeaponOfType(Config.WeaponType) end
                    _V.farmStatusText = "Đang farm Boss: " .. boss.Name
                end
            else
                _V.bossTarget = nil
            end
        else
            _V.bossTarget = nil
            if not (Config.AutoFarmMaxLv or Config.AutoFarmCandy or Config.AutoFarmNearest) then
                releaseHoverLock()
            end
        end
    end
end)

-- AUTO STATS
task.spawn(function()
    while true do
        task.wait(0.8)
        if not Config.AutoStatsEnabled then continue end
        if not LocalPlayer.Character then continue end
        if Config.StatMelee then buyStat("Melee", Config.StatAmount) end
        if Config.StatDefense then buyStat("Defense", Config.StatAmount) end
        if Config.StatSword then buyStat("Sword", Config.StatAmount) end
        if Config.StatGun then buyStat("Gun", Config.StatAmount) end
        if Config.StatFruit then buyStat("Demon Fruit", Config.StatAmount) end
    end
end)

-- AUTO GRAB GROUND FRUIT + AUTO STORE FRUIT
_V.seenFruitAlert = {}
task.spawn(function()
    while true do
        task.wait(1.0)
        if Config.FruitNotifier then
            for _, entry in ipairs(fruitCache) do
                if entry.obj and entry.obj.Parent and not _V.seenFruitAlert[entry.obj] then
                    _V.seenFruitAlert[entry.obj] = true
                    print(string.format("[Fruit Notifier] 🍎 Phát hiện trái dưới đất: %s!", tostring(entry.name)))
                end
            end
        end
        if Config.AutoStoreFruit and LocalPlayer.Character then
            _V.storeFruitsInInventory()
        end
        if Config.AutoGrabFruit and LocalPlayer.Character and not isAcceptingQuest then
            local myRoot = getRoot(LocalPlayer)
            if myRoot and #fruitCache > 0 then
                local nearest, bestDist = nil, math.huge
                for _, entry in ipairs(fruitCache) do
                    if entry.obj and entry.obj.Parent then
                        local pos = getFruitPosition(entry.obj) or entry.pos
                        local d = (pos - myRoot.Position).Magnitude
                        if d < bestDist then
                            nearest, bestDist = { obj = entry.obj, pos = pos, name = entry.name }, d
                        end
                    end
                end
                if nearest then
                    print("[Fruit] ✈ Đang bay nhặt trái:", nearest.name)
                    _V.waitTravelToPosition(nearest.pos + Vector3.new(0, 2, 0), 20, 6)
                    task.wait(0.4)
                    if Config.AutoStoreFruit then
                        _V.storeFruitsInInventory()
                    end
                end
            end
        end
    end
end)

-- AUTO BUSO + AUTO KEN
task.spawn(function()
    while true do
        task.wait(0.5)
        autoBusoTick()
        _V.autoKenTick()
    end
end)

-- AUTO CANDY SHOP (MAGIC ELF)
task.spawn(function()
    while true do
        task.wait(2.0)
        if not Config.AutoCandyShop or isAcceptingQuest then continue end
        local now = os.clock()
        if now - _V.lastAutoCandyShop < 15 then continue end
        _V.lastAutoCandyShop = now
        _V.triggerCandyShopNPC()
    end
end)

-- AUTO REMOTE CHEST (KHO ĐỒ)
task.spawn(function()
    while true do
        task.wait(3)
        if not Config.AutoRemoteChest then continue end
        openInventory(false)
    end
end)

-- ANTI-AFK CHUẨN ROBLOX (Idled + VirtualUser, KHÔNG spam Space làm hỏng farm)
pcall(function()
    LocalPlayer.Idled:Connect(function()
        if not Config.AntiAFK then return end
        if _V.VirtualUser then
            pcall(function()
                _V.VirtualUser:Button2Down(Vector2.new(0, 0), Camera.CFrame)
                task.wait(0.1)
                _V.VirtualUser:Button2Up(Vector2.new(0, 0), Camera.CFrame)
            end)
        end
    end)
end)

-- CHARACTER BOOSTS: WALKSPEED / JUMPPOWER / WALK ON WATER / INFINITE JUMP
_V.waterPlatform = nil
RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum then
        if Config.WalkSpeedEnabled then
            hum.WalkSpeed = Config.WalkSpeed or 50
        end
        if Config.JumpPowerEnabled then
            pcall(function() hum.UseJumpPower = true end)
            hum.JumpPower = Config.JumpPower or 80
        end
    end
    if Config.WalkOnWater and root then
        if not _V.waterPlatform or not _V.waterPlatform.Parent then
            _V.waterPlatform = Instance.new("Part")
            _V.waterPlatform.Name = "NGPHU_WaterPlatform"
            _V.waterPlatform.Size = Vector3.new(30, 1, 30)
            _V.waterPlatform.Anchored = true
            _V.waterPlatform.CanCollide = true
            _V.waterPlatform.Transparency = 1
            _V.waterPlatform.Parent = Workspace
        end
        local waterY = (Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("WaterBase-Plane") and Workspace.Map["WaterBase-Plane"].Position.Y) or -3.5
        if root.Position.Y < waterY + 6 then
            _V.waterPlatform.CFrame = CFrame.new(root.Position.X, waterY + 1, root.Position.Z)
        else
            _V.waterPlatform.CFrame = CFrame.new(0, -500, 0)
        end
    elseif _V.waterPlatform then
        pcall(function() _V.waterPlatform:Destroy() end)
        _V.waterPlatform = nil
    end
end)

UserInputService.JumpRequest:Connect(function()
    if not Config.InfiniteJump then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
end)

-- ========================================================
-- FARM LOOP CHÍNH (V32.0: MAX LV + CANDY + NEAREST + BRING MOB)
-- ========================================================
_V.LOW_CANDY_ISLANDS = { "Windmill", "Jungle", "Pirate", "Desert", "Ice" }

task.spawn(function()
    while true do
        task.wait(0.12)
        if not (Config.AutoFarmCandy or Config.AutoFarmMaxLv or Config.AutoFarmNearest) then
            if not Config.AutoBoss then
                releaseHoverLock()
                _V.stopTween()
            end
            farmTarget = nil
            _V.farmStatusText = "Đang chờ..."
            continue
        end
        if isAcceptingQuest then
            releaseHoverLock()
            continue
        end
        if not LocalPlayer.Character then
            releaseHoverLock()
            _V.stopTween()
            continue
        end

        local now = os.clock()

        if Config.AutoEquipWeapon and (now - farmLastEquip) > 0.8 then
            farmLastEquip = now
            equipWeaponOfType(Config.WeaponType)
        end

        if Config.AutoFarmMaxLv then
            updateAutoFarmMaxLevel()
        elseif Config.AutoFarmCandy then
            if not _V.isTargetAlive(farmTarget) then
                farmTarget = nil
                releaseHoverLock()
                local list = scanCandyNPCs()
                if #list > 0 then
                    table.sort(list, function(a, b)
                        if a.lvlDiff ~= b.lvlDiff then return a.lvlDiff < b.lvlDiff end
                        return a.posDiff < b.posDiff
                    end)
                    local chosen = list[1]
                    _V.farmStatusText = string.format("Candy: đang bay tới %s (Lv.%s)", chosen.model.Name, tostring(chosen.level))
                    _V.engageFarmTarget(chosen.model, chosen.level,
                        string.format("[Candy] ✈ Bay -> %s (Lv.%s, diff=%d)", chosen.model.Name, tostring(chosen.level), chosen.lvlDiff))
                elseif Config.CandyRoamIslands and (now - _V.lastCandyRoamTime) > 5.0 then
                    _V.lastCandyRoamTime = now
                    local islName = _V.LOW_CANDY_ISLANDS[_V.candyRoamIndex]
                    _V.candyRoamIndex = (_V.candyRoamIndex % #_V.LOW_CANDY_ISLANDS) + 1
                    local isl = findIslandByName(islName)
                    if isl then
                        local offset = TELEPORT_OVERRIDES[isl.name] or Vector3.new(0, 12, 0)
                        _V.farmStatusText = "Candy: đang tìm quái ở đảo " .. isl.name .. "..."
                        print("[Candy] Không thấy quái -> bay qua đảo " .. isl.name .. " để quét...")
                        _V.travelToPosition(isl.pos + offset, false)
                    end
                else
                    _V.farmStatusText = "Candy: đang chờ quái Lv." .. tostring(Config.CandyMinLevel) .. "-" .. tostring(Config.CandyMaxLevel)
                end
            else
                _V.farmStatusText = string.format("Candy: đang farm %s (Lv.%s)", farmTarget.model.Name, tostring(farmTarget.level or "?"))
            end
        elseif Config.AutoFarmNearest then
            if not _V.isTargetAlive(farmTarget) then
                farmTarget = nil
                releaseHoverLock()
                local mob = _V.findNearestMob(true)
                if mob then
                    _V.farmStatusText = "Nearest: đang bay tới " .. mob.Name
                    _V.engageFarmTarget(mob, getNPCLevel(mob) or 0, "[Nearest] ✈ Bay -> " .. mob.Name)
                else
                    _V.farmStatusText = "Nearest: chưa thấy quái nào gần đây"
                end
            else
                _V.farmStatusText = "Nearest: đang farm " .. farmTarget.model.Name
            end
        end

        if not isAcceptingQuest and _V.isTargetAlive(farmTarget) then
            local targetModel = farmTarget.model
            if Config.AutoHitboxFarm then expandHitbox(targetModel) end
            if Config.BringMob then _V.bringMobsNearTarget(targetModel) end

            local myRoot = getRoot(LocalPlayer)
            local hoverCF = _V.getHoverCFrame(targetModel)
            if myRoot and hoverCF then
                if not hoverLockActive or hoverLockTarget ~= targetModel then
                    setHoverLock(targetModel, hoverCF.Position)
                else
                    hoverLockPos = hoverCF.Position
                end

                local dist = (hoverCF.Position - myRoot.Position).Magnitude
                if dist > 45 and (now - lastTeleportTime) > 0.25 then
                    _V.travelToPosition(hoverCF.Position, false)
                    lastTeleportTime = now
                end

                local npcPos = getNPCPos(targetModel)
                local reach = (Config.M1Reach or 10) + (Config.HoverOffset or 10) + 6
                if npcPos and (npcPos - myRoot.Position).Magnitude <= reach and (now - farmLastAttack) > 0.16 then
                    farmLastAttack = now
                    if Config.AutoEquipWeapon then equipWeaponOfType(Config.WeaponType) end
                    performAttack()
                end
            end
        end
    end
end)

-- ========================================================
-- FULL ESP (PLAYERS)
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

-- [V32.1.1] P13: pool Frame cho skeleton/snapline. Truoc day moi 2 frame lai Destroy
-- roi Instance.new lai toan bo line cua moi player -> hang tram Instance/giay = lag.
local function drawLinePooled(parent, key, p1, p2, color, thickness)
    local line = parent:FindFirstChild(key)
    if not line then
        line = Instance.new("Frame")
        line.Name = key
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.BorderSizePixel = 0
        line.ZIndex = 4
        line.Parent = parent
    end
    local dir = p2 - p1
    local len = dir.Magnitude
    if len < 1 then
        line.Visible = false
        return false
    end
    local angle = math.deg(math.atan2(dir.Y, dir.X))
    local mid = (p1 + p2) / 2
    line.Visible = true
    line.Size = UDim2.fromOffset(len, thickness or 1.5)
    line.Position = UDim2.fromOffset(mid.X, mid.Y)
    line.BackgroundColor3 = color
    line.Rotation = angle
    return true
end

local function hideLinePool(parent)
    for _, c in ipairs(parent:GetChildren()) do
        if c:IsA("Frame") then c.Visible = false end
    end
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

_V.chestESPCache, _V.chestVisuals = {}, {}
_V.questNPCCache, _V.questNPCVisuals = {}, {}
_V.mobESPCache, _V.mobESPVisuals = {}, {}   -- [V32.1] P8

function _V.createSimpleTagVisual(color)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.ZIndex = 6
    holder.Size = UDim2.new(0, 140, 0, 28)
    holder.Parent = FruitESPContainer

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.new(1, 0, 0, 14)
    nameLbl.TextColor3 = color
    nameLbl.TextSize = 11
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextStrokeTransparency = 0.25
    nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Center
    nameLbl.ZIndex = 7
    nameLbl.Parent = holder

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Size = UDim2.new(1, 0, 0, 12)
    distLbl.Position = UDim2.new(0, 0, 0, 14)
    distLbl.TextColor3 = Color3.fromRGB(235, 235, 235)
    distLbl.TextSize = 10
    distLbl.Font = Enum.Font.Gotham
    distLbl.TextStrokeTransparency = 0.25
    distLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    distLbl.TextXAlignment = Enum.TextXAlignment.Center
    distLbl.ZIndex = 7
    distLbl.Parent = holder

    return { holder = holder, nameLbl = nameLbl, distLbl = distLbl }
end

task.spawn(function()
    while true do
        task.wait(1.5)
        if Config.ChestESPEnabled then
            local ok, res = pcall(findAllChests)
            if ok and res then _V.chestESPCache = res end
        else
            _V.chestESPCache = {}
        end
        if Config.QuestNPCESP then
            local list = {}
            local seen = {}
            local function checkNPC(obj)
                if not obj or not obj:IsA("Model") or seen[obj] then return end
                if not obj:FindFirstChildOfClass("Humanoid") then return end
                local ln = string.lower(obj.Name)
                if hasQuestIndicator(obj) or ln:find("quest", 1, true) or ln:find("adventurer", 1, true) then
                    local pos = getNPCPos(obj)
                    if pos then
                        seen[obj] = true
                        table.insert(list, { obj = obj, pos = pos, name = obj.Name })
                    end
                end
            end
            local npcs = Workspace:FindFirstChild("NPCs")
            if npcs then
                for _, d in ipairs(npcs:GetDescendants()) do
                    if d:IsA("Model") then checkNPC(d) end
                end
            end
            _V.questNPCCache = list
        else
            _V.questNPCCache = {}
        end
    end
end)

-- [V32.1] P8: cache quai cho Mob ESP
task.spawn(function()
    while true do
        task.wait(2.0)   -- [V32.1.1] P15: 1s -> 2s
        if Config.MobESPEnabled then
            -- force = false: dung cache 0.4s, khong quet lai ca Workspace moi lan
            local ok, res = pcall(function() return getAllEnemyModels(false) end)
            if ok and res then
                _V.mobESPCache = res
            end
        else
            if #_V.mobESPCache > 0 then _V.mobESPCache = {} end
        end
    end
end)

local frameCount = 0

RunService.RenderStepped:Connect(function()
    frameCount = frameCount + 1
    pcall(updateFOVCircle)
    -- [V32.1.1] P14: cap nhat ESP moi N frame (mac dinh 2) -> giam ~50% tai nguyen ESP
    local espStep = Config.ESPStep or 2
    if espStep > 1 and (frameCount % espStep) ~= 0 then return end
    if not Camera then return end
    local vp = Camera.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    local cx, cy = vp.X / 2, vp.Y / 2

    -- ===== VẼ ESP TRÁI ÁC QUỶ (V31.7: KHÔNG BOX, CHỈ TEXT + DIST) =====
    if Config.FruitESPEnabled then
        local myRoot = getRoot(LocalPlayer)
        local myPos = myRoot and myRoot.Position or Vector3.zero
        local seen = {}
        for _, entry in ipairs(fruitCache) do
            local obj = entry.obj
            if obj and obj.Parent then
                local pos = getFruitPosition(obj) or entry.pos
                local sp = Camera:WorldToViewportPoint(pos)
                local vis = fruitVisuals[obj]
                seen[obj] = true   -- [V32.1.1] P15: danh dau TRUOC khi check huong nhin
                if sp.Z > 0 then
                    if not vis then
                        vis = createFruitVisual()
                        fruitVisuals[obj] = vis
                    end
                    local dist = (pos - myPos).Magnitude
                    vis.holder.Visible = true
                    vis.holder.Position = UDim2.fromOffset(sp.X - 60, sp.Y - 16)
                    vis.nameLbl.Visible = Config.FruitShowName
                    vis.nameLbl.Text = obj.Name
                    vis.distLbl.Visible = Config.FruitShowDistance
                    vis.distLbl.Text = string.format("%dm", math.floor(dist))
                else
                    if vis then vis.holder.Visible = false end
                end
            end
        end
        for obj, vis in pairs(fruitVisuals) do
            if not seen[obj] or not obj.Parent then
                destroyFruitVisual(vis)
                fruitVisuals[obj] = nil
            end
        end
    else
        for obj, vis in pairs(fruitVisuals) do
            destroyFruitVisual(vis)
            fruitVisuals[obj] = nil
        end
    end

    -- ===== ESP RƯƠNG (TÙY CHỌN) =====
    if Config.ChestESPEnabled then
        local myRoot = getRoot(LocalPlayer)
        local myPos = myRoot and myRoot.Position or Vector3.zero
        local seen = {}
        for _, entry in ipairs(_V.chestESPCache) do
            local obj = entry.obj
            if obj and obj.Parent then
                local pos = entry.pos
                local sp = Camera:WorldToViewportPoint(pos)
                local vis = _V.chestVisuals[obj]
                seen[obj] = true   -- [V32.1.1] P15
                if sp.Z > 0 then
                    if not vis then
                        vis = _V.createSimpleTagVisual(Color3.fromRGB(255, 215, 70))
                        _V.chestVisuals[obj] = vis
                    end
                    vis.holder.Visible = true
                    vis.holder.Position = UDim2.fromOffset(sp.X - 70, sp.Y - 14)
                    vis.nameLbl.Text = "Chest"
                    vis.distLbl.Text = string.format("%dm", math.floor((pos - myPos).Magnitude))
                else
                    if vis then vis.holder.Visible = false end
                end
            end
        end
        for obj, vis in pairs(_V.chestVisuals) do
            if not seen[obj] or not obj.Parent then
                destroyFruitVisual(vis)
                _V.chestVisuals[obj] = nil
            end
        end
    else
        for obj, vis in pairs(_V.chestVisuals) do
            destroyFruitVisual(vis)
            _V.chestVisuals[obj] = nil
        end
    end

    -- ===== ESP NPC QUEST GIVER (TÙY CHỌN) =====
    if Config.QuestNPCESP then
        local myRoot = getRoot(LocalPlayer)
        local myPos = myRoot and myRoot.Position or Vector3.zero
        local seen = {}
        for _, entry in ipairs(_V.questNPCCache) do
            local obj = entry.obj
            if obj and obj.Parent then
                local pos = getNPCPos(obj) or entry.pos
                local sp = Camera:WorldToViewportPoint(pos + Vector3.new(0, 3, 0))
                local vis = _V.questNPCVisuals[obj]
                seen[obj] = true   -- [V32.1.1] P15
                if sp.Z > 0 then
                    if not vis then
                        vis = _V.createSimpleTagVisual(Color3.fromRGB(100, 235, 255))
                        _V.questNPCVisuals[obj] = vis
                    end
                    vis.holder.Visible = true
                    vis.holder.Position = UDim2.fromOffset(sp.X - 70, sp.Y - 14)
                    vis.nameLbl.Text = "[Q] " .. entry.name
                    vis.distLbl.Text = string.format("%dm", math.floor((pos - myPos).Magnitude))
                else
                    if vis then vis.holder.Visible = false end
                end
            end
        end
        for obj, vis in pairs(_V.questNPCVisuals) do
            if not seen[obj] or not obj.Parent then
                destroyFruitVisual(vis)
                _V.questNPCVisuals[obj] = nil
            end
        end
    else
        for obj, vis in pairs(_V.questNPCVisuals) do
            destroyFruitVisual(vis)
            _V.questNPCVisuals[obj] = nil
        end
    end

    -- ===== [V32.1] P8: ESP QUAI (dung cho farm/pvp) =====
    if Config.MobESPEnabled then
        local myRoot = getRoot(LocalPlayer)
        local myPos = myRoot and myRoot.Position or Vector3.zero
        local seen = {}
        for _, mob in ipairs(_V.mobESPCache) do
            if mob and mob.Parent then
                local pos = getNPCPos(mob)
                if pos then
                    local sp = Camera:WorldToViewportPoint(pos + Vector3.new(0, 3, 0))
                    local vis = _V.mobESPVisuals[mob]
                    seen[mob] = true   -- [V32.1.1] P15
                    if sp.Z > 0 then
                        if not vis then
                            vis = _V.createSimpleTagVisual(Color3.fromRGB(255, 70, 70))
                            _V.mobESPVisuals[mob] = vis
                        end
                        vis.holder.Visible = true
                        vis.holder.Position = UDim2.fromOffset(sp.X - 70, sp.Y - 14)
                        vis.nameLbl.Text = mob.Name
                        vis.distLbl.Text = string.format("%dm", math.floor((pos - myPos).Magnitude))
                    else
                        if vis then vis.holder.Visible = false end
                    end
                end
            end
        end
        for obj, vis in pairs(_V.mobESPVisuals) do
            if not seen[obj] or not obj.Parent then
                destroyFruitVisual(vis)
                _V.mobESPVisuals[obj] = nil
            end
        end
    else
        for obj, vis in pairs(_V.mobESPVisuals) do
            destroyFruitVisual(vis)
            _V.mobESPVisuals[obj] = nil
        end
    end

    -- ===== ESP PLAYERS =====
    for _, player in ipairs(Players:GetPlayers()) do
        local obj = ESPObjects[player]
        if player == LocalPlayer or not Config.ESPEnabled then
            espBoxCache[player] = nil
            if obj then
                obj.box.Visible = false
                obj.skeleton.Visible = false
                for _, c in ipairs(obj.lineC:GetChildren()) do
                    if c:IsA("Frame") then c.Visible = false end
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
                    if c:IsA("Frame") then c.Visible = false end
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

        -- [V32.1.1] P13: vu ve lai bang pool, khong Destroy/Instance.new moi frame
        if Config.SkeletonEnabled and minX then
            obj.skeleton.Visible = true
            local idx = 0
            for _, pair in ipairs(getSkeletonPairs(char)) do
                local p1 = Camera:WorldToViewportPoint(pair[1].Position)
                local p2 = Camera:WorldToViewportPoint(pair[2].Position)
                idx = idx + 1
                if p1.Z > 0 and p2.Z > 0 then
                    drawLinePooled(obj.skeleton, "SK" .. idx, Vector2.new(p1.X, p1.Y), Vector2.new(p2.X, p2.Y), Config.ColorSkeleton, 1.5)
                elseif idx > 0 then
                    local ln = obj.skeleton:FindFirstChild("SK" .. idx)
                    if ln then ln.Visible = false end
                end
            end
            for _, c in ipairs(obj.skeleton:GetChildren()) do
                if c:IsA("Frame") and tonumber(c.Name:match("^SK(%d+)$") or 0) > idx then
                    c.Visible = false
                end
            end
        else
            obj.skeleton.Visible = false
        end

        if Config.LineEnabled and minX then
            local head = char:FindFirstChild("Head") or getRoot(player)
            if head then
                local sp = Camera:WorldToViewportPoint(head.Position)
                if sp.Z > 0 and sp.X >= 0 and sp.X <= vp.X and sp.Y >= 0 and sp.Y <= vp.Y then
                    drawLinePooled(obj.lineC, "SL", Vector2.new(cx, cy), Vector2.new(sp.X, sp.Y), Config.ColorLine, 1.2)
                else
                    hideLinePool(obj.lineC)
                end
            else
                hideLinePool(obj.lineC)
            end
        else
            hideLinePool(obj.lineC)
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
                    local inRange = aimRangeOk(aimPt, myRoot)
                    if inRange == false then continue end
                    if Config.AimOnlyInFOV and inRange == nil and not isInFOV(aimPt) then continue end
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

-- [V32.1.1] P10: che do aim 180 (nua mat phang truoc) / 360 (moi huong)
local function aimRangeOk(aimPt, myRoot)
    local mode = Config.AimMode or "Off"
    if mode == "360" then return true end
    if mode == "180" then
        if not myRoot then return true end
        local dir = aimPt - myRoot.Position
        if dir.Magnitude < 0.01 then return true end
        return dir.Unit:Dot(myRoot.CFrame.LookVector) >= 0
    end
    return nil
end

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
                local inRange = aimRangeOk(aimPt, myRoot)
                if inRange == nil then inRange = isInFOV(aimPt) end
                if inRange and dist <= (Config.AimRangeStuds or 500) and dist < bestDist then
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

-- [V32.1.1] P10: hook cho skill/M1 - xoay nguoi vao muc tieu roi moi bam chieu
function _V.snapAimNearest(lock)
    local target = findNearestPlayerForAim()
    if not target then return nil end
    snapAimToTarget(target, lock ~= false)
    -- giu khoa lau hon animation chieu de don danh khong lech
    if lock ~= false then
        aimLockUntil = os.clock() + math.max(Config.AimLockDuration or 0.35, 0.55)
    end
    return target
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
    if not basePos then return end
    local offset = TELEPORT_OVERRIDES[islandName] or Vector3.new(0, 5, 0)
    releaseHoverLock()
    _V.travelToPosition(basePos + offset, true)
end

-- ========================================================
-- UI V32.0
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
    local function applyVisual(newState, instant)
        s = newState
        track.BackgroundColor3 = s and COLORS.Red or COLORS.TrackOff
        local goal = s and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        if instant then
            thumb.Position = goal
        else
            thumb:TweenPosition(goal, Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.1, true)
        end
    end

    track.MouseButton1Click:Connect(function()
        applyVisual(not s, false)
        if cb then cb(s) end
    end)
    return card, {
        track = track,
        setState = function(v, fireCb)
            applyVisual(v and true or false, true)
            if fireCb and cb then cb(s) end
        end
    }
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
    return card, { titleLabel = tLbl, descLabel = dLbl }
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

function _V.createStatusCard(parent, title, initialText)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 50)
    card.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
    local st = Instance.new("UIStroke", card)
    st.Color = COLORS.Red
    st.Thickness = 1
    st.Transparency = 0.45

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -16, 0, 16)
    tLbl.Position = UDim2.new(0, 10, 0, 6)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = COLORS.Red
    tLbl.TextSize = 11
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = card

    local vLbl = Instance.new("TextLabel")
    vLbl.Size = UDim2.new(1, -16, 0, 22)
    vLbl.Position = UDim2.new(0, 10, 0, 22)
    vLbl.BackgroundTransparency = 1
    vLbl.Text = initialText or "..."
    vLbl.TextColor3 = COLORS.Text
    vLbl.TextSize = 10
    vLbl.Font = Enum.Font.Gotham
    vLbl.TextXAlignment = Enum.TextXAlignment.Left
    vLbl.TextWrapped = true
    vLbl.Parent = card

    return card, vLbl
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
    logoSub.Text = VERSION .. " FRUIT"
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

    local uiRefreshers = {}
    local function regToggle(parent, cfgKey, icon, title, desc, onChange)
        local _, ctrl = createToggleRow(parent, icon, title, desc, Config[cfgKey], function(v)
            Config[cfgKey] = v
            if onChange then onChange(v) end
        end)
        table.insert(uiRefreshers, function()
            ctrl.setState(Config[cfgKey], false)
        end)
        return ctrl
    end
    local function regSlider(parent, cfgKey, icon, title, minV, maxV, isFloat, onChange)
        local _, ctrl = createSliderRow(parent, icon, title, minV, maxV, Config[cfgKey], function(v)
            Config[cfgKey] = v
            if onChange then onChange(v) end
        end, isFloat)
        table.insert(uiRefreshers, function()
            ctrl.setValue(Config[cfgKey])
        end)
        return ctrl
    end
    local function refreshAllUI()
        for _, fn in ipairs(uiRefreshers) do
            pcall(fn)
        end
        updateFOVCircle()
    end

    -- 1. TRANG CHỦ
    local HomePage = createPage("home")
    createSectionHeader(HomePage, "🏴‍☠️", "NGPHU HUB " .. VERSION .. " - Blox Fruits Edition")
    local _, homeStatusLbl = _V.createStatusCard(HomePage, "📊 Trạng thái trực tiếp", "Đang tải...")
    createActionRow(HomePage, "⚡", "Mở mục Farm & Quest", "Auto Quest Max Lv + Tween Fly + Bring Mob + Auto Skill", function() setTab("combat") end)
    createActionRow(HomePage, "🍬", "Mở mục Farm Candy", "Tab riêng Farm Candy + Min/Max Lv + Đảo tự động + Magic Elf", function() setTab("candy") end)
    createActionRow(HomePage, "🥊", "Mở mục PvP", "Camera Lock + FOV + Silent Aim", function() setTab("pvp") end)
    createActionRow(HomePage, "🌍", "Mở mục Teleport", "13 đảo + Kho Đồ (hỗ trợ Tween Fly / Instant)", function() setTab("move") end)
    createActionRow(HomePage, "⚙", "Mở mục Misc", "Fruit / Rương / Boss / Haki / Stats / Codes / FPS / Server", function() setTab("misc") end)
    createActionRow(HomePage, "👁", "Mở mục Visual", "Fruit ESP (không box) + Chest/NPC ESP + Player ESP", function() setTab("visual") end)

    -- 2. FARM & AUTO QUEST
    local FarmPage = createPage("combat")
    createSectionHeader(FarmPage, "⚡", "Auto Farm Max Level (Quest -> Bay -> Đánh -> Nhận Tiếp)")
    local _, farmStatusLbl = _V.createStatusCard(FarmPage, "🧭 Trạng thái Farm & Quest", "Đang chờ...")

    local maxLvToggleCtrl, candyToggleCtrl, nearestToggleCtrl

    maxLvToggleCtrl = regToggle(FarmPage, "AutoFarmMaxLv", "⚡", "Auto Farm Max Level", "Tự nhận quest -> bay tới quái -> gom & đánh -> xong nhận tiếp", function(v)
        if v then
            Config.AutoFarmCandy = false
            Config.AutoFarmNearest = false
            if candyToggleCtrl then candyToggleCtrl.setState(false, false) end
            if nearestToggleCtrl then nearestToggleCtrl.setState(false, false) end
            farmTarget = nil
            questLastAccept = 0
            questLastAction = 0
        else
            _V.stopTween()
            releaseHoverLock()
        end
    end)

    nearestToggleCtrl = regToggle(FarmPage, "AutoFarmNearest", "⚔", "Auto Farm Quái Gần Nhất", "Tự bay đánh quái gần nhất (không cần quest, cày mastery/drop)", function(v)
        if v then
            Config.AutoFarmMaxLv = false
            Config.AutoFarmCandy = false
            if maxLvToggleCtrl then maxLvToggleCtrl.setState(false, false) end
            if candyToggleCtrl then candyToggleCtrl.setState(false, false) end
            farmTarget = nil
        else
            _V.stopTween()
            releaseHoverLock()
        end
    end)

    regToggle(FarmPage, "AutoSkipSpecialQuest", "🥚", "Auto Skip Quest Sự Kiện", "Tự hủy quest Easter Egg / Collect khi Auto Farm Max Lv")

    createActionRow(FarmPage, "📋", "Test Tự Nhận Quest Ngay", "Thử nhận quest ở đảo gần nhất hoặc theo Level (in log từng bước)", function()
        task.spawn(function()
            if isSpecialQuest() then
                if Config.AutoSkipSpecialQuest then
                    print("[Quest] Đang giữ quest sự kiện -> tự động hủy trước khi nhận quest mới")
                    abandonQuestProRemaster()
                    task.wait(0.4)
                else
                    print("[Quest] Đang giữ quest sự kiện! Bật 'Auto Skip Quest Sự Kiện' hoặc bấm 'Hủy Quest Hiện Tại'.")
                    return
                end
            end
            local playerLv = getPlayerLevel(LocalPlayer)
            local isl = getNearestIslandToPlayer(400)
            if not isl or not isl.questEnemy then
                isl = getIslandForLevel(playerLv)
            end
            if playerLv >= 750 and not getNearestIslandToPlayer(400) then
                isl = findIslandByName("Fountain") or isl
            end
            if isl then
                print(string.format("[Quest] Test nhận quest đảo %s (Lv.%d, target=%s)", isl.name, playerLv, tostring(isl.questEnemy)))
                acceptQuestForIsland(isl)
            else
                print("[Quest] Không xác định được đảo phù hợp.")
            end
        end)
    end)

    createActionRow(FarmPage, "❌", "Hủy Quest Hiện Tại", "Bấm nút X Abandon / gọi remote AbandonQuest", function()
        task.spawn(function()
            abandonQuestProRemaster()
            farmTarget = nil
            _V.lastAcceptedQuestEnemy = nil
            _V.hasActiveQuestFlag = false
            releaseHoverLock()
            _V.stopTween()
            print("[Quest] Đã gửi yêu cầu hủy quest hiện tại.")
        end)
    end)

    createSectionHeader(FarmPage, "✈", "Di Chuyển & Vị Trí Farm (Kiểu Hub Nổi Tiếng)")
    local _, travelRowUI = createActionRow(FarmPage, "✈", "Chế độ di chuyển: " .. Config.TravelMode, "Bấm để chuyển Tween Fly (bay mượt) / Instant TP (tức thời)", function()
        Config.TravelMode = (Config.TravelMode == "Tween") and "Instant" or "Tween"
    end)
    travelRowUI.titleLabel.Text = "Chế độ di chuyển: " .. Config.TravelMode
    local travelBtnCard = travelRowUI.titleLabel.Parent
    travelBtnCard.MouseButton1Click:Connect(function()
        travelRowUI.titleLabel.Text = "Chế độ di chuyển: " .. Config.TravelMode
    end)
    table.insert(uiRefreshers, function()
        travelRowUI.titleLabel.Text = "Chế độ di chuyển: " .. Config.TravelMode
    end)

    regSlider(FarmPage, "TweenSpeed", "🚀", "Tốc Độ Bay (Tween Speed)", 80, 500, false)

    local _, farmPosRowUI = createActionRow(FarmPage, "📍", "Vị trí đứng Farm: " .. Config.FarmPosition, "Bấm đổi: Above (Trên đầu) / Behind (Phía sau) / Below (Dưới)", function()
        if Config.FarmPosition == "Above" then Config.FarmPosition = "Behind"
        elseif Config.FarmPosition == "Behind" then Config.FarmPosition = "Below"
        else Config.FarmPosition = "Above" end
    end)
    farmPosRowUI.titleLabel.Parent.MouseButton1Click:Connect(function()
        farmPosRowUI.titleLabel.Text = "Vị trí đứng Farm: " .. Config.FarmPosition
    end)
    table.insert(uiRefreshers, function()
        farmPosRowUI.titleLabel.Text = "Vị trí đứng Farm: " .. Config.FarmPosition
    end)

    regSlider(FarmPage, "HoverOffset", "🪂", "Khoảng Cách Bay / Hover", 4, 30, true)
    regSlider(FarmPage, "M1Reach", "📏", "Tầm Đánh M1", 4, 20, true)

    createSectionHeader(FarmPage, "🌀", "Gom Quái, Fast Attack & Auto Skill")
    regToggle(FarmPage, "BringMob", "🌀", "Gom Quái (Bring Mob)", "Tự gom quái cùng loại lại 1 chỗ để farm nhanh x3-x5")
    regSlider(FarmPage, "BringMobRange", "📐", "Tầm Gom Quái", 50, 400, false)
    regToggle(FarmPage, "AutoHitboxFarm", "📦", "Auto Hitbox Farm", "Phóng to Hitbox quái để chém trúng 100%")
    regSlider(FarmPage, "HitboxExpandSize", "🔲", "Kích Thước Hitbox", 6, 30, false)
    regToggle(FarmPage, "FastAttack", "⚡", "Fast Attack", "Đánh nhanh liên tục khi bám sát quái")
    regSlider(FarmPage, "AttackDelay", "⏱", "Độ Trễ Đánh (giây)", 0.03, 0.30, true)
    regToggle(FarmPage, "UseEKeyAttack", "⌨", "Nhấn Phím E Khi Đánh", "TẮT mặc định để tránh tương tác nhầm NPC Quest")
    regToggle(FarmPage, "AutoSkillZ", "🅉", "Auto Skill Z", "Tự bấm chiêu Z khi đang farm quái")
    regToggle(FarmPage, "AutoSkillX", "🅧", "Auto Skill X", "Tự bấm chiêu X khi đang farm quái")
    regToggle(FarmPage, "AutoSkillC", "🅒", "Auto Skill C", "Tự bấm chiêu C khi đang farm quái")
    regToggle(FarmPage, "AutoSkillV", "🅥", "Auto Skill V", "Tự bấm chiêu V khi đang farm quái")

    createSectionHeader(FarmPage, "🗡", "Vũ Khí Farm")
    regToggle(FarmPage, "AutoEquipWeapon", "🗡", "Tự trang bị vũ khí", "Tự cầm vũ khí đã chọn khi farm")
    local _, weaponActionUI = createActionRow(FarmPage, "🗡", "Set vũ khí Farm: " .. Config.WeaponType, "Bấm để mở popup Sword / Melee / Fruit / Gun", function()
        if WeaponPopup then WeaponPopup.Visible = not WeaponPopup.Visible end
    end)
    table.insert(uiRefreshers, function()
        weaponActionUI.titleLabel.Text = "Set vũ khí Farm: " .. Config.WeaponType
    end)

    -- 3. TAB RIÊNG: FARM CANDY (ĐÃ TRẢ LẠI ĐẦY ĐỦ!)
    local CandyPage = createPage("candy")
    createSectionHeader(CandyPage, "🍬", "Farm Candy (Tab Riêng - Đầy Đủ Tính Năng)")
    local _, candyStatusLbl = _V.createStatusCard(CandyPage, "🍬 Trạng thái Farm Candy", "Đang chờ...")
    candyToggleCtrl = regToggle(CandyPage, "AutoFarmCandy", "🍬", "Auto Farm Candy", "Tự quét & bay tới quái trong khoảng Level, gom quái và đánh", function(v)
        if v then
            Config.AutoFarmMaxLv = false
            Config.AutoFarmNearest = false
            if maxLvToggleCtrl then maxLvToggleCtrl.setState(false, false) end
            if nearestToggleCtrl then nearestToggleCtrl.setState(false, false) end
            farmTarget = nil
            _V.lastCandyRoamTime = 0
        else
            _V.stopTween()
            releaseHoverLock()
        end
    end)
    regSlider(CandyPage, "CandyMinLevel", "📉", "Candy Level Thấp Nhất", 1, 700, false)
    regSlider(CandyPage, "CandyMaxLevel", "📈", "Candy Level Cao Nhất", 5, 750, false)
    regToggle(CandyPage, "CandySkipBoss", "🚫", "Bỏ Qua Boss Khi Farm Candy", "Chỉ đánh quái thường để farm kẹo nhanh, không kẹt Boss")
    regToggle(CandyPage, "CandyRoamIslands", "🗺", "Tự Đảo Khi Hết Quái Candy", "Nếu hết quái gần đây, tự bay qua đảo Lv thấp để tìm tiếp")
    regToggle(CandyPage, "AutoCandyShop", "🧝", "Auto Magic Elf / Shop Candy", "Định kỳ tìm Magic Elf / remote Candies để check/mua sự kiện")
    createActionRow(CandyPage, "🎁", "Tương Tác Magic Elf / Shop Candy Ngay", "Bay tới NPC sự kiện (Magic Elf/Santa) và mở shop/reroll", function()
        task.spawn(_V.triggerCandyShopNPC)
    end)
    createActionRow(CandyPage, "🌀", "Quét Nhanh Số Quái Candy Hiện Có", "In ra console số lượng quái khớp khoảng Level Candy", function()
        local list = scanCandyNPCs()
        print(string.format("[Candy] Tìm thấy %d quái phù hợp (Lv.%d-%d)", #list, Config.CandyMinLevel, Config.CandyMaxLevel))
    end)

    -- 4. PVP
    local PvPPage = createPage("pvp")
    createSectionHeader(PvPPage, "🥊", "PvP - Camera Lock & Silent Aim (TẮT mặc định)")
    createActionRow(PvPPage, "🔥", "BẬT TẤT CẢ TÍNH NĂNG PVP", "Bật Camera Lock + FOV + Require PvP", function()
        Config.CameraLockEnabled = true
        Config.AimOnlyInFOV = true
        Config.ShowFOVCircle = true
        Config.RequirePvP = true
        refreshAllUI()
        print("[NGPHU HUB] Đã bật tất cả tính năng PvP")
    end)
    regToggle(PvPPage, "CameraLockEnabled", "🎯", "Camera Lock", "Bật/tắt aim camera vào player gần nhất", function(v)
        if not v then camLockTarget = nil end
    end)
    regToggle(PvPPage, "SilentAimEnabled", "⚡", "Silent Aim (Skill Z/X/C/V/F)", "Xoay nhân vật về phía mục tiêu trong FOV khi dùng skill")
    regToggle(PvPPage, "AimOnlyInFOV", "🎯", "Chỉ aim trong FOV", "Chỉ bám mục tiêu trong vòng FOV")
    regSlider(PvPPage, "AimbotFOV", "◎", "Vòng FOV", 10, 360, false, function() updateFOVCircle() end)
    regSlider(PvPPage, "CameraSmooth", "⚡", "Tốc độ Camera Lock", 0.05, 1.0, true)
    regSlider(PvPPage, "CameraLockRange", "📏", "Tầm Camera Lock", 200, 2000, false)
    regToggle(PvPPage, "ShowFOVCircle", "⭕", "Hiển thị vòng FOV", "Bật/tắt vòng tròn FOV", function() updateFOVCircle() end)
    regToggle(PvPPage, "RequirePvP", "🛡", "Chỉ aim PvP", "Chỉ bám mục tiêu đang PvP")
    createActionRow(PvPPage, "🔁", "Aim 180° (nửa mặt trước)", "Khoá mục tiêu trong 180 độ phía trước, bấm lần nữa để tắt", function()
        Config.AimMode = (Config.AimMode == "180") and "Off" or "180"
        print("[Aim] AimMode =", Config.AimMode)
    end)
    createActionRow(PvPPage, "🌐", "Aim 360° (mọi hướng)", "Khoá mục tiêu mọi hướng quanh nhân vật, bỏ qua FOV", function()
        Config.AimMode = (Config.AimMode == "360") and "Off" or "360"
        print("[Aim] AimMode =", Config.AimMode)
    end)
    regSlider(PvPPage, "AimRangeStuds", "📡", "Tầm Aim 180/360", 50, 2000, false)
    regToggle(PvPPage, "SkillAimEnabled", "🗡", "Skill Aim (Z/X/C/V đều dính người)", "Xoay nhân vật vào mục tiêu ngay trước khi bấm skill")

    -- 5. TELEPORT
    local MovePage = createPage("move")
    createSectionHeader(MovePage, "🌍", "Teleport (" .. #Islands .. " Đảo + Kho Đồ)")
    for _, item in ipairs(Islands) do
        -- [V32.1.1] P12: bo qua dao placeholder (pos 0,0,0) de khong TP ve giua bien
        if not item.placeholder then
            local desc = item.minLv > 0 and string.format("Lv %d-%d", item.minLv, item.maxLv) or "Địa điểm đặc biệt"
            createActionRow(MovePage, "🏝️", item.name, desc, function()
                teleportToIsland(item.name, item.pos)
                print("[TP] " .. item.name)
            end)
        end
    end
    createActionRow(MovePage, "🗡", "TP đến Kho Đồ", "Bay/TP tới Weapons Storage", function()
        _V.travelToPosition(KHO_DO_POS + Vector3.new(0, 5, 0), false)
        print("[TP] Kho Đồ (Weapons Storage)")
    end)
    createActionRow(MovePage, "🎒", "Mở Kho Đồ Từ Xa", "Click từ xa vào Weapons Storage", function()
        openInventory(true)
    end)

    -- 6. MISC
    local MiscPage = createPage("misc")
    createSectionHeader(MiscPage, "🍎", "Trái Ác Quỷ (Fruit Utilities)")
    regToggle(MiscPage, "AutoGrabFruit", "🍎", "Auto Nhặt Trái Dưới Đất", "Tự bay tới nhặt trái ác quỷ khi phát hiện spawn")
    regToggle(MiscPage, "AutoStoreFruit", "📥", "Auto Cất Trái (Store Fruit)", "Tự động cất trái trong túi vào kho đồ")
    regToggle(MiscPage, "FruitNotifier", "🔔", "Thông Báo Trái Spawn", "In cảnh báo khi phát hiện trái mới dưới đất")
    createActionRow(MiscPage, "📍", "TP tới Trái gần nhất", "Bay/TP tới trái ác quỷ gần nhất dưới đất", function()
        local nearest, bestDist = nil, math.huge
        local myRoot = getRoot(LocalPlayer)
        local myPos = myRoot and myRoot.Position or Vector3.zero
        for _, entry in ipairs(fruitCache) do
            if entry.obj and entry.obj.Parent then
                local pos = getFruitPosition(entry.obj) or entry.pos
                local d = (pos - myPos).Magnitude
                if d < bestDist then nearest, bestDist = { obj = entry.obj, pos = pos, name = entry.name }, d end
            end
        end
        if nearest then
            _V.travelToPosition(nearest.pos + Vector3.new(0, 4, 0), false)
            print("[Fruit] ✈ Đang bay tới:", nearest.name)
        else
            print("[Fruit] Không tìm thấy trái nào")
        end
    end)
    createActionRow(MiscPage, "🎲", "Random Fruit (Gacha)", "Gọi remote Cousin/Buy mua trái ngẫu nhiên", function()
        task.spawn(_V.randomFruitGacha)
    end)

    createSectionHeader(MiscPage, "📦", "Auto Rương / Boss / Haki")
    regToggle(MiscPage, "AutoChest", "📦", "Auto Rương", "Bay tới rương + nhảy nhận tiền")
    regToggle(MiscPage, "AutoRemoteChest", "🗄️", "Auto Mở Kho Đồ Từ Xa", "Trigger ProximityPrompt/Remote định kỳ")
    regToggle(MiscPage, "AutoBoss", "👹", "Auto Farm Boss", "Tự bay tới và đánh NPC có tên Boss")
    regToggle(MiscPage, "AutoBuso", "🥋", "Auto Buso (Haki Vũ Trang)", "Tự bật Haki vũ trang (MẶC ĐỊNH BẬT)")
    regToggle(MiscPage, "AutoKen", "👁", "Auto Ken (Haki Quan Sát)", "Tự kích hoạt Haki quan sát định kỳ")

    createSectionHeader(MiscPage, "🏃", "Nhân Vật & Di Chuyển")
    regToggle(MiscPage, "NoClip", "👻", "NoClip (Xuyên Tường)", "Đi xuyên vật cản khi bật")
    regToggle(MiscPage, "WalkOnWater", "🌊", "Đi Trên Mặt Nước (Walk On Water)", "Không bị chìm / mất máu khi chạm nước")
    regToggle(MiscPage, "InfiniteJump", "🦘", "Nhảy Vô Hạn (Infinite Jump)", "Nhảy liên tục trên không")
    regToggle(MiscPage, "WalkSpeedEnabled", "💨", "Bật Tốc Độ Chạy", "Ghi đè WalkSpeed nhân vật")
    regSlider(MiscPage, "WalkSpeed", "👟", "Tốc Độ Chạy (WalkSpeed)", 16, 200, false)
    regToggle(MiscPage, "JumpPowerEnabled", "⬆", "Bật Lực Nhảy", "Ghi đè JumpPower nhân vật")
    regSlider(MiscPage, "JumpPower", "🦵", "Lực Nhảy (JumpPower)", 50, 250, false)

    createSectionHeader(MiscPage, "💪", "Auto Nâng Điểm (Stats)")
    regToggle(MiscPage, "AutoStatsEnabled", "💪", "Auto Nâng Điểm", "Tự động cộng điểm khi có điểm dư")
    regSlider(MiscPage, "StatAmount", "➕", "Số Điểm Mỗi Lần", 1, 10, false)
    regToggle(MiscPage, "StatMelee", "🥊", "Melee", "Tự nâng Melee")
    regToggle(MiscPage, "StatDefense", "🛡", "Defense", "Tự nâng Defense")
    regToggle(MiscPage, "StatSword", "🗡", "Sword", "Tự nâng Sword")
    regToggle(MiscPage, "StatGun", "🔫", "Gun", "Tự nâng Gun")
    regToggle(MiscPage, "StatFruit", "🍎", "Fruit", "Tự nâng Demon Fruit")

    createSectionHeader(MiscPage, "🌐", "Codes / FPS / Server / Anti-AFK")
    regToggle(MiscPage, "AntiAFK", "🛡", "Anti AFK (Chuẩn Idled)", "Chống kick khi treo máy, không spam phím Space")
    createActionRow(MiscPage, "🎟", "Redeem All Codes", "Thử nhập toàn bộ code EXP x2 / Reset Stats phổ biến", function()
        task.spawn(_V.redeemAllCodes)
    end)
    createActionRow(MiscPage, "🚀", "FPS Boost / Giảm Lag", "Tắt bóng, hiệu ứng, texture giúp treo máy mượt hơn", function()
        _V.applyFPSBoost()
    end)
    createActionRow(MiscPage, "♻", "Hoàn Tác FPS Boost", "Khôi phục material/texture/hiệu ứng gốc, không cần rejoin", function()
        _V.restoreFPSBoost()
    end)
    createActionRow(MiscPage, "🔄", "Rejoin Server", "Vào lại đúng server hiện tại", function()
        _V.rejoinServer()
    end)
    createActionRow(MiscPage, "🌍", "Server Hop", "Chuyển sang server công khai khác", function()
        _V.serverHop()
    end)

    createSectionHeader(MiscPage, "💾", "Config")
    regToggle(MiscPage, "AutoLoadConfig", "⚡", "Tự Load Config Khi Mở", "Tự động tải file config đã lưu ở lần chạy sau")
    createActionRow(MiscPage, "💾", "Lưu Config", "Lưu toàn bộ cài đặt hiện tại", function()
        saveConfig()
        print("[Config] Đã lưu config!")
    end)
    createActionRow(MiscPage, "📂", "Load Config Đã Lưu", "Tải lại cài đặt & cập nhật toàn bộ nút/thanh trượt", function()
        if loadConfig() then
            refreshAllUI()
            print("[Config] Đã load và đồng bộ UI!")
        end
    end)

    -- 7. VISUAL
    local VisualPage = createPage("visual")
    createSectionHeader(VisualPage, "🍎", "ESP Trái Ác Quỷ (Dưới đất - Không Box)")
    regToggle(VisualPage, "FruitESPEnabled", "🍎", "ESP Trái Ác Quỷ", "Chỉ hiện Tên + Khoảng cách (không box)")
    regToggle(VisualPage, "FruitShowName", "📛", "Hiển thị tên trái", "Tên trái ác quỷ")
    regToggle(VisualPage, "FruitShowDistance", "📏", "Hiển thị khoảng cách", "Khoảng cách tới trái (mét)")

    createSectionHeader(VisualPage, "📦", "ESP Phụ Trợ")
    regToggle(VisualPage, "ChestESPEnabled", "📦", "ESP Rương (Chest ESP)", "Hiện vị trí & khoảng cách rương")
    regToggle(VisualPage, "QuestNPCESP", "❗", "ESP NPC Quest Giver", "Hiện vị trí NPC nhận nhiệm vụ [Q]")
    regToggle(VisualPage, "MobESPEnabled", "👹", "ESP Quái (Mob ESP)", "Hiện tên + khoảng cách quái đang sống [V32.1]")

    createSectionHeader(VisualPage, "👁", "Visual - FULL ESP (All Players)")
    regToggle(VisualPage, "ESPEnabled", "📦", "ESP", "Bật/tắt toàn bộ ESP")
    regToggle(VisualPage, "BoxEnabled", "🔲", "Box ESP", "Khung chữ nhật quanh nhân vật")
    regToggle(VisualPage, "SkeletonEnabled", "🦴", "Skeleton", "Xương nhân vật")
    regToggle(VisualPage, "LineEnabled", "📈", "Snapline", "Đường thẳng từ tâm đến nhân vật")
    regToggle(VisualPage, "ShowLevel", "🔢", "Hiển thị Level", "Level Player (Lv. xx)")
    regToggle(VisualPage, "ShowIsland", "🏝️", "Hiển thị Đảo", "Tên đảo player đang đứng")
    regToggle(VisualPage, "ShowHealth", "❤", "Hiển thị HP", "Thanh máu nhân vật")
    regToggle(VisualPage, "ShowName", "📛", "Hiển thị Tên", "Tên player")
    regToggle(VisualPage, "ShowDistance", "📏", "Hiển thị Khoảng cách", "Khoảng cách tới player (mét)")
    regToggle(VisualPage, "ShowPvPTag", "⚔️", "Hiển thị PvP", "Tag [PvP] / [NoPvP]")

    -- NAV ITEMS (ĐÃ TRẢ LẠI TAB RIÊNG CANDY!)
    addNavItem("home",   "🏠", "Trang Chủ")
    addNavItem("combat", "⚡", "Farm Lv")
    addNavItem("candy",  "🍬", "Farm Candy")
    addNavItem("pvp",    "🥊", "PvP")
    addNavItem("move",   "🌍", "Teleport")
    addNavItem("misc",   "⚙", "Misc")
    addNavItem("visual", "👁", "Visual")

    -- WEAPON POPUP (THÊM GUN + CẬP NHẬT LABEL ĐỘNG)
    local weaponPopup = Instance.new("Frame")
    weaponPopup.Size = UDim2.new(0, 210, 0, 180)
    weaponPopup.Position = UDim2.new(0.5, 220, 0.5, -90)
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
            weaponActionUI.titleLabel.Text = "Set vũ khí Farm: " .. value
            print("[Weapon] Đã chọn: " .. value)
            weaponPopup.Visible = false
        end)
    end

    addWeaponBtn("🗡 Kiếm (Sword)", "Sword", 38)
    addWeaponBtn("🥊 Melee (Đấm tay)", "Melee", 70)
    addWeaponBtn("🍎 Fruit (Trái Ác Quỷ)", "Fruit", 102)
    addWeaponBtn("🔫 Gun (Súng)", "Gun", 134)

    WeaponPopup = weaponPopup

    -- LIVE STATUS UPDATE LOOP
    task.spawn(function()
        while MenuGui and MenuGui.Parent do
            local lv = getPlayerLevel(LocalPlayer)
            local isl = getIslandName(LocalPlayer)
            if homeStatusLbl then
                homeStatusLbl.Text = string.format("Lv.%d | Đảo: %s | Trái đất: %d | %s", lv, isl ~= "" and isl or "?", #fruitCache, _V.farmStatusText)
            end
            if farmStatusLbl then
                farmStatusLbl.Text = string.format("%s\nQuest: %s", _V.farmStatusText, _V.activeQuestDisplayText)
            end
            if candyStatusLbl then
                candyStatusLbl.Text = string.format("Lv.%d-%d | %s", Config.CandyMinLevel, Config.CandyMaxLevel, _V.farmStatusText)
            end
            task.wait(0.4)
        end
    end)

    -- HOTKEY PC: RightControl / RightShift để đóng/mở menu
    UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == Enum.KeyCode.RightControl or input.KeyCode == Enum.KeyCode.RightShift then
            if MainPanel then MainPanel.Visible = not MainPanel.Visible end
        end
    end)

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

-- Auto Load Config nếu lần trước user đã bật AutoLoadConfig
do
    local savedCfg = nil
    pcall(function()
        if isfile and isfile(CFG_FILE) and readfile then
            savedCfg = readfile(CFG_FILE)
        end
    end)
    if savedCfg and savedCfg:find("AutoLoadConfig=true", 1, true) then
        loadConfig()
    end
end

pcall(buildUI)
updateFOVCircle()

print("✅ NGPHU HUB " .. VERSION .. " - AUTO QUEST + FLY FARM + CANDY FARM + FULL BLOX FRUITS đã load!")
print("   - FIX Auto Farm Max Level: nhận quest -> tự đóng dialogue -> bay tới quái -> gom & đánh -> xong nhận tiếp")
print("   - Di chuyển: Tween Fly (chỉnh tốc độ) / Instant TP + NoClip + Walk On Water")
print("   - Tab riêng 🍬 Farm Candy (Min/Max Lv, bỏ Boss, tự đảo, Magic Elf)")
print("   - Blox Fruits Tools: Bring Mob, Auto Skill Z/X/C/V, Fast Attack, Auto Ken, Auto Grab/Store Fruit, Gacha, Redeem Codes, FPS Boost, Rejoin/Hop")
print("   - Phím tắt PC: RightControl / RightShift để mở/đóng menu")
