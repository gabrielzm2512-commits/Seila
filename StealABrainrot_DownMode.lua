--=====================================================================
--  DOWN MODE  ·  "de cabeca pra baixo" sem bugar e sem morrer
--  Roblox mobile  ·  Delta / qualquer executor
--  ---------------------------------------------------------------
--  Como funciona (o ponto importante):
--  a versao antiga girava o HumanoidRootPart (o "centro" fisico do
--  boneco). Isso quebra a fisica: o Humanoid acha que esta caindo,
--  o boneco e arremessado, atravessa o chao e morre.
--
--  Aqui a gente NAO toca no corpo fisico. A gente gira a JUNTA
--  (Motor6D RootJoint / Root), que e a "articulacao" que liga o
--  tronco ao centro. O HumanoidRootPart continua em pe, normal:
--     - anda normal, pula normal, sobe escada normal
--     - camera fica normal (a camera padrao nao gira com o boneco)
--     - nao cai, nao atravessa o chao, nao morre
--  So o desenho do corpo fica de cabeca pra baixo.
--=====================================================================

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer

---------------------------------------------------------------------
--  ESTADO
---------------------------------------------------------------------
local S = {
	flip    = false,      -- esta de cabeca pra baixo?
	lift    = nil,        -- altura extra (auto: R15 sobe um pouco)
	saved   = {},         -- [Motor6D] = C0 original
}

local ROT = CFrame.Angles(math.pi, 0, 0)   -- 180 graus no eixo X (cambalhota)

local function log(msg)
	pcall(function() print("[DOWN] " .. tostring(msg)) end)
end

---------------------------------------------------------------------
--  PERSONAGEM
---------------------------------------------------------------------
local function getChar()
	local c = LP.Character
	if not c or not c.Parent then return nil end
	local hum = c:FindFirstChildOfClass("Humanoid")
	local hrp = c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart
	if not hum or not hrp then return nil end
	return c, hrp, hum
end

local function isR15(c, hum)
	if hum and hum.RigType == Enum.HumanoidRigType.R15 then return true end
	return c:FindFirstChild("UpperTorso") ~= nil
end

