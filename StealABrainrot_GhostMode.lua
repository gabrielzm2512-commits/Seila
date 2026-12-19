--=====================================================================
--  STEAL A BRAINROT  ·  GHOST MODE  (v3)
--  ---------------------------------------------------------------
--  1) INVISIVEL ....... personagem 100% invisivel pra todo mundo
--                       (corpo, roupa, nome, ferramenta na mao).
--                       Anda, pula, pega brainrot, bate  normal.
--  2) CABECA PRA BAIXO  corpo gira 180 graus e desce pra debaixo
--                       do chao. Da pra andar assim (troll).
--  3) RESET ............ respawn na hora.
--  Executor: Delta (mobile)  cola e executa.
--=====================================================================

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")

local LP = Players.LocalPlayer

---------------------------------------------------------------------
--  CONFIG
---------------------------------------------------------------------
local DEPTH      = 7     -- quantos studs o corpo desce abaixo do chao
local INVIS_TICK = 0.12  -- de quanto em quanto tempo reforca a invisibilidade

local S = {
	invisible = false,
	flip      = false,
	flipY     = 0,
	flipConn  = nil,
	saved     = {},
	gui       = nil,
	frame     = nil,
	btnInvis  = nil,
	btnFlip   = nil,
	btnReset  = nil,
	lbl       = nil,
	openBtn   = nil,
}

---------------------------------------------------------------------
--  HELPERS
---------------------------------------------------------------------
local function getChar()
	local c = LP.Character
	if not c then return nil end
	local hrp = c:FindFirstChild("HumanoidRootPart")
	local hum = c:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return nil end
	return c, hrp, hum
end

---------------------------------------------------------------------
--  INVISIBILIDADE
---------------------------------------------------------------------
local function hideInst(d)
	if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
		if S.saved[d] == nil then S.saved[d] = d.Transparency end
		if d.Transparency ~= 1 then d.Transparency = 1 end
	elseif d:IsA("Highlight") then
		if S.saved[d] == nil then S.saved[d] = d.Enabled end
		if d.Enabled then d.Enabled = false end
	elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")
		or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
		if S.saved[d] == nil then S.saved[d] = d.Enabled end
		if d.Enabled then d.Enabled = false end
	elseif d:IsA("Humanoid") then
		if S.saved[d] == nil then
			S.saved[d] = { d.DisplayDistanceType, d.HealthDisplayType }
		end
		d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		d.HealthDisplayType   = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
end

local function applyInvis()
	local c = LP.Character
	if not c then return end
	for _, d in ipairs(c:GetDescendants()) do
		pcall(hideInst, d)
	end
	-- ferramenta equipada (a mao) tambem some
	local hum = c:FindFirstChildOfClass("Humanoid")
	if hum then
		local tool = c:FindFirstChildOfClass("Tool")
		if tool then
			for _, d in ipairs(tool:GetDescendants()) do
				pcall(hideInst, d)
			end
		end
	end
end

local function restoreAll()
	for inst, v in pairs(S.saved) do
		pcall(function()
			if typeof(inst) == "Instance" then
				if type(v) == "table" then
					inst.DisplayDistanceType = v[1]
					inst.HealthDisplayType   = v[2]
				elseif inst:IsA("BasePart") or inst:IsA("Decal") or inst:IsA("Texture") then
					inst.Transparency = v
				else
					inst.Enabled = v
				end
			end
		end)
	end
	S.saved = {}
end

-- loop unico, roda pra sempre (mantem a invisibilidade mesmo se o
-- jogo tentar resetar a transparencia ou trocar a roupa)
task.spawn(function()
	while true do
		if S.invisible then
			pcall(applyInvis)
		end
		task.wait(S.invisible and INVIS_TICK or 0.5)
	end
end)

