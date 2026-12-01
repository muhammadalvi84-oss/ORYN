--[[
    MhmmdalviSettings UI  v1.0   -   BY MHMMDALVI
    UI settings bertema ungu ala anime, dibuat ringan untuk executor mobile (Delta).

    Cara pakai : jalankan script ini di Delta. Geser jendela lewat pita "SETTINGS".
    Tombol "-" = kecil jadi tombol M (geser/ketuk untuk buka), tombol "X" = tutup & bersihkan.
    PC         : tekan tombol toggle (default RightShift) untuk sembunyi / tampil.
    Simpan     : tombol SAVE menulis MhmmdalviSettings.json (butuh writefile), otomatis dimuat lagi.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")

local LP = Players.LocalPlayer
if not LP then return end

-- tutup instance lama kalau script dijalankan dua kali
pcall(function()
    if getgenv and getgenv().__MhmmdalviSettingsCleanup then
        getgenv().__MhmmdalviSettingsCleanup()
    end
end)

---------------------------------------------------------------------
-- KONFIGURASI
---------------------------------------------------------------------
-- akun owner: awalan username (tanpa peka huruf besar/kecil) atau UserId
local OWNER_NAMES    = {"5KxVii"}
local OWNER_USER_IDS = {}
local SAVE_FILE      = "MhmmdalviSettings.json"
local CREDIT         = "BY MHMMDALVI"

local function isOwner(p)
    if table.find(OWNER_USER_IDS, p.UserId) then return true end
    local n = string.lower(p.Name)
    for _, o in ipairs(OWNER_NAMES) do
        if string.sub(n, 1, #o) == string.lower(o) then return true end
    end
    return false
end
local IS_OWNER = isOwner(LP)

local W, H = 640, 392   -- ukuran dasar jendela

local C = {
    bgTop   = Color3.fromRGB(78, 30, 150),
    bgBot   = Color3.fromRGB(24, 10, 58),
    row     = Color3.fromRGB(48, 22, 104),
    rowLine = Color3.fromRGB(130, 90, 220),
    text    = Color3.fromRGB(252, 244, 255),
    sub     = Color3.fromRGB(196, 172, 240),
    pink    = Color3.fromRGB(255, 110, 200),
    pink2   = Color3.fromRGB(255, 176, 228),
    lav     = Color3.fromRGB(206, 168, 255),
    violet  = Color3.fromRGB(138, 80, 238),
    track   = Color3.fromRGB(28, 10, 64),
    dark    = Color3.fromRGB(36, 14, 82),
    good    = Color3.fromRGB(90, 232, 156),
    warn    = Color3.fromRGB(255, 202, 96),
    bad     = Color3.fromRGB(255, 100, 120),
    gold    = Color3.fromRGB(255, 196, 60),
    white   = Color3.new(1, 1, 1),
}

---------------------------------------------------------------------
-- DATA SETTING + FUNGSI NYATA (semua sisi klien, aman)
---------------------------------------------------------------------
local UGS
pcall(function() UGS = UserSettings():GetService("UserGameSettings") end)

local function safe(fn, default)
    local ok, v = pcall(fn)
    if ok and v ~= nil then return v end
    return default
end

local QUALITY_LEVEL = {LOW = 2, MED = 6, HIGH = 11, ULTRA = 18}
local function currentQualityName()
    local v = safe(function() return settings().Rendering.QualityLevel.Value end, 0)
    if type(v) ~= "number" or v == 0 then return "HIGH" end
    if v <= 3 then return "LOW" elseif v <= 8 then return "MED" elseif v <= 14 then return "HIGH" end
    return "ULTRA"
end

-- nilai awal = kondisi game sekarang (dipakai tombol RESET)
local DEFAULTS = {
    fov        = math.floor(safe(function() return workspace.CurrentCamera.FieldOfView end, 70) + 0.5),
    antiAfk    = false,
    fpsCounter = false,
    fpsCap     = "Default",
    volume     = math.floor(safe(function() return UGS.MasterVolume end, 1) * 100 + 0.5),
    mute       = false,
    quality    = currentQualityName(),
    shadows    = safe(function() return Lighting.GlobalShadows end, true),
    effects    = true,
    sens       = math.floor(safe(function() return UGS.MouseSensitivity end, 1) * 10 + 0.5) / 10,
    uiScale    = 100,
    toggleKey  = "RightShift",
}
local cfg = {}
for k, v in pairs(DEFAULTS) do cfg[k] = v end

local alive = true
local conns = {}
local function bind(signal, fn)
    local c = signal:Connect(fn)
    conns[#conns + 1] = c
    return c
end

local fovTouched = false
local antiAfkConn
local scaleObj, applyScale, setSparkles, fpsBox, fpsText   -- diisi setelah UI dibuat

local APPLY = {}
APPLY.fov = function(v)
    fovTouched = (v ~= DEFAULTS.fov)
    pcall(function() workspace.CurrentCamera.FieldOfView = v end)
end
APPLY.volume = function(v)
    pcall(function() UGS.MasterVolume = cfg.mute and 0 or (v / 100) end)
end
APPLY.mute = function() APPLY.volume(cfg.volume) end
APPLY.sens = function(v)
    pcall(function() UGS.MouseSensitivity = v end)
end
APPLY.shadows = function(v)
    pcall(function() Lighting.GlobalShadows = v end)
end
APPLY.quality = function(v)
    local n = QUALITY_LEVEL[v]
    if not n then return end
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel[string.format("Level%02d", n)]
    end)
end
APPLY.fpsCap = function(v)
    if type(setfpscap) ~= "function" then return end
    local n = 60
    if v == "Unlimited" then n = 999 elseif tonumber(v) then n = tonumber(v) end
    pcall(setfpscap, n)
end
APPLY.antiAfk = function(v)
    if antiAfkConn then antiAfkConn:Disconnect() antiAfkConn = nil end
    if v then
        local okV, VU = pcall(function() return game:GetService("VirtualUser") end)
        if okV and VU then
            antiAfkConn = LP.Idled:Connect(function()
                pcall(function()
                    VU:CaptureController()
                    VU:ClickButton2(Vector2.new(0, 0))
                end)
            end)
        end
    end
end
APPLY.fpsCounter = function(v)
    if fpsBox then fpsBox.Visible = v end
end
APPLY.effects = function(v)
    if setSparkles then setSparkles(v) end
end
APPLY.uiScale = function()
    if applyScale then applyScale() end
end

local function applyAll(force)
    for k, f in pairs(APPLY) do
        if force or cfg[k] ~= DEFAULTS[k] then pcall(f, cfg[k]) end
    end
end

local function loadSaved()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
    local okF, exists = pcall(isfile, SAVE_FILE)
    if not (okF and exists) then return end
    local okR, raw = pcall(readfile, SAVE_FILE)
    if not okR then return end
    local okD, data = pcall(HttpService.JSONDecode, HttpService, raw)
    if not (okD and type(data) == "table") then return end
    for k, def in pairs(DEFAULTS) do
        if type(data[k]) == type(def) then cfg[k] = data[k] end
    end
    cfg.fov = math.clamp(cfg.fov, 40, 120)
    cfg.volume = math.clamp(cfg.volume, 0, 100)
    cfg.uiScale = math.clamp(cfg.uiScale, 70, 130)
end
loadSaved()

---------------------------------------------------------------------
-- HELPER UI
---------------------------------------------------------------------
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(p, r) return new("UICorner", {CornerRadius = UDim.new(0, r)}, p) end
local function strokeB(p, color, th, tr)
    return new("UIStroke", {
        Color = color, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, p)
end
local function strokeT(p, color, th)
    return new("UIStroke", {Color = color, Thickness = th or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual}, p)
end
local function grad(p, c0, c1, rot)
    p.BackgroundColor3 = C.white
    return new("UIGradient", {Color = ColorSequence.new(c0, c1), Rotation = rot or 90}, p)
end
local function label(parent, props)
    local d = {
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = C.text,
        TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = "",
    }
    for k, v in pairs(props) do d[k] = v end
    return new("TextLabel", d, parent)
end
local function tween(o, props, t, style, dir)
    TweenService:Create(o, TweenInfo.new(t or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play()
end

local function pickParent()
    local okH, h = pcall(function() return gethui and gethui() end)
    if okH and typeof(h) == "Instance" then return h end
    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
    if okC and cg then
        local probe = Instance.new("Folder")
        local okP = pcall(function() probe.Parent = cg end)
        pcall(function() probe:Destroy() end)
        if okP then return cg end
    end
    return LP:WaitForChild("PlayerGui")
end

---------------------------------------------------------------------
-- GUI UTAMA
---------------------------------------------------------------------
local gui = new("ScreenGui", {
    Name = "MhmmdalviSettings", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, pickParent())

local win = new("Frame", {
    Name = "Window", Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.53), BackgroundTransparency = 1,
}, gui)
scaleObj = new("UIScale", {Scale = 1}, win)

-- latar jendela (clip supaya garis diagonal tidak keluar)
local bg = new("Frame", {Size = UDim2.fromScale(1, 1), ClipsDescendants = true}, win)
corner(bg, 22)
grad(bg, C.bgTop, C.bgBot, 90)
strokeB(bg, C.lav, 2, 0.3)

for i, x in ipairs({70, 250, 470, 600}) do
    new("Frame", {
        Size = UDim2.fromOffset(i % 2 == 0 and 46 or 70, 720), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(x, H / 2), Rotation = 24,
        BackgroundColor3 = C.white, BackgroundTransparency = 0.93, BorderSizePixel = 0,
    }, bg)
end

-- kilau (hanya beberapa, bisa dimatikan di tab Graphics)
local sparkles, sparkTweens = {}, {}
local SPARKS = {{0.04, 0.24, 22}, {0.96, 0.36, 18}, {0.09, 0.94, 16}, {0.64, 0.95, 20}}
for i, s in ipairs(SPARKS) do
    sparkles[i] = label(bg, {
        Text = "✦", TextSize = s[3], TextColor3 = C.white, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(s[1], s[2]), Size = UDim2.fromOffset(30, 30),
        TextXAlignment = Enum.TextXAlignment.Center,
    })
end
setSparkles = function(on)
    for _, tw in ipairs(sparkTweens) do pcall(function() tw:Cancel() end) end
    table.clear(sparkTweens)
    for i, l in ipairs(sparkles) do
        l.Visible = on
        if on then
            l.TextTransparency = 0.1
            local tw = TweenService:Create(l,
                TweenInfo.new(1.1 + i * 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                {TextTransparency = 0.92})
            tw:Play()
            sparkTweens[#sparkTweens + 1] = tw
        end
    end
end

-- pita judul
local earL = new("Frame", {
    Size = UDim2.fromOffset(52, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -142, 0, 12),
    Rotation = -6, BorderSizePixel = 0,
}, win)
corner(earL, 8) grad(earL, C.pink, Color3.fromRGB(190, 50, 150), 90)
local earR = new("Frame", {
    Size = UDim2.fromOffset(52, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 142, 0, 12),
    Rotation = 6, BorderSizePixel = 0,
}, win)
corner(earR, 8) grad(earR, C.pink, Color3.fromRGB(190, 50, 150), 90)

local ribbon = new("Frame", {
    Name = "Ribbon", Size = UDim2.fromOffset(268, 46), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0, 8), BorderSizePixel = 0, Active = true,
}, win)
corner(ribbon, 14)
grad(ribbon, Color3.fromRGB(255, 244, 255), Color3.fromRGB(212, 182, 255), 90)
strokeB(ribbon, Color3.fromRGB(70, 28, 140), 2.5, 0)
label(ribbon, {
    Text = "SETTINGS", Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = C.white,
    Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
})
strokeT(ribbon:FindFirstChildOfClass("TextLabel"), Color3.fromRGB(70, 28, 140), 2.5)
local gear = new("Frame", {
    Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6),
    Rotation = 8, BackgroundColor3 = C.white, BorderSizePixel = 0,
}, ribbon)
corner(gear, 8) strokeB(gear, Color3.fromRGB(70, 28, 140), 2, 0)
label(gear, {Text = "⚙", TextSize = 16, TextColor3 = C.violet, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center})

-- tombol kecil / tutup
local function roundBtn(text, xOff)
    local b = new("TextButton", {
        Text = text, Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = C.text, AutoButtonColor = false,
        Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xOff, 0, 12),
        BackgroundColor3 = C.dark,
    }, win)
    corner(b, 15)
    strokeB(b, C.lav, 1.5, 0.3)
    return b
end
local btnClose = roundBtn("X", -14)
local btnMin = roundBtn("-", -50)

---------------------------------------------------------------------
-- DRAG (satu koneksi global untuk jendela & slider)
---------------------------------------------------------------------
local activeDrag
local function beginDrag(onMove, onEnd)
    activeDrag = {move = onMove, finish = onEnd}
end
bind(UserInputService.InputChanged, function(input)
    if activeDrag and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        activeDrag.move(input.Position)
    end
end)
bind(UserInputService.InputEnded, function(input)
    if activeDrag and (input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch) then
        local f = activeDrag.finish
        activeDrag = nil
        if f then f() end
    end
end)

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function makeWindowDraggable(handle)
    bind(handle.InputBegan, function(input)
        if not isPress(input) then return end
        local startPos, startWin = input.Position, win.Position
        beginDrag(function(pos)
            local d = (pos - startPos) / math.max(scaleObj.Scale, 0.1)
            win.Position = UDim2.new(startWin.X.Scale, startWin.X.Offset + d.X, startWin.Y.Scale, startWin.Y.Offset + d.Y)
        end)
    end)
end
makeWindowDraggable(ribbon)

---------------------------------------------------------------------
-- SKALA JENDELA (menyesuaikan layar HP)
---------------------------------------------------------------------
local function targetScale()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local fit = math.min(1, (vp.X * 0.94) / W, (vp.Y * 0.90) / H)
    local s = fit * (cfg.uiScale / 100)
    return math.min(s, (vp.X * 0.98) / W, (vp.Y * 0.96) / H)
end
applyScale = function() scaleObj.Scale = targetScale() end
applyScale()
do
    local cam = workspace.CurrentCamera
    if cam then bind(cam:GetPropertyChangedSignal("ViewportSize"), applyScale) end
end
local function popIn()
    local t = targetScale()
    scaleObj.Scale = t * 0.88
    tween(scaleObj, {Scale = t}, 0.24, Enum.EasingStyle.Back)
end

---------------------------------------------------------------------
-- INFO AKUN / PERANGKAT
---------------------------------------------------------------------
local gameName = "-"
task.spawn(function()
    local okP, p = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
    if okP and p and p.Name then gameName = p.Name end
end)

local fps, frames, lastT = 60, 0, os.clock()
bind(RunService.Heartbeat, function()
    frames += 1
    local now = os.clock()
    if now - lastT >= 0.5 then
        fps = math.floor(frames / (now - lastT) + 0.5)
        frames, lastT = 0, now
    end
end)

local function deviceType()
    local U = UserInputService
    if U.VREnabled then return "VR" end
    if U.GamepadEnabled and not U.KeyboardEnabled and not U.TouchEnabled then return "Konsol" end
    if U.TouchEnabled and not U.KeyboardEnabled then
        local cam = workspace.CurrentCamera
        local sz = cam and cam.ViewportSize or Vector2.new(0, 0)
        return (math.min(sz.X, sz.Y) >= 600) and "Tablet" or "HP (Mobile)"
    end
    return "PC / Laptop"
end
local function platformName()
    local okP, p = pcall(function() return UserInputService:GetPlatform() end)
    if okP and p then return (tostring(p):gsub("^Enum%.Platform%.", "")) end
    return "-"
end
local function executorName()
    if type(identifyexecutor) == "function" then
        local okE, n, v = pcall(identifyexecutor)
        if okE and n then return tostring(n) .. (v and (" " .. tostring(v)) or "") end
    end
    return "Tidak terdeteksi"
end

local INFO_ROWS = {
    {"User ID", function() return LP.UserId end},
    {"Umur akun", function() return LP.AccountAge .. " hari" end},
    {"Perangkat", deviceType},
    {"Platform", platformName},
    {"Layar", function()
        local sz = workspace.CurrentCamera.ViewportSize
        return math.floor(sz.X) .. " x " .. math.floor(sz.Y)
    end},
    {"Executor", executorName},
    {"Game", function() return gameName end},
    {"Ping", function() return math.floor(LP:GetNetworkPing() * 2000) .. " ms" end},
    {"FPS", function() return fps end},
}

---------------------------------------------------------------------
-- STATUS + TOMBOL SAVE/RESET (diisi setelah panel dibuat)
---------------------------------------------------------------------
local statusLbl
local function setStatus(text, color)
    if statusLbl then statusLbl.Text = text statusLbl.TextColor3 = color end
end
local function markDirty() setStatus("● Belum disimpan", C.warn) end

local function set(key, value)
    cfg[key] = value
    local f = APPLY[key]
    if f then pcall(f, value) end
    markDirty()
end

local refreshers = {}   -- fungsi penyegar visual tiap kontrol

---------------------------------------------------------------------
-- KOMPONEN BARIS
---------------------------------------------------------------------
local function makeRow(scroll, order, icon, title, sub)
    local row = new("Frame", {
        Size = UDim2.new(1, -6, 0, 56), BackgroundColor3 = C.row, BackgroundTransparency = 0.2,
        BorderSizePixel = 0, LayoutOrder = order,
    }, scroll)
    corner(row, 14)
    strokeB(row, C.rowLine, 1, 0.5)
    local ico = new("Frame", {
        Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(10, 10), BorderSizePixel = 0,
    }, row)
    corner(ico, 11)
    grad(ico, C.lav, C.violet, 90)
    label(ico, {Text = icon, TextSize = 17, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center})
    label(row, {
        Text = title, TextSize = 13, Position = UDim2.fromOffset(54, 10), Size = UDim2.fromOffset(170, 18),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    label(row, {
        Text = sub, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.sub,
        Position = UDim2.fromOffset(54, 29), Size = UDim2.fromOffset(170, 16), TextTruncate = Enum.TextTruncate.AtEnd,
    })
    return row
end

local scrollRefs = {}   -- untuk mematikan scroll saat slider ditarik

local function makeSlider(row, key, min, max, step, fmt)
    local holder = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
        Size = UDim2.fromOffset(190, 34), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
    }, row)
    local track = new("Frame", {
        Size = UDim2.new(1, -52, 0, 8), Position = UDim2.new(0, 6, 0.5, -4),
        BackgroundColor3 = C.track, BorderSizePixel = 0,
    }, holder)
    corner(track, 4)
    local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BorderSizePixel = 0}, track)
    corner(fill, 4)
    grad(fill, C.pink, C.lav, 0)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 3,
    }, track)
    corner(knob, 9)
    strokeB(knob, C.pink, 2, 0)
    local val = label(holder, {
        TextSize = 11, TextColor3 = C.pink2, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(44, 20), TextXAlignment = Enum.TextXAlignment.Right,
    })

    local function show()
        local v = cfg[key]
        local p = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.fromScale(p, 1)
        knob.Position = UDim2.new(p, 0, 0.5, 0)
        val.Text = fmt(v)
    end
    show()
    refreshers[#refreshers + 1] = show

    local function fromX(x)
        local w = track.AbsoluteSize.X
        if w <= 0 then return end
        local p = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
        local v = min + p * (max - min)
        v = math.floor(v / step + 0.5) * step
        v = math.clamp(v, min, max)
        if v ~= cfg[key] then
            set(key, v)
            show()
        end
    end
    bind(holder.InputBegan, function(input)
        if not isPress(input) then return end
        for _, s in ipairs(scrollRefs) do s.ScrollingEnabled = false end
        fromX(input.Position.X)
        beginDrag(function(pos) fromX(pos.X) end, function()
            for _, s in ipairs(scrollRefs) do s.ScrollingEnabled = true end
        end)
    end)
end

local function makeToggle(row, key)
    local btn = new("TextButton", {
        Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(48, 26),
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), BackgroundColor3 = C.track,
    }, row)
    corner(btn, 13)
    strokeB(btn, C.rowLine, 1, 0.4)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
        BackgroundColor3 = C.white, BorderSizePixel = 0,
    }, btn)
    corner(knob, 10)
    local function show(animate)
        local on = cfg[key]
        local pos = on and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        local col = on and C.pink or C.track
        if animate then
            tween(knob, {Position = pos}, 0.14)
            tween(btn, {BackgroundColor3 = col}, 0.14)
        else
            knob.Position, btn.BackgroundColor3 = pos, col
        end
    end
    show(false)
    refreshers[#refreshers + 1] = function() show(false) end
    bind(btn.Activated, function()
        set(key, not cfg[key])
        show(true)
    end)
end

local function makeSeg(row, key, options)
    local holder = new("Frame", {
        Size = UDim2.fromOffset(#options * 46 + 6, 28), AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = C.track, BorderSizePixel = 0,
    }, row)
    corner(holder, 14)
    strokeB(holder, C.rowLine, 1, 0.4)
    local btns = {}
    for i, opt in ipairs(options) do
        local b = new("TextButton", {
            Text = opt, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = C.sub, AutoButtonColor = false,
            Size = UDim2.fromOffset(44, 22), Position = UDim2.fromOffset(3 + (i - 1) * 46, 3),
            BackgroundColor3 = C.pink, BackgroundTransparency = 1, BorderSizePixel = 0,
        }, holder)
        corner(b, 11)
        btns[opt] = b
        bind(b.Activated, function()
            set(key, opt)
            for o, bb in pairs(btns) do
                local on = (o == opt)
                bb.BackgroundTransparency = on and 0 or 1
                bb.TextColor3 = on and C.white or C.sub
            end
        end)
    end
    local function show()
        for o, bb in pairs(btns) do
            local on = (o == cfg[key])
            bb.BackgroundTransparency = on and 0 or 1
            bb.TextColor3 = on and C.white or C.sub
        end
    end
    show()
    refreshers[#refreshers + 1] = show
end

local function makeCycle(row, key, options)
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(124, 28), AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = C.track, BorderSizePixel = 0,
    }, row)
    corner(b, 14)
    strokeB(b, C.rowLine, 1, 0.4)
    local lbl = label(b, {
        TextSize = 11, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.pink2,
    })
    local function show() lbl.Text = tostring(cfg[key]) .. "  ▾" end
    show()
    refreshers[#refreshers + 1] = show
    bind(b.Activated, function()
        local idx = table.find(options, cfg[key]) or 0
        idx = idx % #options + 1
        set(key, options[idx])
        show()
    end)
end

---------------------------------------------------------------------
-- DAFTAR TAB
---------------------------------------------------------------------
local pct = function(v) return tostring(math.floor(v)) .. "%" end
local TABS = {
    {id = "General", icon = "☰", rows = {
        {t = "slider", key = "fov", icon = "🎥", title = "Field of View", sub = "Sudut pandang kamera", min = 40, max = 120, step = 1,
            fmt = function(v) return tostring(math.floor(v)) end},
        {t = "toggle", key = "antiAfk", icon = "💤", title = "Anti-AFK", sub = "Cegah kick karena diam"},
        {t = "toggle", key = "fpsCounter", icon = "📈", title = "FPS Counter", sub = "Tampilkan FPS di layar"},
        {t = "cycle", key = "fpsCap", icon = "⚡", title = "FPS Cap", sub = "Batas FPS (butuh executor)",
            options = {"Default", "30", "60", "90", "120", "Unlimited"}},
    }},
    {id = "Audio", icon = "🔊", rows = {
        {t = "slider", key = "volume", icon = "🎵", title = "Master Volume", sub = "Volume semua suara game", min = 0, max = 100, step = 1, fmt = pct},
        {t = "toggle", key = "mute", icon = "🔇", title = "Mute", sub = "Bisukan semua suara"},
    }},
    {id = "Graphics", icon = "✨", rows = {
        {t = "seg", key = "quality", icon = "🖼", title = "Graphics Quality", sub = "Tinggi = lebih cantik, lebih berat",
            options = {"LOW", "MED", "HIGH", "ULTRA"}},
        {t = "toggle", key = "shadows", icon = "🌗", title = "Shadows", sub = "Bayangan dunia game"},
        {t = "toggle", key = "effects", icon = "💫", title = "Efek UI", sub = "Kilau animasi (matikan = lebih ringan)"},
    }},
    {id = "Controls", icon = "🎮", rows = {
        {t = "slider", key = "sens", icon = "🖱", title = "Sensitivitas", sub = "Kecepatan kamera (PC)", min = 0.2, max = 4, step = 0.1,
            fmt = function(v) return string.format("%.1f", v) end},
        {t = "slider", key = "uiScale", icon = "🔍", title = "Ukuran UI", sub = "Besar kecil jendela ini", min = 70, max = 130, step = 5, fmt = pct},
        {t = "cycle", key = "toggleKey", icon = "⌨", title = "Tombol Sembunyi", sub = "Tampil/sembunyi UI (PC)",
            options = {"RightShift", "RightControl", "Insert", "K", "M"}},
    }},
    {id = "Account", icon = "👤", custom = true},
}

---------------------------------------------------------------------
-- SIDEBAR
---------------------------------------------------------------------
local side = new("Frame", {Size = UDim2.fromOffset(150, H - 70), Position = UDim2.fromOffset(14, 56), BackgroundTransparency = 1}, win)
local tabHolder = new("Frame", {Size = UDim2.new(1, 0, 0, 228), BackgroundTransparency = 1}, side)
new("UIListLayout", {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, tabHolder)

local tabBtns = {}
for i, tab in ipairs(TABS) do
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.track,
        BackgroundTransparency = 0.35, BorderSizePixel = 0, LayoutOrder = i,
    }, tabHolder)
    corner(b, 14)
    local st = strokeB(b, C.rowLine, 1, 0.45)
    local hl = new("Frame", {Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Visible = false}, b)
    corner(hl, 14)
    grad(hl, C.pink, C.lav, 0)
    label(b, {Text = tab.icon, TextSize = 15, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(24, 40),
        TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
    local nameLbl = label(b, {Text = tab.id, TextSize = 13, TextColor3 = C.sub, Position = UDim2.fromOffset(40, 0),
        Size = UDim2.new(1, -46, 1, 0), ZIndex = 2})
    tabBtns[tab.id] = {btn = b, hl = hl, name = nameLbl, stroke = st}
end

-- kartu pemain
local card = new("Frame", {
    Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 236), BackgroundColor3 = C.track,
    BackgroundTransparency = 0.2, BorderSizePixel = 0,
}, side)
corner(card, 14)
strokeB(card, IS_OWNER and C.gold or C.rowLine, 1.5, IS_OWNER and 0 or 0.4)
local pic = new("ImageLabel", {
    Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = C.dark, BorderSizePixel = 0, Image = "",
}, card)
corner(pic, 17)
task.spawn(function()
    local okT, img = pcall(Players.GetUserThumbnailAsync, Players, LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    if okT and img and alive then pic.Image = img end
end)
label(card, {Text = LP.DisplayName, TextSize = 11, Position = UDim2.fromOffset(48, 8), Size = UDim2.new(1, -54, 0, 16),
    TextTruncate = Enum.TextTruncate.AtEnd})
label(card, {Text = IS_OWNER and "👑 OWNER" or "PLAYER", TextSize = 9, TextColor3 = IS_OWNER and C.gold or C.sub,
    Position = UDim2.fromOffset(48, 26), Size = UDim2.new(1, -54, 0, 14)})
label(side, {Text = CREDIT, Font = Enum.Font.GothamBlack, TextSize = 9, TextColor3 = C.sub, TextTransparency = 0.25,
    Position = UDim2.fromOffset(0, 294), Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Center})

---------------------------------------------------------------------
-- PANEL KANAN
---------------------------------------------------------------------
local content = new("Frame", {Size = UDim2.fromOffset(W - 190, H - 70), Position = UDim2.fromOffset(176, 56), BackgroundTransparency = 1}, win)
local headerLbl = label(content, {Text = "GENERAL", Font = Enum.Font.GothamBlack, TextSize = 16,
    Size = UDim2.fromOffset(200, 22), Position = UDim2.fromOffset(2, 0)})
strokeT(headerLbl, Color3.fromRGB(60, 20, 120), 2)
local line = new("Frame", {Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromOffset(0, 26), BorderSizePixel = 0}, content)
local lineGrad = grad(line, C.pink, C.lav, 0)
lineGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})

local pageArea = new("Frame", {Size = UDim2.new(1, 0, 1, -76), Position = UDim2.fromOffset(0, 34), BackgroundTransparency = 1, ClipsDescendants = true}, content)

local function newPage()
    local sc = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.pink, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
    }, pageArea)
    new("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, sc)
    new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, sc)
    scrollRefs[#scrollRefs + 1] = sc
    return sc
end

local infoRefreshers = {}
local function buildAccount(sc)
    local hero = new("Frame", {
        Size = UDim2.new(1, -6, 0, 84), BackgroundColor3 = C.row, BackgroundTransparency = 0.2, BorderSizePixel = 0, LayoutOrder = 1,
    }, sc)
    corner(hero, 14)
    strokeB(hero, IS_OWNER and C.gold or C.rowLine, IS_OWNER and 2 or 1, IS_OWNER and 0 or 0.5)
    local big = new("ImageLabel", {
        Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(12, 11), BackgroundColor3 = C.dark, BorderSizePixel = 0,
        Image = pic.Image,
    }, hero)
    corner(big, 31)
    strokeB(big, IS_OWNER and C.gold or C.pink, 2, 0)
    task.spawn(function()
        for _ = 1, 20 do
            if pic.Image ~= "" then big.Image = pic.Image break end
            task.wait(0.25)
        end
    end)
    label(hero, {Text = LP.DisplayName, TextSize = 16, Position = UDim2.fromOffset(86, 12), Size = UDim2.new(1, -96, 0, 22),
        TextTruncate = Enum.TextTruncate.AtEnd})
    label(hero, {Text = "@" .. LP.Name, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.sub,
        Position = UDim2.fromOffset(86, 34), Size = UDim2.new(1, -96, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd})
    local pill = new("Frame", {
        Size = UDim2.fromOffset(IS_OWNER and 86 or 70, 20), Position = UDim2.fromOffset(86, 54), BorderSizePixel = 0,
    }, hero)
    corner(pill, 10)
    if IS_OWNER then grad(pill, Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 160, 40), 90) else grad(pill, C.violet, C.lav, 0) end
    label(pill, {Text = IS_OWNER and "👑 OWNER" or "PLAYER", Font = Enum.Font.GothamBlack, TextSize = 10,
        TextColor3 = IS_OWNER and Color3.fromRGB(40, 26, 0) or C.white, Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Center})

    for i, r in ipairs(INFO_ROWS) do
        local row = new("Frame", {
            Size = UDim2.new(1, -6, 0, 30), BackgroundColor3 = C.row, BackgroundTransparency = 0.3, BorderSizePixel = 0, LayoutOrder = i + 1,
        }, sc)
        corner(row, 10)
        label(row, {Text = r[1], Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.sub,
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.34, 0, 1, 0)})
        local v = label(row, {Text = "-", TextSize = 11, Position = UDim2.new(0.36, 0, 0, 0),
            Size = UDim2.new(0.64, -12, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Right})
        infoRefreshers[#infoRefreshers + 1] = function()
            local okG, val = pcall(r[2])
            v.Text = (okG and val ~= nil and tostring(val) ~= "") and tostring(val) or "-"
        end
    end
end
local function refreshAccount()
    for _, f in ipairs(infoRefreshers) do f() end
end

local pages, currentTab = {}, nil
local function selectTab(id)
    currentTab = id
    for tid, t in pairs(tabBtns) do
        local on = (tid == id)
        t.hl.Visible = on
        t.name.TextColor3 = on and C.white or C.sub
        t.stroke.Transparency = on and 1 or 0.45
    end
    if not pages[id] then
        local sc = newPage()
        for _, tab in ipairs(TABS) do
            if tab.id == id then
                if tab.custom then
                    buildAccount(sc)
                else
                    for i, spec in ipairs(tab.rows) do
                        local row = makeRow(sc, i, spec.icon, spec.title, spec.sub)
                        if spec.t == "slider" then makeSlider(row, spec.key, spec.min, spec.max, spec.step, spec.fmt)
                        elseif spec.t == "toggle" then makeToggle(row, spec.key)
                        elseif spec.t == "seg" then makeSeg(row, spec.key, spec.options)
                        elseif spec.t == "cycle" then makeCycle(row, spec.key, spec.options) end
                    end
                end
            end
        end
        pages[id] = sc
    end
    for pid, p in pairs(pages) do p.Visible = (pid == id) end
    headerLbl.Text = string.upper(id)
    if id == "Account" then refreshAccount() end
end
for tid, t in pairs(tabBtns) do
    bind(t.btn.Activated, function() selectTab(tid) end)
end

-- footer
local footer = new("Frame", {Size = UDim2.new(1, 0, 0, 36), Position = UDim2.new(0, 0, 1, -38), BackgroundTransparency = 1}, content)
statusLbl = label(footer, {Text = "✓ Siap", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = C.good,
    Size = UDim2.new(1, -200, 1, 0)})

local btnSave = new("TextButton", {
    Text = "SAVE", Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = C.white, AutoButtonColor = false,
    Size = UDim2.fromOffset(92, 32), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0),
}, footer)
corner(btnSave, 16)
grad(btnSave, C.pink, C.violet, 0)
strokeB(btnSave, C.pink2, 1.5, 0.2)
local btnReset = new("TextButton", {
    Text = "RESET", Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = C.pink2, AutoButtonColor = false,
    Size = UDim2.fromOffset(84, 32), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -102, 0.5, 0), BackgroundColor3 = C.track,
}, footer)
corner(btnReset, 16)
strokeB(btnReset, C.pink, 1.5, 0.3)

