local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Terrain = Workspace:FindFirstChildOfClass("Terrain")

local LocalPlayer = Players.LocalPlayer

local PROCESS_PER_STEP = 150
local processed = setmetatable({}, {__mode = "k"})
local queue = {}
local queueIndex = 1

local function markProcessed(obj)
	processed[obj] = true
end

local function isProcessed(obj)
	return processed[obj] == true
end

local function safeOptimize(obj)
	if not obj or isProcessed(obj) then
		return
	end

	if obj:IsA("ParticleEmitter")
		or obj:IsA("Trail")
		or obj:IsA("Beam")
		or obj:IsA("Smoke")
		or obj:IsA("Fire")
		or obj:IsA("Sparkles") then
		obj.Enabled = false

	elseif obj:IsA("Explosion") then
		obj.BlastPressure = 0
		obj.BlastRadius = 0

	elseif obj:IsA("BasePart") then
		obj.CastShadow = false
		obj.Reflectance = 0

		if obj.Name ~= "HumanoidRootPart" then
			obj.Material = Enum.Material.Plastic
		end

	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		obj.Transparency = 1

	elseif obj:IsA("PointLight")
		or obj:IsA("SpotLight")
		or obj:IsA("SurfaceLight") then
		obj.Enabled = false
	end

	markProcessed(obj)
end

local function addToQueue(obj)
	if obj and not isProcessed(obj) then
		queue[#queue + 1] = obj
	end
end

local function optimizeLighting()
	Lighting.GlobalShadows = false
	Lighting.FogEnd = 100000

	pcall(function()
		Lighting.Brightness = math.min(Lighting.Brightness, 2)
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
	end)

	for _, obj in ipairs(Lighting:GetChildren()) do
		if obj:IsA("BloomEffect")
			or obj:IsA("BlurEffect")
			or obj:IsA("SunRaysEffect")
			or obj:IsA("ColorCorrectionEffect")
			or obj:IsA("DepthOfFieldEffect") then
			obj.Enabled = false
		end
	end
end

local function optimizeTerrain()
	if not Terrain then
		return
	end

	pcall(function()
		Terrain.WaterWaveSize = 0
		Terrain.WaterWaveSpeed = 0
		Terrain.WaterReflectance = 0
		Terrain.WaterTransparency = 1
	end)
end

local function optimizeCharacters()
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			for _, obj in ipairs(player.Character:GetDescendants()) do
				addToQueue(obj)
			end
		end

		player.CharacterAdded:Connect(function(character)
			for _, obj in ipairs(character:GetDescendants()) do
				addToQueue(obj)
			end

			character.DescendantAdded:Connect(addToQueue)
		end)
	end

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			for _, obj in ipairs(character:GetDescendants()) do
				addToQueue(obj)
			end

			character.DescendantAdded:Connect(addToQueue)
		end)
	end)
end

optimizeLighting()
optimizeTerrain()
optimizeCharacters()

for _, obj in ipairs(Workspace:GetDescendants()) do
	addToQueue(obj)
end
local Players = Game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

getgenv().HitboxExpander = true
getgenv().HitboxSize = 15
getgenv().HitboxRefreshTime = 3

while getgenv().HitboxExpander do
for Index, Player in ipairs(Players:GetPlayers()) do
if Player.UserId ~= LocalPlayer.UserId and Player.Character and Player.Character:FindFirstChildOfClass("Humanoid") and Player.Character:FindFirstChildOfClass("Humanoid").RootPart then
local PlayerHumanoid = Player.Character:FindFirstChildOfClass("Humanoid")
local PlayerRootPart = PlayerHumanoid.RootPart

PlayerRootPart.CanCollide = false
PlayerRootPart.Size = Vector3.new(getgenv().HitboxSize, getgenv().HitboxSize, getgenv().HitboxSize)
end
end
task.wait(getgenv().HitboxRefreshTime)
end
Workspace.DescendantAdded:Connect(addToQueue)

RunService.Heartbeat:Connect(function()
	local count = 0

	while queueIndex <= #queue and count < PROCESS_PER_STEP do
		local obj = queue[queueIndex]
		queue[queueIndex] = nil
		queueIndex += 1

		safeOptimize(obj)
		count += 1
	end

	if queueIndex > #queue then
		queue = {}
		queueIndex = 1
	end
end)
