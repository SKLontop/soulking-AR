-- ==================== SOULKING HUB (dulu MOMO HUB) V31.1 | base V30.3 (FIXED + ARSENAL EXTRAS + TAB AUTO + MAGIC BULLET) ====================
-- V31.1: tab Auto: "Chase Target When Armed" - begitu memegang pisau/senjata (Tool), otomatis TP ke belakang target
--        atau mengejar dengan mulus, lalu menyerang. Prioritas target: terdekat / HP terendah / target terkunci aim.
-- V30.3: Magic Bullet (tab Combat): data "kena apa" pada remote tembakan diganti ke kepala musuh yang dikunci.
--        Hook namecall dirapikan (setnamecallmethod, guard kepala nil, tidak mengubah panggilan executor sendiri).
-- V30.2: tab Auto baru: Auto Shoot (cek tembok, delay, mode), Auto Knife (auto equip, hadap target, cooldown),
--        Auto Reload (tombol R), Auto Equip Weapon, Auto Collect Coins, Auto Rejoin, pilihan Fire Method.
-- V30.1: tab Arsenal + Stats HUD, Weapon ESP, FPS Booster, FOV Changer, Mute Music, Server Hop/Rejoin/Copy ID
-- Theme: Violet #8B5CF6 -> Cyan #06B6D4 | BG #111827
-- Perbaikan: dukungan sentuhan (HP), unload/execute ulang aman, ESP skeleton R15/R6 baru,
-- nama + jarak di bawah pemain, warna highlight, kebocoran koneksi neon, lag Coin ESP/Chams,
-- sinkron keybind <-> toggle, Fly saat respawn, Fullbright restore, Anti AFK benar.

local g = (typeof(getgenv) == "function" and getgenv()) or _G
if type(g.MOMO_UNLOAD) == "function" then pcall(g.MOMO_UNLOAD) end

local P = game:GetService("Players")
local R = game:GetService("RunService")
local W = game:GetService("Workspace")
local L = game:GetService("Lighting")
local U = game:GetService("UserInputService")
local T = game:GetService("TweenService")
local LP = P.LocalPlayer

-- pelacak koneksi & drawing supaya bisa dibersihkan
local Conns, Draws = {}, {}
local function Conn(signal, fn)
    local c = signal:Connect(fn)
    Conns[#Conns + 1] = c
    return c
end
local DrawNew = Drawing.new
local function NewDraw(kind)
    local d = DrawNew(kind)
    Draws[#Draws + 1] = d
    return d
end

local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function isMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

local C = {
    Aim = true, SAim = false, ESP = true, Skeleton = true, Tracers = true, POV = true,
    Kaura = false, Noclip = false, Fly = false, Speed = false, Bhop = true,
    God = false, Rapid = true, AutoReload = true, Fullbright = false, FOV = 250,
    SpeedVal = 60, FlyVal = 70, POVSize = 150,
    ESPColor = Color3.fromRGB(255, 0, 0),
    TracersColor = Color3.fromRGB(255, 0, 0),
    POVColor = Color3.fromRGB(255, 255, 255),
    Rainbow = false,
    Crosshair = false,
    CrosshairType = "Dot",
    CrosshairColor = Color3.fromRGB(255, 255, 255),
    CrosshairSize = 5,
    FOVCircle2 = false,
    FOVCircle2Size = 150,
    FOVCircle2Color = Color3.fromRGB(205, 208, 214),
    TimeChanger = false,
    TimeVal = 14,
    FogRemover = false,
    AmbientCustom = false,
    AmbientColor = Color3.fromRGB(135, 206, 235),
    MuteFootsteps = false,
    HitSound = false,
    HitSoundId = "rbxassetid://4612375927",
    AimSmooth = 0.1,
    AimBone = "Head",
    AimPrediction = 0,
    UITransparency = 0.3,
    WatermarkEnabled = true,
    TriggerBot = false,
    HitboxExpand = false,
    HitboxSize = 5,
    HealthESP = true,
    NameESP = true,
    BoxESP = false,
    Radar = false,
    Chams = false,
    ChamsColor = Color3.fromRGB(255, 0, 0),
    InfJump = false,
    KnifeBot = false,
    KnifeBotRange = 10,
    CoinESP = false,
    AutoRespawn = false,
    Notifs = true, FOVChange = false, FOVVal = 90, FPSBoost = false, NoParticles = false,
    AntiAFK = false,
    NeonWeapons = false,
    NeonGlow = true,
    NeonHueSpeed = 0.6,
    MagicBullet = false, MagicChance = 100,
    -- V30.2: tab Auto
    AutoShoot = false, AutoShootMode = "Crosshair", AutoShootRadius = 18, AutoShootDist = 600,
    AutoShootDelay = 0, AutoShootInterval = 70, AutoShootWall = true, AutoShootSkipKnife = true,
    AutoKnife = false, AutoKnifeRange = 12, AutoKnifeDelay = 250, AutoKnifeFace = true,
    AutoKnifeWall = false, AutoKnifeEquip = true, AutoKnifeBack = true,
    FireMethod = "Activate",
    AutoReload2 = false, AutoEquip = false, AutoEquipSlot = 1,
    AutoCoins = false, AutoCoinRadius = 120, AutoRejoin = false,
    -- V31.1: Chase Target When Armed
    ChaseArmed = false, ChaseWeapon = "Any Weapon", ChaseMode = "Teleport Behind", ChasePriority = "Nearest",
    ChaseRange = 300, ChaseDist = 4, ChaseSpeed = 60, ChaseAttack = true,
    KB = {
        Fly = Enum.KeyCode.F,
        Speed = Enum.KeyCode.G,
        Noclip = Enum.KeyCode.N,
        Aimbot = Enum.KeyCode.H,
    }
}

pcall(function() setfpscap(999) end)

local function isEnemy(v)
    if v == LP then return false end
    return v.Team == nil or LP.Team == nil or v.Team ~= LP.Team
end

local function getBonePart(char, bone)
    if bone == "Head" then return char:FindFirstChild("Head")
    elseif bone == "Torso" then return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso")
    else return char:FindFirstChild("HumanoidRootPart") end
end

local function getTarget()
    local closest, dist = nil, C.FOV
    local center = Vector2.new(W.CurrentCamera.ViewportSize.X/2, W.CurrentCamera.ViewportSize.Y/2)
    for _, v in pairs(P:GetPlayers()) do
        if v ~= LP and isEnemy(v) and v.Character then
            local bone = getBonePart(v.Character, C.AimBone)
            if bone then
                local sp, onScr = W.CurrentCamera:WorldToViewportPoint(bone.Position)
                if onScr and (Vector2.new(sp.X, sp.Y) - center).Magnitude < dist then
                    dist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    closest = v
                end
            end
        end
    end
    return closest
end

-- ===== Magic Bullet + Silent Aim =====
-- Magic Bullet bekerja kalau game menghitung "kena" dari data yang dikirim client (remote tembakan membawa
-- part yang kena + posisi). Yang diganti hanya remote yang namanya mengandung kata kunci di bawah.
-- Kalau game-mu memakai nama remote lain, cari namanya dengan Remote Spy lalu tambahkan ke daftar ini.
local MAGIC_KEYS = { "hit", "shoot", "fire", "bullet", "damage", "shot" }
local function looksLikeShot(remote)
    local n = remote.Name:lower()
    for _, k in ipairs(MAGIC_KEYS) do
        if n:find(k, 1, true) then return true end
    end
    return false
end

-- ganti part yang kena / posisi tabrakan jadi kepala target (nilai di tabel disalin, tabel game tidak diubah)
local function magicValue(v, head, camPos, depth)
    local tv = typeof(v)
    if tv == "Instance" then
        if v:IsA("BasePart") and not (LP.Character and v:IsDescendantOf(LP.Character)) then return head, true end
        return v, false
    elseif tv == "Vector3" then
        local mag = v.Magnitude
        if mag > 0.98 and mag < 1.02 then return v, false end      -- vektor arah (ternormalisasi)
        if (v - camPos).Magnitude < 8 then return v, false end     -- titik asal tembakan (dekat kamera)
        return head.Position, true
    elseif tv == "CFrame" then
        if (v.Position - camPos).Magnitude < 8 then return v, false end
        return CFrame.new(head.Position), true
    elseif tv == "table" and depth < 2 then
        local out, changed = {}, false
        for k, x in pairs(v) do
            local nx, c = magicValue(x, head, camPos, depth + 1)
            out[k] = nx
            changed = changed or c
        end
        return out, changed
    end
    return v, false
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local m = getnamecallmethod()
    if m == "Kick" or m == "Ban" then return nil end
    if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance"
        and (C.SAim or C.MagicBullet) and not (checkcaller and checkcaller()) then
        local t = getTarget()
        local head = t and t.Character and t.Character:FindFirstChild("Head")
        if head then
            local args = table.pack(...)
            local changed = false
            if C.MagicBullet and looksLikeShot(self) and math.random(100) <= C.MagicChance then
                local camPos = W.CurrentCamera.CFrame.Position
                for i = 1, args.n do
                    local nv, c = magicValue(args[i], head, camPos, 0)
                    args[i] = nv
                    changed = changed or c
                end
            elseif C.SAim then
                for i = 1, args.n do
                    local v = args[i]
                    if typeof(v) == "CFrame" then
                        args[i] = CFrame.new(W.CurrentCamera.CFrame.Position, head.Position)
                        changed = true
                    elseif typeof(v) == "Vector3" then
                        args[i] = head.Position
                        changed = true
                    end
                end
            end
            if changed then
                -- getTarget() memanggil method lain; kembalikan nama method sebelum memanggil fungsi asli
                if setnamecallmethod then setnamecallmethod(m) end
                return oldNamecall(self, table.unpack(args, 1, args.n))
            end
        end
        if setnamecallmethod then setnamecallmethod(m) end
    end
    return oldNamecall(self, ...)
end)

pcall(function() if game.CoreGui:FindFirstChild("MomoHub") then game.CoreGui.MomoHub:Destroy() end end)
if LP:WaitForChild("PlayerGui"):FindFirstChild("MomoHub") then LP.PlayerGui.MomoHub:Destroy() end
local SG = Instance.new("ScreenGui", LP:WaitForChild("PlayerGui"))
SG.Name = "MomoHub"
SG.ResetOnSpawn = false
SG.IgnoreGuiInset = true

-- THEME
local BgDark   = Color3.fromRGB(9, 9, 11)
local Accent   = Color3.fromRGB(205, 208, 214)
local Accent2  = Color3.fromRGB(130, 135, 145)
local DarkGrey = Color3.fromRGB(24, 24, 28)
local OnText   = Color3.fromRGB(255, 255, 255)

local UIX = {} -- pembantu tampilan (chrome, notifikasi)
function UIX.chrome(parent, rot)
    local gr = Instance.new("UIGradient", parent)
    gr.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 247, 250)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(105, 109, 118)),
        ColorSequenceKeypoint.new(0.6, Color3.fromRGB(232, 234, 240)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(88, 92, 100))
    })
    gr.Rotation = rot or 45
    return gr
end
function UIX.spin(gr, secs)
    T:Create(gr, TweenInfo.new(secs or 6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = gr.Rotation + 360}):Play()
end

UIX.gui = Instance.new("ScreenGui", LP:WaitForChild("PlayerGui"))
UIX.gui.Name = "SoulKingToast"
UIX.gui.ResetOnSpawn = false
UIX.gui.IgnoreGuiInset = true
UIX.gui.DisplayOrder = 100
UIX.active = 0
function UIX.notify(title, text, dur)
    if C.Notifs == false then return end
    dur = dur or 3
    local slot = UIX.active
    UIX.active += 1
    local card = Instance.new("Frame", UIX.gui)
    card.Size = UDim2.new(0, 290, 0, 60)
    card.AnchorPoint = Vector2.new(0.5, 0)
    card.Position = UDim2.new(0.5, 0, 0, -80)
    card.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
    card.BackgroundTransparency = 0.05
    card.BorderSizePixel = 0
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
    local st = Instance.new("UIStroke", card)
    st.Thickness = 2
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    UIX.spin(UIX.chrome(st, 0), 4)
    local ic = Instance.new("TextLabel", card)
    ic.Size = UDim2.new(0, 34, 0, 34)
    ic.Position = UDim2.new(0, 12, 0.5, -17)
    ic.BackgroundColor3 = Color3.fromRGB(215, 218, 224)
    ic.Text = "✓"
    ic.TextColor3 = Color3.fromRGB(10, 10, 12)
    ic.Font = Enum.Font.GothamBlack
    ic.TextSize = 18
    Instance.new("UICorner", ic).CornerRadius = UDim.new(1, 0)
    local t1 = Instance.new("TextLabel", card)
    t1.Size = UDim2.new(1, -66, 0, 20)
    t1.Position = UDim2.new(0, 56, 0, 10)
    t1.BackgroundTransparency = 1
    t1.Text = title
    t1.TextColor3 = Color3.fromRGB(245, 245, 248)
    t1.Font = Enum.Font.GothamBold
    t1.TextSize = 14
    t1.TextXAlignment = Enum.TextXAlignment.Left
    local t2 = Instance.new("TextLabel", card)
    t2.Size = UDim2.new(1, -66, 0, 18)
    t2.Position = UDim2.new(0, 56, 0, 31)
    t2.BackgroundTransparency = 1
    t2.Text = text
    t2.TextColor3 = Color3.fromRGB(165, 168, 176)
    t2.Font = Enum.Font.Gotham
    t2.TextSize = 12
    t2.TextXAlignment = Enum.TextXAlignment.Left
    local barBg = Instance.new("Frame", card)
    barBg.Size = UDim2.new(1, -28, 0, 2)
    barBg.Position = UDim2.new(0, 14, 1, -6)
    barBg.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
    barBg.BorderSizePixel = 0
    local bar = Instance.new("Frame", barBg)
    bar.Size = UDim2.new(1, 0, 1, 0)
    bar.BackgroundColor3 = Color3.fromRGB(215, 218, 224)
    bar.BorderSizePixel = 0
    T:Create(card, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        {Position = UDim2.new(0.5, 0, 0, 24 + slot * 68)}):Play()
    T:Create(bar, TweenInfo.new(dur, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 1, 0)}):Play()
    task.delay(dur, function()
        T:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {Position = UDim2.new(0.5, 0, 0, -80)}):Play()
        task.wait(0.4)
        card:Destroy()
        UIX.active = math.max(0, UIX.active - 1)
    end)
end

-- Logo M
local function createLogo(parent, zIndex)
    zIndex = zIndex or 1
    local bg = Instance.new("Frame")
    bg.Name = "Logo"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = BgDark
    bg.BorderSizePixel = 0
    bg.ZIndex = zIndex
    bg.Parent = parent
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0.2, 0)
    local thick = 18
    local function seg(ax, ay, bx, by)
        local dx, dy = bx - ax, by - ay
        local len = math.sqrt(dx*dx + dy*dy)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Position = UDim2.new((ax + bx) / 400, 0, (ay + by) / 400, 0)
        f.Size = UDim2.new(thick / 200, 0, (len + thick) / 200, 0)
        f.Rotation = math.deg(math.atan2(-dx, dy))
        f.BackgroundColor3 = Color3.new(1, 1, 1)
        f.BorderSizePixel = 0
        f.ZIndex = zIndex + 1
        f.Parent = bg
        Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
        local gr = Instance.new("UIGradient", f)
        gr.Rotation = 90
        gr.Color = ColorSequence.new(
            Accent:Lerp(Accent2, math.clamp((ax + ay) / 400, 0, 1)),
            Accent:Lerp(Accent2, math.clamp((bx + by) / 400, 0, 1))
        )
    end
    seg(45, 140, 45, 60)
    seg(55, 50, 100, 100)
    seg(100, 100, 145, 50)
    seg(155, 60, 155, 140)
    return bg
end

-- Drawings
local POV = NewDraw("Circle")
POV.Thickness = 1
POV.Filled = false
POV.Visible = true

local POV2 = NewDraw("Circle")
POV2.Thickness = 1.5
POV2.Filled = false
POV2.Visible = false