bind(btnSave.Activated, function()
    if type(writefile) ~= "function" then
        setStatus("✕ Executor tanpa writefile", C.bad)
        return
    end
    local data = {}
    for k, v in pairs(cfg) do data[k] = v end
    local okW = pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(data)) end)
    if okW then setStatus("✓ Tersimpan", C.good) else setStatus("✕ Gagal menyimpan", C.bad) end
end)
bind(btnReset.Activated, function()
    for k, v in pairs(DEFAULTS) do cfg[k] = v end
    applyAll(true)
    for _, f in ipairs(refreshers) do pcall(f) end
    setStatus("↺ Dikembalikan ke awal", C.sub)
end)

---------------------------------------------------------------------
-- TOMBOL MINI (M), FPS COUNTER, TOGGLE KEYBOARD
---------------------------------------------------------------------
local mini = new("Frame", {
    Name = "Mini", Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -14, 0.5, 0), BorderSizePixel = 0, Visible = false, Active = true,
}, gui)
corner(mini, 23)
grad(mini, C.pink, C.violet, 45)
strokeB(mini, C.white, 2, 0.2)
label(mini, {Text = "M", Font = Enum.Font.GothamBlack, TextSize = 20, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center})

local function showWindow(on)
    win.Visible = on
    mini.Visible = not on
    if on then popIn() end
