local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local WS = game:GetService("Workspace")

local LP = Players.LocalPlayer

local S = {
	ghost = false,      -- fake lag ligado?
	auto = false,       -- auto pegar?
	camPos = Vector3.new(0, 0, 0),
	yaw = 0,
	pitch = -0.15,
	move = 0,
	speed = 60,
	radius = 28,
	origin = nil,       -- CFrame onde o corpo real ficou travado
	conns = {},
	prompts = {},
	promptT = 0,
	hidden = {},
}

local function addConn(c)
	table.insert(S.conns, c)
	return c
end

local function killConns()
	for _, c in ipairs(S.conns) do
		pcall(function() c:Disconnect() end)
	end
	S.conns = {}
end

------------------------------------------------------------------------
--  GUI
------------------------------------------------------------------------
local function makeGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SB_Menu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999999
	local ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
	if not ok or not gui.Parent then
		gui.Parent = LP:WaitForChild("PlayerGui")
	end
	return gui
end

local gui = makeGui()

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 196, 0, 252)
frame.Position = UDim2.new(0, 14, 0.5, -126)
frame.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(60, 66, 86)
stroke.Thickness = 1
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -12, 0, 30)
title.Position = UDim2.new(0, 6, 0, 4)
title.BackgroundTransparency = 1
title.Text = "⚡ MENU  ·  BRAINROT"
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(120, 210, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local function newBtn(text, y, bg, h)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, h or 34)
	b.Position = UDim2.new(0, 8, 0, y)
	b.BackgroundColor3 = bg or Color3.fromRGB(38, 42, 56)
	b.TextColor3 = Color3.fromRGB(232, 236, 246)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 13
	b.Text = text
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Parent = frame
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

local btnReset = newBtn("🔄  Reset", 38, Color3.fromRGB(44, 38, 62))
local btnGhost = newBtn("👻  Fake Lag: OFF", 78, Color3.fromRGB(38, 42, 56))
local lblInfo = Instance.new("TextLabel")
lblInfo.Size = UDim2.new(1, -16, 0, 22)
lblInfo.Position = UDim2.new(0, 8, 0, 118)
lblInfo.BackgroundTransparency = 1
lblInfo.Text = "desligado"
lblInfo.Font = Enum.Font.Gotham
lblInfo.TextSize = 11
lblInfo.TextColor3 = Color3.fromRGB(140, 148, 168)
lblInfo.TextXAlignment = Enum.TextXAlignment.Left
lblInfo.Parent = frame

local btnGrab = newBtn("✋  Pegar perto", 144, Color3.fromRGB(30, 62, 44))
local btnAuto = newBtn("♻  Auto pegar: OFF", 182, Color3.fromRGB(30, 62, 44))
btnGrab.Visible = false
btnAuto.Visible = false

------------------------------------------------------------------------
--  arrastar o menu (dedo ou mouse)
------------------------------------------------------------------------
do
	local dragging, dragStart, startPos = false, nil, nil
	title.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement
			and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local d = input.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + d.X,
			startPos.Y.Scale, startPos.Y.Offset + d.Y
		)
	end)
end

------------------------------------------------------------------------
--  esconder o próprio boneco (só pra ti)
------------------------------------------------------------------------
local function setHidden(on)
	local char = LP.Character
	if not char then return end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			if on then
				S.hidden[d] = d.LocalTransparencyModifier
				d.LocalTransparencyModifier = 1
			else
				if S.hidden[d] ~= nil then
					d.LocalTransparencyModifier = S.hidden[d]
				end
			end
		end
	end
	if not on then S.hidden = {} end
end

