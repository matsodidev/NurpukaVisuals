-- Nurpukan Client v29.2 — Part 1/3 (Core + ESP + Auth)
-- Login: dev / dev

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local me = Players.LocalPlayer
local pg = me:WaitForChild("PlayerGui")
local RS = game:GetService("ReplicatedStorage")
local cam = workspace.CurrentCamera

local hit = RS:FindFirstChild("HvHHit")
if not hit then
    task.spawn(function()
        for _ = 1, 10 do
            task.wait(0.5)
            hit = hit or RS:FindFirstChild("HvHHit")
            if hit then break end
        end
    end)
end

-- ============ PALETTE / CONFIG ============
local rgb, at = Color3.fromRGB, UDim2.fromOffset
local WHITE, BG, SIDE, CARD, MUTED = Color3.new(1, 1, 1), rgb(13, 13, 19), rgb(18, 18, 27), rgb(24, 24, 36), rgb(135, 135, 160)
local ACCENT = rgb(170, 110, 255)
local PURPLE = rgb(170, 100, 255)
local PURPLE_LIGHT = rgb(200, 160, 255)
local AUTH_LOGIN, AUTH_PASS = "dev", "dev"

local CONFIG = {
    KillAura = false, KA_Range = 30, KA_Cooldown = 0.625,
    SilentAim = false, SA_Range = 200, SA_HitChance = 1.0, SA_TeamCheck = false,
    ShowTracers = true, TracerColor = PURPLE, TracerLifetime = 0.25,
    SpinBot = false, Wings = true,
    ESP = true, Box = true, Name = true, Health = true, Distance = true,
    ESP_Arrow = true, ESP_ArrowSize = 14,
    Chams = true, Walls = true, Pulse = false,
    BoxColor = 1, Thick = 2, TextSize = 12, MaxDist = 1000,
    FillColor = 1, FillAlpha = 0.5, LineColor = 2, LineAlpha = 0,
    CrystalAura = false, CrystalRange = 12, CrystalDelay = 0.15,
    AnchorAura = false, AnchorRange = 12, AnchorDelay = 0.2,
    Surround = false, AutoCity = false, AutoCityRange = 10, AutoCityDelay = 0.15,
    Speed = false, SpeedMult = 2, Fly = false,
    Stars = true, StarRate = 15, StarFallSpeed = 16, StarBounces = 3, StarSize = 1,
    KillSound = true, KillSoundVolume = 0.7,
    HitboxExpand = false, HitboxSize = 3,
    Fullbright = false,
}

local COLORS = {
    {"Фиолет", PURPLE}, {"Светло-фиолет", PURPLE_LIGHT}, {"Белый", WHITE},
    {"Розовый", rgb(255, 110, 210)}, {"Голубой", rgb(70, 200, 255)},
}
local function color(i) return COLORS[i] and COLORS[i][2] or PURPLE end

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r) new("UICorner", {CornerRadius = UDim.new(0, r or 10)}, o) return o end
local function tween(o, t, goal, style) TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint), goal):Play() end
local function box(parent, pos, size, color, r)
    return round(new("Frame", {Position = pos, Size = size, BackgroundColor3 = color, BorderSizePixel = 0}, parent), r)
end
local function text(parent, str, size, pos, dim, color, font)
    return new("TextLabel", {BackgroundTransparency = 1, Text = str, TextSize = size, Position = pos, Size = dim,
        TextColor3 = color or WHITE, Font = font or Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left}, parent)
end
local function ghost(props)
    local base = {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
        Material = Enum.Material.Neon, Color = ACCENT, CastShadow = false}
    for k, v in pairs(props) do base[k] = v end
    return new("Part", base, workspace)
end
local function fade(part, time, goal)
    goal.Transparency = 1
    TweenService:Create(part, TweenInfo.new(time, Enum.EasingStyle.Quad), goal):Play()
    Debris:AddItem(part, time)
end

-- ============ AUTH ============
local authenticated = false
local authGui = new("ScreenGui", {Name = "NurpukanAuth", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10000}, pg)
new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10,10,14), BackgroundTransparency = 0.15, BorderSizePixel = 0}, authGui)
local authPanel = new("Frame", {Size = at(320, 360), Position = UDim2.new(0.5, -160, 0.5, -180), BackgroundColor3 = BG, BackgroundTransparency = 0.1, BorderSizePixel = 0}, authGui)
round(authPanel, 14)
new("TextLabel", {Size = UDim2.new(1, 0, 0, 40), Position = at(0, 14), BackgroundTransparency = 1, Text = "☂", TextColor3 = ACCENT, TextSize = 30, Font = Enum.Font.GothamBlack}, authPanel)
new("TextLabel", {Size = UDim2.new(1, 0, 0, 24), Position = at(0, 56), BackgroundTransparency = 1, Text = "Авторизация", TextColor3 = WHITE, TextSize = 18, Font = Enum.Font.GothamBold}, authPanel)

local function authField(labelText, y, placeholder)
    new("TextLabel", {Size = at(120, 18), Position = at(24, y), BackgroundTransparency = 1, Text = labelText, TextColor3 = rgb(180,170,210), TextSize = 13, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left}, authPanel)
    local b = new("Frame", {Size = UDim2.new(1, -48, 0, 42), Position = at(24, y + 22), BackgroundColor3 = rgb(48,42,68), BorderSizePixel = 0}, authPanel)
    round(b, 8)
    return new("TextBox", {Size = UDim2.new(1, -20, 1, 0), Position = at(10, 0), BackgroundTransparency = 1, PlaceholderText = placeholder, PlaceholderColor3 = rgb(120,110,150), Text = "", TextColor3 = WHITE, TextSize = 15, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false}, b)
end

local loginBox = authField("Логин", 96, "dev")
local passBox = authField("Пароль", 168, "••••")
local authBtn = new("TextButton", {Size = UDim2.new(1, -48, 0, 44), Position = at(24, 260), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Text = "Войти", TextColor3 = WHITE, TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = true}, authPanel)
round(authBtn, 10)
local authError = new("TextLabel", {Size = UDim2.new(1, 0, 0, 18), Position = at(0, 314), BackgroundTransparency = 1, Text = "", TextColor3 = rgb(255,90,90), TextSize = 13, Font = Enum.Font.Gotham}, authPanel)