local CrossDot = NewDraw("Circle")
CrossDot.Filled = true
CrossDot.Radius = 3
CrossDot.Visible = false

local CrossLines = {}
for i = 1, 4 do
    CrossLines[i] = NewDraw("Line")
    CrossLines[i].Thickness = 1.5
    CrossLines[i].Visible = false
end

-- Watermark
local WMLabel = Instance.new("TextLabel", SG)
WMLabel.Size = UDim2.new(0, 300, 0, 24)
WMLabel.Position = UDim2.new(0, 10, 0, 10)
WMLabel.BackgroundColor3 = BgDark
WMLabel.BackgroundTransparency = 0.3
WMLabel.TextColor3 = Accent2
WMLabel.Font = Enum.Font.GothamBold
WMLabel.TextSize = 12
WMLabel.Text = "SOULKING HUB"
WMLabel.TextXAlignment = Enum.TextXAlignment.Left
Instance.new("UICorner", WMLabel).CornerRadius = UDim.new(0, 4)
Instance.new("UIPadding", WMLabel).PaddingLeft = UDim.new(0, 8)
WMLabel.Visible = C.WatermarkEnabled

-- Hit Sound
local HitSFX = Instance.new("Sound", SG)
HitSFX.SoundId = C.HitSoundId
HitSFX.Volume = 1

-- ==================== ESP SETUP ====================
local espF = Instance.new("Folder", SG)
espF.Name = "ESP_Highlights"
local D = {}

local function initEsp(v)
    if v == LP or D[v.Name] then return end
    local line = NewDraw("Line")
    line.Visible = false
    line.Thickness = 1.5
    local skeletonLines = {}
    for i = 1, 15 do
        local sLine = NewDraw("Line")
        sLine.Thickness = 2
        sLine.Visible = false
        skeletonLines[i] = sLine
    end
    local headCircle = NewDraw("Circle")
    headCircle.Thickness = 2
    headCircle.NumSides = 24
    headCircle.Filled = false
    headCircle.Visible = false

    local hl = Instance.new("Highlight", espF)
    hl.FillTransparency = 0.6
    hl.OutlineTransparency = 0.1
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Enabled = false

    local hbBg = NewDraw("Line")
    hbBg.Thickness = 4
    hbBg.Color = Color3.fromRGB(30, 30, 30)
    hbBg.Visible = false
    local hbFill = NewDraw("Line")
    hbFill.Thickness = 2
    hbFill.Visible = false

    local nameDraw = NewDraw("Text")
    nameDraw.Size = 14
    nameDraw.Font = Drawing.Fonts.UI
    nameDraw.Center = true
    nameDraw.Color = Color3.fromRGB(255, 255, 255)
    nameDraw.Outline = true
    nameDraw.OutlineColor = Color3.fromRGB(0, 0, 0)
    nameDraw.Visible = false

    local distDraw = NewDraw("Text")
    distDraw.Size = 12
    distDraw.Font = Drawing.Fonts.UI
    distDraw.Center = true
    distDraw.Color = Color3.fromRGB(200, 200, 200)
    distDraw.Outline = true
    distDraw.OutlineColor = Color3.fromRGB(0, 0, 0)
    distDraw.Visible = false

    local box = {}
    for i = 1, 4 do
        local bl = NewDraw("Line")
        bl.Thickness = 1.5
        bl.Visible = false
        box[i] = bl
    end

    D[v.Name] = {
        line = line, skeleton = skeletonLines, head = headCircle, hl = hl,
        hbBg = hbBg, hbFill = hbFill, nameDraw = nameDraw, distDraw = distDraw, box = box
    }
end

local function hideEsp(d)
    d.line.Visible = false
    for _, l in pairs(d.skeleton) do l.Visible = false end
    d.head.Visible = false
    d.hl.Enabled = false
    d.hbBg.Visible = false
    d.hbFill.Visible = false
    d.nameDraw.Visible = false
    d.distDraw.Visible = false
    for _, b in pairs(d.box) do b.Visible = false end
end

for _, v in pairs(P:GetPlayers()) do initEsp(v) end
Conn(P.PlayerAdded, initEsp)
Conn(P.PlayerRemoving, function(v)
    local d = D[v.Name]
    if d then
        pcall(function()
            d.line:Remove(); d.head:Remove(); d.hbBg:Remove(); d.hbFill:Remove()
            d.nameDraw:Remove(); d.distDraw:Remove()
            for _, l in pairs(d.skeleton) do l:Remove() end
            for _, b in pairs(d.box) do b:Remove() end
            d.hl:Destroy()
        end)
        D[v.Name] = nil
    end
end)

-- ==================== SKELETON ====================
local R15_BONES = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}

-- kembalikan daftar pasangan titik dunia untuk rig R15 atau R6
local function skeletonSegments(char)
    local segs = {}
    if char:FindFirstChild("UpperTorso") then
        for _, b in ipairs(R15_BONES) do
            local a, c = char:FindFirstChild(b[1]), char:FindFirstChild(b[2])
            if a and c then segs[#segs + 1] = {a.Position, c.Position} end
        end
    else
        local torso = char:FindFirstChild("Torso")
        local head = char:FindFirstChild("Head")
        if not (torso and head) then return segs end
        local tc = torso.CFrame
        local neck = tc * Vector3.new(0, 1, 0)
        local pelvis = tc * Vector3.new(0, -1, 0)
        segs[#segs + 1] = {head.Position, neck}
        segs[#segs + 1] = {neck, pelvis}
        local la, ra = char:FindFirstChild("Left Arm"), char:FindFirstChild("Right Arm")
        local ll, rl = char:FindFirstChild("Left Leg"), char:FindFirstChild("Right Leg")
        if la then segs[#segs + 1] = {tc * Vector3.new(-1, 0.8, 0), la.CFrame * Vector3.new(0, -1, 0)} end
        if ra then segs[#segs + 1] = {tc * Vector3.new(1, 0.8, 0), ra.CFrame * Vector3.new(0, -1, 0)} end
        if ll then segs[#segs + 1] = {tc * Vector3.new(-0.5, -1, 0), ll.CFrame * Vector3.new(0, -1, 0)} end
        if rl then segs[#segs + 1] = {tc * Vector3.new(0.5, -1, 0), rl.CFrame * Vector3.new(0, -1, 0)} end
    end
    return segs
end

local function w2s(cam, pos)
    local sp = cam:WorldToViewportPoint(pos)
    return Vector2.new(sp.X, sp.Y), sp.Z > 0
end

local function drawSkeleton(cam, data, char, color)
    local segs = skeletonSegments(char)
    for i, line in ipairs(data.skeleton) do
        local s = segs[i]
        if s then
            local a, az = w2s(cam, s[1])
            local b, bz = w2s(cam, s[2])
            if az and bz then
                line.From, line.To, line.Color, line.Visible = a, b, color, true
            else
                line.Visible = false
            end
        else
            line.Visible = false
        end
    end
    local head = char:FindFirstChild("Head")
    if head then
        local c, cz = w2s(cam, head.Position)
        local top = w2s(cam, head.Position + Vector3.new(0, head.Size.Y / 2, 0))
        if cz then
            data.head.Position = c
            data.head.Radius = math.max(2, math.abs(c.Y - top.Y))
            data.head.Color = color
            data.head.Visible = true
        else
            data.head.Visible = false
        end
    else
        data.head.Visible = false
    end
end

-- ==================== RADAR UI (bisa digeser, dukung sentuhan) ====================
local RadarSize = 180
local RadarFrame = Instance.new("Frame", SG)
RadarFrame.Size = UDim2.new(0, RadarSize, 0, RadarSize)
RadarFrame.Position = UDim2.new(1, -RadarSize - 16, 0, 16)
RadarFrame.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
RadarFrame.BackgroundTransparency = 0.15
RadarFrame.BorderSizePixel = 0
RadarFrame.Visible = false
RadarFrame.ClipsDescendants = true
Instance.new("UICorner", RadarFrame).CornerRadius = UDim.new(1, 0)
local RadarStroke = Instance.new("UIStroke", RadarFrame)
RadarStroke.Color = Accent
RadarStroke.Thickness = 1.5
RadarStroke.Transparency = 0.3

local function makeRadarLine(parent, vertical, transp)
    local l = Instance.new("Frame", parent)
    l.BackgroundColor3 = Accent
    l.BackgroundTransparency = transp
    l.BorderSizePixel = 0
    if vertical then
        l.Position = UDim2.new(0.5, 0, 0, 0)
        l.Size = UDim2.new(0, 1, 1, 0)
    else
        l.Position = UDim2.new(0, 0, 0.5, 0)
        l.Size = UDim2.new(1, 0, 0, 1)
    end
end
makeRadarLine(RadarFrame, true, 0.75)
makeRadarLine(RadarFrame, false, 0.75)

local RadarLabel = Instance.new("TextLabel", RadarFrame)
RadarLabel.Size = UDim2.new(1, 0, 0, 16)
RadarLabel.Position = UDim2.new(0, 0, 0, 2)
RadarLabel.BackgroundTransparency = 1
RadarLabel.Text = "RADAR"
RadarLabel.TextColor3 = Accent2
RadarLabel.Font = Enum.Font.GothamBold
RadarLabel.TextSize = 10

local SelfDot = Instance.new("Frame", RadarFrame)
SelfDot.Size = UDim2.new(0, 6, 0, 6)
SelfDot.Position = UDim2.new(0.5, -3, 0.5, -3)
SelfDot.BackgroundColor3 = Accent2
SelfDot.BorderSizePixel = 0
Instance.new("UICorner", SelfDot).CornerRadius = UDim.new(1, 0)
SelfDot.ZIndex = 3

local radarDotPool = {}
for i = 1, 20 do
    local dot = Instance.new("Frame", RadarFrame)
    dot.Size = UDim2.new(0, 6, 0, 6)
    dot.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    dot.BorderSizePixel = 0
    dot.Visible = false
    dot.ZIndex = 4
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    radarDotPool[i] = dot
end

local radarDragging, radarDragStart, radarStartPos
RadarFrame.InputBegan:Connect(function(input)
    if isPress(input) then
        radarDragging = true
        radarDragStart = input.Position
        radarStartPos = RadarFrame.Position
    end
end)
Conn(U.InputChanged, function(input)
    if radarDragging and isMove(input) then
        local delta = input.Position - radarDragStart
        RadarFrame.Position = UDim2.new(
            radarStartPos.X.Scale, radarStartPos.X.Offset + delta.X,
            radarStartPos.Y.Scale, radarStartPos.Y.Offset + delta.Y
        )
    end
end)
Conn(U.InputEnded, function(input)
    if isPress(input) then radarDragging = false end
end)

-- ==================== MAIN WINDOW ====================
local Main = Instance.new("Frame", SG)
Main.Size = UDim2.new(0, 540, 0, 390)
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.Active = true -- jangan teruskan sentuhan ke kamera game
Main.BackgroundColor3 = BgDark
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 14)
local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Accent
MainStroke.Thickness = 2.5
MainStroke.Transparency = 0.05
UIX.spin(UIX.chrome(MainStroke, 0), 6)
Main.BackgroundTransparency = C.UITransparency

local MainGrad = Instance.new("UIGradient", Main)
MainGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 24, 28)),
    ColorSequenceKeypoint.new(1, BgDark)
})
MainGrad.Rotation = 135

local Top = Instance.new("Frame", Main)
Top.Size = UDim2.new(1, 0, 0, 50)
Top.BackgroundColor3 = BgDark
Top.BorderSizePixel = 0
Instance.new("UICorner", Top).CornerRadius = UDim.new(0, 14)
Top.Active = true
-- area geser: tombol transparan di belakang judul/logo (lebih andal di Android)
local DragHandle = Instance.new("TextButton", Top)
DragHandle.Size = UDim2.new(1, 0, 1, 0)
DragHandle.BackgroundTransparency = 1
DragHandle.Text = ""
DragHandle.AutoButtonColor = false
local TopGrad = Instance.new("UIGradient", Top)
TopGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(46, 46, 54)),
    ColorSequenceKeypoint.new(0.5, BgDark),
    ColorSequenceKeypoint.new(1, BgDark)
})

local AccentLine = Instance.new("Frame", Top)
AccentLine.Size = UDim2.new(1, 0, 0, 1)
AccentLine.Position = UDim2.new(0, 0, 1, -1)
AccentLine.BackgroundColor3 = Accent
AccentLine.BorderSizePixel = 0
local AccentLineGrad = Instance.new("UIGradient", AccentLine)
AccentLineGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0,0,0)),
    ColorSequenceKeypoint.new(0.2, Accent),
    ColorSequenceKeypoint.new(0.8, Accent2),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0,0,0))
})

local LogoBox = Instance.new("Frame", Top)
LogoBox.Size = UDim2.new(0, 36, 0, 36)
LogoBox.Position = UDim2.new(0, 10, 0.5, -18)
LogoBox.BackgroundTransparency = 1
LogoBox.BorderSizePixel = 0
createLogo(LogoBox, 2)

local TitleFrame = Instance.new("Frame", Top)
TitleFrame.Size = UDim2.new(1, -140, 1, 0)
TitleFrame.Position = UDim2.new(0, 54, 0, 0)
TitleFrame.BackgroundTransparency = 1

local Title = Instance.new("TextLabel", TitleFrame)
Title.Size = UDim2.new(1, 0, 0.55, 0)
Title.BackgroundTransparency = 1
Title.Text = "SOULKING HUB"
Title.TextColor3 = OnText
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 17
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.TextColor3 = Color3.new(1, 1, 1)
UIX.chrome(Title, 0)

local SubTitle = Instance.new("TextLabel", TitleFrame)
SubTitle.Size = UDim2.new(1, 0, 0.45, 0)
SubTitle.Position = UDim2.new(0, 0, 0.55, 0)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "Premium  •  Arsenal Edition"
SubTitle.TextColor3 = Accent2
SubTitle.Font = Enum.Font.Gotham
SubTitle.TextSize = 11
SubTitle.TextXAlignment = Enum.TextXAlignment.Left

-- ===== tombol bar atas: minimize (jadi ikon) dan tutup =====
local function topBtn(txt, xOff, bg, fg)
    local b = Instance.new("TextButton", Top)
    b.Size = UDim2.new(0, 30, 0, 30)
    b.Position = UDim2.new(1, xOff, 0.5, -15)
    b.BackgroundColor3 = bg
    b.Text = txt
    b.TextColor3 = fg
    b.Font = Enum.Font.GothamBold
    b.TextSize = 16
    b.AutoButtonColor = false
    Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
    local st = Instance.new("UIStroke", b)
    st.Color = fg
    st.Thickness = 1
    st.Transparency = 0.55
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    return b
end
local MinBtn = topBtn("–", -78, Color3.fromRGB(28, 28, 32), Accent)
local CloseBtn = topBtn("X", -42, Color3.fromRGB(46, 20, 20), Color3.fromRGB(255, 90, 90))

-- skala otomatis supaya muat di layar HP
local UIS = Instance.new("UIScale", Main)
local function fitUI()
    local vp = W.CurrentCamera.ViewportSize
    UIS.Scale = math.clamp(math.min((vp.X - 24) / 540, (vp.Y - 24) / 390), 0.55, 1)
end
fitUI()
Conn(W.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fitUI)

-- ikon minimize: bulat chrome, bisa digeser, ketuk untuk membuka
local IconBtn = Instance.new("TextButton", SG)
IconBtn.Size = UDim2.new(0, 58, 0, 58)
IconBtn.Position = UDim2.new(0, 16, 0, 16)
IconBtn.BackgroundColor3 = BgDark
IconBtn.Text = ""
IconBtn.Visible = false
IconBtn.AutoButtonColor = false
IconBtn.BorderSizePixel = 0
Instance.new("UICorner", IconBtn).CornerRadius = UDim.new(1, 0)
local IconStroke = Instance.new("UIStroke", IconBtn)
IconStroke.Thickness = 3
IconStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
UIX.spin(UIX.chrome(IconStroke, 0), 4)
local iconLogo = createLogo(IconBtn, 1)
iconLogo.Size = UDim2.new(0.74, 0, 0.74, 0)
iconLogo.Position = UDim2.new(0.13, 0, 0.13, 0)
iconLogo.BackgroundTransparency = 1
for _, d in ipairs(iconLogo:GetChildren()) do
    if d:IsA("UICorner") then d.CornerRadius = UDim.new(1, 0) end