---------------------------------------------------------------------
--  CABECA PRA BAIXO (180 graus + abaixo do chao)
---------------------------------------------------------------------
local function stopFlip()
	if S.flipConn then
		pcall(function() S.flipConn:Disconnect() end)
		S.flipConn = nil
	end
	S.flip = false
	S.flipY = 0
end

local function startFlip()
	stopFlip()
	local c, hrp, hum = getChar()
	if not c then return false end

	S.flip  = true
	S.flipY = hrp.Position.Y

	S.flipConn = RunService.RenderStepped:Connect(function()
		if not S.flip then return end
		local ch, root, h = getChar()
		if not ch then return end

		local p = root.Position
		root.CFrame = CFrame.new(Vector3.new(p.X, S.flipY - DEPTH, p.Z))
			* CFrame.Angles(math.pi, 0, 0)

		-- com o corpo preso no eixo Y o humanoid acha que esta caindo,
		-- entao forca o estado de corrida pra ele continuar andando
		if h.MoveDirection.Magnitude > 0.05 then
			pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
		end
	end)

	return true
end

---------------------------------------------------------------------
--  UI
---------------------------------------------------------------------
local function newBtn(parent, text, y, h, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, h)
	b.Position = UDim2.new(0, 8, 0, y)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = text
	b.TextColor3 = Color3.fromRGB(235, 240, 255)
	b.TextSize = 13
	b.Font = Enum.Font.GothamBold
	b.Parent = parent
	local co = Instance.new("UICorner")
	co.CornerRadius = UDim.new(0, 8)
	co.Parent = b
	return b
end

local function buildUI()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BrainrotGhost"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999
	gui.Parent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")
	S.gui = gui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 216, 0, 232)
	frame.Position = UDim2.new(0, 16, 0.3, 0)
	frame.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Parent = gui
	S.frame = frame

	local co = Instance.new("UICorner")
	co.CornerRadius = UDim.new(0, 12)
	co.Parent = frame

	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(60, 200, 170)
	st.Thickness = 1.5
	st.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -50, 0, 28)
	title.Position = UDim2.new(0, 10, 0, 6)
	title.BackgroundTransparency = 1
	title.Text = "GHOST MODE"
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextColor3 = Color3.fromRGB(90, 235, 190)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	local close = Instance.new("TextButton")
	close.Size = UDim2.new(0, 26, 0, 26)
	close.Position = UDim2.new(1, -34, 0, 7)
	close.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	close.BorderSizePixel = 0
	close.Text = "X"
	close.TextColor3 = Color3.fromRGB(230, 230, 240)
	close.TextSize = 13
	close.Font = Enum.Font.GothamBold
	close.Parent = frame
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 8)
	cc.Parent = close

	S.btnInvis = newBtn(frame, "INVISIVEL: OFF", 42, 40, Color3.fromRGB(38, 42, 56))
	S.btnFlip  = newBtn(frame, "CABECA P/ BAIXO: OFF", 88, 40, Color3.fromRGB(38, 42, 56))
	S.btnReset = newBtn(frame, "RESET", 134, 36, Color3.fromRGB(64, 36, 62))

	S.lbl = Instance.new("TextLabel")
	S.lbl.Size = UDim2.new(1, -20, 0, 48)
	S.lbl.Position = UDim2.new(0, 10, 0, 176)
	S.lbl.BackgroundTransparency = 1
	S.lbl.Text = "pronto"
	S.lbl.Font = Enum.Font.Gotham
	S.lbl.TextSize = 11
	S.lbl.TextColor3 = Color3.fromRGB(140, 148, 168)
	S.lbl.TextWrapped = true
	S.lbl.TextXAlignment = Enum.TextXAlignment.Left
	S.lbl.Parent = frame

	-- botao flutuante pra reabrir
	local open = Instance.new("TextButton")
	open.Size = UDim2.new(0, 44, 0, 44)
	open.Position = UDim2.new(1, -60, 0.3, 0)
	open.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
	open.BorderSizePixel = 0
	open.Text = "GH"
	open.TextColor3 = Color3.fromRGB(90, 235, 190)
	open.TextSize = 13
	open.Font = Enum.Font.GothamBold
	open.Visible = false
	open.Parent = gui
	S.openBtn = open
	local oc = Instance.new("UICorner")
	oc.CornerRadius = UDim.new(1, 0)
	oc.Parent = open

	close.MouseButton1Click:Connect(function()
		frame.Visible = false
		open.Visible = true
	end)
	open.MouseButton1Click:Connect(function()
		frame.Visible = true
		open.Visible = false
	end)

	-- arrastar
	do
		local dragging, dragStart, startPos = false, nil, nil
		frame.InputBegan:Connect(function(input)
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
		frame.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch then
				if dragging and dragStart then
					local d = input.Position - dragStart
					frame.Position = UDim2.new(
						startPos.X.Scale, startPos.X.Offset + d.X,
						startPos.Y.Scale, startPos.Y.Offset + d.Y
					)
				end
			end
		end)
	end
