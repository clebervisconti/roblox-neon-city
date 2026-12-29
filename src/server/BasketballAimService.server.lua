-- Server-authoritative aimed basketball shots.
-- Reuses the existing ball, hoops, remotes, and Level/XP attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Aim = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BasketballAim"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild("BasketballShoot")
local notice = remotes:WaitForChild("BasketballNotice")

local scene = workspace:WaitForChild("BasketballScene")
local ballModel = scene:WaitForChild("PlayableBasketball")
local city = workspace:WaitForChild("Miami City RP")
local court = city:WaitForChild("MiamiCity"):WaitForChild("Inland"):WaitForChild("FlamingoPark"):WaitForChild("Court")
local hoops = Aim.findHoops(court)

local lastShot = {}

local function physicalBall()
	local existing = ballModel:FindFirstChild("BasketballPhysics") or ballModel:WaitForChild("BasketballPhysics", 8)
	if existing and existing:IsA("BasePart") then
		return existing
	end
	return ballModel:FindFirstChildWhichIsA("BasePart", true)
end

local function ignoreCharacter(ball, character)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			local constraint = Instance.new("NoCollisionConstraint")
			constraint.Name = "AimLaunchNoCollision"
			constraint.Part0 = ball
			constraint.Part1 = part
			constraint.Parent = ball
			task.delay(0.5, function()
				if constraint.Parent then
					constraint:Destroy()
				end
			end)
		end
	end
end

shootRemote.OnServerEvent:Connect(function(player, aimDirection, power)
	-- Legacy click-to-shoot (no aim) stays with BasketballGameplay.
	if aimDirection == nil then
		return
	end
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return
	end
	if not Aim.isFiniteVector(aimDirection) then
		return
	end
	power = Aim.clampPower(power)

	local now = os.clock()
	if lastShot[player] and now - lastShot[player] < 0.4 then
		return
	end

	if player:GetAttribute("BasketballHolding") ~= true then
		notice:FireClient(player, "Segure a bola antes de arremessar.")
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local ball = physicalBall()
	if not root or not humanoid or humanoid.Health <= 0 or not ball then
		return
	end
	if (root.Position - ball.Position).Magnitude > 10 then
		notice:FireClient(player, "Chegue mais perto da bola para arremessar.")
		return
	end

	local origin = ball.Position
	local level = player:GetAttribute("Level")
	local xp = player:GetAttribute("XP")
	local xpToNext = player:GetAttribute("XPToNextLevel")
	local shot = Aim.evaluateShot(origin, aimDirection, power, hoops, level, xp, xpToNext, workspace.Gravity)
	if not shot or not shot.hoop then
		notice:FireClient(player, "Não há cesta por perto.")
		return
	end
	if shot.hoopDistance > Aim.MAX_SHOT_DISTANCE then
		notice:FireClient(player, "Chegue mais perto da cesta para arremessar.")
		return
	end

	lastShot[player] = now

	local made = math.random() < shot.chance
	local velocity
	if made then
		velocity = Aim.hoopVelocity(origin, shot.hoop.Position, shot.hoopDistance, workspace.Gravity)
	else
		velocity = Aim.missVelocity(shot.velocity, shot.hoop.Position, origin)
	end

	-- Hand the ball back to the existing possession script by clearing the hold
	-- weld the same way a shot already does: destroy the weld, restore physics.
	local weld = ball:FindFirstChild("BasketballPossession")
	if weld then
		weld:Destroy()
	end
	player:SetAttribute("BasketballHolding", false)
	player:SetAttribute("BallDribbleStart", nil)
	ball.CanCollide = true
	ball.Massless = false
	ignoreCharacter(ball, character)
	ball:SetNetworkOwner(nil)
	ball.AssemblyLinearVelocity = velocity
	ball.AssemblyAngularVelocity = Vector3.new(4, 0, 0)

	-- Tell the original gameplay script that a scored shot is in flight.
	ball:SetAttribute("AimShotActive", true)
	ball:SetAttribute("AimShotHoopX", shot.hoop.Position.X)
	ball:SetAttribute("AimShotHoopY", shot.hoop.Position.Y)
	ball:SetAttribute("AimShotHoopZ", shot.hoop.Position.Z)
	ball:SetAttribute("AimShotUserId", player.UserId)
	ball:SetAttribute("AimShotMade", made)

	if made then
		notice:FireClient(player, "Arremesso no alvo!")
	elseif shot.quality == "exact" then
		notice:FireClient(player, "Quase! A bola saiu um pouco.")
	else
		notice:FireClient(player, "A bola não entrou.")
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastShot[player] = nil
end)
