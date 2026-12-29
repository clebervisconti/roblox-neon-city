-- Shared basketball aim math: high parabola to the aim point, hoop check, and make chance.
-- Level and XP already live on the player as attributes from BasketballGameplay.

local BasketballAim = {}

BasketballAim.ARC_TRANSPARENCY = 0.65
BasketballAim.ARC_COLOR = Color3.new(1, 1, 1)
BasketballAim.SAMPLE_COUNT = 18
BasketballAim.MIN_AIM_DISTANCE = 6
BasketballAim.MAX_AIM_DISTANCE = 70
BasketballAim.MIN_AIM_HEIGHT = -2
BasketballAim.MAX_AIM_HEIGHT = 22
BasketballAim.EXACT_RADIUS = 1.15
BasketballAim.TOWARD_RADIUS = 4.5
BasketballAim.CLOSE_DISTANCE = 10
BasketballAim.FAR_DISTANCE = 40
BasketballAim.MAX_SHOT_DISTANCE = 100

local function finite(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

function BasketballAim.isFiniteVector(value)
	return typeof(value) == "Vector3" and finite(value.X) and finite(value.Y) and finite(value.Z)
end

function BasketballAim.clampPower(power)
	if not finite(power) then
		return 0.55
	end
	return math.clamp(power, 0.15, 1)
end

function BasketballAim.skillChance(level, xp, xpToNext)
	level = math.clamp(math.floor(tonumber(level) or 1), 1, 20)
	xp = math.max(0, tonumber(xp) or 0)
	xpToNext = math.max(1, tonumber(xpToNext) or 100)

	local band
	if level <= 4 then
		band = 0.20
	elseif level <= 14 then
		local t = (level - 5) / 9
		band = 0.20 + math.clamp(t, 0, 1) * 0.50
	else
		local t = (level - 15) / 5
		band = 0.70 + math.clamp(t, 0, 1) * 0.30
	end

	local xpBump = math.clamp(xp / xpToNext, 0, 1) * 0.04
	return math.clamp(band + xpBump, 0.20, 1)
end

function BasketballAim.distanceMultiplier(distance, skill)
	distance = math.max(0, tonumber(distance) or 0)
	skill = math.clamp(tonumber(skill) or 0.2, 0, 1)
	local t = math.clamp((distance - BasketballAim.CLOSE_DISTANCE) / (BasketballAim.FAR_DISTANCE - BasketballAim.CLOSE_DISTANCE), 0, 1)
	-- Higher level keeps more of the long-shot chance.
	local farFloor = 0.52 + skill * 0.30
	return 1 - t * (1 - farFloor)
end

function BasketballAim.aimQuality(closestToHoop)
	closestToHoop = tonumber(closestToHoop) or math.huge
	if closestToHoop <= BasketballAim.EXACT_RADIUS then
		return "exact"
	end
	if closestToHoop <= BasketballAim.TOWARD_RADIUS then
		return "toward"
	end
	return "off"
end

function BasketballAim.makeChance(level, xp, xpToNext, distance, closestToHoop)
	local skill = BasketballAim.skillChance(level, xp, xpToNext)
	local distMul = BasketballAim.distanceMultiplier(distance, skill)
	local quality = BasketballAim.aimQuality(closestToHoop)
	local chance
	if quality == "exact" then
		-- Exact aim is easier than the raw experience chance.
		chance = math.min(1, skill + 0.22) * distMul
	elseif quality == "toward" then
		-- Pointing toward the hoop, but not exactly: experience chance.
		chance = skill * distMul
	else
		chance = skill * distMul * 0.55
	end
	return math.clamp(chance, 0.05, 1), quality, skill
end

function BasketballAim.clampAimPoint(origin, aimPoint)
	if not BasketballAim.isFiniteVector(origin) or not BasketballAim.isFiniteVector(aimPoint) then
		return nil
	end
	local delta = aimPoint - origin
	local flat = Vector3.new(delta.X, 0, delta.Z)
	local distance = flat.Magnitude
	if distance < 0.05 then
		flat = Vector3.new(0, 0, -1)
		distance = BasketballAim.MIN_AIM_DISTANCE
	else
		flat = flat.Unit
		distance = math.clamp(distance, BasketballAim.MIN_AIM_DISTANCE, BasketballAim.MAX_AIM_DISTANCE)
	end
	local height = math.clamp(delta.Y, BasketballAim.MIN_AIM_HEIGHT, BasketballAim.MAX_AIM_HEIGHT)
	return origin + flat * distance + Vector3.new(0, height, 0)
end

function BasketballAim.flightTime(origin, target)
	local distance = (target - origin).Magnitude
	-- Longer hang than a flat toss so the held arc stays a high parabola.
	return math.clamp(1.12 + distance / 48, 1.25, 1.95)
end

function BasketballAim.velocityToTarget(origin, target, gravity)
	if not BasketballAim.isFiniteVector(origin) or not BasketballAim.isFiniteVector(target) then
		return nil
	end
	gravity = gravity or workspace.Gravity
	local flight = BasketballAim.flightTime(origin, target)
	local delta = target - origin
	-- Standard ballistic solve: longer flight makes a higher parabola that still lands on the aim point.
	local velocity = Vector3.new(delta.X / flight, delta.Y / flight + 0.5 * gravity * flight, delta.Z / flight)
	return velocity, flight
end

function BasketballAim.pointAt(origin, velocity, t, gravity)
	gravity = gravity or workspace.Gravity
	return origin + velocity * t + Vector3.new(0, -0.5 * gravity * t * t, 0)
end

function BasketballAim.sampleArc(origin, velocity, gravity, count, flight)
	count = count or BasketballAim.SAMPLE_COUNT
	gravity = gravity or workspace.Gravity
	flight = flight or 1.35
	local points = table.create(count)
	for i = 1, count do
		local t = flight * ((i - 1) / (count - 1))
		points[i] = BasketballAim.pointAt(origin, velocity, t, gravity)
	end
	return points, flight
end

function BasketballAim.sampleArcToTarget(origin, target, gravity, count)
	local velocity, flight = BasketballAim.velocityToTarget(origin, target, gravity)
	if not velocity then
		return nil
	end
	local points = BasketballAim.sampleArc(origin, velocity, gravity, count or BasketballAim.SAMPLE_COUNT, flight)
	points[#points] = target
	return points, flight, velocity
end

function BasketballAim.closestApproach(points, hoopPosition)
	local best = math.huge
	local bestPoint = points[1]
	for _, point in ipairs(points) do
		local delta = point - hoopPosition
		local dist = delta.Magnitude
		if dist < best then
			best = dist
			bestPoint = point
		end
	end
	return best, bestPoint
end

function BasketballAim.findHoops(court)
	local hoops = {}
	if not court then
		return hoops
	end
	for _, child in ipairs(court:GetDescendants()) do
		if child:IsA("BasePart") and child:GetAttribute("Role") == "BasketballHoop" then
			table.insert(hoops, child)
		end
	end
	return hoops
end

function BasketballAim.closestHoop(position, hoops)
	local selected, distance = nil, math.huge
	for _, hoop in ipairs(hoops) do
		local delta = hoop.Position - position
		local flat = Vector3.new(delta.X, 0, delta.Z).Magnitude
		if flat < distance then
			selected, distance = hoop, flat
		end
	end
	return selected, distance
end

function BasketballAim.evaluateShot(origin, aimPoint, hoops, level, xp, xpToNext, gravity)
	local target = BasketballAim.clampAimPoint(origin, aimPoint)
	if not target then
		return nil
	end
	local points, flight, velocity = BasketballAim.sampleArcToTarget(origin, target, gravity)
	if not points then
		return nil
	end
	local hoop, hoopDistance = BasketballAim.closestHoop(origin, hoops)
	local closest = math.huge
	if hoop then
		local arcClosest = BasketballAim.closestApproach(points, hoop.Position)
		local aimClosest = (target - hoop.Position).Magnitude
		closest = math.min(arcClosest, aimClosest)
	end
	local chance, quality, skill = BasketballAim.makeChance(level, xp, xpToNext, hoopDistance or 0, closest)
	return {
		velocity = velocity,
		flight = flight,
		points = points,
		target = target,
		hoop = hoop,
		hoopDistance = hoopDistance,
		closest = closest,
		chance = chance,
		quality = quality,
		skill = skill,
	}
end

function BasketballAim.hoopVelocity(origin, hoopPosition, distance, gravity)
	gravity = gravity or workspace.Gravity
	local velocity = BasketballAim.velocityToTarget(origin, hoopPosition, gravity)
	if velocity then
		return velocity
	end
	local t = math.clamp(0.75 + distance / 85, 0.9, 1.55)
	local delta = hoopPosition - origin
	return Vector3.new(delta.X / t, delta.Y / t + 0.5 * gravity * t, delta.Z / t)
end

function BasketballAim.missVelocity(aimedVelocity, hoopPosition, origin)
	local miss = aimedVelocity
	local away = Vector3.new(origin.X - hoopPosition.X, 0, origin.Z - hoopPosition.Z)
	if away.Magnitude < 0.05 then
		away = Vector3.new(1, 0, 0)
	else
		away = away.Unit
	end
	local side = Vector3.new(-away.Z, 0, away.X)
	local sideSign = (math.random() < 0.5) and -1 or 1
	miss += side * (4.5 + math.random() * 3.5) * sideSign
	miss += away * (2.2 + math.random() * 2.4)
	miss += Vector3.new(0, (math.random() - 0.35) * 4, 0)
	return miss
end

return BasketballAim