end

local PulseRing = Instance.new("Frame", IconBtn)
PulseRing.AnchorPoint = Vector2.new(0.5, 0.5)
PulseRing.Position = UDim2.new(0.5, 0, 0.5, 0)
PulseRing.Size = UDim2.new(1, 0, 1, 0)
PulseRing.BackgroundTransparency = 1
PulseRing.BorderSizePixel = 0
Instance.new("UICorner", PulseRing).CornerRadius = UDim.new(1, 0)
local PulseStroke = Instance.new("UIStroke", PulseRing)
PulseStroke.Color = Accent
PulseStroke.Thickness = 2
PulseStroke.Transparency = 1

local alive = true
task.spawn(function()
    while alive do
        task.wait(1.6)
        if IconBtn.Visible then
            PulseRing.Size = UDim2.new(1, 0, 1, 0)
            PulseStroke.Transparency = 0.1
            T:Create(PulseRing, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1.5, 0, 1.5, 0)}):Play()
            T:Create(PulseStroke, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 1}):Play()
        end
    end
end)

local function setOpen(open)
    if open then
        Main.Visible = true
        IconBtn.Visible = false
        local base = UIS.Scale
        UIS.Scale = base * 0.88
        T:Create(UIS, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = base}):Play()
    else
        Main.Visible = false
        IconBtn.Visible = true
    end
end

MinBtn.MouseButton1Click:Connect(function() setOpen(false) end)

local closeArmed = false -- ketuk dua kali untuk menutup (unload)
CloseBtn.MouseButton1Click:Connect(function()
    if closeArmed then
        if g.MOMO_UNLOAD then g.MOMO_UNLOAD() end
        return
    end
    closeArmed = true
    CloseBtn.Text = "?"
    task.delay(2, function()
        closeArmed = false
        if CloseBtn.Parent then CloseBtn.Text = "X" end
    end)
end)

-- geser ikon (lacak input yang sama); ketuk tanpa geser = buka menu
local iconInput, iconStart, iconPos, iconMoved = nil, nil, nil, false
IconBtn.InputBegan:Connect(function(i)
    if isPress(i) then
        iconInput, iconStart, iconPos, iconMoved = i, i.Position, IconBtn.Position, false
    end
end)
Conn(U.InputChanged, function(i)
    if iconInput and (i == iconInput or (iconInput.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then
        local d = i.Position - iconStart
        if d.Magnitude > 6 then iconMoved = true end
        if iconMoved then
            IconBtn.Position = UDim2.new(iconPos.X.Scale, iconPos.X.Offset + d.X, iconPos.Y.Scale, iconPos.Y.Offset + d.Y)
        end
    end
end)
Conn(U.InputEnded, function(i)
    if iconInput and (i == iconInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
        iconInput = nil
        if not iconMoved then setOpen(true) end
    end
end)
-- RightShift = buka/tutup menu (keyboard)
Conn(U.InputBegan, function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.RightShift then setOpen(not Main.Visible) end
end)

-- Sidebar
local TabF = Instance.new("Frame", Main)
TabF.Size = UDim2.new(0, 115, 1, -50)
TabF.Position = UDim2.new(0, 0, 0, 50)
TabF.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
TabF.BorderSizePixel = 0
local SidebarLine = Instance.new("Frame", TabF)
SidebarLine.Size = UDim2.new(0, 1, 1, 0)
SidebarLine.Position = UDim2.new(1, -1, 0, 0)
SidebarLine.BackgroundColor3 = Accent
SidebarLine.BorderSizePixel = 0
local SidebarLineGrad = Instance.new("UIGradient", SidebarLine)
SidebarLineGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0,0,0)),
    ColorSequenceKeypoint.new(0.3, Accent),
    ColorSequenceKeypoint.new(0.7, Accent2),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0,0,0))
})
SidebarLineGrad.Rotation = 90

local Scroll = Instance.new("ScrollingFrame", Main)
Scroll.Size = UDim2.new(1, -124, 1, -60)
Scroll.Position = UDim2.new(0, 120, 0, 55)
Scroll.BackgroundTransparency = 1
Scroll.ScrollBarThickness = 2
Scroll.ScrollBarImageColor3 = Accent
Scroll.BorderSizePixel = 0
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
local ScrollPad = Instance.new("UIPadding", Scroll)
ScrollPad.PaddingTop = UDim.new(0, 4)
ScrollPad.PaddingRight = UDim.new(0, 4)
Instance.new("UIListLayout", Scroll).Padding = UDim.new(0, 7)

local function polish(f)
    local st = Instance.new("UIStroke", f)
    st.Color = Accent
    st.Transparency = 0.82
    st.Thickness = 1
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
end

local tabs = {Home = {}, Combat = {}, Move = {}, Visuals = {}, Arsenal = {}, Auto = {}, Settings = {}}

local function switchTab(name)
    for _, v in pairs(Scroll:GetChildren()) do
        if v:IsA("Frame") or v:IsA("TextButton") then v.Visible = false end
    end
    for _, v in pairs(tabs[name]) do v.Visible = true end
end

local tabIcons = {Home = "⌂", Combat = "⚔", Move = "🏃", Visuals = "👁", Arsenal = "🎯", Auto = "🤖", Settings = "⚙"}
local tabNames = {"Home", "Combat", "Move", "Visuals", "Arsenal", "Auto", "Settings"}
local tabBtns = {}

local function makeTab(n, y)
    local wrapper = Instance.new("Frame", TabF)
    wrapper.Size = UDim2.new(1, -8, 0, 38)
    wrapper.Position = UDim2.new(0, 4, 0, y)
    wrapper.BackgroundTransparency = 1
    wrapper.BorderSizePixel = 0
    Instance.new("UICorner", wrapper).CornerRadius = UDim.new(0, 8)

    local indicator = Instance.new("Frame", wrapper)
    indicator.Size = UDim2.new(0, 3, 0.7, 0)
    indicator.Position = UDim2.new(0, 0, 0.15, 0)
    indicator.BackgroundColor3 = Accent2
    indicator.BorderSizePixel = 0
    indicator.Visible = false
    Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)

    local b = Instance.new("TextButton", wrapper)
    b.Size = UDim2.new(1, 0, 1, 0)
    b.BackgroundColor3 = Accent
    b.BackgroundTransparency = 1
    b.Text = ""
    b.BorderSizePixel = 0
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)

    local iconLbl = Instance.new("TextLabel", b)
    iconLbl.Size = UDim2.new(0, 24, 1, 0)
    iconLbl.Position = UDim2.new(0, 10, 0, 0)
    iconLbl.BackgroundTransparency = 1
    iconLbl.Text = tabIcons[n] or "•"
    iconLbl.TextColor3 = Color3.fromRGB(120, 120, 120)
    iconLbl.Font = Enum.Font.GothamBold
    iconLbl.TextSize = 14

    local nameLbl = Instance.new("TextLabel", b)
    nameLbl.Size = UDim2.new(1, -38, 1, 0)
    nameLbl.Position = UDim2.new(0, 36, 0, 0)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = n
    nameLbl.TextColor3 = Color3.fromRGB(130, 130, 130)
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left

    b.MouseButton1Click:Connect(function()
        switchTab(n)
        for _, data in pairs(tabBtns) do
            T:Create(data.btn, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
            T:Create(data.icon, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(120,120,120)}):Play()
            T:Create(data.name, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(130,130,130)}):Play()
            data.indicator.Visible = false
        end
        T:Create(b, TweenInfo.new(0.2), {BackgroundTransparency = 0.8}):Play()
        T:Create(iconLbl, TweenInfo.new(0.2), {TextColor3 = OnText}):Play()
        T:Create(nameLbl, TweenInfo.new(0.2), {TextColor3 = OnText}):Play()
        indicator.Visible = true
    end)

    tabBtns[n] = {btn = b, icon = iconLbl, name = nameLbl, indicator = indicator}
end

for i, name in ipairs(tabNames) do
    makeTab(name, (i-1)*44 + 10)
end

-- ==================== BUILDER UI ====================
local TOGGET = {}
local TOG = {} -- TOG[nama](state) = ubah toggle + jalankan callback (dipakai keybind)

local function makeTog(n, tab, def, cb)
    local f = Instance.new("TextButton", Scroll)
    f.Size = UDim2.new(1, 0, 0, 35)
    f.BackgroundColor3 = DarkGrey
    f.BackgroundTransparency = 0.3
    f.Text = ""
    f.Visible = false
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    polish(f)
    local lbl = Instance.new("TextLabel", f)
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = n
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    local ind = Instance.new("Frame", f)
    ind.Size = UDim2.new(0, 36, 0, 18)
    ind.Position = UDim2.new(1, -48, 0.5, -9)
    ind.BackgroundColor3 = def and Accent or Color3.fromRGB(60,60,60)
    ind.BorderSizePixel = 0
    Instance.new("UICorner", ind).CornerRadius = UDim.new(1, 0)
    local dot = Instance.new("Frame", ind)
    dot.Size = UDim2.new(0, 14, 0, 14)
    dot.Position = def and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    dot.BackgroundColor3 = def and Color3.fromRGB(12, 12, 14) or Color3.fromRGB(150,150,150)
    dot.BorderSizePixel = 0
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    local s = def
    local function setState(v)
        s = v
        T:Create(ind, TweenInfo.new(0.2), {BackgroundColor3 = s and Accent or Color3.fromRGB(60,60,60)}):Play()
        T:Create(dot, TweenInfo.new(0.2), {
            Position = s and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
            BackgroundColor3 = s and Color3.fromRGB(12, 12, 14) or Color3.fromRGB(150,150,150)
        }):Play()
        cb(s)
    end
    f.MouseButton1Click:Connect(function() setState(not s) end)
    TOG[n] = setState
    TOGGET[n] = function() return s end
    table.insert(tabs[tab], f)
    return f
end

local function makeButton(n, tab, cb)
    local f = Instance.new("TextButton", Scroll)
    f.Size = UDim2.new(1, 0, 0, 35)
    f.BackgroundColor3 = Accent
    f.BackgroundTransparency = 0.5
    f.Text = n
    f.TextColor3 = OnText
    f.Font = Enum.Font.GothamBold
    f.TextSize = 13
    f.Visible = false
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    polish(f)
    f.MouseButton1Click:Connect(cb)
    table.insert(tabs[tab], f)
    return f
end

local function makeSlider(n, tab, min, max, def, cb)
    local f = Instance.new("Frame", Scroll)
    f.Size = UDim2.new(1, 0, 0, 44)
    f.BackgroundColor3 = DarkGrey
    f.BackgroundTransparency = 0.3
    f.Visible = false
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    polish(f)
    local lbl = Instance.new("TextLabel", f)
    lbl.Size = UDim2.new(1, -12, 0.5, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = n .. ": " .. def
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    local bar = Instance.new("Frame", f)
    bar.Size = UDim2.new(1, -24, 0, 4)
    bar.Position = UDim2.new(0, 12, 1, -10)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((def-min)/(max-min), 0, 1, 0)
    fill.BackgroundColor3 = Accent
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    Instance.new("UIGradient", fill).Color = ColorSequence.new(Accent, Accent2)
    local dragging = false
    local function update(x)
        local percent = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * percent)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        lbl.Text = n .. ": " .. val
        cb(val)
    end
    f.InputBegan:Connect(function(input)
        if isPress(input) then dragging = true; update(input.Position.X) end
    end)
    Conn(U.InputChanged, function(input)
        if dragging and isMove(input) then update(input.Position.X) end
    end)
    Conn(U.InputEnded, function(input)
        if isPress(input) then dragging = false end
    end)
    table.insert(tabs[tab], f)
    return f
end