------------------------------------------------------------------------
--  coleta de prompts (pro "pegar de longe")
------------------------------------------------------------------------
local function refreshPrompts()
	local list = {}
	for _, d in ipairs(WS:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Enabled then
			local p = d.Parent
			if p and p:IsA("BasePart") then
				table.insert(list, { prompt = d, part = p })
			end
		end
	end
	S.prompts = list
end

local function grabNear()
	if type(fireproximityprompt) ~= "function" then return -1 end
	if os.clock() - S.promptT > 2 then
		refreshPrompts()
		S.promptT = os.clock()
	end
	local n = 0
	for _, e in ipairs(S.prompts) do
		if e.part.Parent and e.prompt.Enabled then
			if (e.part.Position - S.camPos).Magnitude <= S.radius then
				local ok = pcall(function() fireproximityprompt(e.prompt, 0) end)
				if ok then n = n + 1 end
			end
		end
	end
	return n
end

------------------------------------------------------------------------
--  FAKE LAG
------------------------------------------------------------------------
local function ghostOn()
	local char = LP.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum) then return end

	S.ghost = true
	S.origin = hrp.CFrame
	S.camPos = hrp.Position + Vector3.new(0, 10, 0)
	S.yaw = 0
	S.pitch = -0.2
	S.move = 0

	setHidden(true)

	killConns()
	addConn(RunService.Heartbeat:Connect(function(dt)
		if not S.ghost then return end
		local c = LP.Character
		if not c then return end
		local r = c:FindFirstChild("HumanoidRootPart")
		local h = c:FindFirstChildOfClass("Humanoid")

		-- trava o corpo real no ponto onde ativou
		if r then
			r.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			r.CFrame = S.origin
		end
		if h then h.PlatformStand = true end

		-- anda com a câmera (fantasma)
		if S.move ~= 0 then
			local look = CFrame.fromEulerAnglesYXZ(S.pitch, S.yaw, 0).LookVector
			S.camPos = S.camPos + look * (S.move * S.speed * dt)
		end

		local cam = WS.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.new(S.camPos) * CFrame.fromEulerAnglesYXZ(S.pitch, S.yaw, 0)
		end
	end))
end

local function ghostOff()
	S.ghost = false
	S.auto = false
	killConns()

	local char = LP.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = false end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp and S.origin then hrp.CFrame = S.origin end
	end

	setHidden(false)

	local cam = WS.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		if char then
			cam.CameraSubject = char:FindFirstChildOfClass("Humanoid") or char
		end
	end

	S.move = 0
	btnAuto.Text = "♻  Auto pegar: OFF"
end

local function doReset()
	if S.ghost then ghostOff() end
	local char = LP.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.Health = 0 end
	pcall(function() char:BreakJoints() end)
end

------------------------------------------------------------------------
--  botões
------------------------------------------------------------------------
btnReset.MouseButton1Click:Connect(doReset)

btnGhost.MouseButton1Click:Connect(function()
	if S.ghost then
		ghostOff()
		btnGhost.Text = "👻  Fake Lag: OFF"
		btnGhost.BackgroundColor3 = Color3.fromRGB(38, 42, 56)
		btnGrab.Visible = false
		btnAuto.Visible = false
		lblInfo.Text = "desligado"
	else
		ghostOn()
		if S.ghost then
			btnGhost.Text = "👻  Fake Lag: ON"
			btnGhost.BackgroundColor3 = Color3.fromRGB(44, 92, 62)
			btnGrab.Visible = true
			btnAuto.Visible = true
			lblInfo.Text = "corpo travado no lugar"
		end
	end
end)

btnGrab.MouseButton1Click:Connect(function()
	local n = grabNear()
	if n == -1 then
		lblInfo.Text = "executor sem fireproximityprompt"
	else
		lblInfo.Text = "pegos: " .. tostring(n)
	end
end)

btnAuto.MouseButton1Click:Connect(function()
	S.auto = not S.auto
	btnAuto.Text = "♻  Auto pegar: " .. (S.auto and "ON" or "OFF")
	btnAuto.BackgroundColor3 = S.auto and Color3.fromRGB(44, 92, 62) or Color3.fromRGB(30, 62, 44)
	if S.auto then
		task.spawn(function()
			while S.auto and S.ghost do
				local n = grabNear()
				if n == -1 then
					lblInfo.Text = "executor sem fireproximityprompt"
					S.auto = false
					btnAuto.Text = "♻  Auto pegar: OFF"
					break
				elseif n > 0 then
					lblInfo.Text = "pegos: " .. tostring(n)
				end
				task.wait(0.3)
			end
		end)
	end
end)

