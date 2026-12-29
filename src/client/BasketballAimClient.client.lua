-- Hold the shoot button to show a white aim arc, adjust it, then release to throw.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Aim = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BasketballAim"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild("BasketballShoot")

local aiming = false
local holdStarted = 0
local yawOffset = 0
local pitchOffset = 0
local extraPower = 0
local lastMouse = nil
local lastShotAt = 0

local folder = Instance.new("Folder")
folder.Name = "BasketballAimArcLocal"
folder.Parent = workspace

local parts = {}
for i = 1, Aim.SAMPLE_COUNT do
	local bead = Instance.new("Part")
	bead.Name = "AimBead"
	bead.Shape = Enum.PartType.Ball
	bead.Size = Vector3.new(0.42, 0.42, 0.42)
	bead.Anchored = true
	bead.CanCollide = false
	bead.CanQuery = false
	bead.CanTouch = false
	bead.CastShadow = false
	bead.Material = Enum.Material.SmoothPlastic
	bead.Color = Aim.ARC_COLOR
	bead.Transparency = 1
	bead.Parent = folder
	parts[i] = bead
end

local hintGui = Instance.new("ScreenGui")
hintGui.Name = "BasqueteMiraHUD"
hintGui.ResetOnSpawn = false
hintGui.IgnoreGuiInset = false
hintGui.DisplayOrder = 8
hintGui.Parent = player:WaitForChild("PlayerGui")

local hint = Instance.new("TextLabel")
hint.Name = "DicaMira"
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 1, -18)
hint.Size = UDim2.fromOffset(420, 28)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.GothamBold
hint.TextSize = 16
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.4
hint.Text = ""
hint.Visible = false
hint.Parent = hintGui

local function hideArc()
	for _, bead in ipairs(parts) do
		bead.Transparency = 1
	end
	hint.Visible = false
end

local function ballPart()
	local scene = workspace:FindFirstChild("BasketballScene")
	local model = scene and scene:FindFirstChild("PlayableBasketball")
	if not model then
		return nil
	end
	local physics = model:FindFirstChild("BasketballPhysics")
	if physics and physics:IsA("BasePart") then
		return physics
	end
	return model:FindFirstChildWhichIsA("BasePart", true)
end

local function currentPower()
	local held = math.clamp((os.clock() - holdStarted) / 1.15, 0, 1)
	return Aim.clampPower(0.28 + held * 0.62 + extraPower)
end

local function currentDirection()
	local camera = workspace.CurrentCamera
	if not camera then
		return Vector3.new(0, 0.4, -1)
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	else
		flat = flat.Unit
	end
	local yaw = math.atan2(-flat.X, -flat.Z) + yawOffset
	local pitch = math.asin(math.clamp(look.Y, -1, 1)) + pitchOffset
	pitch = math.clamp(pitch, Aim.MIN_PITCH, Aim.MAX_PITCH)
	local dir = Vector3.new(-math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
	return dir
end

local function drawArc()
	if player:GetAttribute("BasketballHolding") ~= true then
		hideArc()
		return
	end
	local ball = ballPart()
	if not ball then
		hideArc()
		return
	end
	local velocity = Aim.launchVelocity(ball.Position, currentDirection(), currentPower())
	if not velocity then
		hideArc()
		return
	end
	local points = Aim.sampleArc(ball.Position, velocity, workspace.Gravity, Aim.SAMPLE_COUNT)
	for i, bead in ipairs(parts) do
		bead.Position = points[i]
		bead.Transparency = Aim.ARC_TRANSPARENCY
	end
	hint.Text = "Segure para mirar  |  Mova a câmera  |  Solte para arremessar"
	hint.Visible = true
end

local function beginAim()
	if player:GetAttribute("BasketballHolding") ~= true then
		return
	end
	if GuiService.MenuIsOpen then
		return
	end
	aiming = true
	holdStarted = os.clock()
	yawOffset = 0
	pitchOffset = 0
	extraPower = 0
	lastMouse = UserInputService:GetMouseLocation()
	drawArc()
end

local function finishAim()
	if not aiming then
		return
	end
	aiming = false
	local direction = currentDirection()
	local power = currentPower()
	hideArc()
	if player:GetAttribute("BasketballHolding") == true and os.clock() - lastShotAt > 0.35 then
		lastShotAt = os.clock()
		shootRemote:FireServer(direction, power)
	end
end

local function cancelAim()
	aiming = false
	hideArc()
end

local function bindAction(action)
	if not action or not action:IsA("InputAction") then
		return
	end
	action.Pressed:Connect(beginAim)
	action.Released:Connect(finishAim)
end

local playerScripts = player:WaitForChild("PlayerScripts")
local abilities = playerScripts:WaitForChild("AbilityActions")
bindAction(abilities:WaitForChild("BasketballShoot"))

-- Extra mouse / keyboard so aim still works if the slot binding is click-only.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or GuiService.MenuIsOpen then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		beginAim()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		finishAim()
	end
end)
UserInputService.WindowFocusReleased:Connect(cancelAim)

UserInputService.InputChanged:Connect(function(input)
	if not aiming then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local now = Vector2.new(input.Position.X, input.Position.Y)
		if lastMouse then
			local delta = now - lastMouse
			yawOffset += delta.X * 0.0035
			pitchOffset -= delta.Y * 0.0035
		end
		lastMouse = now
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		extraPower = math.clamp(extraPower + input.Position.Z * 0.06, -0.2, 0.25)
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		yawOffset += input.Position.X * 0.04
		pitchOffset += input.Position.Y * 0.04
	end
end)

player:GetAttributeChangedSignal("BasketballHolding"):Connect(function()
	if player:GetAttribute("BasketballHolding") ~= true then
		cancelAim()
	end
end)

RunService.RenderStepped:Connect(function()
	if aiming then
		drawArc()
	end
end)