local function makeDropdown(n, tab, options, def, cb)
    local f = Instance.new("Frame", Scroll)
    f.Size = UDim2.new(1, 0, 0, 35)
    f.BackgroundColor3 = DarkGrey
    f.BackgroundTransparency = 0.3
    f.Visible = false
    f.ClipsDescendants = false
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    polish(f)
    local lbl = Instance.new("TextLabel", f)
    lbl.Size = UDim2.new(0.5, 0, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = n
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    local btn = Instance.new("TextButton", f)
    btn.Size = UDim2.new(0, 110, 0, 25)
    btn.Position = UDim2.new(1, -120, 0.5, -12)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
    btn.Text = def
    btn.TextColor3 = Accent2
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    -- pilihan hanya muncul saat dibuka: kartu memanjang supaya tidak terpotong
    local open = false
    local optFrames = {}
    local function relayout()
        f.Size = UDim2.new(1, 0, 0, open and (40 + #options * 27) or 35)
        for _, v in pairs(optFrames) do v.Visible = open end
    end
    for i, opt in ipairs(options) do
        local ob = Instance.new("TextButton", f)
        ob.Size = UDim2.new(0, 110, 0, 25)
        ob.Position = UDim2.new(1, -120, 0, 37 + (i-1)*27)
        ob.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
        ob.Text = opt
        ob.TextColor3 = Color3.fromRGB(220,220,220)
        ob.Font = Enum.Font.Gotham
        ob.TextSize = 12
        ob.Visible = false
        Instance.new("UICorner", ob).CornerRadius = UDim.new(0, 5)
        ob.MouseButton1Click:Connect(function()
            btn.Text = opt
            cb(opt)
            open = false
            relayout()
        end)
        table.insert(optFrames, ob)
    end
    btn.MouseButton1Click:Connect(function()
        open = not open
        relayout()
    end)
    table.insert(tabs[tab], f)
    return f
end

local Colors = {
    Color3.fromRGB(255, 0, 0), Color3.fromRGB(0, 255, 0), Color3.fromRGB(0, 0, 255),
    Color3.fromRGB(255, 255, 0), Color3.fromRGB(255, 0, 255), Color3.fromRGB(0, 255, 255),
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 208, 214)
}
local function makeColor(n, tab, def, cb)
    local f = Instance.new("TextButton", Scroll)
    f.Size = UDim2.new(1, 0, 0, 35)
    f.BackgroundColor3 = DarkGrey
    f.BackgroundTransparency = 0.3
    f.Text = ""
    f.Visible = false
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    polish(f)
    local lbl = Instance.new("TextLabel", f)
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = n
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    local ind = Instance.new("Frame", f)
    ind.Size = UDim2.new(0, 20, 0, 20)
    ind.Position = UDim2.new(1, -40, 0.5, -10)
    ind.BackgroundColor3 = def
    Instance.new("UICorner", ind).CornerRadius = UDim.new(1, 0)
    local idx = 0
    for i, c in ipairs(Colors) do if c == def then idx = i end end
    f.MouseButton1Click:Connect(function()
        idx = idx % #Colors + 1
        ind.BackgroundColor3 = Colors[idx]
        cb(Colors[idx])
    end)
    table.insert(tabs[tab], f)
    return f
end

local function makeKeybind(n, tab, key, cb)
    local f = Instance.new("Frame", Scroll)
    f.Size = UDim2.new(1, 0, 0, 35)
    f.BackgroundColor3 = DarkGrey
    f.BackgroundTransparency = 0.3
    f.Visible = false
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    polish(f)
    local lbl = Instance.new("TextLabel", f)
    lbl.Size = UDim2.new(0.6, 0, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = n
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    local btn = Instance.new("TextButton", f)
    btn.Size = UDim2.new(0, 80, 0, 24)
    btn.Position = UDim2.new(1, -90, 0.5, -12)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
    btn.Text = (tostring(key):gsub("Enum.KeyCode.", ""))
    btn.TextColor3 = Accent2
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    local waiting = false
    btn.MouseButton1Click:Connect(function()
        btn.Text = "..."
        btn.TextColor3 = Color3.fromRGB(255,255,100)
        waiting = true
    end)
    Conn(U.InputBegan, function(input, gp)
        if waiting and not gp and input.UserInputType == Enum.UserInputType.Keyboard then
            waiting = false
            btn.Text = (tostring(input.KeyCode):gsub("Enum.KeyCode.", ""))
            btn.TextColor3 = Accent2
            cb(input.KeyCode)
        end
    end)
    table.insert(tabs[tab], f)
end

-- ==================== NEON WEAPONS ====================
local neonParts, neonConns, neonHighlights, neonRoots = {}, {}, {}, {}
local lastNeonScan = 0

local function newNeonHighlight(p)
    local hl = Instance.new("Highlight")
    hl.FillTransparency = 0.6
    hl.OutlineTransparency = 0.2
    hl.OutlineColor = Color3.new(1,1,1)
    hl.FillColor = Color3.new(1,1,1)
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = p
    hl.Parent = SG
    neonHighlights[p] = hl
end

local function applyNeonPart(p)
    if not p or not p:IsA("BasePart") or neonParts[p] then return end
    neonParts[p] = math.random()
    p.Material = Enum.Material.Neon
    if C.NeonGlow then newNeonHighlight(p) end
end

local function applyNeonTree(root)
    if not root then return end
    if root:IsA("BasePart") then applyNeonPart(root) end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("BasePart") then applyNeonPart(d) end
    end
    if not neonRoots[root] then -- sambungkan listener hanya sekali per model
        neonRoots[root] = true
        table.insert(neonConns, root.DescendantAdded:Connect(function(d)
            if d:IsA("BasePart") and C.NeonWeapons then applyNeonPart(d) end
        end))
    end
end

local function clearNeon()
    for p in pairs(neonParts) do
        if p and p.Parent then p.Material = Enum.Material.SmoothPlastic end
    end
    for _, hl in pairs(neonHighlights) do if hl then hl:Destroy() end end
    for _, c in ipairs(neonConns) do pcall(function() c:Disconnect() end) end
    neonParts, neonHighlights, neonConns, neonRoots = {}, {}, {}, {}
end

-- ==================== CHAMS (dengan restore) ====================
local chamsCache = {}
local lastChams = 0
local function restoreChams()
    for p, o in pairs(chamsCache) do
        if p and p.Parent then p.Color, p.Material = o[1], o[2] end
    end
    chamsCache = {}
end

-- ==================== FLY ====================
local FlyConn, FlyVel, FlyGyro
local flyUp, flyDown = false, false

-- tombol naik / turun di layar (untuk Android), hanya tampil saat Fly aktif
local function makeFlyBtn(txt, yOff, setter)
    local b = Instance.new("TextButton", SG)
    b.Size = UDim2.new(0, 58, 0, 58)
    b.Position = UDim2.new(1, -84, 0.5, yOff)
    b.BackgroundColor3 = BgDark
    b.BackgroundTransparency = 0.25
    b.Text = txt
    b.TextColor3 = OnText
    b.Font = Enum.Font.GothamBold
    b.TextSize = 24
    b.AutoButtonColor = false
    b.Visible = false
    b.ZIndex = 5
    Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
    local st = Instance.new("UIStroke", b)
    st.Color = Accent2
    st.Thickness = 2
    b.InputBegan:Connect(function(i)
        if isPress(i) then setter(true); b.BackgroundColor3 = Accent end
    end)
    b.InputEnded:Connect(function(i)
        if isPress(i) then setter(false); b.BackgroundColor3 = BgDark end
    end)
    return b
end
local FlyUpBtn = makeFlyBtn("▲", -70, function(v) flyUp = v end)
local FlyDownBtn = makeFlyBtn("▼", 4, function(v) flyDown = v end)

local function stopFly()
    if FlyConn then FlyConn:Disconnect() FlyConn = nil end
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if FlyVel then FlyVel:Destroy() FlyVel = nil end
    if FlyGyro then FlyGyro:Destroy() FlyGyro = nil end
    if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = false end
    flyUp, flyDown = false, false
    FlyUpBtn.Visible, FlyDownBtn.Visible = false, false
end

local function startFly()
    stopFly()
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) then return end
    pcall(function() hrp:SetNetworkOwner(LP) end)

    FlyVel = Instance.new("BodyVelocity")
    FlyVel.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    FlyVel.Velocity = Vector3.zero
    FlyVel.Parent = hrp
    FlyGyro = Instance.new("BodyGyro")
    FlyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    FlyGyro.P = 9000
    FlyGyro.D = 600
    FlyGyro.CFrame = hrp.CFrame
    FlyGyro.Parent = hrp
    hum.PlatformStand = true
    FlyUpBtn.Visible, FlyDownBtn.Visible = true, true

    local vel = Vector3.zero
    FlyConn = Conn(R.RenderStepped, function(dt)
        if not C.Fly or not char.Parent or not hrp.Parent or hum.Health <= 0 then
            stopFly()
            return
        end
        local cam = W.CurrentCamera
        local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
        local flatLook = Vector3.new(look.X, 0, look.Z)
        local flatRight = Vector3.new(right.X, 0, right.Z)
        flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.new(0, 0, -1)
        flatRight = flatRight.Magnitude > 0.01 and flatRight.Unit or Vector3.new(1, 0, 0)

        -- joystick (Android) / WASD: dibaca dari MoveDirection, lalu diarahkan mengikuti kamera
        -- sehingga menekan joystick maju sambil melihat ke atas = terbang naik
        local md = hum.MoveDirection
        local fwd, side = md:Dot(flatLook), md:Dot(flatRight)
        local dir = look * fwd + right * side

        local vert = 0
        if flyUp or U:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then vert += 1 end
        if flyDown or U:IsKeyDown(Enum.KeyCode.LeftShift) then vert -= 1 end
        dir += Vector3.new(0, vert, 0)

        local target = Vector3.zero
        if dir.Magnitude > 0.05 then
            target = dir.Unit * C.FlyVal * math.min(dir.Magnitude, 1)
        end
        -- percepatan halus (tidak patah-patah) dan berhenti dengan mulus
        local alpha = 1 - math.exp(-dt * (target.Magnitude > 0 and 9 or 12))
        vel = vel:Lerp(target, alpha)
        FlyVel.Velocity = vel

        -- badan menghadap arah kamera (hanya kiri-kanan), diputar halus
        FlyGyro.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flatLook)
    end)
end

-- terbang lagi otomatis setelah respawn
Conn(LP.CharacterAdded, function(char)
    if C.Fly then
        char:WaitForChild("HumanoidRootPart", 5)
        task.wait(0.3)
        if C.Fly then startFly() end
    end
end)

-- ==================== TAB: HOME ====================
local function makeCard(tab, h)
    local f = Instance.new("Frame", Scroll)
    f.Size = UDim2.new(1, 0, 0, h)
    f.BackgroundColor3 = DarkGrey
    f.BackgroundTransparency = 0.3
    f.Visible = false
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
    polish(f)
    table.insert(tabs[tab], f)
    return f
end
local function cardText(parent, x, y, w, h, txt, size, font, color)
    local l = Instance.new("TextLabel", parent)
    l.Position = UDim2.fromOffset(x, y)
    l.Size = UDim2.new(1, w, 0, h)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextSize = size
    l.Font = font
    l.TextColor3 = color
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Top
    return l
end

do
    local prof = makeCard("Home", 80)
    local av = Instance.new("ImageLabel", prof)
    av.Size = UDim2.fromOffset(58, 58)
    av.Position = UDim2.fromOffset(12, 11)
    av.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
    local avs = Instance.new("UIStroke", av)
    avs.Thickness = 2
    UIX.spin(UIX.chrome(avs, 0), 5)
    task.spawn(function()
        local ok, img = pcall(function()
            return P:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and av.Parent then av.Image = img end
    end)
    local hour = tonumber(os.date("%H")) or 12
    local greet = hour < 11 and "Selamat pagi" or hour < 15 and "Selamat siang" or hour < 18 and "Selamat sore" or "Selamat malam"
    cardText(prof, 82, 14, -90, 22, greet .. ", " .. LP.DisplayName, 16, Enum.Font.GothamBold, Color3.fromRGB(245, 245, 248))
    cardText(prof, 82, 40, -90, 18, "@" .. LP.Name .. "  •  SOULKING HUB Premium", 12, Enum.Font.Gotham, Color3.fromRGB(150, 153, 162))

    local stats = makeCard("Home", 112)
    cardText(stats, 14, 8, -20, 16, "STATUS", 11, Enum.Font.GothamBold, Accent)
    local statLbl = cardText(stats, 14, 28, -20, 78, "", 13, Enum.Font.Code, Color3.fromRGB(225, 227, 232))

    local info = makeCard("Home", 112)
    cardText(info, 14, 8, -20, 16, "INFO GAME", 11, Enum.Font.GothamBold, Accent)
    local gameName = "Arsenal"
    task.spawn(function()
        local ok, pi = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
        if ok and pi and pi.Name then gameName = pi.Name end
    end)
    local infoLbl = cardText(info, 14, 28, -20, 78, "", 13, Enum.Font.Code, Color3.fromRGB(225, 227, 232))

    local fpsAvg, started = 60, os.clock()
    Conn(R.Heartbeat, function(dt)
        fpsAvg = fpsAvg + (1 / math.max(dt, 0.001) - fpsAvg) * 0.05
    end)
    task.spawn(function()
        while alive do
            local up = math.floor(os.clock() - started)
            local ok, ping = pcall(function() return math.floor(LP:GetNetworkPing() * 1000) end)
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local pos = hrp and string.format("%d, %d, %d", hrp.Position.X, hrp.Position.Y, hrp.Position.Z) or "-"
            statLbl.Text = string.format("FPS      : %d\nPing     : %s ms\nSesi     : %02d:%02d:%02d\nPosisi   : %s",
                math.floor(fpsAvg), ok and ping or "?", up // 3600, up % 3600 // 60, up % 60, pos)
            infoLbl.Text = string.format("Game     : %s\nPlayers  : %d / %d\nServer   : %s\nPlaceId  : %d",
                gameName:sub(1, 22), #P:GetPlayers(), P.MaxPlayers, tostring(game.JobId):sub(1, 8), game.PlaceId)
            task.wait(0.5)
        end
    end)

    local TS = game:GetService("TeleportService")
    makeButton("Rejoin Server", "Home", function()
        UIX.notify("SOULKING HUB", "Rejoin server...", 2)
        if #P:GetPlayers() <= 1 then
            pcall(function() TS:Teleport(game.PlaceId, LP) end)
        else
            pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
        end
    end)
    makeButton("Server Hop", "Home", function()
        UIX.notify("SOULKING HUB", "Mencari server lain...", 2)
        task.spawn(function()
            local ok, body = pcall(function()
                return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
            end)
            local data
            if ok then pcall(function() data = game:GetService("HttpService"):JSONDecode(body) end) end
            if not ok or not data or not data.data then
                UIX.notify("Server Hop gagal", "Executor tidak bisa akses API server", 3)
                return
            end
            local list = {}
            for _, sv in ipairs(data.data) do
                if sv.id ~= game.JobId and sv.playing < sv.maxPlayers then list[#list + 1] = sv end
            end
            if #list == 0 then
                UIX.notify("Server Hop", "Tidak ada server lain yang cocok", 3)
                return
            end
            local pick = list[math.random(1, #list)]
            pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, pick.id, LP) end)
        end)
    end)
    makeButton("Copy Server ID (JobId)", "Home", function()
        if setclipboard then
            setclipboard(game.JobId)
            UIX.notify("Disalin", "JobId server ada di clipboard", 2)
        else
            UIX.notify("Gagal", "Executor tidak mendukung clipboard", 2)
        end
    end)
end

-- ==================== TAB: COMBAT ====================
makeTog("Aimbot", "Combat", C.Aim, function(s) C.Aim = s end)
makeTog("Silent Aim", "Combat", C.SAim, function(s) C.SAim = s end)
makeTog("Kill Aura", "Combat", C.Kaura, function(s) C.Kaura = s end)
makeTog("Rapid Fire", "Combat", C.Rapid, function(s) C.Rapid = s end)
makeSlider("Smooth (1=instant,20=slow)", "Combat", 1, 20, 1, function(v) C.AimSmooth = v/100 end)
makeDropdown("Aim Bone", "Combat", {"Head", "Torso", "HumanoidRootPart"}, "Head", function(v) C.AimBone = v end)
makeSlider("Prediction", "Combat", 0, 20, 0, function(v) C.AimPrediction = v end)
makeTog("Trigger Bot", "Combat", C.TriggerBot, function(s) C.TriggerBot = s end)
makeTog("Hitbox Expander", "Combat", C.HitboxExpand, function(s) C.HitboxExpand = s end)
makeSlider("Hitbox Size", "Combat", 1, 20, C.HitboxSize, function(v) C.HitboxSize = v end)
makeTog("Magic Bullet (Wallbang)", "Combat", C.MagicBullet, function(s) C.MagicBullet = s end)
makeSlider("Magic Hit Chance (%)", "Combat", 10, 100, C.MagicChance, function(v) C.MagicChance = v end)

-- ==================== TAB: MOVE ====================
makeTog("Fly", "Move", C.Fly, function(s)
    C.Fly = s
    if s then startFly() else stopFly() end
end)
makeTog("Speed Hack", "Move", C.Speed, function(s) C.Speed = s end)
makeSlider("Speed Value", "Move", 16, 200, C.SpeedVal, function(v) C.SpeedVal = v end)
makeSlider("Fly Speed", "Move", 20, 300, C.FlyVal, function(v) C.FlyVal = v end)
makeTog("Bhop", "Move", C.Bhop, function(s) C.Bhop = s end)
makeTog("Noclip", "Move", C.Noclip, function(s) C.Noclip = s end)
makeTog("GodMode", "Move", C.God, function(s) C.God = s end)
makeTog("Infinite Jump", "Move", C.InfJump, function(s) C.InfJump = s end)

-- ==================== TAB: VISUALS ====================
local origLight = {Ambient = L.Ambient, OutdoorAmbient = L.OutdoorAmbient, FogEnd = L.FogEnd, FogStart = L.FogStart, ClockTime = L.ClockTime}

makeTog("Wallhack (Highlight)", "Visuals", true, function(s) espF.Parent = s and SG or nil end)
makeColor("ESP Color", "Visuals", C.ESPColor, function(c) C.ESPColor = c end)
makeTog("Tracers", "Visuals", true, function(s) C.Tracers = s end)
makeColor("Tracers Color", "Visuals", C.TracersColor, function(c) C.TracersColor = c end)
makeTog("Skeleton ESP", "Visuals", true, function(s) C.Skeleton = s end)
makeTog("Fullbright", "Visuals", C.Fullbright, function(s)
    C.Fullbright = s
    if s then
        L.Ambient = Color3.fromRGB(178,178,178)
        L.OutdoorAmbient = Color3.fromRGB(178,178,178)
    else
        L.Ambient, L.OutdoorAmbient = origLight.Ambient, origLight.OutdoorAmbient
    end
end)
makeTog("POV Circle", "Visuals", C.POV, function(s) C.POV = s; POV.Visible = s end)
makeSlider("POV Size", "Visuals", 50, 500, C.POVSize, function(v) C.POVSize = v end)
makeColor("POV Color", "Visuals", C.POVColor, function(c) C.POVColor = c end)
makeTog("Rainbow Mode", "Visuals", C.Rainbow, function(s) C.Rainbow = s end)

makeTog("Neon Rainbow Weapons", "Visuals", C.NeonWeapons, function(s)
    C.NeonWeapons = s
    if not s then clearNeon() end
end)
makeTog("Thick Glow (Highlight)", "Visuals", C.NeonGlow, function(s)
    C.NeonGlow = s
    if not s then
        for p, hl in pairs(neonHighlights) do
            if hl then hl:Destroy() end
            neonHighlights[p] = nil
        end
    else
        for p in pairs(neonParts) do
            if p and p.Parent and not neonHighlights[p] then newNeonHighlight(p) end
        end
    end
end)
makeSlider("Neon Hue Speed (1-20)", "Visuals", 1, 20, 6, function(v) C.NeonHueSpeed = v / 10 end)

makeTog("Custom Crosshair", "Visuals", C.Crosshair, function(s)
    C.Crosshair = s
    CrossDot.Visible = s and C.CrosshairType == "Dot"
    for _, l in pairs(CrossLines) do l.Visible = s and C.CrosshairType == "Cross" end
end)
makeDropdown("Crosshair Type", "Visuals", {"Dot", "Cross"}, "Dot", function(v)
    C.CrosshairType = v
    CrossDot.Visible = C.Crosshair and v == "Dot"
    for _, l in pairs(CrossLines) do l.Visible = C.Crosshair and v == "Cross" end
end)
makeColor("Crosshair Color", "Visuals", C.CrosshairColor, function(c)
    C.CrosshairColor = c
    CrossDot.Color = c
    for _, l in pairs(CrossLines) do l.Color = c end
end)
makeSlider("Crosshair Size", "Visuals", 2, 20, C.CrosshairSize, function(v) C.CrosshairSize = v end)

makeTog("Aimbot FOV Circle", "Visuals", C.FOVCircle2, function(s) C.FOVCircle2 = s; POV2.Visible = s end)
makeSlider("Aimbot FOV Size", "Visuals", 50, 500, C.FOVCircle2Size, function(v) C.FOVCircle2Size = v end)
makeColor("Aimbot FOV Color", "Visuals", C.FOVCircle2Color, function(c) C.FOVCircle2Color = c end)

makeTog("Time Changer", "Visuals", C.TimeChanger, function(s)
    C.TimeChanger = s
    if not s then L.ClockTime = origLight.ClockTime end
end)
makeSlider("Time of Day (0-24)", "Visuals", 0, 24, C.TimeVal, function(v) C.TimeVal = v; if C.TimeChanger then L.ClockTime = v end end)
makeTog("Fog Remover", "Visuals", C.FogRemover, function(s)
    C.FogRemover = s
    if s then
        L.FogEnd, L.FogStart = 1e6, 0
    else
        L.FogEnd, L.FogStart = origLight.FogEnd, origLight.FogStart
    end
end)
makeTog("Ambient Customizer", "Visuals", C.AmbientCustom, function(s)
    C.AmbientCustom = s
    if not s and not C.Fullbright then
        L.Ambient, L.OutdoorAmbient = origLight.Ambient, origLight.OutdoorAmbient
    end
end)
makeColor("Ambient Color", "Visuals", C.AmbientColor, function(c)
    C.AmbientColor = c
    if C.AmbientCustom then L.Ambient = c; L.OutdoorAmbient = c end
end)

do
    local fovOrig = 70
    makeTog("Camera FOV Changer", "Visuals", C.FOVChange, function(s)
        C.FOVChange = s
        if s then fovOrig = W.CurrentCamera.FieldOfView else W.CurrentCamera.FieldOfView = fovOrig end
    end)
    makeSlider("Camera FOV", "Visuals", 50, 120, C.FOVVal, function(v) C.FOVVal = v end)
    Conn(R.RenderStepped, function()
        if C.FOVChange then W.CurrentCamera.FieldOfView = C.FOVVal end
    end)

    -- FPS Booster: matikan bayangan & efek pasca-proses, simpan nilai asli lalu kembalikan
    local fxSaved = {}
    local function boostOn()
        fxSaved.shadows = L.GlobalShadows
        L.GlobalShadows = false
        pcall(function() fxSaved.quality = settings().Rendering.QualityLevel; settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        fxSaved.effects = {}
        for _, e in ipairs(L:GetChildren()) do
            if e:IsA("PostEffect") and e.Enabled then
                fxSaved.effects[#fxSaved.effects + 1] = e
                e.Enabled = false
            end
        end
        pcall(function() fxSaved.deco = W.Terrain.Decoration; W.Terrain.Decoration = false end)
    end
    local function boostOff()
        if fxSaved.shadows ~= nil then L.GlobalShadows = fxSaved.shadows end
        if fxSaved.quality then pcall(function() settings().Rendering.QualityLevel = fxSaved.quality end) end
        for _, e in ipairs(fxSaved.effects or {}) do pcall(function() e.Enabled = true end) end
        if fxSaved.deco ~= nil then pcall(function() W.Terrain.Decoration = fxSaved.deco end) end
        fxSaved = {}
    end
    makeTog("FPS Booster", "Visuals", C.FPSBoost, function(s)
        C.FPSBoost = s
        if s then boostOn() else boostOff() end
    end)

    -- Hapus partikel / asap / api (mengurangi lag)
    local parts, partConn = {}, nil
    local function killFx(d)
        if (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Trail")) and d.Enabled then
            parts[#parts + 1] = d
            d.Enabled = false
        end
    end
    local function partsOff()
        if partConn then partConn:Disconnect() partConn = nil end
        for _, d in ipairs(parts) do pcall(function() d.Enabled = true end) end
        parts = {}
    end
    makeTog("Remove Particles", "Visuals", C.NoParticles, function(s)
        C.NoParticles = s
        if s then
            for _, d in ipairs(W:GetDescendants()) do killFx(d) end
            partConn = W.DescendantAdded:Connect(function(d) if C.NoParticles then killFx(d) end end)
        else
            partsOff()
        end
    end)
    UIX.restoreFx = function() pcall(boostOff) pcall(partsOff) end
end

makeTog("Health ESP", "Visuals", C.HealthESP, function(s) C.HealthESP = s end)
makeTog("Name ESP + Jarak", "Visuals", C.NameESP, function(s) C.NameESP = s end)
makeTog("Box ESP 2D", "Visuals", C.BoxESP, function(s) C.BoxESP = s end)
makeTog("Chams", "Visuals", C.Chams, function(s)
    C.Chams = s
    if not s then restoreChams() end
end)
makeColor("Chams Color", "Visuals", C.ChamsColor, function(c) C.ChamsColor = c end)
makeTog("Radar", "Visuals", C.Radar, function(s)
    C.Radar = s
    RadarFrame.Visible = s
end)

-- ==================== TAB: ARSENAL ====================
makeTog("Knife Bot", "Arsenal", C.KnifeBot, function(s) C.KnifeBot = s end)
makeSlider("Knife Range", "Arsenal", 5, 30, C.KnifeBotRange, function(v) C.KnifeBotRange = v end)
makeTog("Coin ESP", "Arsenal", C.CoinESP, function(s)
    C.CoinESP = s
    if not s then
        for _, obj in pairs(W:GetDescendants()) do
            if obj.Name == "_CoinHL" then obj:Destroy() end
        end
    end
end)
makeTog("Auto Respawn", "Arsenal", C.AutoRespawn, function(s) C.AutoRespawn = s end)
makeTog("Anti AFK", "Arsenal", C.AntiAFK, function(s) C.AntiAFK = s end)

-- ==================== TAB: AUTO (V30.2) ====================
-- Semua fitur di tab ini berjalan di loop sendiri (Heartbeat) dan hanya aktif saat togglenya ON.
-- Fire Method "Mouse Click" butuh mouse1click dari executor; kalau tidak ada otomatis pakai Tool:Activate().
do
    local VIM = game:GetService("VirtualInputManager")
    local GuiService = game:GetService("GuiService")
    local TeleportService = game:GetService("TeleportService")

    local function me()
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if char and hum and hrp and hum.Health > 0 then return char, hum, hrp end
    end

    local function isKnife(tool)
        return tool ~= nil and tool:IsA("Tool") and tool.Name:lower():find("knife") ~= nil
    end

    -- tembak / serang sesuai Fire Method
    local function fire(tool)
        if C.FireMethod == "Mouse Click" and mouse1click then
            if pcall(mouse1click) then return end
        end
        if tool then pcall(function() tool:Activate() end) end
    end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.IgnoreWater = true

    -- true kalau tidak ada tembok antara titik 'from' dan part target
    local function visible(from, part, targetChar)
        rayParams.FilterDescendantsInstances = { LP.Character, W.CurrentCamera }
        local hit = W:Raycast(from, part.Position - from, rayParams)
        return hit == nil or hit.Instance:IsDescendantOf(targetChar)
    end

    local function validEnemy(v)
        if v == LP or not isEnemy(v) or not v.Character then return false end
        local hm = v.Character:FindFirstChildOfClass("Humanoid")
        return hm ~= nil and hm.Health > 0 and not v.Character:FindFirstChildOfClass("ForceField")
    end

    -- musuh yang paling dekat ke crosshair (dalam radius piksel)
    local function crosshairTarget(radius, maxDist)
        local cam = W.CurrentCamera
        local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        local best, bestPart, bestD = nil, nil, radius
        for _, v in ipairs(P:GetPlayers()) do
            if validEnemy(v) then
                local part = getBonePart(v.Character, C.AimBone)
                if part and (part.Position - cam.CFrame.Position).Magnitude <= maxDist then
                    local sp, on = cam:WorldToViewportPoint(part.Position)
                    if on then
                        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                        if d < bestD then best, bestPart, bestD = v, part, d end
                    end
                end
            end
        end
        return best, bestPart
    end

    -- ---------- AUTO SHOOT ----------
    local aimSince, lastShot = nil, 0
    Conn(R.Heartbeat, function()
        if not alive or not C.AutoShoot then aimSince = nil return end
        local char = me()
        if not char then aimSince = nil return end
        local tool = char:FindFirstChildWhichIsA("Tool")
        if not tool or (C.AutoShootSkipKnife and isKnife(tool)) then aimSince = nil return end
        local cam = W.CurrentCamera
        local target, part
        if C.AutoShootMode == "Locked Target" then
            local t2 = getTarget()
            if t2 and validEnemy(t2) then
                target, part = t2, getBonePart(t2.Character, C.AimBone)
            end
        else
            target, part = crosshairTarget(C.AutoShootRadius, C.AutoShootDist)
        end
        if not target or not part then aimSince = nil return end
        if C.AutoShootWall and not visible(cam.CFrame.Position, part, target.Character) then aimSince = nil return end
        local now = tick()
        aimSince = aimSince or now
        if (now - aimSince) * 1000 < C.AutoShootDelay then return end
        if (now - lastShot) * 1000 < C.AutoShootInterval then return end
        lastShot = now
        fire(tool)
    end)

    -- ---------- AUTO KNIFE ----------
    local prevTool, lastStab, lastNear = nil, 0, 0
    Conn(R.Heartbeat, function()
        if not alive or not C.AutoKnife then return end
        local char, hum, hrp = me()
        if not char then return end
        local best, bestRoot, bestD
        for _, v in ipairs(P:GetPlayers()) do
            if validEnemy(v) then
                local root = v.Character:FindFirstChild("HumanoidRootPart")
                if root then
                    local d = (root.Position - hrp.Position).Magnitude
                    if d <= C.AutoKnifeRange and (not bestD or d < bestD) then best, bestRoot, bestD = v, root, d end
                end
            end
        end
        local now = tick()
        local held = char:FindFirstChildWhichIsA("Tool")
        if not best then
            -- tidak ada musuh dekat: kembali ke senjata sebelumnya setelah jeda singkat
            if C.AutoKnifeBack and prevTool and held and isKnife(held) and now - lastNear > 0.6 then
                if prevTool.Parent == LP.Backpack then pcall(function() hum:EquipTool(prevTool) end) end
                prevTool = nil
            end
            return
        end
        lastNear = now
        if C.AutoKnifeWall and not visible(hrp.Position, bestRoot, best.Character) then return end
        if not isKnife(held) then
            if not C.AutoKnifeEquip then return end
            local knife
            for _, tl in ipairs(LP.Backpack:GetChildren()) do
                if isKnife(tl) then knife = tl break end
            end
            if not knife then return end
            prevTool = held
            pcall(function() hum:EquipTool(knife) end)
            return
        end
        if C.AutoKnifeFace then
            hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(bestRoot.Position.X, hrp.Position.Y, bestRoot.Position.Z))
        end
        if (now - lastStab) * 1000 >= C.AutoKnifeDelay then
            lastStab = now
            fire(held)
        end
    end)

    -- ---------- CHASE TARGET WHEN ARMED (V31.1) ----------
    -- Begitu karakter memegang pisau/senjata (Tool di tangan), langsung TP ke belakang target atau mengejarnya.
    -- Dilepas / tidak memegang Tool -> berhenti. Target dipertahankan sampai mati atau terlalu jauh.
    local chaseT, lastChaseHit = nil, 0

    local function chaseArmed(tool)
        if not tool then return false end
        if C.ChaseWeapon == "Knife Only" then return isKnife(tool) end
        return true
    end

    local function pickChase(hrp)
        if C.ChasePriority == "Locked Target (Aim)" then
            local t = getTarget()
            if t and validEnemy(t) and t.Character:FindFirstChild("HumanoidRootPart") then return t end
            return nil
        end
        local best, bestScore
        for _, v in ipairs(P:GetPlayers()) do
            if validEnemy(v) then
                local root = v.Character:FindFirstChild("HumanoidRootPart")
                local hm = v.Character:FindFirstChildOfClass("Humanoid")
                if root and hm then
                    local d = (root.Position - hrp.Position).Magnitude
                    if d <= C.ChaseRange then
                        local score = (C.ChasePriority == "Lowest HP") and hm.Health or d
                        if not bestScore or score < bestScore then best, bestScore = v, score end
                    end
                end
            end
        end
        return best
    end

    Conn(R.Heartbeat, function(dt)
        if not alive or not C.ChaseArmed then chaseT = nil return end
        local char, hum, hrp = me()
        if not char then chaseT = nil return end
        if not chaseArmed(char:FindFirstChildWhichIsA("Tool")) then chaseT = nil return end

        -- pertahankan target lama kalau masih valid dan belum terlalu jauh
        if chaseT then
            local r0 = chaseT.Character and chaseT.Character:FindFirstChild("HumanoidRootPart")
            if not validEnemy(chaseT) or not r0 or (r0.Position - hrp.Position).Magnitude > C.ChaseRange * 1.5 then
                chaseT = nil
            end
        end
        if not chaseT then chaseT = pickChase(hrp) end
        if not chaseT then return end
        local root = chaseT.Character:FindFirstChild("HumanoidRootPart")
        if not root then chaseT = nil return end

        local stop = C.ChaseDist
        local dist = (root.Position - hrp.Position).Magnitude
        if C.ChaseMode == "Teleport Behind" then
            local pos = (root.CFrame * CFrame.new(0, 0, stop)).Position
            hrp.CFrame = CFrame.lookAt(pos, Vector3.new(root.Position.X, pos.Y, root.Position.Z))
            hrp.AssemblyLinearVelocity = Vector3.zero
            dist = stop
        else
            -- kejar mulus: bergerak ke arah target dengan kecepatan ChaseSpeed, berhenti di jarak ChaseDist
            if dist > stop then
                local step = math.min(C.ChaseSpeed * dt, dist - stop)
                local newPos = hrp.Position + (root.Position - hrp.Position).Unit * step
                hrp.CFrame = CFrame.lookAt(newPos, Vector3.new(root.Position.X, newPos.Y, root.Position.Z))
                hrp.AssemblyLinearVelocity = Vector3.zero
            else
                hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(root.Position.X, hrp.Position.Y, root.Position.Z))
            end
        end

        -- sudah dekat: serang (jeda & cara menembak mengikuti Knife Delay dan Fire Method di bawah)
        if C.ChaseAttack and dist <= stop + 6 then
            local now = tick()
            if (now - lastChaseHit) * 1000 >= C.AutoKnifeDelay then
                lastChaseHit = now
                fire(char:FindFirstChildWhichIsA("Tool"))
            end
        end
    end)

    -- ---------- AUTO RELOAD (tombol R) ----------
    local function ammoEmpty(tool)
        for _, key in ipairs({ "Ammo", "CurrentAmmo", "ammo", "Clip", "Mag" }) do
            local a = tool:GetAttribute(key)
            if type(a) == "number" and a < 1 then return true end
        end
        for _, v in ipairs(tool:GetDescendants()) do
            if v:IsA("NumberValue") or v:IsA("IntValue") then
                local n = v.Name:lower()
                if (n == "ammo" or n == "currentammo" or n == "clip" or n == "mag") and v.Value < 1 then return true end
            end
        end
        return false
    end
    local reloadAcc, lastReload = 0, 0
    Conn(R.Heartbeat, function(dt)
        if not alive or not C.AutoReload2 then return end
        reloadAcc += dt
        if reloadAcc < 0.25 then return end
        reloadAcc = 0
        local char = me()
        local tool = char and char:FindFirstChildWhichIsA("Tool")
        if not tool or isKnife(tool) or tick() - lastReload < 1.5 then return end
        if ammoEmpty(tool) then
            lastReload = tick()
            task.spawn(function()
                pcall(function()
                    VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                    task.wait(0.05)
                    VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game)
                end)
            end)
        end
    end)

    -- ---------- AUTO EQUIP WEAPON ----------
    local lastEquip = 0
    Conn(R.Heartbeat, function()
        if not alive or not C.AutoEquip then return end
        local now = tick()
        if now - lastEquip < 0.5 then return end
        lastEquip = now
        local char, hum = me()
        if not char or char:FindFirstChildWhichIsA("Tool") then return end
        local list = {}
        for _, tl in ipairs(LP.Backpack:GetChildren()) do
            if tl:IsA("Tool") then list[#list + 1] = tl end
        end
        if #list == 0 then return end
        local pick = list[math.clamp(math.floor(C.AutoEquipSlot), 1, #list)]
        pcall(function() hum:EquipTool(pick) end)
    end)

    -- ---------- AUTO COLLECT COINS ----------
    local coinCache, lastScan, lastTake = {}, 0, 0
    Conn(R.Heartbeat, function()
        if not alive or not C.AutoCoins then return end
        local char, hum, hrp = me()
        if not char then return end
        local now = tick()
        if now - lastScan > 3 then
            lastScan = now
            coinCache = {}
            for _, obj in ipairs(W:GetDescendants()) do
                if obj:IsA("BasePart") then
                    local nm = obj.Name:lower()
                    if nm:find("coin") or nm:find("medal") then coinCache[#coinCache + 1] = obj end
                end
            end
        end
        if now - lastTake < 0.2 then return end
        local best, bestD
        for i = #coinCache, 1, -1 do
            local c = coinCache[i]
            if not c.Parent then
                table.remove(coinCache, i)
            else
                local d = (c.Position - hrp.Position).Magnitude
                if d <= C.AutoCoinRadius and (not bestD or d < bestD) then best, bestD = c, d end
            end
        end
        if not best then return end
        lastTake = now
        if firetouchinterest then
            pcall(function()
                firetouchinterest(hrp, best, 0)
                firetouchinterest(hrp, best, 1)
            end)
        else
            -- tanpa firetouchinterest: pindah sebentar ke koin lalu kembali
            local old = hrp.CFrame
            hrp.CFrame = best.CFrame
            task.delay(0.15, function() if hrp.Parent then hrp.CFrame = old end end)
        end
    end)

    -- ---------- AUTO REJOIN ----------
    local rejoining = false
    Conn(GuiService.ErrorMessageChanged, function(msg)
        if not alive or not C.AutoRejoin or rejoining or not msg or msg == "" then return end
        rejoining = true
        task.delay(3, function()
            pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
            task.wait(10)
            rejoining = false
        end)
    end)
end

makeTog("Auto Shoot", "Auto", C.AutoShoot, function(s) C.AutoShoot = s end)
makeDropdown("Shoot Mode", "Auto", {"Crosshair", "Locked Target"}, C.AutoShootMode, function(v) C.AutoShootMode = v end)
makeSlider("Trigger Radius (px)", "Auto", 5, 80, C.AutoShootRadius, function(v) C.AutoShootRadius = v end)
makeSlider("Max Distance", "Auto", 50, 1500, C.AutoShootDist, function(v) C.AutoShootDist = v end)
makeSlider("Shoot Delay (ms)", "Auto", 0, 500, C.AutoShootDelay, function(v) C.AutoShootDelay = v end)
makeSlider("Fire Interval (ms)", "Auto", 20, 500, C.AutoShootInterval, function(v) C.AutoShootInterval = v end)
makeTog("Wall Check (Shoot)", "Auto", C.AutoShootWall, function(s) C.AutoShootWall = s end)
makeTog("Skip Shoot When Holding Knife", "Auto", C.AutoShootSkipKnife, function(s) C.AutoShootSkipKnife = s end)
makeDropdown("Fire Method", "Auto", {"Activate", "Mouse Click"}, C.FireMethod, function(v) C.FireMethod = v end)

makeTog("Auto Knife", "Auto", C.AutoKnife, function(s) C.AutoKnife = s end)
makeSlider("Knife Range (Auto)", "Auto", 3, 30, C.AutoKnifeRange, function(v) C.AutoKnifeRange = v end)
makeSlider("Knife Delay (ms)", "Auto", 50, 1000, C.AutoKnifeDelay, function(v) C.AutoKnifeDelay = v end)
makeTog("Knife Face Target", "Auto", C.AutoKnifeFace, function(s) C.AutoKnifeFace = s end)
makeTog("Knife Wall Check", "Auto", C.AutoKnifeWall, function(s) C.AutoKnifeWall = s end)
makeTog("Auto Equip Knife", "Auto", C.AutoKnifeEquip, function(s) C.AutoKnifeEquip = s end)
makeTog("Switch Back To Weapon", "Auto", C.AutoKnifeBack, function(s) C.AutoKnifeBack = s end)

makeTog("Chase Target When Armed", "Auto", C.ChaseArmed, function(s) C.ChaseArmed = s end)
makeDropdown("Chase Weapon", "Auto", {"Any Weapon", "Knife Only"}, C.ChaseWeapon, function(v) C.ChaseWeapon = v end)
makeDropdown("Chase Mode", "Auto", {"Teleport Behind", "Smooth Chase"}, C.ChaseMode, function(v) C.ChaseMode = v end)
makeDropdown("Chase Priority", "Auto", {"Nearest", "Lowest HP", "Locked Target (Aim)"}, C.ChasePriority, function(v) C.ChasePriority = v end)
makeSlider("Chase Range", "Auto", 50, 2000, C.ChaseRange, function(v) C.ChaseRange = v end)
makeSlider("Chase Distance", "Auto", 2, 15, C.ChaseDist, function(v) C.ChaseDist = v end)
makeSlider("Chase Speed (Smooth)", "Auto", 16, 150, C.ChaseSpeed, function(v) C.ChaseSpeed = v end)
makeTog("Attack While Chasing", "Auto", C.ChaseAttack, function(s) C.ChaseAttack = s end)

makeTog("Auto Reload (Key R)", "Auto", C.AutoReload2, function(s) C.AutoReload2 = s end)
makeTog("Auto Equip Weapon", "Auto", C.AutoEquip, function(s) C.AutoEquip = s end)
makeSlider("Equip Slot", "Auto", 1, 5, C.AutoEquipSlot, function(v) C.AutoEquipSlot = v end)
makeTog("Auto Collect Coins", "Auto", C.AutoCoins, function(s) C.AutoCoins = s end)
makeSlider("Coin Radius", "Auto", 20, 500, C.AutoCoinRadius, function(v) C.AutoCoinRadius = v end)
makeTog("Auto Rejoin (Kick/Disconnect)", "Auto", C.AutoRejoin, function(s) C.AutoRejoin = s end)

-- ==================== TAB: SETTINGS ====================
makeTog("Watermark", "Settings", C.WatermarkEnabled, function(s) C.WatermarkEnabled = s; WMLabel.Visible = s end)
makeTog("Notifications", "Settings", C.Notifs, function(s) C.Notifs = s end)
makeButton("Reset UI Position", "Settings", function()
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    IconBtn.Position = UDim2.new(0, 16, 0, 16)
    UIX.notify("SOULKING HUB", "Posisi UI di-reset", 2)
end)
do
    local FILE = "SoulKingHub_toggles.json"
    makeButton("Save Toggles", "Settings", function()
        local data = {}
        for name, get in pairs(TOGGET) do data[name] = get() end
        local ok = writefile and pcall(function() writefile(FILE, game:GetService("HttpService"):JSONEncode(data)) end)
        UIX.notify(ok and "Tersimpan" or "Gagal menyimpan", ok and "Pengaturan toggle disimpan" or "Executor tidak bisa menulis file", 2)
    end)
    makeButton("Load Toggles", "Settings", function()
        local ok, data = pcall(function()
            return game:GetService("HttpService"):JSONDecode(readfile(FILE))
        end)
        if not ok then UIX.notify("Gagal memuat", "Belum ada file tersimpan", 2) return end
        for name, v in pairs(data) do
            if TOG[name] and TOGGET[name] and TOGGET[name]() ~= v then TOG[name](v) end
        end
        UIX.notify("Dimuat", "Pengaturan toggle dipulihkan", 2)
    end)
end
makeTog("Hit Sound", "Settings", C.HitSound, function(s) C.HitSound = s end)
makeTog("Mute Footsteps", "Settings", C.MuteFootsteps, function(s)
    C.MuteFootsteps = s
    if LP.Character then
        for _, v in pairs(LP.Character:GetDescendants()) do
            if v:IsA("Sound") and (v.Name == "FootstepSound" or v.Name == "Running" or v.Name == "Splash" or v.Name:lower():find("step")) then
                v.Volume = s and 0 or 0.5
            end
        end
    end
end)
makeSlider("UI Transparency", "Settings", 0, 9, 3, function(v)
    C.UITransparency = v/10
    Main.BackgroundTransparency = v/10
end)

local kbDefaults = {
    Fly = Enum.KeyCode.F, Speed = Enum.KeyCode.G, Noclip = Enum.KeyCode.N, Aimbot = Enum.KeyCode.H,
}
for _, name in ipairs({"Fly", "Speed", "Noclip", "Aimbot"}) do
    makeKeybind("Keybind: " .. name, "Settings", kbDefaults[name], function(key) C.KB[name] = key end)
end

-- tombol pintas sekarang ikut mengubah tampilan toggle (dan menjalankan Fly dengan benar)
Conn(U.InputBegan, function(input, gp)
    if gp then return end
    if input.KeyCode == C.KB.Fly then TOG["Fly"](not C.Fly)
    elseif input.KeyCode == C.KB.Speed then TOG["Speed Hack"](not C.Speed)
    elseif input.KeyCode == C.KB.Noclip then TOG["Noclip"](not C.Noclip)
    elseif input.KeyCode == C.KB.Aimbot then TOG["Aimbot"](not C.Aim)
    end
end)

-- Geser jendela lewat bar atas (lacak input yang sama: aman untuk jari & mouse)
local winInput, winStart, winPos
DragHandle.InputBegan:Connect(function(input)
    if isPress(input) then winInput, winStart, winPos = input, input.Position, Main.Position end
end)
Conn(U.InputChanged, function(input)
    if winInput and (input == winInput or (winInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
        local d = input.Position - winStart
        Main.Position = UDim2.new(winPos.X.Scale, winPos.X.Offset + d.X, winPos.Y.Scale, winPos.Y.Offset + d.Y)
    end
end)
Conn(U.InputEnded, function(input)
    if winInput and (input == winInput or input.UserInputType == Enum.UserInputType.MouseButton1) then winInput = nil end
end)

-- Anti AFK yang benar: simulasi input saat Roblox menganggap idle
local VirtualUser = game:GetService("VirtualUser")
Conn(LP.Idled, function()
    if C.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

-- ==================== RENDER LOOP ====================
local lastDmgHealth = {}
local lastFrameTick = tick()
local lastCoin = 0
local respawning = false

Conn(R.RenderStepped, function()
    local nowTick = tick()
    local fps = math.floor(1 / math.max(nowTick - lastFrameTick, 0.001))
    lastFrameTick = nowTick
    local cam = W.CurrentCamera

    local finalESP = C.ESPColor
    local finalTracers = C.TracersColor
    local finalPOV = C.POVColor
    if C.Rainbow then
        local rc = Color3.fromHSV(tick() % 1, 1, 1)
        finalESP = rc; finalTracers = rc; finalPOV = rc
    end

    local center = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)

    if C.POV then
        POV.Position = center
        POV.Radius = C.POVSize
        POV.Color = finalPOV
        POV.Visible = true
    else
        POV.Visible = false
    end

    if C.FOVCircle2 then
        POV2.Position = center
        POV2.Radius = C.FOVCircle2Size
        POV2.Color = C.FOVCircle2Color
        POV2.Visible = true
    else
        POV2.Visible = false
    end

    if C.Crosshair then
        if C.CrosshairType == "Dot" then
            CrossDot.Position = center
            CrossDot.Radius = C.CrosshairSize
            CrossDot.Color = C.CrosshairColor
            CrossDot.Visible = true
            for _, l in pairs(CrossLines) do l.Visible = false end
        else
            CrossDot.Visible = false
            local sz = C.CrosshairSize * 3
            local gap = C.CrosshairSize
            CrossLines[1].From = Vector2.new(center.X, center.Y - gap)
            CrossLines[1].To = Vector2.new(center.X, center.Y - sz)
            CrossLines[2].From = Vector2.new(center.X, center.Y + gap)
            CrossLines[2].To = Vector2.new(center.X, center.Y + sz)
            CrossLines[3].From = Vector2.new(center.X - gap, center.Y)
            CrossLines[3].To = Vector2.new(center.X - sz, center.Y)
            CrossLines[4].From = Vector2.new(center.X + gap, center.Y)
            CrossLines[4].To = Vector2.new(center.X + sz, center.Y)
            for _, l in pairs(CrossLines) do
                l.Color = C.CrosshairColor
                l.Visible = true
            end
        end
    else
        CrossDot.Visible = false
        for _, l in pairs(CrossLines) do l.Visible = false end
    end

    if C.TimeChanger then L.ClockTime = C.TimeVal end
    if C.AmbientCustom then
        L.Ambient = C.AmbientColor
        L.OutdoorAmbient = C.AmbientColor
    end

    if C.WatermarkEnabled then
        local ok, ping = pcall(function() return math.floor(LP:GetNetworkPing()*1000) end)
        if not ok then ping = 0 end
        WMLabel.Text = string.format(" SOULKING  |  %s  |  %d FPS  |  %dms", LP.Name, fps, ping)
    end

    -- Aimbot
    if C.Aim then
        local t = getTarget()
        if t then
            local bone = getBonePart(t.Character, C.AimBone)
            if bone then
                local targetPos = bone.Position
                if C.AimPrediction > 0 and t.Character:FindFirstChild("HumanoidRootPart") then
                    local vel = t.Character.HumanoidRootPart.Velocity
                    targetPos = targetPos + vel * (C.AimPrediction * 0.016)
                end
                local targetCF = CFrame.new(cam.CFrame.Position, targetPos)
                cam.CFrame = cam.CFrame:Lerp(targetCF, math.clamp(1 - C.AimSmooth, 0.01, 1))
            end
        end
    end

    if LP.Character then
        local char = LP.Character
        local hum = char:FindFirstChild("Humanoid")
        local hrpSelf = char:FindFirstChild("HumanoidRootPart")

        if C.God and hum then
            for _, p in pairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanQuery = false; p.CanCollide = false end
            end
            if hum:GetState() == Enum.HumanoidStateType.Dead then hum:ChangeState(Enum.HumanoidStateType.Running) end
        end

        if C.Noclip then
            for _, p in pairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
        end

        if C.Speed and hum then hum.WalkSpeed = C.SpeedVal end
        if not C.Speed and hum and hum.WalkSpeed == C.SpeedVal then hum.WalkSpeed = 16 end

        if C.InfJump and hum and U:IsKeyDown(Enum.KeyCode.Space) then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end

        if C.Bhop and hum and hum:GetState() == Enum.HumanoidStateType.Landed and U:IsKeyDown(Enum.KeyCode.Space) then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end

        local tool = char:FindFirstChildWhichIsA("Tool")
        if tool then
            if C.Rapid and U:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then tool:Activate() end
            if C.AutoReload then
                for _, v in pairs(tool:GetDescendants()) do
                    if v:IsA("NumberValue") and (v.Name == "Ammo" or v.Name == "CurrentAmmo") and v.Value < 1 then tool:Activate() end
                end
            end
            if C.TriggerBot then
                local t = getTarget()
                if t then
                    local bone = getBonePart(t.Character, C.AimBone)
                    if bone then
                        local sp, onScreen = cam:WorldToViewportPoint(bone.Position)
                        if onScreen then
                            local dist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if dist < 15 then tool:Activate() end
                        end
                    end
                end
            end
        end

        if C.Kaura then
            for _, v in pairs(P:GetPlayers()) do
                if v ~= LP and isEnemy(v) and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
                    if hrpSelf and (hrpSelf.Position - v.Character.HumanoidRootPart.Position).Magnitude < 15 and tool then tool:Activate() end
                end
            end
        end

        if C.KnifeBot and hrpSelf then
            for _, v in pairs(P:GetPlayers()) do
                if v ~= LP and isEnemy(v) and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
                    local dist = (hrpSelf.Position - v.Character.HumanoidRootPart.Position).Magnitude
                    if dist < C.KnifeBotRange then
                        local knife = char:FindFirstChild("Knife") or char:FindFirstChild("knife")
                        if not knife then
                            for _, t2 in pairs(char:GetChildren()) do
                                if t2:IsA("Tool") and t2.Name:lower():find("knife") then knife = t2 break end
                            end
                        end
                        if knife then knife:Activate() end
                    end
                end
            end
        end

        -- Auto Respawn: hanya sekali per kematian, hanya remote bernama "Respawn"
        if C.AutoRespawn and hum and hum.Health <= 0 and not respawning then
            respawning = true
            task.delay(0.5, function()
                local rs = game:GetService("ReplicatedStorage")
                local ev = rs:FindFirstChild("Respawn") or rs:FindFirstChild("respawn")
                if ev and ev:IsA("RemoteEvent") then pcall(function() ev:FireServer() end) end
                task.wait(3)
                respawning = false
            end)
        end
    end

    -- Hitbox Expander (tidak diubah)
    if C.HitboxExpand then
        for _, v in pairs(P:GetPlayers()) do
            if v ~= LP and isEnemy(v) and v.Character then
                local head = v.Character:FindFirstChild("Head")
                if head then head.Size = Vector3.new(C.HitboxSize, C.HitboxSize, C.HitboxSize) end
            end
        end
    else
        for _, v in pairs(P:GetPlayers()) do
            if v ~= LP and v.Character then
                local head = v.Character:FindFirstChild("Head")
                if head and head.Size.X ~= 1 then head.Size = Vector3.new(1, 1, 1) end
            end
        end
    end

    -- Chams: dipindai tiap 0.5 detik, warna asli disimpan lalu dikembalikan saat dimatikan
    if C.Chams and tick() - lastChams > 0.5 then
        lastChams = tick()
        for _, v in pairs(P:GetPlayers()) do
            if v ~= LP and isEnemy(v) and v.Character then
                for _, p in pairs(v.Character:GetDescendants()) do
                    if p:IsA("BasePart") then
                        if not chamsCache[p] then chamsCache[p] = {p.Color, p.Material} end
                        p.Color = C.ChamsColor
                        p.Material = Enum.Material.Neon
                    end
                end
            end
        end
    end

    -- Neon weapons
    if C.NeonWeapons then
        local neonNow = tick()
        if neonNow - lastNeonScan > 0.3 then
            lastNeonScan = neonNow
            for _, c in ipairs(cam:GetChildren()) do
                if c:IsA("Model") or c.Name:lower():find("gun") or c.Name:lower():find("weapon") or c.Name:lower():find("view") then
                    applyNeonTree(c)
                end
            end
            if LP.Character then
                for _, c in ipairs(LP.Character:GetChildren()) do
                    if c:IsA("Tool") then applyNeonTree(c) end
                end
            end
            local pf = W:FindFirstChild(LP.Name)
            if pf then
                for _, c in ipairs(pf:GetChildren()) do
                    if c:IsA("Model") then applyNeonTree(c) end
                end
            end
            for _, c in ipairs(W:GetChildren()) do
                if c:IsA("Model") and c.Name:lower():find("view") then applyNeonTree(c) end
            end
        end
        for p, phase in pairs(neonParts) do
            if p and p.Parent then
                local color = Color3.fromHSV((tick() * C.NeonHueSpeed + phase) % 1, 1, 1)
                pcall(function() p.Color = color end)
                if neonHighlights[p] then
                    neonHighlights[p].FillColor = color
                    neonHighlights[p].OutlineColor = color
                end
            else
                neonParts[p] = nil
                if neonHighlights[p] then
                    neonHighlights[p]:Destroy()
                    neonHighlights[p] = nil
                end
            end
        end
    end

    -- Coin ESP: dipindai tiap 2 detik (sebelumnya tiap frame = lag berat)
    if C.CoinESP and tick() - lastCoin > 2 then
        lastCoin = tick()
        for _, obj in pairs(W:GetDescendants()) do
            if obj:IsA("BasePart") then
                local nm = obj.Name:lower()
                if (nm:find("coin") or nm:find("medal")) and not obj:FindFirstChild("_CoinHL") then
                    local hl = Instance.new("SelectionBox", obj)
                    hl.Name = "_CoinHL"
                    hl.Adornee = obj
                    hl.Color3 = Color3.fromRGB(255, 215, 0)
                    hl.LineThickness = 0.03
                    hl.SurfaceTransparency = 0.7
                    hl.SurfaceColor3 = Color3.fromRGB(255, 215, 0)
                end
            end
        end
    end

    -- Radar
    if C.Radar and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
        local selfHRP = LP.Character.HumanoidRootPart
        local radarRange = 150
        local dotIdx = 1
        for _, v in pairs(P:GetPlayers()) do
            if v ~= LP and isEnemy(v) and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
                local diff = v.Character.HumanoidRootPart.Position - selfHRP.Position
                local camCF = cam.CFrame
                local nx = math.clamp(diff:Dot(camCF.RightVector) / radarRange, -1, 1)
                local nz = math.clamp(-diff:Dot(camCF.LookVector) / radarRange, -1, 1)
                local dot = radarDotPool[dotIdx]
                if dot then
                    dot.Position = UDim2.new(0.5 + nx*0.45, -3, 0.5 + nz*0.45, -3)
                    dot.Visible = true
                    dotIdx = dotIdx + 1
                end
            end
        end
        for i = dotIdx, #radarDotPool do radarDotPool[i].Visible = false end
    else
        for _, dot in pairs(radarDotPool) do dot.Visible = false end
    end

    -- ==================== ESP LOOP ====================
    local bottomCenter = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
    local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")

    for _, v in pairs(P:GetPlayers()) do
        local data = D[v.Name]
        if data then
            local char = v.Character
            local head = char and char:FindFirstChild("Head")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local enemy = isEnemy(v)

            if C.HitSound and hum and enemy then
                if not lastDmgHealth[v.Name] then lastDmgHealth[v.Name] = hum.Health end
                if hum.Health < lastDmgHealth[v.Name] then HitSFX:Play() end
                lastDmgHealth[v.Name] = hum.Health
            end

            if char and head and root and hum and hum.Health > 0 and myRoot and enemy then
                -- Highlight (warna ikut ESP Color, hanya musuh)
                if data.hl.Adornee ~= char then data.hl.Adornee = char end
                data.hl.FillColor = finalESP
                data.hl.OutlineColor = finalESP
                data.hl.Enabled = C.ESP

                -- Tracers
                if C.Tracers then
                    local sp, vis = w2s(cam, head.Position)
                    if vis then
                        data.line.From = bottomCenter
                        data.line.To = sp
                        data.line.Color = finalTracers
                        data.line.Visible = true
                    else
                        data.line.Visible = false
                    end
                else
                    data.line.Visible = false
                end

                -- Skeleton (R15 / R6 lengkap + lingkaran kepala)
                if C.Skeleton then
                    drawSkeleton(cam, data, char, finalESP)
                else
                    for _, l in pairs(data.skeleton) do l.Visible = false end
                    data.head.Visible = false
                end

                -- Kotak, health bar, nama + jarak (di bawah kaki)
                local headSP, headVis = w2s(cam, head.Position + Vector3.new(0, 0.7, 0))
                local feetSP, feetVis = w2s(cam, root.Position - Vector3.new(0, 3, 0))
                if headVis and feetVis then
                    local topY, botY, midX = headSP.Y, feetSP.Y, headSP.X
                    local height = botY - topY
                    local width = height * 0.5

                    if C.BoxESP then
                        local l, r, t2, b2 = midX - width/2, midX + width/2, topY, botY
                        data.box[1].From = Vector2.new(l, t2); data.box[1].To = Vector2.new(r, t2)
                        data.box[2].From = Vector2.new(l, b2); data.box[2].To = Vector2.new(r, b2)
                        data.box[3].From = Vector2.new(l, t2); data.box[3].To = Vector2.new(l, b2)
                        data.box[4].From = Vector2.new(r, t2); data.box[4].To = Vector2.new(r, b2)
                        for _, bl in pairs(data.box) do bl.Color = finalESP; bl.Visible = true end
                    else
                        for _, bl in pairs(data.box) do bl.Visible = false end
                    end

                    if C.HealthESP then
                        local hpRatio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        local barX = midX - width/2 - 6
                        data.hbBg.From = Vector2.new(barX, topY - 1)
                        data.hbBg.To = Vector2.new(barX, botY + 1)
                        data.hbBg.Visible = true
                        data.hbFill.From = Vector2.new(barX, botY)
                        data.hbFill.To = Vector2.new(barX, botY - height * hpRatio)
                        data.hbFill.Color = Color3.fromHSV(hpRatio * 0.33, 1, 1)
                        data.hbFill.Visible = true
                    else
                        data.hbBg.Visible = false
                        data.hbFill.Visible = false
                    end

                    if C.NameESP then
                        local dist = math.floor((myRoot.Position - root.Position).Magnitude)
                        data.nameDraw.Text = v.DisplayName
                        data.nameDraw.Position = Vector2.new(midX, botY + 3)
                        data.nameDraw.Visible = true
                        data.distDraw.Text = dist .. " m"
                        data.distDraw.Position = Vector2.new(midX, botY + 19)
                        data.distDraw.Visible = true
                    else
                        data.nameDraw.Visible = false
                        data.distDraw.Visible = false
                    end
                else
                    data.hbBg.Visible = false
                    data.hbFill.Visible = false
                    data.nameDraw.Visible = false
                    data.distDraw.Visible = false
                    for _, bl in pairs(data.box) do bl.Visible = false end
                end
            else
                hideEsp(data)
            end
        end
    end
end)

-- ==================== CHEATER DETECTOR ====================
C.CheaterDetect = true
C.CheaterTracer = true
C.CheaterSpeedLimit = 45
C.CheaterFlagTime = 10

local CD = {}
local CD_COLOR = Color3.fromRGB(255, 140, 0)

local function getCD(v)
    if not CD[v] then
        local line = NewDraw("Line")
        line.Thickness = 2.5
        line.Color = CD_COLOR
        line.Visible = false
        local txt = NewDraw("Text")
        txt.Size = 14
        txt.Center = true
        txt.Outline = true
        txt.Color = CD_COLOR
        txt.Visible = false
        CD[v] = {
            line = line, txt = txt, char = nil,
            lastPos = nil, lastT = os.clock(), spawnT = 0,
            airTime = 0, speedTime = 0, reasons = {}
        }
    end
    return CD[v]
end

local function resetCD(d)
    d.lastPos = nil
    d.airTime = 0
    d.speedTime = 0
end

local function flagCheater(v, d, reason)
    local now = os.clock()
    local old = d.reasons[reason]
    if not old or old < now then
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Cheater Detector",
                Text = v.Name .. " mencurigakan: " .. reason,
                Duration = 4
            })
        end)
    end
    d.reasons[reason] = now + C.CheaterFlagTime
end

Conn(P.PlayerRemoving, function(v)
    local d = CD[v]
    if d then
        pcall(function() d.line:Remove(); d.txt:Remove() end)
        CD[v] = nil
    end
end)

Conn(R.RenderStepped, function()
    local now = os.clock()
    local cam = W.CurrentCamera
    local vp = cam.ViewportSize
    local bottom = Vector2.new(vp.X / 2, vp.Y)

    for _, v in ipairs(P:GetPlayers()) do
        if v ~= LP then
            local d = getCD(v)
            local char = v.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")

            if C.CheaterDetect and hrp and hum and hum.Health > 0 then
                if d.char ~= char then
                    d.char = char
                    d.spawnT = now
                    resetCD(d)
                end

                local dt = now - d.lastT
                d.lastT = now
                local pos = hrp.Position
                local graceOver = (now - d.spawnT) > 2

                if d.lastPos and dt > 0 and dt < 0.5 and graceOver and not hum.SeatPart then
                    local delta = pos - d.lastPos

                    if delta.Magnitude > 50 and dt < 0.2 then
                        flagCheater(v, d, "Teleport")
                    end

                    local hSpeed = Vector3.new(delta.X, 0, delta.Z).Magnitude / dt
                    if hSpeed > C.CheaterSpeedLimit and delta.Magnitude < 50 then
                        d.speedTime = d.speedTime + dt
                        if d.speedTime > 0.5 then flagCheater(v, d, "Speed") end
                    else
                        d.speedTime = math.max(0, d.speedTime - dt)
                    end

                    local vy = delta.Y / dt
                    if hum.FloorMaterial == Enum.Material.Air and vy > -5 then
                        d.airTime = d.airTime + dt
                        if d.airTime > 2.5 then flagCheater(v, d, "Fly") end
                    else
                        d.airTime = 0
                    end
                end
                d.lastPos = pos

                if not C.HitboxExpand then
                    local head = char:FindFirstChild("Head")
                    if head then
                        local s = head.Size
                        if math.max(s.X, s.Y, s.Z) > 2.6 then
                            flagCheater(v, d, "Hitbox")
                        end
                    end
                end
            else
                d.lastT = now
                if not hrp then resetCD(d) end
            end

            local active = {}
            for reason, expiry in pairs(d.reasons) do
                if expiry > now then
                    table.insert(active, reason)
                else
                    d.reasons[reason] = nil
                end
            end

            local drawn = false
            if C.CheaterDetect and C.CheaterTracer and #active > 0 and hrp then
                local sp, onScreen = cam:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    d.line.From = bottom
                    d.line.To = Vector2.new(sp.X, sp.Y)
                    d.line.Visible = true
                    d.txt.Text = "[SUS] " .. v.Name .. " (" .. table.concat(active, ", ") .. ")"
                    d.txt.Position = Vector2.new(sp.X, sp.Y - 40)
                    d.txt.Visible = true
                    drawn = true
                end
            end
            if not drawn then
                d.line.Visible = false
                d.txt.Visible = false
            end
        end
    end
end)

makeTog("Cheater Detector", "Visuals", C.CheaterDetect, function(s) C.CheaterDetect = s end)
makeTog("Cheater Tracer (Oranye)", "Visuals", C.CheaterTracer, function(s) C.CheaterTracer = s end)
makeSlider("Speed Limit (studs/s)", "Visuals", 20, 120, C.CheaterSpeedLimit, function(v) C.CheaterSpeedLimit = v end)

-- ==================== CHEATER AURA + SPECTATE ====================
C.CheaterAura = false
C.CheaterAuraRange = 35
C.CheaterSpectate = false

local function cheaterIsFlagged(d)
    if not d or not d.reasons then return false end
    local now = os.clock()
    for _, expiry in pairs(d.reasons) do
        if expiry > now then return true end
    end
    return false
end

local function getFlaggedList()
    local list = {}
    for v, d in pairs(CD) do
        if v ~= LP and cheaterIsFlagged(d) then
            local char = v.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                table.insert(list, {plr = v, hrp = hrp, hum = hum, d = d})
            end
        end
    end
    return list
end

local auraLast = 0
Conn(R.RenderStepped, function()
    if not C.CheaterAura then return end
    local now = os.clock()
    if now - auraLast < 0.25 then return end
    auraLast = now
    local myChar = LP.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myHRP or not myHum or myHum.Health <= 0 then return end
    local best = nil
    local bestDist = C.CheaterAuraRange
    for _, info in ipairs(getFlaggedList()) do
        local dist = (info.hrp.Position - myHRP.Position).Magnitude
        if dist <= bestDist then
            bestDist = dist
            best = info
        end
    end
    if best then
        pcall(function()
            local tool = myChar:FindFirstChildOfClass("Tool")
            if not tool then
                local bpTool = LP:FindFirstChild("Backpack") and LP.Backpack:FindFirstChildOfClass("Tool")
                if bpTool then
                    myHum:EquipTool(bpTool)
                    tool = myChar:FindFirstChildOfClass("Tool")
                end
            end
            if tool then
                tool:Activate()
                local handle = tool:FindFirstChild("Handle")
                if handle and firetouchinterest then
                    firetouchinterest(handle, best.hrp, 0)
                    firetouchinterest(handle, best.hrp, 1)
                end
            end
        end)
    end
end)

local specManual = nil
local specCurrent = nil

local function notifySpec(name)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Spectate Cheater",
            Text = "Nonton: " .. name .. " (B = next)",
            Duration = 3
        })
    end)
end

local function resetCamToSelf()
    pcall(function()
        local myHum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if myHum then W.CurrentCamera.CameraSubject = myHum end
    end)
end

Conn(U.InputBegan, function(inp, gpe)
    if gpe or not C.CheaterSpectate or inp.KeyCode ~= Enum.KeyCode.B then return end
    local list = getFlaggedList()
    if #list == 0 then return end
    local idx = 1
    if specCurrent then
        for i, info in ipairs(list) do
            if info.plr == specCurrent then
                idx = (i % #list) + 1
                break
            end
        end
    end
    specManual = list[idx].plr
    specCurrent = specManual
    W.CurrentCamera.CameraSubject = list[idx].hum
    notifySpec(specManual.Name)
end)

Conn(R.RenderStepped, function()
    if not C.CheaterSpectate then
        if specCurrent then
            specCurrent, specManual = nil, nil
            resetCamToSelf()
        end
        return
    end
    local list = getFlaggedList()
    if #list == 0 then
        if specCurrent then
            specCurrent, specManual = nil, nil
            resetCamToSelf()
        end
        return
    end
    local targetInfo = nil
    if specManual then
        for _, info in ipairs(list) do
            if info.plr == specManual then targetInfo = info break end
        end
        if not targetInfo then specManual = nil end
    end
    if not targetInfo then
        local myHRP = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        local bestDist = math.huge
        for _, info in ipairs(list) do
            local dist = myHRP and (info.hrp.Position - myHRP.Position).Magnitude or 0
            if dist < bestDist then
                bestDist = dist
                targetInfo = info
            end
        end
    end
    if targetInfo then
        if specCurrent ~= targetInfo.plr then
            specCurrent = targetInfo.plr
            notifySpec(specCurrent.Name)
        end
        pcall(function() W.CurrentCamera.CameraSubject = targetInfo.hum end)
    end
end)

makeTog("Aura Khusus Cheater", "Combat", C.CheaterAura, function(s) C.CheaterAura = s end)
makeSlider("Aura Range Cheater", "Combat", 10, 100, C.CheaterAuraRange, function(v) C.CheaterAuraRange = v end)
makeTog("Spectate Cheater (Auto)", "Visuals", C.CheaterSpectate, function(s)
    C.CheaterSpectate = s
    if not s then
        specManual, specCurrent = nil, nil
        resetCamToSelf()
    end
end)

-- ==================== ARSENAL EXTRAS (visual & kenyamanan) ====================
-- Stats HUD, Weapon ESP, FPS Booster, FOV Changer, Mute Music, Server Hop / Rejoin / Copy ID
local ARS_CLEAN = function() end
do
    local Stats = game:GetService("Stats")
    local SoundService = game:GetService("SoundService")
    local TeleportService = game:GetService("TeleportService")
    local HttpService = game:GetService("HttpService")
    local StarterGui = game:GetService("StarterGui")

    local AX = { hud = false, wep = false, boost = false, fov = false, fovVal = 90, mute = false, origFov = nil }
    local extraConns = {}
    local function notify(t)
        pcall(function()
            StarterGui:SetCore("SendNotification", { Title = "SOULKING HUB", Text = t, Duration = 4 })
        end)
    end

    -- ---------- Stats HUD (FPS, ping, waktu sesi, leaderstats + K/D) ----------
    local sessionStart = os.clock()
    local hudLbl = Instance.new("TextLabel", SG)
    hudLbl.Size = UDim2.new(0, 300, 0, 0)
    hudLbl.AutomaticSize = Enum.AutomaticSize.Y
    hudLbl.Position = UDim2.new(0, 10, 0, 38)
    hudLbl.BackgroundColor3 = BgDark
    hudLbl.BackgroundTransparency = 0.3
    hudLbl.TextColor3 = OnText
    hudLbl.Font = Enum.Font.GothamMedium
    hudLbl.TextSize = 12
    hudLbl.TextXAlignment = Enum.TextXAlignment.Left
    hudLbl.TextYAlignment = Enum.TextYAlignment.Top
    hudLbl.Text = ""
    hudLbl.Visible = false
    Instance.new("UICorner", hudLbl).CornerRadius = UDim.new(0, 4)
    local hudPad = Instance.new("UIPadding", hudLbl)
    hudPad.PaddingLeft = UDim.new(0, 8)
    hudPad.PaddingTop = UDim.new(0, 4)
    hudPad.PaddingBottom = UDim.new(0, 4)

    local fpsAvg, hudAcc = 60, 0
    local function getPing()
        local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        if ok and type(v) == "number" then return math.floor(v + 0.5) end
        return nil
    end
    Conn(R.Heartbeat, function(dt)
        fpsAvg = fpsAvg + (1 / math.max(dt, 0.001) - fpsAvg) * 0.05
        hudAcc = hudAcc + dt
        if hudAcc < 0.25 then return end
        hudAcc = 0
        if not AX.hud then return end
        local ping = getPing()
        local s = math.floor(os.clock() - sessionStart)
        local lines = {
            string.format("FPS %d  |  Ping %s  |  %02d:%02d:%02d",
                math.floor(fpsAvg + 0.5), ping and (ping .. " ms") or "-",
                math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
        }
        local ls = LP:FindFirstChild("leaderstats")
        if ls then
            local parts, kills, deaths = {}, nil, nil
            for _, v in ipairs(ls:GetChildren()) do
                if v:IsA("IntValue") or v:IsA("NumberValue") then
                    local n = v.Name:lower()
                    if n:find("kill") then kills = v.Value elseif n:find("death") then deaths = v.Value end
                    if #parts < 4 then parts[#parts + 1] = v.Name .. " " .. tostring(v.Value) end
                end
            end
            if kills and deaths then parts[#parts + 1] = string.format("K/D %.2f", kills / math.max(deaths, 1)) end
            if #parts > 0 then lines[#lines + 1] = table.concat(parts, "  |  ") end
        end
        hudLbl.Text = table.concat(lines, "\n")
    end)

    -- ---------- Weapon ESP (nama senjata yang dipegang musuh, di bawah kaki) ----------
    local wtxt = {}
    local function wClear(v)
        local d = wtxt[v]
        if d then pcall(function() d:Remove() end) end
        wtxt[v] = nil
    end
    Conn(P.PlayerRemoving, wClear)
    Conn(R.RenderStepped, function()
        local cam = W.CurrentCamera
        for _, v in ipairs(P:GetPlayers()) do
            local d = wtxt[v]
            local show = false
            if AX.wep and cam and v ~= LP and isEnemy(v) and v.Character then
                local hrp = v.Character:FindFirstChild("HumanoidRootPart")
                local tool = v.Character:FindFirstChildOfClass("Tool")
                if hrp and tool then
                    local sp, on = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
                    if on and sp.Z > 0 then
                        if not d then
                            d = NewDraw("Text")
                            d.Size = 13
                            d.Center = true
                            d.Outline = true
                            wtxt[v] = d
                        end
                        d.Text = "[" .. tool.Name .. "]"
                        d.Color = Accent2
                        d.Position = Vector2.new(sp.X, sp.Y + 30)
                        d.Visible = true
                        show = true
                    end
                end
            end
            if d and not show then d.Visible = false end
        end
    end)

    -- ---------- FPS Booster ----------
    local boost = { items = {}, post = {}, shadows = nil, quality = nil, conn = nil }
    local function boostInst(inst)
        if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
            or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles") then
            if inst.Enabled then
                boost.items[inst] = true
                inst.Enabled = false
            end
        end
    end
    local function boostOn()
        boost.shadows = L.GlobalShadows
        L.GlobalShadows = false
        pcall(function()
            boost.quality = settings().Rendering.QualityLevel
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        for _, e in ipairs(L:GetChildren()) do
            if e:IsA("PostEffect") and e.Enabled then
                boost.post[e] = true
                e.Enabled = false
            end
        end
        boost.conn = W.DescendantAdded:Connect(boostInst)
        task.spawn(function()
            local n = 0
            for _, d in ipairs(W:GetDescendants()) do
                if not AX.boost then return end
                boostInst(d)
                n = n + 1
                if n % 2000 == 0 then task.wait() end
            end
        end)
    end
    local function boostOff()
        if boost.conn then boost.conn:Disconnect(); boost.conn = nil end
        if boost.shadows ~= nil then L.GlobalShadows = boost.shadows; boost.shadows = nil end
        if boost.quality ~= nil then
            pcall(function() settings().Rendering.QualityLevel = boost.quality end)
            boost.quality = nil
        end
        for e in pairs(boost.post) do if e.Parent then e.Enabled = true end end
        for i in pairs(boost.items) do if i.Parent then i.Enabled = true end end
        boost.post, boost.items = {}, {}
    end

    -- ---------- FOV Changer ----------
    -- Hanya menimpa saat FOV kamera >= 68 (posisi biasa), supaya zoom saat membidik tidak ikut rusak.
    Conn(R.RenderStepped, function()
        if not AX.fov then return end
        local cam = W.CurrentCamera
        if cam and cam.FieldOfView >= 68 and cam.FieldOfView ~= AX.fovVal then
            cam.FieldOfView = AX.fovVal
        end
    end)
    local function fovSet(s)
        local cam = W.CurrentCamera
        if s then
            AX.origFov = AX.origFov or (cam and cam.FieldOfView) or 70
        elseif cam and AX.origFov then
            cam.FieldOfView = AX.origFov
            AX.origFov = nil
        end
        AX.fov = s
    end

    -- ---------- Mute Music ----------
    local muted = {}
    local function muteCheck(s)
        if s:IsA("Sound") and s.Looped then
            local n = (s.Name .. " " .. (s.Parent and s.Parent.Name or "")):lower()
            if n:find("music") or n:find("bgm") or n:find("theme") or n:find("song") or n:find("lobby") then
                if muted[s] == nil then muted[s] = s.Volume end
                s.Volume = 0
            end
        end
    end
    local muteAcc = 0
    Conn(R.Heartbeat, function(dt)
        if not AX.mute then return end
        muteAcc = muteAcc + dt
        if muteAcc < 0.5 then return end
        muteAcc = 0
        for s in pairs(muted) do
            if s.Parent then
                if s.Volume ~= 0 then s.Volume = 0 end
            else
                muted[s] = nil
            end
        end
    end)
    local function muteOn()
        for _, svc in ipairs({ SoundService, W }) do
            extraConns[#extraConns + 1] = svc.DescendantAdded:Connect(muteCheck)
            task.spawn(function()
                local n = 0
                for _, d in ipairs(svc:GetDescendants()) do
                    if not AX.mute then return end
                    muteCheck(d)
                    n = n + 1
                    if n % 2000 == 0 then task.wait() end
                end
            end)
        end
    end
    local function muteOff()
        for _, c in ipairs(extraConns) do pcall(function() c:Disconnect() end) end
        extraConns = {}
        for s, vol in pairs(muted) do if s.Parent then s.Volume = vol end end
        muted = {}
    end

    -- ---------- Server ----------
    local function serverHop()
        notify("Mencari server lain...")
        task.spawn(function()
            local ok, res = pcall(function()
                local url = "https://games.roblox.com/v1/games/" .. game.PlaceId
                    .. "/servers/Public?sortOrder=Asc&limit=100"
                return HttpService:JSONDecode(game:HttpGet(url))
            end)
            if not ok or type(res) ~= "table" or type(res.data) ~= "table" then
                notify("Gagal mengambil daftar server")
                return
            end
            local list = {}
            for _, s in ipairs(res.data) do
                if s.id ~= game.JobId and s.playing and s.maxPlayers
                    and s.playing >= 4 and s.playing < s.maxPlayers - 1 then
                    list[#list + 1] = s.id
                end
            end
            if #list == 0 then notify("Tidak ada server yang cocok"); return end
            local pick = list[math.random(1, #list)]
            pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, pick, LP) end)
        end)
    end

    -- ---------- Menu (tab Arsenal) ----------
    makeTog("Stats HUD (FPS / Ping / K-D)", "Arsenal", false, function(s)
        AX.hud = s
        hudLbl.Visible = s
    end)
    makeTog("Weapon ESP", "Arsenal", false, function(s) AX.wep = s end)
    makeTog("FPS Booster", "Arsenal", false, function(s)
        if s == AX.boost then return end
        AX.boost = s
        if s then boostOn() else boostOff() end
    end)
    makeTog("FOV Changer", "Arsenal", false, fovSet)
    makeSlider("FOV Value", "Arsenal", 60, 120, 90, function(v) AX.fovVal = v end)
    makeTog("Mute Music", "Arsenal", false, function(s)
        if s == AX.mute then return end
        AX.mute = s
        if s then muteOn() else muteOff() end
    end)
    makeButton("Server Hop", "Arsenal", serverHop)
    makeButton("Rejoin Server", "Arsenal", function()
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
    end)
    makeButton("Copy Server ID", "Arsenal", function()
        local ok = pcall(function() setclipboard(game.JobId) end)
        notify(ok and "Server ID disalin" or "Executor tidak mendukung setclipboard")
    end)

    ARS_CLEAN = function()
        AX.hud, AX.wep = false, false
        AX.boost, AX.mute = false, false
        pcall(boostOff)
        pcall(muteOff)
        pcall(fovSet, false)
        for v in pairs(wtxt) do wClear(v) end
        pcall(function() hudLbl:Destroy() end)
    end
end

-- ==================== UNLOAD ====================
local function unload()
    alive = false
    C.SAim, C.Aim, C.Fly, C.NeonWeapons, C.Chams = false, false, false, false, false
    C.Kaura, C.HitboxExpand, C.CheaterAura, C.CheaterSpectate = false, false, false, false
    C.MagicBullet = false
    C.AutoShoot, C.AutoKnife, C.AutoReload2, C.AutoEquip, C.AutoCoins, C.AutoRejoin = false, false, false, false, false, false
    pcall(stopFly)
    pcall(clearNeon)
    if UIX.restoreFx then UIX.restoreFx() end
    pcall(function() UIX.gui:Destroy() end)
    pcall(restoreChams)
    pcall(resetCamToSelf)
    pcall(ARS_CLEAN)
    pcall(function()
        L.Ambient, L.OutdoorAmbient = origLight.Ambient, origLight.OutdoorAmbient
        L.FogEnd, L.FogStart, L.ClockTime = origLight.FogEnd, origLight.FogStart, origLight.ClockTime
    end)
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    for _, d in ipairs(Draws) do pcall(function() d:Remove() end) end
    pcall(function() SG:Destroy() end)
    g.MOMO_UNLOAD = nil
end
g.MOMO_UNLOAD = unload
makeButton("Unload Script", "Settings", unload)

-- tab awal (dipanggil terakhir supaya semua toggle yang dibuat belakangan ikut tersembunyi benar)
switchTab("Home")
local defaultTab = tabBtns["Home"]
defaultTab.btn.BackgroundTransparency = 0.8
defaultTab.icon.TextColor3 = OnText
defaultTab.name.TextColor3 = OnText
defaultTab.indicator.Visible = true

task.defer(function()
    UIX.notify("SOULKING HUB", "Loaded successfully  •  selamat bermain, " .. LP.DisplayName, 4)
end)

print("[SOULKING HUB V31.1] Loaded.")
