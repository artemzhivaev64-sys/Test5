-- LocalScript в StarterPlayerScripts

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- === НАСТРОЙКИ ===
local AIM_KEY = Enum.UserInputType.MouseButton2 -- Зажать правую кнопку мыши для Аима
local FOV_RADIUS = 150 -- Радиус захвата аима (в пикселях)
local SMOOTHNESS = 0.2 -- Плавность наводки (чем меньше, тем резче)

-- === 1. ШИРОКОЭКРАННОЕ РАЗРЕШЕНИЕ 4:3 (Сжатое) ===
-- Создаем черные полосы по бокам, чтобы симулировать растянутое/сжатое разрешение 4:3
local function Apply43AspectRatio()
	local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
	
	-- Удаляем старое, если было
	if PlayerGui:FindFirstChild("Screen43") then PlayerGui.Screen43:Destroy() end
	
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "Screen43"
	ScreenGui.IgnoreGuiInset = true
	ScreenGui.Parent = PlayerGui
	
	-- Левая полоса
	local LeftBar = Instance.new("Frame")
	LeftBar.Size = UDim2.new(0.125, 0, 1, 0) -- Занимает 12.5% экрана слева
	LeftBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	LeftBar.BorderSizePixel = 0
	LeftBar.Parent = ScreenGui
	
	-- Правая полоса
	local RightBar = Instance.new("Frame")
	RightBar.Size = UDim2.new(0.125, 0, 1, 0) -- Занимает 12.5% экрана справа
	RightBar.Position = UDim2.new(0.875, 0, 0, 0)
	RightBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	RightBar.BorderSizePixel = 0
	RightBar.Parent = ScreenGui
end

-- === 2. ПОДСВЕТКА (ESP) ===
local function ApplyESP(player)
	if player == LocalPlayer then return end
	
	local function HighlightCharacter(character)
		if not character then return end
		-- Используем встроенный в Roblox объект Highlight для красивой обводки
		local highlight = character:FindFirstChildOfClass("Highlight") or Instance.new("Highlight")
		highlight.FillColor = Color3.fromRGB(255, 0, 0) -- Красный цвет заливки
		highlight.OutlineColor = Color3.fromRGB(255, 255, 255) -- Белая обводка
		highlight.FillTransparency = 0.5
		highlight.OutlineTransparency = 0
		highlight.Adornee = character
		highlight.Parent = character
	end
	
	player.CharacterAdded:Connect(HighlightCharacter)
	if player.Character then HighlightCharacter(player.Character) end
end

-- Включаем ESP для всех зашедших
for _, p in ipairs(Players:GetPlayers()) do ApplyESP(p) end
Players.PlayerAdded:Connect(ApplyESP)


-- === 3. АИМБОТ С ПРОВЕРКОЙ НА СТЕНЫ (RAYCAST) ===

-- Проверка, видит ли наш персонаж цель
local function IsVisible(targetPart, targetCharacter)
	local origin = Camera.CFrame.Position
	local direction = (targetPart.Position - origin)
	
	local raycastParams = RaycastParams.new()
	-- Игнорируем себя и персонажа цели при проверке препятствий
	raycastParams.FilterDescendantsInstances = {LocalPlayer.Character, targetCharacter, Camera}
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	
	local raycastResult = Workspace:Raycast(origin, direction, raycastParams)
	
	-- Если луч ни обо что не ударился по пути, значит стенок нет
	return raycastResult == nil
end

-- Поиск ближайшей видимой цели в радиусе FOV
local function GetClosestVisibleTarget()
	local closestTarget = nil
	local shortestDistance = FOV_RADIUS
	
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
			local character = player.Character
			local hrp = character.HumanoidRootPart
			
			-- Переводим 3D координаты игрока в 2D координаты экрана
			local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
			
			if onScreen then
				-- Считаем расстояние от прицела (центра экрана) до игрока
				local mousePos = UserInputService:GetMouseLocation()
				local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
				
				if distance < shortestDistance then
					-- Важная проверка: виден ли персонаж за стеной?
					if IsVisible(hrp, character) then
						shortestDistance = distance
						closestTarget = hrp
					end
				end
			end
		end
	end
	
	return closestTarget
end

-- Основной цикл Аимбота
RunService.RenderStepped:Connect(function()
	if UserInputService:IsMouseButtonPressed(AIM_KEY) then
		local target = GetClosestVisibleTarget()
		if target then
			-- Плавно наводим камеру на HumanoidRootPart или Head цели
			local targetCFrame = CFrame.new(Camera.CFrame.Position, target.Position)
			Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, SMOOTHNESS)
		end
	end
end)

-- Запуск разрешения при старте
Apply43AspectRatio()
