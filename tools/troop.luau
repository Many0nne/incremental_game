-- Fluidité de la troupe à l'écran, sans Studio : sept gribouillis suivent un joueur qui marche tout droit, tourne en rond, puis s'arrête.
--   lune run tools/troop.luau            la démarche du jeu (client/Gait)
--   lune run tools/troop.luau avant      celle d'avant #69, gardée ici pour comparer
-- Par cadence d'image : arrêts par seconde de marche et par gribouillis, plus grand déplacement au sol d'une image à
-- l'autre, plus grand changement de vitesse (l'à-coup), plus grands sauts en hauteur et d'inclinaison, demi-tours.
local process = require("@lune/process")

local Loader = require("../tests/lib/Loader")
local loader = Loader.new()
local Balance = loader:require("src/shared/Balance")
local Gait = loader:require("src/client/Gait")
local Layout = loader:require("src/shared/Layout")
loader:require("src/shared/Fields")

local COUNT = 7
local TOP = Balance.scribble.speed

-- Cette méthode permet de situer le joueur : tout droit vers le nord (4 s), en rond (5 s), puis à l'arrêt.
local function playerAt(t: number, speed: number): (number, number)
	local radius, startZ = 12, 74
	local walked = speed * math.min(t, 4)
	if t <= 4 then
		return 0, startZ - walked
	end
	local angle = speed * math.min(t - 4, 5) / radius
	return radius - radius * math.cos(angle), startZ - walked - radius * math.sin(angle)
end

-- Cette méthode permet de rejouer la démarche d'avant #69, telle qu'elle était dans TroopView.
local function oldStep(body, index: number, x: number, z: number, dt: number)
	local goalX, goalZ = Layout.followSpot(index, x, z)
	local dx, dz = goalX - body.x, goalZ - body.z
	local distance = math.sqrt(dx * dx + dz * dz)
	local moving = distance >= (if body.moving then 0.25 else 1.2)
	if moving then
		local stride = math.min(distance, TOP * 1.12 * dt)
		body.x += dx / distance * stride
		body.z += dz / distance * stride
		body.stride += stride * 0.62
		if math.abs(dx) > 0.4 then
			body.facing = if dx > 0 then 1 else -1
		end
	end
	body.moving = moving
	local ground = Layout.groundAt(body.x, body.z)
	local gap = ground - body.y
	body.y = if math.abs(gap) > 1 then body.y + gap * math.min(dt * 11, 1) else ground
	body.turn += (body.facing - body.turn) * 0.3
	local hop, roll = 0, 0
	if moving then
		hop, roll = math.abs(math.sin(body.stride)) * 0.75, math.sin(body.stride) * 0.13 - 0.1
	end
	return moving, body.y + hop, roll * body.facing
end

-- Cette méthode permet de jouer la démarche du jeu, comme TroopView : marche, demi-tour, puis fondu de la pose.
local function newStep(body, index: number, x: number, z: number, dt: number)
	local goalX, goalZ = Layout.followSpot(index, x, z)
	Gait.walk(body, goalX, goalZ, Gait.FOLLOW, TOP * 1.25, 1, Layout.groundAt, dt)
	Gait.faceRoad(body, 1, 0)
	Gait.turn(body, dt)
	local pose = { slide = 0, hop = 0, roll = 0, squash = 0, poke = 0, x = 0, z = 0 }
	if body.arc then
		pose.hop, pose.roll, pose.squash = Gait.stridePose(body)
	end
	Gait.blend(body, pose, if body.arc then "walk" else "idle", dt)
	return body.arc ~= nil, body.y + pose.hop, pose.roll * body.turn
end

-- Cette méthode permet de mesurer une partie à `fps` images par seconde, joueur à `speed` studs par seconde ; `isRough` : les images durent
-- tour à tour moins et plus, comme en vrai.
local function measure(step, fps: number, speed: number, isRough: boolean)
	local stops, turns, hop, tilt, travel, jerk = 0, 0, 0, 0, 0, 0
	local ends = {}
	for index = 1, COUNT do
		local x, z = Layout.followSpot(index, playerAt(0, speed))
		local body: any = { x = x, z = z, facing = 1, turn = 1, stride = index }
		Gait.place(body, x, z, Layout.groundAt)
		body.stride = 0
		local wasMoving, last, t = false, nil :: any, 0
		for frame = 1, 11 * fps do
			local dt = (if isRough then 1 + 0.45 * math.sin(frame * 2.4) else 1) / fps
			t += dt
			local facing = body.facing
			local px, pz = playerAt(t, speed)
			local moving, height, roll = step(body, index, px, pz, dt)
			if wasMoving and not moving and t < 9 then
				stops += 1
			end
			turns += if body.facing ~= facing then 1 else 0
			wasMoving = moving
			local now = { x = body.x, z = body.z, height = height, roll = roll, dx = 0, dz = 0, dt = dt }
			if last then
				now.dx, now.dz = now.x - last.x, now.z - last.z
				travel = math.max(travel, math.sqrt(now.dx ^ 2 + now.dz ^ 2))
				hop = math.max(hop, math.abs(height - last.height))
				tilt = math.max(tilt, math.abs(roll - last.roll))
				if last.dx then
					local change =
						math.sqrt((now.dx / dt - last.dx / last.dt) ^ 2 + (now.dz / dt - last.dz / last.dt) ^ 2)
					jerk = math.max(jerk, change)
				end
			end
			last = now
			if frame == 6 * fps then
				ends[index] = { body.x, body.z }
			end
		end
	end
	print(
		string.format(
			"%3d images/s%s, joueur à %d studs/s | arrêts %.2f /s | déplacement %.2f stud | à-coup %.1f studs/s | hauteur %.2f stud | inclinaison %.1f° | demi-tours %d",
			fps,
			if isRough then " irrégulières" else "",
			speed,
			stops / 9 / COUNT,
			travel,
			jerk,
			hop,
			math.deg(tilt),
			turns
		)
	)
	return ends
end

local isOld = process.args[1] == "avant"
local step, places = if isOld then oldStep else newStep, {}
for _, fps in { 30, 60, 120 } do
	places[fps] = measure(step, fps, 20, false)
end
measure(step, 60, 20, true)
measure(step, 60, 10, false)
for _, fps in { 30, 60 } do
	local worst = 0
	for index, at in places[fps] do
		local other = places[120][index]
		worst = math.max(worst, math.sqrt((at[1] - other[1]) ^ 2 + (at[2] - other[2]) ^ 2))
	end
	print(string.format("écart de place entre %d et 120 images/s, en plein virage : %.3f stud", fps, worst))
end