end
bind(mini.InputBegan, function(input)
    if not isPress(input) then return end
    local startPos, startMini, moved = input.Position, mini.Position, 0
    beginDrag(function(pos)
        local d = pos - startPos
        moved = math.max(moved, d.Magnitude)
        mini.Position = UDim2.new(startMini.X.Scale, startMini.X.Offset + d.X, startMini.Y.Scale, startMini.Y.Offset + d.Y)
    end, function()
        if moved < 8 then showWindow(true) end
    end)
end)
bind(btnMin.Activated, function() showWindow(false) end)

fpsBox = new("Frame", {
    Size = UDim2.fromOffset(78, 24), Position = UDim2.new(0, 10, 0.34, 0), BackgroundColor3 = C.track,
    BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false,
}, gui)
corner(fpsBox, 12)
strokeB(fpsBox, C.pink, 1.5, 0.3)
fpsText = label(fpsBox, {Text = "60 FPS", TextSize = 11, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center})

bind(UserInputService.InputBegan, function(input, processed)
    if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local okK, key = pcall(function() return Enum.KeyCode[cfg.toggleKey] end)
    if okK and key and input.KeyCode == key then showWindow(not win.Visible) end
end)

---------------------------------------------------------------------
-- LOOP RINGAN (satu loop, tiap 0.5 detik)
---------------------------------------------------------------------
local function cleanup()
    if not alive then return end
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if antiAfkConn then pcall(function() antiAfkConn:Disconnect() end) antiAfkConn = nil end
    for _, tw in ipairs(sparkTweens) do pcall(function() tw:Cancel() end) end
    pcall(function() gui:Destroy() end)
end
pcall(function() if getgenv then getgenv().__MhmmdalviSettingsCleanup = cleanup end end)
bind(btnClose.Activated, cleanup)

task.spawn(function()
    while alive do
        task.wait(0.5)
        if not alive then break end
        if fovTouched then
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam and math.abs(cam.FieldOfView - cfg.fov) > 0.5 then cam.FieldOfView = cfg.fov end
            end)
        end
        if cfg.fpsCounter then
            fpsText.Text = fps .. " FPS"
            fpsText.TextColor3 = fps >= 50 and C.good or (fps >= 30 and C.warn or C.bad)
        end
        if currentTab == "Account" and win.Visible then refreshAccount() end
    end
end)

---------------------------------------------------------------------
-- MULAI
---------------------------------------------------------------------
applyAll(false)          -- terapkan hasil load (hanya yang berbeda dari kondisi awal game)
setSparkles(cfg.effects)
selectTab("General")
popIn()
if next(cfg) and cfg.fov ~= DEFAULTS.fov then fovTouched = true end