end

---------------------------------------------------------------------
--  ACOES
---------------------------------------------------------------------
local function refreshUI()
	if not S.btnInvis then return end

	if S.invisible then
		S.btnInvis.Text = "INVISIVEL: ON"
		S.btnInvis.BackgroundColor3 = Color3.fromRGB(30, 130, 105)
	else
		S.btnInvis.Text = "INVISIVEL: OFF"
		S.btnInvis.BackgroundColor3 = Color3.fromRGB(38, 42, 56)
	end

	if S.flip then
		S.btnFlip.Text = "CABECA P/ BAIXO: ON"
		S.btnFlip.BackgroundColor3 = Color3.fromRGB(110, 60, 160)
	else
		S.btnFlip.Text = "CABECA P/ BAIXO: OFF"
		S.btnFlip.BackgroundColor3 = Color3.fromRGB(38, 42, 56)
	end
end

local function setInvisible(on)
	S.invisible = on

	if on then
		local c = LP.Character
		if not c then
			S.invisible = false
			if S.lbl then S.lbl.Text = "sem personagem ainda" end
			refreshUI()
			return
		end
		applyInvis()
		if S.lbl then S.lbl.Text = "invisivel  pega brainrot normal" end
	else
		restoreAll()
		if S.lbl then S.lbl.Text = "visivel de novo" end
	end
	refreshUI()
end

local function doReset()
	stopFlip()
	setInvisible(false)
	refreshUI()

	local c, hrp, hum = getChar()
	if hum then
		if S.lbl then S.lbl.Text = "reset..." end
		pcall(function() hum.Health = 0 end)
	end
end

---------------------------------------------------------------------
--  BOTOES
---------------------------------------------------------------------
buildUI()

S.btnInvis.MouseButton1Click:Connect(function()
	setInvisible(not S.invisible)
end)

S.btnFlip.MouseButton1Click:Connect(function()
	if S.flip then
		stopFlip()
		if S.lbl then S.lbl.Text = "corpo normal" end
	else
		if startFlip() then
			if S.lbl then S.lbl.Text = "corpo 180 graus abaixo do chao" end
		else
			if S.lbl then S.lbl.Text = "sem personagem ainda" end
		end
	end
	refreshUI()
end)

S.btnReset.MouseButton1Click:Connect(doReset)

---------------------------------------------------------------------
--  TECLA (PC): RShift = invisivel
---------------------------------------------------------------------
UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setInvisible(not S.invisible)
	end
end)

---------------------------------------------------------------------
--  RESPAWN: reaplica o estado
---------------------------------------------------------------------
LP.CharacterAdded:Connect(function()
	task.wait(0.8)
	if S.invisible then
		applyInvis()
	end
	if S.flip then
		startFlip()
	end
	if S.lbl then S.lbl.Text = "respawn  estado reaplicado" end
end)

print("[GHOST MODE v3] carregado")