------------------------------------------------------------------------
--  câmera: arrastar pra olhar  +  segurar os botões pra andar
------------------------------------------------------------------------
do
	local dragging, lastPos = false, nil

	UIS.InputBegan:Connect(function(input, gp)
		if gp or not S.ghost then return end
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			lastPos = input.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if not S.ghost or not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.Touch
			and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local d = input.Position - lastPos
		lastPos = input.Position
		S.yaw = S.yaw - d.X * 0.005
		S.pitch = math.clamp(S.pitch - d.Y * 0.005, -1.45, 1.45)
	end)
end

-- d-pad de voo (aparece só com o fake lag ligado)
local pad = Instance.new("Frame")
pad.Size = UDim2.new(0, 132, 0, 52)
pad.Position = UDim2.new(0, 14, 1, -80)
pad.BackgroundTransparency = 1
pad.Visible = false
pad.Parent = gui

local function newPad(text, x)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 40, 0, 50)
	b.Position = UDim2.new(0, x, 0, 0)
	b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	b.BackgroundTransparency = 0.25
	b.TextColor3 = Color3.fromRGB(200, 225, 255)
	b.Text = text
	b.TextSize = 20
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.Parent = pad
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = b
	return b
end

local btnFwd = newPad("▲", 0)
local btnBack = newPad("▼", 46)

local function bindMove(b, dir)
	b.MouseButton1Down:Connect(function() S.move = dir end)
	b.MouseButton1Up:Connect(function() S.move = 0 end)
	b.MouseLeave:Connect(function() S.move = 0 end)
	b.InputEnded:Connect(function() S.move = 0 end)
end

bindMove(btnFwd, 1)
bindMove(btnBack, -1)

local btnClose = Instance.new("TextButton")
btnClose.Size = UDim2.new(0, 40, 0, 50)
btnClose.Position = UDim2.new(0, 92, 0, 0)
btnClose.BackgroundColor3 = Color3.fromRGB(70, 30, 34)
btnClose.BackgroundTransparency = 0.25
btnClose.TextColor3 = Color3.fromRGB(255, 210, 210)
btnClose.Text = "✕"
btnClose.TextSize = 20
btnClose.Font = Enum.Font.GothamBold
btnClose.BorderSizePixel = 0
btnClose.Parent = pad
local cc = Instance.new("UICorner")
cc.CornerRadius = UDim.new(0, 10)
cc.Parent = btnClose

btnClose.MouseButton1Click:Connect(function()
	ghostOff()
	btnGhost.Text = "👻  Fake Lag: OFF"
	btnGhost.BackgroundColor3 = Color3.fromRGB(38, 42, 56)
	btnGrab.Visible = false
	btnAuto.Visible = false
	pad.Visible = false
	lblInfo.Text = "desligado"
end)

-- liga/desliga o d-pad junto com o ghost
btnGhost.MouseButton1Click:Connect(function()
	pad.Visible = S.ghost
end)

------------------------------------------------------------------------
--  respawn: desliga tudo pra não bugar
------------------------------------------------------------------------
LP.CharacterAdded:Connect(function(char)
	if S.ghost then
		S.ghost = false
		S.auto = false
		killConns()
		setHidden(false)
		pad.Visible = false
		btnGhost.Text = "👻  Fake Lag: OFF"
		btnGhost.BackgroundColor3 = Color3.fromRGB(38, 42, 56)
		btnGrab.Visible = false
		btnAuto.Visible = false
		lblInfo.Text = "desligado"
	end
	char:WaitForChild("HumanoidRootPart", 5)
	local cam = WS.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = char:FindFirstChildOfClass("Humanoid") or char
	end
end)

print("[BRAINROT MENU] carregado")
