-- Hold the shoot button to show a white aim arc, move the aim point, then release to throw.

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
local aimPoint = nil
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

local marker = Instance.new("Part")
marker.Name = "AimPoint"
marker.Shape = Enum.PartType.Ball
marker.Size = Vector3.new(0.7, 0.7, 0.7)
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.CastShadow = false
marker.Material = Enum.Material.SmoothPlastic
marker.Color = Aim.ARC_COLOR
marker.Transparency = 1
marker.Parent = folder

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
	marker.Transparency = 1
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

local function defaultAimPoint(origin)
	local camera = workspace.CurrentCamera
	local look = camera and camera.CFrame.LookVector or Vector3.new(0, 0.2, -1)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	else
		flat = flat.Unit
	end
	-- Start high enough that the player can lift the point onto the hoop.
	return origin + flat * 16 + Vector3.new(0, 8, 0)
end

local function moveAim(studsRight, studsUp, studsForward)
	local ball = ballPart()
	if not ball or not aimPoint then
		return
	end
	local camera = workspace.CurrentCamera
	local right = camera and camera.CFrame.RightVector or Vector3.xAxis
	local up = Vector3.yAxis
	local forward = camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1)
	local flatForward = Vector3.new(forward.X, 0, forward.Z)
	if flatForward.Magnitude < 0.05 then
		flatForward = Vector3.new(0, 0, -1)
	else
		flatForward = flatForward.Unit
	end
	local flatRight = Vector3.new(right.X, 0, right.Z)
	if flatRight.Magnitude < 0.05 then
		flatRight = Vector3.new(1, 0, 0)
	else
		flatRight = flatRight.Unit
	end
	aimPoint += flatRight * studsRight + up * studsUp + flatForward * studsForward
	aimPoint = Aim.clampAimPoint(ball.Position, aimPoint)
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
	if not aimPoint then
		aimPoint = Aim.clampAimPoint(ball.Position, defaultAimPoint(ball.Position))
	else
		aimPoint = Aim.clampAimPoint(ball.Position, aimPoint)
	end
	local points = Aim.sampleArcToTarget(ball.Position, aimPoint, workspace.Gravity, Aim.SAMPLE_COUNT)
	if not points then
		hideArc()
		return
	end
	for i, bead in ipairs(parts) do
		bead.Position = points[i]
		bead.Transparency = Aim.ARC_TRANSPARENCY
	end
	marker.Position = aimPoint
	marker.Transparency = 0.35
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
	local ball = ballPart()
	if ball then
		aimPoint = Aim.clampAimPoint(ball.Position, defaultAimPoint(ball.Position))
	end
	lastMouse = UserInputService:GetMouseLocation()
	drawArc()
end

local function finishAim()
	if not aiming then
		return
	end
	aiming = false
	local target = aimPoint
	hideArc()
	if player:GetAttribute("BasketballHolding") == true and target and os.clock() - lastShotAt > 0.35 then
		lastShotAt = os.clock()
		shootRemote:FireServer(target)
	end
	aimPoint = nil
end

local function cancelAim()
	aiming = false
	aimPoint = nil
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
			-- Mouse up raises the aim point so it can reach hoop height.
			moveAim(delta.X * 0.045, -delta.Y * 0.045, 0)
		end
		lastMouse = now
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		moveAim(0, 0, input.Position.Z * 1.4)
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		moveAim(input.Position.X * 0.55, input.Position.Y * 0.55, 0)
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