-- acha a junta que liga o HumanoidRootPart ao resto do corpo
local function rootJoints(c, hrp)
	local prim, fallback = {}, {}
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 == hrp then
			if d.Name == "RootJoint" or d.Name == "Root" then
				prim[#prim + 1] = d
			else
				fallback[#fallback + 1] = d
			end
		end
	end
	if #prim > 0 then return prim end
	return fallback      -- rig customizado: usa a primeira junta do root
end

---------------------------------------------------------------------
--  APLICAR / TIRAR
---------------------------------------------------------------------
local function restore()
	for j, base in pairs(S.saved) do
		pcall(function()
			if j and j.Parent then j.C0 = base end
		end)
	end
	S.saved = {}
end

local function applyFlip()
	local c, hrp, hum = getChar()
	if not c then return false, "sem personagem" end

	restore()

	local js = rootJoints(c, hrp)
	if #js == 0 then return false, "junta do corpo nao encontrada" end

	if S.lift == nil then
		S.lift = isR15(c, hum) and 2.5 or 0
	end

	for _, j in ipairs(js) do
		local base = j.C0
		S.saved[j] = base
		-- gira 180 e sobe um pouco pra nao enfiar no chao
		j.C0 = base * CFrame.new(0, S.lift, 0) * ROT
	end

	S.flip = true
	return true
end

local function stopFlip()
	S.flip = false
	restore()
end

---------------------------------------------------------------------
--  VIGIA  (se o jogo der respawn/trocar o corpo, reaplica)
---------------------------------------------------------------------
task.spawn(function()
	while true do
		local ok, err = pcall(function()
			task.wait(0.4)
			if not S.flip then return end

			local c, hrp = getChar()
			if not c then return end

			local alive = false
			for j in pairs(S.saved) do
				if j.Parent and j.Part0 == hrp then
					alive = true
					break
				end
			end

			if not alive then
				applyFlip()          -- corpo novo (respawn) -> aplica de novo
			end
		end)
		if not ok then
			task.wait(1)
		end
	end
end)

---------------------------------------------------------------------
--  INTERFACE
---------------------------------------------------------------------
local COL_ON  = Color3.fromRGB(255, 176, 32)
local COL_OFF = Color3.fromRGB(60, 66, 84)
local COL_BG  = Color3.fromRGB(15, 17, 24)

local ui = {}

local function mkBtn(parent, text, y, h, txtSize)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, h)
	b.Position = UDim2.new(0, 8, 0, y)
	b.BackgroundColor3 = COL_OFF
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = text
	b.TextColor3 = Color3.fromRGB(235, 240, 255)
	b.TextSize = txtSize or 13
	b.Font = Enum.Font.GothamBold
	b.TextWrapped = true
	b.Parent = parent

	local co = Instance.new("UICorner")
	co.CornerRadius = UDim.new(0, 8)
	co.Parent = b

	return b
end

local function buildUI()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DownMode"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999
	gui.Parent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")
	ui.gui = gui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 210, 0, 200)
	frame.Position = UDim2.new(0, 14, 0.32, 0)
	frame.BackgroundColor3 = COL_BG
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Parent = gui
	ui.frame = frame

	local co = Instance.new("UICorner")
	co.CornerRadius = UDim.new(0, 12)
	co.Parent = frame

	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(255, 176, 32)
	st.Thickness = 1.4
	st.Transparency = 0.25
	st.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -46, 0, 26)
	title.Position = UDim2.new(0, 10, 0, 6)
	title.BackgroundTransparency = 1
	title.Text = "DE CABECA PRA BAIXO"
	title.Font = Enum.Font.GothamBold
	title.TextSize = 12
	title.TextColor3 = COL_ON
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	-- fechar / reabrir
	local close = Instance.new("TextButton")
	close.Size = UDim2.new(0, 28, 0, 22)
	close.Position = UDim2.new(1, -34, 0, 8)
	close.BackgroundColor3 = Color3.fromRGB(70, 30, 34)
	close.BorderSizePixel = 0
	close.Text = "X"
	close.TextSize = 13
	close.Font = Enum.Font.GothamBold
	close.TextColor3 = Color3.fromRGB(255, 200, 200)
	close.Parent = frame
	local cco = Instance.new("UICorner")
	cco.CornerRadius = UDim.new(0, 6)
	cco.Parent = close

	ui.btnFlip = mkBtn(frame, "VIRAR: OFF", 40, 44, 14)
	ui.btnUp   = mkBtn(frame, "SUBIR corpo  (+)", 92, 30, 12)
	ui.btnDown = mkBtn(frame, "DESCER corpo  (-)", 126, 30, 12)
	ui.btnRst  = mkBtn(frame, "ENDERECAR (volta ao normal)", 160, 32, 11)

	ui.lbl = Instance.new("TextLabel")
	ui.lbl.Size = UDim2.new(1, -16, 0, 16)
	ui.lbl.Position = UDim2.new(0, 8, 0, 176)
	ui.lbl.BackgroundTransparency = 1
	ui.lbl.Text = "pronto"
	ui.lbl.TextSize = 10
	ui.lbl.TextColor3 = Color3.fromRGB(150, 160, 190)
	ui.lbl.TextXAlignment = Enum.TextXAlignment.Left
	ui.lbl.Parent = frame

	-- botao para reabrir quando fecha
	local reopen = Instance.new("TextButton")
	reopen.Size = UDim2.new(0, 46, 0, 46)
	reopen.Position = UDim2.new(0, 14, 0, 140)
	reopen.BackgroundColor3 = COL_ON
	reopen.BorderSizePixel = 0
	reopen.Text = "180"
	reopen.TextSize = 15
	reopen.Font = Enum.Font.GothamBlack
	reopen.TextColor3 = Color3.fromRGB(30, 20, 0)
	reopen.Visible = false
	reopen.Parent = gui
	ui.reopen = reopen
	local rco = Instance.new("UICorner")
	rco.CornerRadius = UDim.new(1, 0)
	rco.Parent = reopen

	close.MouseButton1Click:Connect(function()
		frame.Visible = false
		reopen.Visible = true
	end)
	reopen.MouseButton1Click:Connect(function()
		frame.Visible = true
		reopen.Visible = false
	end)

	-- arrastar o painel
	local drag, startPos, startInput = false, nil, nil
	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			drag, startPos, startInput = true, frame.Position, input.Position
		end
	end)
	frame.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			drag = false
		end
	end)
	game:GetService("UserInputService").InputChanged:Connect(function(input)
		if not drag or not startInput then return end
		local d = input.Position - startInput
		frame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + d.X,
			startPos.Y.Scale, startPos.Y.Offset + d.Y
		)
	end)
end

local function refresh()
	if not ui.btnFlip then return end
	if S.flip then
		ui.btnFlip.Text = "VIRAR: ON"
		ui.btnFlip.BackgroundColor3 = COL_ON
		ui.btnFlip.TextColor3 = Color3.fromRGB(30, 20, 0)
	else
		ui.btnFlip.Text = "VIRAR: OFF"
		ui.btnFlip.BackgroundColor3 = COL_OFF
		ui.btnFlip.TextColor3 = Color3.fromRGB(235, 240, 255)
	end
end

local function setStatus(t)
	if ui.lbl then ui.lbl.Text = t end
end

---------------------------------------------------------------------
--  ACOES
---------------------------------------------------------------------
buildUI()

ui.btnFlip.MouseButton1Click:Connect(function()
	if S.flip then
		stopFlip()
		setStatus("normal")
	else
		local ok, why = applyFlip()
		if not ok then
			setStatus("falhou: " .. tostring(why))
		else
			setStatus("de cabeca pra baixo")
		end
	end
	refresh()
end)

ui.btnUp.MouseButton1Click:Connect(function()
	S.lift = (S.lift or 0) + 0.5
	if S.flip then applyFlip() end
	setStatus("altura: " .. tostring(S.lift))
end)

ui.btnDown.MouseButton1Click:Connect(function()
	S.lift = (S.lift or 0) - 0.5
	if S.flip then applyFlip() end
	setStatus("altura: " .. tostring(S.lift))
end)

ui.btnRst.MouseButton1Click:Connect(function()
	stopFlip()
	refresh()
	setStatus("voltou ao normal")
end)

---------------------------------------------------------------------
--  RESPAWN
---------------------------------------------------------------------
LP.CharacterAdded:Connect(function()
	task.wait(1)
	if S.flip then
		applyFlip()
		setStatus("respawn: aplicado de novo")
	end
end)

refresh()
log("carregado")