-- ============ START CLIENT ============
local function startClient()
    if authenticated then return end
    authenticated = true

    local cc = new("ColorCorrectionEffect", {TintColor = rgb(210,195,255), Saturation = 0.25, Contrast = 0.15}, Lighting)
    local bloom = new("BloomEffect", {Intensity = 0.8, Size = 30, Threshold = 1.2}, Lighting)
    cc.Enabled, bloom.Enabled = false, false

    -- ===== ESP ARROWS =====
    local arrowGui = new("ScreenGui", {Name = "NL_Arrows", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 50}, pg)
    local arrowPool, ARROW_MAX = {}, 32
    local function makeArrow()
        local root = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, arrowGui)
        local lines = {}
        for i = 1, 3 do lines[i] = new("Frame", {BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = PURPLE, Visible = false}, root) end
        local label = new("TextLabel", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = at(100, 14), TextColor3 = PURPLE_LIGHT, TextSize = 11, Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.3, Visible = false}, root)
        return {root = root, lines = lines, label = label, used = false}
    end
    for i = 1, ARROW_MAX do arrowPool[i] = makeArrow() end
    local function hideArrow(a) a.used = false; a.root.Visible = false; for _, l in ipairs(a.lines) do l.Visible = false end; a.label.Visible = false end
    local function drawArrow(a, dir, screenCenter, player, dist)
        local size = CONFIG.ESP_ArrowSize; local cx, cy = screenCenter.X, screenCenter.Y
        local ox, oy = cx + dir.X * (size * 1.8), cy + dir.Y * (size * 1.8)
        local nx, ny = dir.X, dir.Y; local tx, ty = -dir.Y, dir.X
        local tip = Vector2.new(ox + nx * size, oy + ny * size)
        local baseL = Vector2.new(ox - nx * size * 0.5 + tx * size * 0.6, oy - ny * size * 0.5 + ty * size * 0.6)
        local baseR = Vector2.new(ox - nx * size * 0.5 - tx * size * 0.6, oy - ny * size * 0.5 - ty * size * 0.6)
        local function seg(l, p1, p2)
            local diff = p2 - p1; local len = diff.Magnitude
            if len < 0.1 then l.Visible = false; return end
            l.Visible = true; l.BackgroundColor3 = PURPLE
            l.Position = at((p1.X + p2.X) / 2, (p1.Y + p2.Y) / 2); l.Size = at(len, 2); l.Rotation = math.deg(math.atan2(diff.Y, diff.X))
        end
        seg(a.lines[1], tip, baseL); seg(a.lines[2], tip, baseR); seg(a.lines[3], baseL, baseR)
        a.label.Text = string.format("%d", math.floor(dist)); a.label.Position = at(ox - nx * size * 2, oy - ny * size * 2)
        a.label.Visible = true; a.root.Visible = true; a.used = true
    end
    local function updateArrows(playersData, screenCenter)
        for _, a in ipairs(arrowPool) do if a.used then hideArrow(a) end end
        if not CONFIG.ESP_Arrow then return end
        table.sort(playersData, function(a, b) return a.dist < b.dist end)
        local idx = 0
        for _, pd in ipairs(playersData) do if idx >= ARROW_MAX then break end; if not pd.onScreen then idx = idx + 1; drawArrow(arrowPool[idx], pd.dir, screenCenter, pd.player, pd.dist) end end
    end

    -- ===== 3D ESP =====
    local layer = new("ScreenGui", {Name = "NurpukanESP", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = -1}, pg)
    local EDGES = {{1,2},{3,4},{5,6},{7,8},{1,3},{2,4},{5,7},{6,8},{1,5},{2,6},{3,7},{4,8}}
    local esp = {}
    local function makeEsp()
        local root = new("Folder", {}, layer)
        local function frame() return new("Frame", {BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5,0.5), Visible = false}, root) end
        local function txt() return new("TextLabel", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5,0.5), Size = at(200,18), Text = "", TextColor3 = PURPLE_LIGHT, Font = Enum.Font.GothamMedium, TextStrokeTransparency = 0.3, Visible = false}, root) end
        local e = {root=root, lines={}, name=txt(), dist=txt(), hp=txt(), back=frame(), bar=frame()}
        for i = 1, 12 do e.lines[i] = frame() end
        return e
    end
    local function hide(e) for _, o in ipairs(e.root:GetChildren()) do o.Visible = false end end
    Players.PlayerRemoving:Connect(function(p) if esp[p] then esp[p].root:Destroy(); esp[p] = nil end end)

    local function drawEsp(e, c, r, h, d)
        local pts, minX, minY, maxX, maxY = {}, math.huge, math.huge, -math.huge, -math.huge
        for _, x in ipairs({-2, 2}) do for _, y in ipairs({-3, 2.5}) do for _, z in ipairs({-1.5, 1.5}) do
            local v = cam:WorldToViewportPoint(r.CFrame:PointToWorldSpace(Vector3.new(x, y, z)))
            if v.Z <= 0 then return hide(e) end
            table.insert(pts, Vector2.new(v.X, v.Y)); minX, maxX = math.min(minX, v.X), math.max(maxX, v.X); minY, maxY = math.min(minY, v.Y), math.max(maxY, v.Y)
        end end end
        local boxColor = color(CONFIG.BoxColor)
        for i, edge in ipairs(EDGES) do
            local a, b, l = pts[edge[1]], pts[edge[2]], e.lines[i]; local diff = b - a
            l.Visible = CONFIG.Box; l.BackgroundColor3 = boxColor
            l.Position = at((a.X + b.X) / 2, (a.Y + b.Y) / 2); l.Size = at(math.max(diff.Magnitude, 1), CONFIG.Thick); l.Rotation = math.deg(math.atan2(diff.Y, diff.X))
        end
        local midX = (minX + maxX) / 2
        local function put(t, on, str, x, y) t.Visible = on and true or false; t.Text = tostring(str or ""); t.TextSize = CONFIG.TextSize; t.Position = at(x, y) end
        put(e.name, CONFIG.Name, c.Name, midX, minY - 10); put(e.dist, CONFIG.Distance, math.floor(d) .. " studs", midX, maxY + 10)
        local k = math.clamp(h.Health / h.MaxHealth, 0, 1); local height = maxY - minY
        local hpColor = PURPLE_LIGHT:Lerp(rgb(255, 80, 120), 1 - k)
        e.back.Visible, e.bar.Visible = CONFIG.Health, CONFIG.Health
        e.back.BackgroundColor3, e.bar.BackgroundColor3 = rgb(30, 20, 45), hpColor
        e.back.Position = at(minX - 7, (minY + maxY) / 2); e.back.Size = at(5, height + 2)
        e.bar.Position = at(minX - 7, maxY - height * k / 2); e.bar.Size = at(3, height * k)
        put(e.hp, CONFIG.Health, tostring(math.ceil(h.Health)), minX - 24, maxY - height * k); e.hp.TextColor3 = hpColor
    end

    local function chams(c, on)
        local hl = c:FindFirstChild("NLChams")
        if not on then if hl then hl:Destroy() end return end
        hl = hl or new("Highlight", {Name = "NLChams"}, c)
        local pulse = CONFIG.Pulse and (math.sin(os.clock() * 5) + 1) / 2 * 0.5 or 0
        hl.FillColor, hl.OutlineColor = color(CONFIG.FillColor), color(CONFIG.LineColor)
        hl.FillTransparency = math.min(CONFIG.FillAlpha + pulse, 1); hl.OutlineTransparency = CONFIG.LineAlpha
        hl.DepthMode = CONFIG.Walls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    end
    local function tracer(a, b, col)
        local d = (b - a).Magnitude; if d < 0.1 then return end
        local p = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, Material = Enum.Material.Neon, Color = col or PURPLE, Size = Vector3.new(0.12,0.12,d), CFrame = CFrame.lookAt(a, b) * CFrame.new(0,0,-d/2)}, workspace)
        Debris:AddItem(p, CONFIG.TracerLifetime)
    end
    -- ===== Tool / Attack helpers =====
    local function findToolByKeywords(keywords)
        local char = me.Character
        local function matches(name) local n = name:lower(); for _, k in ipairs(keywords) do if n:find(k) then return true end end return false end
        if char then for _, item in ipairs(char:GetChildren()) do if item:IsA("Tool") and matches(item.Name) then return item end end end
        local bp = me:FindFirstChild("Backpack"); if bp then for _, item in ipairs(bp:GetChildren()) do if item:IsA("Tool") and matches(item.Name) then return item end end end
    end
    local function equipTool(tool)
        if not tool then return false end
        local char = me.Character; if not char then return false end
        if tool.Parent ~= char then local hum = char:FindFirstChildOfClass("Humanoid"); if hum then pcall(function() hum:EquipTool(tool) end) end end
        return true
    end
    local function findNearestEntity(keywords, center, radius)
        local best, bestDist = nil, math.huge
        local function matches(name) local n = name:lower(); for _, k in ipairs(keywords) do if n:find(k) then return true end end return false end
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("BasePart") or v:IsA("Model") then
                if matches(v.Name) then local pos = v:IsA("BasePart") and v.Position or (v.PrimaryPart and v.PrimaryPart.Position); if pos then local d = (pos - center).Magnitude; if d <= radius and d < bestDist then best, bestDist = v, d end end end
            end
        end
        return best, bestDist
    end
    local function attackClick() pcall(function() VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0); task.wait(0.01); VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0) end) end
    local function fireHit(target) if hit and hit:IsA("RemoteEvent") then pcall(function() hit:FireServer(target) end); return true end; return false end
    local function attackWithTool() local char = me.Character; if not char then return false end; local tool = char:FindFirstChildOfClass("Tool"); if tool then pcall(function() tool:Activate() end); return true end; return false end

    local killSound = nil
    local function playKillSound()
        if not CONFIG.KillSound then return end
        if not killSound then killSound = new("Sound", {Name = "NurpukanKillSound", SoundId = "rbxassetid://9046868367", Volume = CONFIG.KillSoundVolume}, SoundService) end
        killSound.Volume = CONFIG.KillSoundVolume; pcall(function() killSound:Play() end)
    end

    -- ===== TargetFX =====
    local THEMES = {["Фиолет"] = rgb(170, 100, 255), ["Светло-фиолет"] = rgb(200, 160, 255), ["Белый"] = rgb(240, 245, 255)}
    local function theme() return THEMES[me:GetAttribute("Theme")] or THEMES["Фиолет"] end
    local fxFolder = new("Folder", {Name = "NL_FX"}, workspace)
    local function fxPart(size) return new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Size = size or Vector3.one * 0.2, Transparency = 1}, fxFolder) end
    local function fxLine(p, a, b, w) local d = (b - a).Magnitude; p.Size = Vector3.new(w, w, d); p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -d / 2); p.Transparency = 0 end
    local pool, souls = {}, {}
    for i = 1, 32 do pool[i] = fxPart() end
    for i = 1, 3 do
        local s = fxPart(Vector3.one * 0.45); s.Shape = Enum.PartType.Ball
        local a0 = new("Attachment", {Position = Vector3.new(0, 0.25, 0)}, s)
        local a1 = new("Attachment", {Position = Vector3.new(0, -0.25, 0)}, s)
        souls[i] = {part = s, trail = new("Trail", {Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35, LightEmission = 1, FaceCamera = true, Transparency = NumberSequence.new(0, 1), WidthScale = NumberSequence.new(1, 0)}, s)}
    end
    local markGui = new("BillboardGui", {Size = UDim2.fromScale(3.2, 3.2), AlwaysOnTop = true, ResetOnSpawn = false, Enabled = false}, pg)
    local holder = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, markGui)
    local diamond = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), BackgroundTransparency = 1}, holder)
    local stroke = new("UIStroke", {Thickness = 4}, diamond)
    new("UICorner", {CornerRadius = UDim.new(0.2, 0)}, diamond)
    local brackets = {}
    for _, x in ipairs({0, 1}) do for _, y in ipairs({0, 1}) do for _, size in ipairs({UDim2.new(0.25, 0, 0, 4), UDim2.new(0, 4, 0.25, 0)}) do table.insert(brackets, new("Frame", {AnchorPoint = Vector2.new(x, y), BorderSizePixel = 0, Position = UDim2.fromScale(0.1 + x * 0.8, 0.1 + y * 0.8), Size = size}, holder)) end end end
    local function ring(center, radius, rot, first, count, w, t)
        for i = 0, count - 1 do
            local a1 = t + i / count * math.pi * 2; local a2 = t + (i + 0.8) / count * math.pi * 2
            fxLine(pool[first + i], center + rot * Vector3.new(math.cos(a1) * radius, 0, math.sin(a1) * radius), center + rot * Vector3.new(math.cos(a2) * radius, 0, math.sin(a2) * radius), w)
        end
    end
    local anchor = fxPart()
    local beams = {}
    for i = 1, 6 do
        local a = math.pi * 2 * i / 6
        local a0 = new("Attachment", {Position = Vector3.new(math.cos(a) * 300, 110 + i % 2 * 30, math.sin(a) * 300)}, anchor)
        local a1 = new("Attachment", {Position = Vector3.new(math.cos(a + 1.2) * 300, 130, math.sin(a + 1.2) * 300)}, anchor)
        beams[i] = new("Beam", {Attachment0 = a0, Attachment1 = a1, Width0 = 60, Width1 = 60, Segments = 30, FaceCamera = true, LightEmission = 1, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.65), NumberSequenceKeypoint.new(1, 1)})}, anchor)
    end
    local air = fxPart(Vector3.new(60, 20, 60))
    local flies = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 25, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.5, 0), LightEmission = 1}, air)

    if hit and hit:IsA("RemoteEvent") then
        hit.OnClientEvent:Connect(function(targetPlayer)
            local style = me:GetAttribute("HitStyle")
            local root = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not root or style == "Выкл" then return end
            for _ = 1, 12 do
                local money = style == "Деньги"
                local p = fxPart(money and Vector3.new(0.9, 0.05, 0.45) or Vector3.new(0.2, 0.8, 0.2))
                p.Color = money and rgb(90, 220, 110) or theme()
                p.Position, p.Transparency = root.Position, 0
                local goal = root.Position + Vector3.new(math.random(-6, 6), math.random(-2, 5), math.random(-6, 6))
                TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quart), {Position = goal, Orientation = Vector3.new(math.random(360), math.random(360), 0), Transparency = 1}):Play()
                Debris:AddItem(p, 0.9)
            end
        end)
    end

    local lastBolt = 0
    RunService:BindToRenderStep("NL_FX", Enum.RenderPriority.Camera.Value + 3, function()
        local t, col = os.clock(), theme()
        local style = me:GetAttribute("TargetStyle")
        local plr = Players:FindFirstChild(me:GetAttribute("Target") or "")
        local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local pos = root and root.Position
        local keep = style == "Молния" and t - lastBolt < 0.08 and pos
        if not keep then for _, p in ipairs(pool) do p.Transparency = 1; p.Color = col end end
        for i, s in ipairs(souls) do
            local on = pos ~= nil and style == "Души"
            s.trail.Enabled, s.part.Transparency = on, on and 0 or 1
            s.part.Color, s.trail.Color = col, ColorSequence.new(col)
            if on then local a = t * 4 + i * math.pi * 2 / 3; s.part.Position = pos + Vector3.new(math.cos(a) * 2.3, math.sin(t * 2 + i * 2) * 1.8, math.sin(a) * 2.3) end
        end
        markGui.Enabled = pos ~= nil and (style == "Ромб" or style == "Скобы" or style == "Звёзды")
        markGui.Adornee = root
        diamond.Visible = style == "Ромб" or style == "Звёзды"; diamond.Rotation = 45 + t * 120
        stroke.Color, stroke.Thickness = col, style == "Звёзды" and 2 or 4
        for _, b in ipairs(brackets) do b.Visible, b.BackgroundColor3 = style == "Скобы", col end
        holder.Rotation = style == "Скобы" and t * 90 or 0
        if pos then
            if style == "Цепи" then ring(pos, 2.6, CFrame.Angles(0.35, t, 0.2), 1, 16, 0.18, t * 2); ring(pos, 2.6, CFrame.Angles(-0.35, -t, -0.2), 17, 16, 0.18, -t * 2)
            elseif style == "Кольцо" then ring(pos + Vector3.new(0, math.sin(t * 3) * 2.5, 0), 2.3, CFrame.new(), 1, 32, 0.15, 0)
            elseif style == "Звёзды" then for i = 1, 8 do local a = t * 2 + i * math.pi / 4; local c = pos + Vector3.new(math.cos(a) * 2.5, math.sin(t * 3 + i) * 2, math.sin(a) * 2.5); fxLine(pool[i], c - Vector3.new(0, 0.35, 0), c + Vector3.new(0, 0.35, 0), 0.08); fxLine(pool[i + 8], c - Vector3.new(0.35, 0, 0), c + Vector3.new(0.35, 0, 0), 0.08) end
            elseif style == "Молния" and not keep then
                lastBolt = t
                for bolt = 0, 3 do
                    local function rnd() return Vector3.new(math.random(-20, 20), math.random(-30, 30), math.random(-20, 20)) / 10 end
                    local prev = pos + rnd()
                    for i = 1, 5 do local nxt = prev + rnd() * 0.4; fxLine(pool[bolt * 5 + i], prev, nxt, 0.1); prev = nxt end
                end
            end
        end
        local camPos = cam.CFrame.Position
        anchor.Position = camPos
        for i, b in ipairs(beams) do b.Enabled = me:GetAttribute("Aurora") == true; b.Color = ColorSequence.new(col, rgb(160, 100, 255)); b.CurveSize0, b.CurveSize1 = math.sin(t * 0.4 + i) * 90, math.cos(t * 0.3 + i) * 90 end
        air.Position = camPos
        flies.Enabled = me:GetAttribute("Fireflies") == true; flies.Color = ColorSequence.new(col)
    end)

    -- ===== Cosmetics =====
    local WHITE_C, BLACK_C = Color3.new(1, 1, 1), Color3.new()
    local V, CF = Vector3.new, CFrame.new
    local cosmeticState = {Skin = "Нет", Sky = "Обычное", KillFx = "Выкл", Halo = false, Souls = false}
    local SKINS = {
        ["Робот"] = {{V(2.2, 2.2, 1.2), V(0, 0, 0), rgb(120, 130, 145)}, {V(1.6, 1.3, 1.3), V(0, 1.9, 0), rgb(160, 170, 185)}, {V(1.2, 0.3, 0.1), V(0, 2, -0.7), rgb(0, 255, 220)}, {V(0.6, 2, 0.6), V(-1.5, 0, 0), rgb(90, 95, 110)}, {V(0.6, 2, 0.6), V(1.5, 0, 0), rgb(90, 95, 110)}, {V(0.7, 1.8, 0.7), V(-0.6, -2, 0), rgb(90, 95, 110)}, {V(0.7, 1.8, 0.7), V(0.6, -2, 0), rgb(90, 95, 110)}},
        ["Пришелец"] = {{V(1.4, 2, 1), V(0, -0.2, 0), rgb(80, 200, 120)}, {V(2.6, 2.6, 2.6), V(0, 2, 0), rgb(110, 235, 140), true}, {V(0.7, 0.7, 0.7), V(-0.55, 2.2, -1.05), BLACK_C, true}, {V(0.7, 0.7, 0.7), V(0.55, 2.2, -1.05), BLACK_C, true}, {V(0.4, 1.8, 0.4), V(-0.5, -2, 0), rgb(80, 200, 120)}, {V(0.4, 1.8, 0.4), V(0.5, -2, 0), rgb(80, 200, 120)}},
        ["Пингвин-пират"] = {{V(2.8, 2.8, 2.8), V(0, -0.6, 0), rgb(25, 30, 45), true}, {V(1.9, 1.9, 1.9), V(0, -0.7, -0.6), WHITE_C, true}, {V(1.8, 1.8, 1.8), V(0, 1.4, 0), rgb(25, 30, 45), true}, {V(0.6, 0.3, 0.8), V(0, 1.2, -1.1), rgb(255, 160, 30)}, {V(0.45, 0.45, 0.2), V(-0.35, 1.65, -0.85), BLACK_C}, {V(2.2, 0.35, 1.4), V(0, 2.35, 0), rgb(150, 30, 40)}, {V(0.9, 0.3, 1.2), V(-0.7, -2.5, -0.3), rgb(255, 160, 30)}, {V(0.9, 0.3, 1.2), V(0.7, -2.5, -0.3), rgb(255, 160, 30)}},
        ["Голем"] = {{V(2.8, 2.4, 1.8), V(0, 0.1, 0), rgb(60, 45, 45)}, {V(1.3, 1.2, 1.3), V(0, 2, 0), rgb(75, 55, 50)}, {V(0.8, 0.8, 0.2), V(0, 0.2, -1), rgb(255, 110, 20), true}, {V(1.1, 2.6, 1.1), V(-2, -0.2, 0), rgb(75, 55, 50)}, {V(1.1, 2.6, 1.1), V(2, -0.2, 0), rgb(75, 55, 50)}, {V(1, 1.6, 1), V(-0.8, -2.1, 0), rgb(60, 45, 45)}, {V(1, 1.6, 1), V(0.8, -2.1, 0), rgb(60, 45, 45)}},
    }
    local skinFolder = new("Folder", {Name = "NL_Skins"}, workspace)
    local skinParts, skinName, skinChar, skinModel = {}, nil, nil, nil
    local function buildSkin(char)
        for _, s in ipairs(skinParts) do s.part:Destroy() end
        if skinModel then skinModel:Destroy(); skinModel = nil end
        skinParts, skinName, skinChar = {}, cosmeticState.Skin, char
        for _, d in ipairs(SKINS[skinName] or {}) do
            local p = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = d[1], Color = d[3], Material = Enum.Material.Neon, Shape = d[4] and Enum.PartType.Ball or Enum.PartType.Block, Parent = skinFolder})
            table.insert(skinParts, {part = p, offset = CF(d[2])})
        end
        if skinName == "Своя" then
            local mine = RS:FindFirstChild("MyModel")
            if mine then
                local model = mine:Clone(); model.Parent = skinFolder
                for _, p in ipairs(model:GetDescendants()) do
                    if p:IsA("BasePart") then p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false end
                end
                skinModel = model
            else warn("[Nurpukan] Skin 'Своя': ReplicatedStorage.MyModel not found") end
        end
    end
    local haloParts, soulParts = {}, {}
    for i = 1, 20 do haloParts[i] = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = V(0.14, 0.14, 0.42), Color = rgb(200, 160, 255), Material = Enum.Material.Neon}, workspace) end
    for i = 1, 3 do
        local s = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = V(0.5, 0.5, 0.5), Color = PURPLE, Material = Enum.Material.Neon, Shape = Enum.PartType.Ball}, workspace)
        local a0 = new("Attachment", {Position = V(0, 0.25, 0)}, s); local a1 = new("Attachment", {Position = V(0, -0.25, 0)}, s)
        local tr = new("Trail", {Attachment0 = a0, Attachment1 = a1, Lifetime = 0.5, LightEmission = 1, FaceCamera = true, Color = ColorSequence.new(PURPLE, WHITE_C), Transparency = NumberSequence.new(0, 1), WidthScale = NumberSequence.new(1, 0), Enabled = false}, s)
        soulParts[i] = {part = s, trail = tr}
    end
    local skyDef = {Clock = Lighting.ClockTime, Ambient = Lighting.OutdoorAmbient}
    local skyCC = new("ColorCorrectionEffect", {}, Lighting)
    local skyAnchor = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = V(1,1,1), Parent = workspace})
    local skyWaves = {}
    for i = 1, 8 do
        local a = math.pi * 2 * i / 8
        local a0 = new("Attachment", {Position = V(math.cos(a) * 350, 40 + i % 3 * 30, math.sin(a) * 350)}, skyAnchor)
        local a1 = new("Attachment", {Position = V(math.cos(a + 2) * 120, 220, math.sin(a + 2) * 120)}, skyAnchor)
        skyWaves[i] = new("Beam", {Attachment0 = a0, Attachment1 = a1, Segments = 40, Width0 = 14, Width1 = 4, FaceCamera = true, LightEmission = 1, Transparency = NumberSequence.new(0.35), Enabled = false}, skyAnchor)
    end
    local SKIES = {
        ["Обычное"] = {skyDef.Clock, skyDef.Ambient, WHITE_C, 0},
        ["Чёрно-белое"] = {0, rgb(110, 110, 110), WHITE_C, -1, WHITE_C},
        ["Галактика"] = {0, rgb(80, 60, 130), rgb(200, 180, 255), 0.3, PURPLE},
        ["Закат"] = {17.8, rgb(170, 110, 90), rgb(255, 215, 190), 0.3},
        ["Кровавое"] = {0, rgb(120, 40, 40), rgb(255, 150, 150), 0.1, rgb(255, 40, 40)},
    }
    local function applySky()
        local s = SKIES[cosmeticState.Sky]
        Lighting.ClockTime, Lighting.OutdoorAmbient, skyCC.TintColor, skyCC.Saturation = s[1], s[2], s[3], s[4]
        for _, b in ipairs(skyWaves) do b.Enabled = s[5] ~= nil; if s[5] then b.Color = ColorSequence.new(s[5]) end end
    end
    local function killFx(char)
        local style = cosmeticState.KillFx
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if style == "Выкл" or not root then return end
        local pos, pieces = root.Position, {}
        for _, p in ipairs(char:GetChildren()) do
            if p:IsA("BasePart") and p ~= root then table.insert(pieces, {p.Position, p.Color, p.Transparency, p}); p.Transparency = 1 end
        end
        task.delay(5, function() for _, d in ipairs(pieces) do if d[4] and d[4].Parent then d[4].Transparency = d[3] end end end)
        if style == "Пиксели" then
            local portal = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = V(5, 5, 5), Color = BLACK_C, Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, Position = pos + V(0, 22, 0)}, workspace)
            Debris:AddItem(portal, 3)
            for _, d in ipairs(pieces) do for _ = 1, 8 do
                local c = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = V(0.35, 0.35, 0.35), Color = d[2], Material = Enum.Material.Neon}, workspace)
                c.Position = d[1] + V(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6)) / 10
                task.delay(math.random() * 0.8, function() TweenService:Create(c, TweenInfo.new(1.6, Enum.EasingStyle.Quad), {Position = portal.Position, Size = V(0.05, 0.05, 0.05)}):Play() end)
                Debris:AddItem(c, 2.5)
            end end
            return
        end
        local car = new("Model", {}, workspace)
        local function add(sz, off, col) local p = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = sz, Color = col, Material = Enum.Material.Neon}, car); p.CFrame = CF(off); return p end
        local body = add(V(9, 4, 5), V(0,0,0), WHITE_C)
        add(V(3, 2.6, 5), V(6,-0.7,0), WHITE_C); add(V(9.1, 0.6, 5.1), V(0,-0.4,0), rgb(220,40,40))
        local lamp = add(V(1, 0.6, 3), V(2,2.3,0), rgb(255,0,0))
        for _, x in ipairs({-3, 5.5}) do for _, z in ipairs({-2.5, 2.5}) do add(V(1.6, 1.6, 0.6), V(x,-2.2,z), BLACK_C) end end
        car.PrimaryPart = body
        local drive = new("NumberValue", {Value = -60}, car)
        local ground = CF(pos + V(0, 0.5, 4))
        car:PivotTo(ground + V(-60, 0, 0))
        drive.Changed:Connect(function(x) car:PivotTo(ground + V(x, 0, 0)); lamp.Color = os.clock() % 0.4 < 0.2 and rgb(255,0,0) or rgb(0,80,255) end)
        TweenService:Create(drive, TweenInfo.new(1.5, Enum.EasingStyle.Quad), {Value = 0}):Play()
        task.delay(2.3, function() TweenService:Create(drive, TweenInfo.new(1.8, Enum.EasingStyle.Quad), {Value = 70}):Play() end)
        Debris:AddItem(car, 4.2)
    end
    local function watch(plr)
        local function hook(char) local hum = char:WaitForChild("Humanoid", 10); if hum then hum.Died:Connect(function() killFx(char) end) end end
        plr.CharacterAdded:Connect(hook)
        if plr.Character then task.spawn(hook, plr.Character) end
    end
    for _, p in ipairs(Players:GetPlayers()) do watch(p) end
    Players.PlayerAdded:Connect(watch)

    -- ===== Physics Stars =====
    local MAX_STARS, RADIUS, HEIGHT = 200, 45, 35
    local starFolder = new("Folder", {Name = "Stars"}, workspace)
    local stars, pending = {}, 0
    local function spawnStar(center)
        local part = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Position = center + Vector3.new(math.random(-RADIUS, RADIUS), HEIGHT + math.random(-5, 5), math.random(-RADIUS, RADIUS))}, starFolder)
        local size = CONFIG.StarSize
        local bill = new("BillboardGui", {Size = UDim2.fromScale(size, size), LightInfluence = 0}, part)
        local t = new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "★", TextScaled = true, TextColor3 = PURPLE:Lerp(Color3.new(1, 1, 1), math.random())}, bill)
        table.insert(stars, {part = part, text = t, bounces = 0, age = 0, vel = Vector3.new(math.random(-20, 20) / 10, -CONFIG.StarFallSpeed, math.random(-20, 20) / 10)})
    end
    local function updateStars(dt)
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if CONFIG.Stars and root then
            pending += dt * CONFIG.StarRate
            while pending >= 1 do pending -= 1; if #stars < MAX_STARS then spawnStar(root.Position) end end
        end
        local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Exclude; params.RespectCanCollide = true
        local ignore = {starFolder}; for _, plr in ipairs(Players:GetPlayers()) do if plr.Character then table.insert(ignore, plr.Character) end end
        params.FilterDescendantsInstances = ignore
        for i = #stars, 1, -1 do
            local st = stars[i]; st.age += dt
            if st.bounces > 0 then st.vel -= Vector3.new(0, 40 * dt, 0) end
            local pos, step = st.part.Position, st.vel * dt
            local result = workspace:Raycast(pos, step, params)
            if result then st.bounces += 1; local n = result.Normal; st.vel = (st.vel - 2 * st.vel:Dot(n) * n) * 0.55; st.part.Position = result.Position + n * 0.1
            else st.part.Position = pos + step end
            if st.bounces >= CONFIG.StarBounces then st.text.TextTransparency += dt * 2 end
            if not CONFIG.Stars or st.text.TextTransparency >= 1 or st.age > 15 then st.part:Destroy(); table.remove(stars, i) end
        end
    end
    RunService.Heartbeat:Connect(updateStars)

    -- ===== Silent Aim =====
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        if not CONFIG.SilentAim then return oldNamecall(self, ...) end
        local method = getnamecallmethod(); if method ~= "FireServer" then return oldNamecall(self, ...) end
        local args = {...}; local char = me.Character; local root = char and char:FindFirstChild("HumanoidRootPart"); if not root then return oldNamecall(self, ...) end
        local best, bestDist = nil, CONFIG.SA_Range
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= me and p.Character then
                local r = p.Character:FindFirstChild("HumanoidRootPart"); local h = p.Character:FindFirstChildOfClass("Humanoid")
                if r and h and h.Health > 0 then local d = (r.Position - root.Position).Magnitude; if d < bestDist then if not (CONFIG.SA_TeamCheck and p.Team and me.Team and p.Team == me.Team) then best, bestDist = p, d end end end
            end
        end
        if best and math.random() <= CONFIG.SA_HitChance then
            local bestChar = best.Character; local bestHRP = bestChar and bestChar:FindFirstChild("HumanoidRootPart"); local bestHead = bestChar and bestChar:FindFirstChild("Head"); local aimPart = bestHead or bestHRP; local aimPos = aimPart and aimPart.Position
            local changed = false
            for i, v in ipairs(args) do
                if typeof(v) == "Instance" and v:IsA("Player") then args[i] = best; changed = true
                elseif typeof(v) == "Vector3" and aimPos then args[i] = aimPos; changed = true
                elseif typeof(v) == "CFrame" and aimPos then args[i] = CFrame.new(root.Position, aimPos); changed = true
                elseif typeof(v) == "Instance" and v:IsA("BasePart") and aimPart then args[i] = aimPart; changed = true end
            end
            if changed then if CONFIG.ShowTracers and aimPos then tracer(root.Position + root.CFrame.LookVector * 1.5 + Vector3.new(0, 1, 0), aimPos, CONFIG.TracerColor) end; return oldNamecall(self, table.unpack(args)) end
        end
        return oldNamecall(self, ...)
    end)

    -- ===== Main Loop =====
    local lastHit, lastCrystal, lastAnchor, lastCity = 0, 0, 0, 0
    local origWalkSpeed = 16
    local wasNight = nil

    RunService.RenderStepped:Connect(function(dt)
        local char = me.Character; local root = char and char:FindFirstChild("HumanoidRootPart"); local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (root and hum) then return end
        local pos = root.Position

        local night = me:GetAttribute("NightMode")
        if night ~= wasNight then wasNight = night; Lighting.ClockTime = night and 0 or 14; Lighting.Ambient = night and rgb(80,65,120) or rgb(128,128,128); Lighting.OutdoorAmbient = Lighting.Ambient; cc.Enabled, bloom.Enabled = night, night end
        cam.FieldOfView = me:GetAttribute("WideFov") and 95 or 70

        if skinName ~= cosmeticState.Skin or skinChar ~= char then buildSkin(char) end
        if #skinParts > 0 then
            for _, p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier = 1 end end
            local head = char:FindFirstChild("Head"); local zoomed = head and (cam.CFrame.Position - head.Position).Magnitude < 2
            for _, s in ipairs(skinParts) do if s.offset and not (skinModel and s.part:IsDescendantOf(skinModel)) then s.part.CFrame = root.CFrame * s.offset end; s.part.LocalTransparencyModifier = zoomed and 1 or 0 end
            if skinModel then skinModel:PivotTo(root.CFrame) end
        end
        local head = char:FindFirstChild("Head")
        if head then for i, p in ipairs(haloParts) do local a = os.clock() * 1.5 + i / #haloParts * math.pi * 2; p.CFrame = CF(head.Position + V(math.cos(a) * 1.1, 1.7 + math.sin(os.clock() * 2) * 0.12, math.sin(a) * 1.1)) * CFrame.Angles(0, -a, 0); p.Transparency = cosmeticState.Halo and 0 or 1 end end
        for i, s in ipairs(soulParts) do local a = os.clock() * 2.5 + i * math.pi * 2 / 3; s.part.Position = root.Position + V(math.cos(a) * 3, math.sin(os.clock() * 2 + i * 2) * 1.5, math.sin(a) * 3); s.part.Transparency = cosmeticState.Souls and 0.2 or 1; s.trail.Enabled = cosmeticState.Souls end
        skyAnchor.Position = cam.CFrame.Position
        for i, b in ipairs(skyWaves) do b.CurveSize0, b.CurveSize1 = math.sin(os.clock() * 0.7 + i) * 180, math.cos(os.clock() * 0.5 + i * 2) * 180 end

        for _, p in ipairs(Players:GetPlayers()) do local c = p.Character; if c then for _, part in ipairs(c:GetChildren()) do if part.Name == "Wing" then part.LocalTransparencyModifier = CONFIG.Wings and 0 or 1; local w = part:FindFirstChild("WingWeld"); if w then w.C0 = CFrame.Angles(0, part:GetAttribute("Side") * math.sin(os.clock() * 4) * 0.25, 0) * part:GetAttribute("Base") end end end end end

        local best, bestDist = nil, math.huge
        local arrowData = {}
        local vp = cam.ViewportSize
        local screenCenter = Vector2.new(vp.X / 2, vp.Y / 2)
        for _, p in ipairs(Players:GetPlayers()) do
            if p == me then continue end
            local c = p.Character; esp[p] = esp[p] or makeEsp(); local e = esp[p]
            local r = c and c:FindFirstChild("HumanoidRootPart"); local h = c and c:FindFirstChildOfClass("Humanoid")
            if not (r and h and h.Health > 0) then hide(e); if c then chams(c, false) end; continue end
            h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            local d = (r.Position - pos).Magnitude
            local visible = CONFIG.ESP and d <= CONFIG.MaxDist
            if visible then local ok = pcall(drawEsp, e, p, r, h, d); if not ok then hide(e) end else hide(e) end
            chams(c, visible and CONFIG.Chams)
            local onScreen = false
            local sp, on = cam:WorldToViewportPoint(r.Position)
            if on and sp.Z > 0 and sp.X >= 0 and sp.X <= vp.X and sp.Y >= 0 and sp.Y <= vp.Y then onScreen = true end
            local dir3 = (r.Position - cam.CFrame.Position); local localDir = cam.CFrame:VectorToObjectSpace(dir3); local dir2 = Vector2.new(localDir.X, -localDir.Y)
            if dir2.Magnitude < 0.001 then dir2 = Vector2.new(1, 0) end; dir2 = dir2.Unit
            table.insert(arrowData, {player = p, dist = d, onScreen = onScreen, dir = dir2})
            if d < bestDist then best, bestDist = p, d end
        end
        updateArrows(arrowData, screenCenter)
        me:SetAttribute("Target", best and bestDist <= 40 and best.Name or "")

        if CONFIG.KillAura and best and bestDist <= 30 and hum.Health > 0 and os.clock() - lastHit >= 0.625 then
            local tgtHRP = best.Character and best.Character:FindFirstChild("HumanoidRootPart")
            if tgtHRP then lastHit = os.clock(); if not fireHit(best) then if not attackWithTool() then attackClick() end end; tracer(pos, tgtHRP.Position, CONFIG.TracerColor); playKillSound() end
        end
        hum.AutoRotate = not CONFIG.SpinBot
        if CONFIG.SpinBot then root.CFrame *= CFrame.Angles(0, dt * 25, 0) end

        if CONFIG.CrystalAura and best and bestDist <= CONFIG.CrystalRange then
            local tgtHRP = best.Character and best.Character:FindFirstChild("HumanoidRootPart")
            if tgtHRP and os.clock() - lastCrystal >= CONFIG.CrystalDelay then local crystalTool = findToolByKeywords({"end crystal", "end_crystal", "crystal"}); if crystalTool then equipTool(crystalTool) end; local existing = findNearestEntity({"end crystal", "end_crystal", "crystal"}, tgtHRP.Position, CONFIG.CrystalRange); if existing then attackClick() else if crystalTool then pcall(function() crystalTool:Activate() end) else attackClick() end end; lastCrystal = os.clock() end
        end
        if CONFIG.AnchorAura and best and bestDist <= CONFIG.AnchorRange then
            local tgtHRP = best.Character and best.Character:FindFirstChild("HumanoidRootPart")
            if tgtHRP and os.clock() - lastAnchor >= CONFIG.AnchorDelay then local anchorTool = findToolByKeywords({"respawn anchor", "respawn_anchor", "anchor"}); if anchorTool then equipTool(anchorTool) end; local existing = findNearestEntity({"respawn anchor", "respawn_anchor", "anchor"}, tgtHRP.Position, CONFIG.AnchorRange); if existing then attackClick() else if anchorTool then pcall(function() anchorTool:Activate() end) else attackClick() end end; lastAnchor = os.clock() end
        end
        if CONFIG.Surround then local blockTool = findToolByKeywords({"obsidian", "bedrock", "block"}); if blockTool then equipTool(blockTool); for _, off in ipairs({Vector3.new(1,0,0), Vector3.new(-1,0,0), Vector3.new(0,0,1), Vector3.new(0,0,-1)}) do local p = pos + off * 3; if not findNearestEntity({"obsidian", "bedrock"}, p, 1.5) then pcall(function() blockTool:Activate() end) end end end end
        if CONFIG.AutoCity and best then local tgtHRP = best.Character and best.Character:FindFirstChild("HumanoidRootPart"); if tgtHRP and bestDist <= CONFIG.AutoCityRange and os.clock() - lastCity >= CONFIG.AutoCityDelay then local pickaxe = findToolByKeywords({"pickaxe", "diamond pickaxe", "netherite pickaxe"}); if pickaxe then equipTool(pickaxe) end; local block = findNearestEntity({"obsidian", "bedrock", "block"}, tgtHRP.Position, CONFIG.AutoCityRange); if block then attackClick() end; lastCity = os.clock() end end

        if CONFIG.Speed then hum.WalkSpeed = origWalkSpeed * CONFIG.SpeedMult else hum.WalkSpeed = origWalkSpeed end
        if CONFIG.Fly then hum.PlatformStand = true; local move = Vector3.new(0,0,0)
            if UIS:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0,1,0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then move -= Vector3.new(0,1,0) end
            root.Velocity = move * 50
        elseif hum.PlatformStand then hum.PlatformStand = false end
        if CONFIG.HitboxExpand then for _, p in ipairs(Players:GetPlayers()) do if p ~= me and p.Character then local r = p.Character:FindFirstChild("HumanoidRootPart"); if r and not r:GetAttribute("NurpukanHB") then r:SetAttribute("NurpukanHB", r.Size); r.Size = r.Size * CONFIG.HitboxSize end end end
        else for _, p in ipairs(Players:GetPlayers()) do if p.Character then local r = p.Character:FindFirstChild("HumanoidRootPart"); if r and r:GetAttribute("NurpukanHB") then r.Size = r:GetAttribute("NurpukanHB"); r:SetAttribute("NurpukanHB", nil) end end end end
        if CONFIG.Fullbright then Lighting.Brightness = 2; Lighting.ClockTime = 12 end
    end)
    -- ===== HUD / Fog (NL_Hud) =====
    local hudGui = new("ScreenGui", {Name = "NL_Hud", ResetOnSpawn = false}, pg)
    local function glass(props, parent)
        local f = new("Frame", props, parent or hudGui)
        f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = BG, 0.3, 0
        round(f, 10); new("UIStroke", {Color = WHITE, Transparency = 0.75}, f); return f
    end
    local card = glass({AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = at(230, 48)})
    new("ImageLabel", {Position = at(7, 7), Size = at(34, 34), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. me.UserId .. "&w=48&h=48"}, card)
    local info = new("TextLabel", {Position = at(48, 6), Size = UDim2.new(1, -56, 0, 20), BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left}, card)
    local back = new("Frame", {Position = at(48, 32), Size = UDim2.new(1, -58, 0, 7), BackgroundColor3 = Color3.new(), BorderSizePixel = 0}, card); round(back, 4)
    local bar = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0}, back); round(bar, 4)

    -- Fog (5 глубин, фиолетовый)
    local savedFog = {Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor}
    local hiddenAtm, fogDepths, fogIdx = {}, {"Выкл", 60, 120, 250, 500}, 3
    local function applyFog()
        local d = fogDepths[fogIdx]
        if d == "Выкл" then Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = savedFog[1], savedFog[2], savedFog[3]; for _, a in ipairs(hiddenAtm) do a.Parent = Lighting end; hiddenAtm = {}
        else
            for _, a in ipairs(Lighting:GetChildren()) do if a:IsA("Atmosphere") then table.insert(hiddenAtm, a); a.Parent = nil end end
            Lighting.FogStart, Lighting.FogEnd = d * 0.15, d; Lighting.FogColor = rgb(95, 45, 165)
        end
    end

    -- Dynamic Sky (6 фаз, NL_Sky)
    local PHASE_TIME = 20
    local PHASES = {
        {13, rgb(150,150,160), rgb(255,235,245), rgb(255,255,255), rgb(255,170,200), 30, 4, 0.35},
        {15, rgb(80,90,110), rgb(190,205,235), rgb(80,90,110), rgb(180,210,255), 300, 60, 0.15},
        {19.5, rgb(80,100,140), rgb(200,220,255), rgb(70,100,160), rgb(255,255,255), 90, 7, 0.3},
        {0, rgb(50,90,70), rgb(180,255,210), rgb(30,130,100), rgb(150,255,90), 25, 1, 0.4},
        {17.7, rgb(170,100,70), rgb(255,210,180), rgb(255,110,60), rgb(255,140,30), 25, 5, 0.45},
        {1, rgb(90,60,130), rgb(215,190,255), rgb(110,40,180), rgb(200,150,255), 40, 3, 0.3},
    }
    local savedSky = {Lighting.ClockTime, Lighting.OutdoorAmbient}
    local terrain = workspace.Terrain
    local clouds = terrain:FindFirstChildOfClass("Clouds") or new("Clouds", {Cover = 0.65, Density = 0.6}, terrain)
    local skyTint = new("ColorCorrectionEffect", {Name = "NL_SkyTint"}, Lighting)
    local cloudPart = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(100,1,100)}, workspace)
    local drops = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", EmissionDirection = Enum.NormalId.Bottom, Lifetime = NumberRange.new(4,6), LightEmission = 0.8, SpreadAngle = Vector2.new(8,8), Enabled = false}, cloudPart)
    local skyEnabled, skyIndex, skyElapsed = true, 1, 0
    local function applySkyPhase()
        local p = PHASES[skyIndex]; local info = TweenInfo.new(4)
        TweenService:Create(Lighting, info, {ClockTime = p[1], OutdoorAmbient = p[2]}):Play()
        TweenService:Create(skyTint, info, {TintColor = p[3]}):Play()
        TweenService:Create(clouds, info, {Color = p[4]}):Play()
        drops.Color, drops.Rate = ColorSequence.new(p[5]), p[6]
        drops.Speed, drops.Size = NumberRange.new(p[7], p[7] * 1.3), NumberSequence.new(p[8])
    end
    RunService.RenderStepped:Connect(function(dt)
        cloudPart.Position = cam.CFrame.Position + Vector3.new(0, 30, 0)
        drops.Enabled = skyEnabled
        if skyEnabled then skyElapsed += dt; if skyElapsed >= PHASE_TIME then skyElapsed, skyIndex = 0, skyIndex % #PHASES + 1; applySkyPhase() end end
        local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
        if hum then info.Text = me.DisplayName .. "  |  " .. math.ceil(hum.Health) .. " HP"; bar.Size = bar.Size:Lerp(UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1), math.min(dt * 8, 1)) end
    end)
    applySkyPhase()

    -- ===== NL_Glass GUI =====
    local ACCENTS = {{rgb(140, 95, 255), rgb(80, 190, 255)}, {rgb(255, 80, 150), rgb(255, 165, 90)}, {rgb(45, 220, 160), rgb(60, 140, 255)}}
    local accentIdx = 1
    local gradients = {}
    local function accented(o) local g = new("UIGradient", {Color = ColorSequence.new(ACCENTS[accentIdx][1], ACCENTS[accentIdx][2])}, o); table.insert(gradients, g); return g end

    local glassGui = new("ScreenGui", {Name = "NL_Glass", ResetOnSpawn = false, DisplayOrder = 10}, pg)
    local blur = new("BlurEffect", {Name = "NL_Blur", Size = 0}, Lighting)

    -- ОСТРОВОК: в самом верху, почти у рамки (2 px)
    local island = new("TextButton", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = at(220, 30), BackgroundColor3 = Color3.new(), Text = "", AutoButtonColor = false}, glassGui)
    round(island, 15)
    local dot = box(island, UDim2.new(0, 12, 0.5, -4), at(8, 8), WHITE, 4); accented(dot)
    local status = text(island, "", 11, at(28, 0), UDim2.new(1, -36, 1, 0))

    local window = box(glassGui, UDim2.new(0.5, 0, 0.5, 18), at(480, 290), BG, 18)
    window.AnchorPoint, window.Visible, window.Active = Vector2.new(0.5, 0.5), false, true
    local scale = new("UIScale", {}, window)
    local strokeW = new("UIStroke", {Thickness = 1.5, Color = WHITE, Transparency = 0.2}, window); accented(strokeW)
    local side = box(window, at(8, 8), at(122, 274), SIDE, 14)
    local logo = text(side, "✦ Nurpukan", 14, at(12, 10), at(110, 22)); accented(logo)
    local title = text(window, "Мир", 18, at(144, 10), at(130, 20))
    local subtitle = text(window, "Небо и погода", 10, at(144, 31), at(130, 12), MUTED, Enum.Font.Gotham)
    local search = round(new("TextBox", {Position = at(310, 11), Size = at(160, 30), BackgroundColor3 = CARD, Text = "", PlaceholderText = "⌕ Поиск", PlaceholderColor3 = MUTED, TextColor3 = WHITE, Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false}, window), 8)
    local grid = new("ScrollingFrame", {Position = at(140, 52), Size = at(334, 230), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, window)
    new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2)}, grid)
    new("UIGridLayout", {CellSize = at(161, 58), CellPadding = at(6, 6), SortOrder = Enum.SortOrder.LayoutOrder}, grid)

    local CATEGORY = {["Небо"] = "Мир", ["Динамик небо"] = "Мир", ["Туман, глубина"] = "Мир", ["Звёзды"] = "Мир", ["Темп падения"] = "Мир", ["Частота"] = "Мир", ["Отскоки"] = "Мир", ["Размер"] = "Мир", ["Скин"] = "Образ", ["Нимб"] = "Образ", ["Души"] = "Образ", ["Трейл"] = "Образ", ["Круги прыжка"] = "Образ"}
    local DESC = {["Небо"] = "Выбор неба", ["Динамик небо"] = "Смена погоды", ["Туман, глубина"] = "Фиолетовая дымка", ["Звёзды"] = "Звездопад", ["Темп падения"] = "Скорость", ["Частота"] = "Звёзд в секунду", ["Отскоки"] = "Удары о землю", ["Размер"] = "Величина звёзд", ["Скин"] = "Моделька", ["Нимб"] = "Над головой", ["Души"] = "Огоньки вокруг", ["Трейл"] = "След за спиной", ["Круги прыжка"] = "Волна в прыжке", ["Килл-эффект"] = "При смерти", ["HUD"] = "Плашка HP"}
    local tab, cards = "Мир", {}

    local function filter(animate)
        local q, n = string.lower(search.Text), 0
        for _, c in ipairs(cards) do
            local show
            if q ~= "" then show = string.find(string.lower(c.button.Text), q, 1, true) ~= nil
            else show = (CATEGORY[c.name] or "Эффекты") == tab end
            c.button.Visible = show
            if show and animate then n += 1; c.scale.Scale = 0.7; task.delay(n * 0.025, function() tween(c.scale, 0.35, {Scale = 1}, Enum.EasingStyle.Back) end) end
        end
    end
    search:GetPropertyChangedSignal("Text"):Connect(function() filter() end)

    local function adopt(b)
        if not b:IsA("TextButton") then return end
        b.TextTransparency, b.BackgroundTransparency, b.BackgroundColor3, b.AutoButtonColor = 1, 0, CARD, false
        local head = text(b, "", 11, at(12, 11), at(100, 14))
        local desc = text(b, "", 9, at(12, 29), at(100, 12), MUTED, Enum.Font.Gotham)
        local bar = box(b, at(0, 14), at(3, 30), WHITE, 2); accented(bar)
        local track = box(b, UDim2.new(1, -42, 0.5, -9), at(32, 18), rgb(50, 50, 68), 9)
        local fill = box(track, at(0, 0), UDim2.fromScale(1, 1), WHITE, 9); accented(fill)
        local knob = box(track, at(2, 2), at(14, 14), WHITE, 7); knob.ZIndex = 2
        local chip = text(b, "", 10, UDim2.new(1, -66, 0.5, -10), at(58, 20))
        chip.BackgroundTransparency, chip.BackgroundColor3 = 0, rgb(40, 40, 60)
        chip.TextXAlignment, chip.TextScaled = Enum.TextXAlignment.Center, true
        new("UITextSizeConstraint", {MaxTextSize = 10}, chip); round(chip, 6)
        local card = {button = b, scale = new("UIScale", {}, b)}; table.insert(cards, card)
        local function paint()
            local name, v = string.match(b.Text, "^(.-):%s*(.*)$")
            card.name = name or b.Text
            head.Text, desc.Text = card.name, DESC[card.name] or "Нажми"
            local switch = v == "ON" or v == "OFF"
            track.Visible, chip.Visible, chip.Text = switch, not switch and v ~= nil, v or ""
            tween(knob, 0.25, {Position = v == "ON" and at(16, 2) or at(2, 2)})
            tween(fill, 0.25, {BackgroundTransparency = v == "ON" and 0 or 1})
            bar.Visible = v ~= nil and v ~= "OFF" and v ~= "Нет" and v ~= "Выкл" and v ~= "Обычное"
            filter()
        end
        b:GetPropertyChangedSignal("Text"):Connect(paint)
        b.MouseEnter:Connect(function() tween(b, 0.2, {BackgroundColor3 = rgb(34, 34, 50)}) end)
        b.MouseLeave:Connect(function() tween(b, 0.2, {BackgroundColor3 = CARD}) end)
        b.Activated:Connect(function() card.scale.Scale = 0.93; tween(card.scale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end)
        paint()
    end
    grid.ChildAdded:Connect(adopt)

    local pill = box(side, at(8, 42), at(106, 30), WHITE, 9); accented(pill)
    local TABS = {{"Мир", "◈", "Небо и погода"}, {"Образ", "☻", "Твой персонаж"}, {"Эффекты", "✺", "Киллы и остальное"}}
    for i, t in ipairs(TABS) do
        local y = 42 + (i - 1) * 36
        local b = new("TextButton", {Position = at(8, y), Size = at(106, 30), BackgroundTransparency = 1, ZIndex = 2, Text = "  " .. t[2] .. "  " .. t[1], TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left}, side)
        b.Activated:Connect(function() tab, title.Text, subtitle.Text, search.Text = t[1], t[1], t[3], ""; tween(pill, 0.35, {Position = at(8, y)}, Enum.EasingStyle.Back); filter(true) end)
    end

    text(side, "АКЦЕНТ", 9, at(12, 182), at(90, 12), MUTED)
    for i, c in ipairs(ACCENTS) do
        local b = round(new("TextButton", {Position = at(12 + (i - 1) * 30, 200), Size = at(20, 20), Text = "", BackgroundColor3 = c[1]}, side), 10)
        b.Activated:Connect(function() accentIdx = i; for _, g in ipairs(gradients) do g.Color = ColorSequence.new(c[1], c[2]) end end)
    end
    round(new("ImageLabel", {Position = at(10, 236), Size = at(28, 28), BackgroundColor3 = CARD, Image = "rbxthumb://type=AvatarHeadShot&id=" .. me.UserId .. "&w=48&h=48"}, side), 14)
    text(side, me.DisplayName, 10, at(44, 236), at(74, 14)).TextTruncate = Enum.TextTruncate.AtEnd
    text(side, "v29.2", 9, at(44, 250), at(74, 12), MUTED, Enum.Font.Gotham)

    local function fitScale() local v = cam.ViewportSize; return math.min(1, (v.X - 20) / 480, (v.Y - 120) / 290) end

    local function openWindow()
        window.Visible = true
        scale.Scale = fitScale() * 0.8
        tween(scale, 0.35, {Scale = fitScale()}, Enum.EasingStyle.Back)
        tween(island, 0.35, {Size = at(310, 30)}, Enum.EasingStyle.Back)
        tween(blur, 0.3, {Size = 22})
        filter(true)
    end
    local function closeWindow()
        window.Visible = false
        tween(island, 0.35, {Size = at(220, 30)}, Enum.EasingStyle.Back)
        tween(blur, 0.3, {Size = 0})
    end
    local function toggleWindow()
        if window.Visible then closeWindow() else openWindow() end
    end

    -- Тап по островку открывает/закрывает меню
    island.Activated:Connect(toggleWindow)
    island.MouseButton1Click:Connect(toggleWindow)

    -- Drag окна за шапку
    local from, startPos
    local function press(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
    local header = new("TextButton", {Position = at(134, 0), Size = at(170, 50), BackgroundTransparency = 1, Text = ""}, window)
    header.InputBegan:Connect(function(i) if press(i) then from, startPos = i.Position, window.Position end end)
    UIS.InputChanged:Connect(function(i) if from and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then local d = i.Position - from; window.Position = startPos + at(d.X, d.Y) end end)
    UIS.InputEnded:Connect(function(i) if press(i) then from = nil end end)

    local fps = 60
    RunService.RenderStepped:Connect(function(dt)
        fps += (1 / dt - fps) * 0.05
        status.Text = string.format("NL  |  %s  |  %d fps  |  %d ms", me.DisplayName, math.floor(fps), me:GetNetworkPing() * 1000)
        strokeW.Rotation = os.clock() * 50 % 360
        dot.BackgroundTransparency = (math.sin(os.clock() * 3) + 1) / 4
    end)

    -- Плавающая ☂
    local btnGui = new("ScreenGui", {Name = "NurpukanToggleBtn", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10001}, pg)
    local toggleBtn = new("TextButton", {Size = at(52, 52), Position = UDim2.new(1, -68, 0.5, -26), BackgroundColor3 = rgb(204, 54, 52), BorderSizePixel = 0, Text = "☂", TextColor3 = WHITE, TextSize = 28, Font = Enum.Font.GothamBold, AutoButtonColor = true, Active = true}, btnGui)
    round(toggleBtn, 26); new("UIStroke", {Color = WHITE, Thickness = 1.5, Transparency = 0.5}, toggleBtn)
    toggleBtn.MouseButton1Click:Connect(toggleWindow); toggleBtn.Activated:Connect(toggleWindow)
    local dragging, dragStart, startBtnPos = false, nil, nil
    toggleBtn.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; dragStart = input.Position; startBtnPos = toggleBtn.Position end end)
    toggleBtn.InputChanged:Connect(function(input) if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then local delta = input.Position - dragStart; toggleBtn.Position = UDim2.new(startBtnPos.X.Scale, startBtnPos.X.Offset + delta.X, startBtnPos.Y.Scale, startBtnPos.Y.Offset + delta.Y) end end)
    UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end end)

    -- Карточки модулей
    local function mkButton(text, order) return new("TextButton", {Size = at(200, 30), BackgroundTransparency = 1, Text = text, LayoutOrder = order or 0}, grid) end
    local function boolButton(caption, getter, setter)
        local b = mkButton(caption .. ": " .. (getter() and "ON" or "OFF"))
        b.Activated:Connect(function() local v = not getter(); setter(v); b.Text = caption .. ": " .. (v and "ON" or "OFF") end)
        return b
    end
    local function cycleButton(caption, list, getter, setter)
        local idx = table.find(list, getter()) or 1
        local b = mkButton(caption .. ": " .. tostring(list[idx]))
        b.Activated:Connect(function() idx = idx % #list + 1; setter(list[idx]); b.Text = caption .. ": " .. tostring(list[idx]) end)
        return b
    end

    boolButton("KillAura", function() return CONFIG.KillAura end, function(v) CONFIG.KillAura = v end)
    boolButton("Kill Sound", function() return CONFIG.KillSound end, function(v) CONFIG.KillSound = v end)
    boolButton("Wings", function() return CONFIG.Wings end, function(v) CONFIG.Wings = v end)
    boolButton("SpinBot", function() return CONFIG.SpinBot end, function(v) CONFIG.SpinBot = v end)
    boolButton("Silent Aim", function() return CONFIG.SilentAim end, function(v) CONFIG.SilentAim = v end)
    boolButton("Show Tracers", function() return CONFIG.ShowTracers end, function(v) CONFIG.ShowTracers = v end)

    local TARGET_STYLES = {"Ромб", "Души", "Цепи", "Молния", "Кольцо", "Звёзды", "Скобы", "Выкл"}
    local TARGET_THEMES = {"Фиолет", "Светло-фиолет", "Белый"}
    local HIT_STYLES = {"Кристаллы", "Деньги", "Выкл"}
    me:SetAttribute("TargetStyle", TARGET_STYLES[1]); me:SetAttribute("Theme", TARGET_THEMES[1]); me:SetAttribute("HitStyle", HIT_STYLES[1])
    me:SetAttribute("Aurora", false); me:SetAttribute("Fireflies", false)
    cycleButton("Target Style", TARGET_STYLES, function() return me:GetAttribute("TargetStyle") or TARGET_STYLES[1] end, function(v) me:SetAttribute("TargetStyle", v) end)
    cycleButton("Theme", TARGET_THEMES, function() return me:GetAttribute("Theme") or TARGET_THEMES[1] end, function(v) me:SetAttribute("Theme", v) end)
    cycleButton("Hit Style", HIT_STYLES, function() return me:GetAttribute("HitStyle") or HIT_STYLES[1] end, function(v) me:SetAttribute("HitStyle", v) end)
    boolButton("Aurora", function() return me:GetAttribute("Aurora") == true end, function(v) me:SetAttribute("Aurora", v) end)
    boolButton("Fireflies", function() return me:GetAttribute("Fireflies") == true end, function(v) me:SetAttribute("Fireflies", v) end)

    local SKIN_LIST = {"Нет", "Робот", "Пришелец", "Пингвин-пират", "Голем", "Своя"}
    local SKY_LIST = {"Обычное", "Чёрно-белое", "Галактика", "Закат", "Кровавое"}
    local KILLFX_LIST = {"Выкл", "Скорая", "Пиксели"}
    cycleButton("Скин", SKIN_LIST, function() return cosmeticState.Skin end, function(v) cosmeticState.Skin = v end)
    cycleButton("Небо", SKY_LIST, function() return cosmeticState.Sky end, function(v) cosmeticState.Sky = v; applySky() end)
    cycleButton("Килл-эффект", KILLFX_LIST, function() return cosmeticState.KillFx end, function(v) cosmeticState.KillFx = v end)
    boolButton("Нимб", function() return cosmeticState.Halo end, function(v) cosmeticState.Halo = v end)
    boolButton("Души", function() return cosmeticState.Souls end, function(v) cosmeticState.Souls = v end)

    boolButton("Звёзды", function() return CONFIG.Stars end, function(v) CONFIG.Stars = v end)
    boolButton("ESP", function() return CONFIG.ESP end, function(v) CONFIG.ESP = v end)
    boolButton("3D Box", function() return CONFIG.Box end, function(v) CONFIG.Box = v end)
    boolButton("Name", function() return CONFIG.Name end, function(v) CONFIG.Name = v end)
    boolButton("Health", function() return CONFIG.Health end, function(v) CONFIG.Health = v end)
    boolButton("Distance", function() return CONFIG.Distance end, function(v) CONFIG.Distance = v end)
    boolButton("ESP Arrows", function() return CONFIG.ESP_Arrow end, function(v) CONFIG.ESP_Arrow = v end)
    boolButton("Chams", function() return CONFIG.Chams end, function(v) CONFIG.Chams = v end)
    boolButton("Through Walls", function() return CONFIG.Walls end, function(v) CONFIG.Walls = v end)
    boolButton("Pulse", function() return CONFIG.Pulse end, function(v) CONFIG.Pulse = v end)
    boolButton("Fullbright", function() return CONFIG.Fullbright end, function(v) CONFIG.Fullbright = v end)

    local VIS = {{"NightMode","Night Mode"}, {"HitSound","Hit Sound"}, {"DeathSound","Death Sound"}, {"HitFx","Hit Effects"}, {"Trail","Trail"}, {"JumpCircle","Jump Circle"}, {"Crosshair","Crosshair"}, {"WideFov","Wide FOV"}}
    for _, v in ipairs(VIS) do me:SetAttribute(v[1], true); boolButton(v[2], function() return me:GetAttribute(v[1]) == true end, function(x) me:SetAttribute(v[1], x) end) end

    boolButton("Crystal Aura", function() return CONFIG.CrystalAura end, function(v) CONFIG.CrystalAura = v end)
    boolButton("Anchor Aura", function() return CONFIG.AnchorAura end, function(v) CONFIG.AnchorAura = v end)
    boolButton("Surround", function() return CONFIG.Surround end, function(v) CONFIG.Surround = v end)
    boolButton("Auto City", function() return CONFIG.AutoCity end, function(v) CONFIG.AutoCity = v end)
    boolButton("Speed", function() return CONFIG.Speed end, function(v) CONFIG.Speed = v end)
    boolButton("Fly", function() return CONFIG.Fly end, function(v) CONFIG.Fly = v end)
    boolButton("Hitbox Expand", function() return CONFIG.HitboxExpand end, function(v) CONFIG.HitboxExpand = v end)

    -- Кнопки тумана и динамического неба
    local fogButton = mkButton("Туман, глубина: " .. tostring(fogDepths[fogIdx]), -1)
    fogButton.Activated:Connect(function() fogIdx = fogIdx % #fogDepths + 1; fogButton.Text = "Туман, глубина: " .. tostring(fogDepths[fogIdx]); applyFog() end)
    applyFog()
    local skyBtn = mkButton("Динамик небо: " .. (skyEnabled and "ON" or "OFF"), -2)
    skyBtn.Activated:Connect(function() skyEnabled = not skyEnabled; skyBtn.Text = "Динамик небо: " .. (skyEnabled and "ON" or "OFF"); if skyEnabled then applySkyPhase() else Lighting.ClockTime, Lighting.OutdoorAmbient, skyTint.TintColor = savedSky[1], savedSky[2], Color3.new(1,1,1) end end)
    applySkyPhase()

    task.delay(0.5, function() filter(true) end)

    print("[Nurpukan v29.2] NL_Glass GUI + island top + all modules loaded")
end

authBtn.MouseButton1Click:Connect(function()
    if loginBox.Text == AUTH_LOGIN and passBox.Text == AUTH_PASS then
        authGui.Enabled = false
        authGui:Destroy()
        startClient()
    else
        authError.Text = "Неверный логин или пароль"
        authBtn.Text = "Ошибка"
        task.delay(1.5, function() authBtn.Text = "Войти"; authError.Text = "" end)
    end
end)

print("[Nurpukan v29.2] Auth loaded. Login: dev / Password: dev")