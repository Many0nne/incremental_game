-- Le réveil du château, une seule fois, quand son dernier étage est peint (docs/design/ciel.md, partie 2) : le plus grand moment du jeu. Son joueur est tout en
-- haut, et le visage est de l'autre côté : la caméra va donc se poser au-dessus de la cour. Les paupières battent, les yeux s'ouvrent, le bonnet de nuit saute,
-- et la fête monte d'étage en étage. Rien ne s'écrit au milieu de l'écran. Puis la caméra revient à lui.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Castle = require(Shared:WaitForChild("Castle"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local ShopCamera = require(script.Parent:WaitForChild("ShopCamera"))

local WakeView = {
	-- Prévenu quand le château ouvre les yeux : les petites maisons sautent de joie (client/SiteView)
	onWake = nil :: (() -> ())?,
	-- Le dernier étage se fête, le réveil suit (tenu par client/CastleView) : le toboggan géant attend
	isDue = false,
}

local WHITE = Color3.fromRGB(250, 250, 252)
-- La caméra part, puis revient, en tant de secondes ; elle rentre à cet instant, et tout est fini à celui-là
local AWAY, BACK, LEAVE_AT, END_AT = 1.1, 0.9, 6.6, 7.5
-- Il cligne : { instant, yeux ouverts }. Une paupière, puis l'autre fois pour de bon
local BLINKS = { { 1.5, true }, { 1.68, false }, { 2.1, true }, { 2.24, false }, { 2.7, true } }
-- Le bonnet saute à cet instant, pendant tant de secondes, à tant de studs
local HAT_AT, HAT_FOR, HAT_HIGH = 2.7, 0.9, 16
-- Les gerbes : la première à cet instant, une toutes les tant de secondes ; elles montent avec les étages
local BURST_AT, BURST_GAP = 2.75, 0.32
-- Gouttes d'une gerbe
local DROPS = 9

-- Le réveil en cours : { age, blink : clignements passés, bursts : gerbes tirées, own : ce que CastleView laisse faire }
local wake: any = nil

-- Cette méthode permet de savoir si le château est en train de se réveiller : on ne peint pas, et ses murs restent pleins.
function WakeView.isOn(): boolean
	return wake ~= nil
end

-- Cette méthode permet de commencer le réveil ; `root` : le corps du joueur, sans qui il n'a pas lieu ; `own` : { eyes(ouverts), hat(hauteur) }.
function WakeView.start(root: any, own: { eyes: (boolean) -> (), hat: (number) -> () })
	if not root or ShopCamera.isOn() then
		return
	end
	wake = { age = 0, blink = 0, bursts = 0, own = own }
	ShopCamera.go(CFrame.lookAt(Castle.WAKE.eye, Castle.WAKE.look), root, AWAY)
end

-- Cette méthode permet de tirer une gerbe de chaque côté du château, à la hauteur de l'étage `storey` : de grosses gouttes, lancées de dehors vers la cour. Nées
-- dans les salles, les murs les cachaient.
local function burst(storey: number)
	local ground = Sky.gradin(math.min(storey, Castle.COUNT))
	for _, side in { -1, 1 } do
		local from = Vector3.new(side * 50, ground.y + 10, ground.z + ground.halfZ)
		for index = 1, DROPS do
			local spread = (index - (DROPS + 1) / 2) / DROPS
			local to = from + Vector3.new(side * (6 + 26 * math.random()), -30 * math.random(), 20 + 40 * spread)
			Effects.drop(
				from,
				function()
					return to
				end,
				if index % 3 == 0
					then ModelKit.GOLD
					elseif index % 3 == 1 then Castle.TINTS[(storey - 1) % Castle.COUNT + 1]
					else WHITE,
				0.9 + 0.5 * math.random(),
				14 + 10 * math.random(),
				-- Plus loin de la caméra, plus grosses
				(2 + 1.6 * math.random()) * (1 + storey * 0.14)
			)
		end
	end
	Audio.play("pop", 0.8 + storey * 0.08)
end

-- Cette méthode permet d'avancer le réveil à chaque image. Son joueur est tombé, ou sa caméra lui a été rendue : le château a quand même les yeux ouverts.
function WakeView.step(dt: number)
	if not wake then
		return
	end
	wake.age += dt
	local age, own = wake.age, wake.own
	local isCut = age < LEAVE_AT and not ShopCamera.isOn()
	local nextBlink = BLINKS[wake.blink + 1]
	if nextBlink and age >= nextBlink[1] :: number and not isCut then
		wake.blink += 1
		own.eyes(nextBlink[2])
		Audio.play("pop", if nextBlink[2] then 1.3 else 1)
		if wake.blink == #BLINKS then
			Audio.play("cheer")
			Audio.play("rise")
			if WakeView.onWake then
				WakeView.onWake()
			end
		end
	end
	local hop = math.clamp((age - HAT_AT) / HAT_FOR, 0, 1)
	if hop > 0 and not wake.isHatDown then
		own.hat(HAT_HIGH * 4 * hop * (1 - hop))
		wake.isHatDown = hop == 1
	end
	if wake.bursts < Castle.COUNT + 2 and age >= BURST_AT + wake.bursts * BURST_GAP and not isCut then
		wake.bursts += 1
		burst(wake.bursts)
	end
	if age >= LEAVE_AT and not wake.isLeaving then
		wake.isLeaving = true
		ShopCamera.leave(BACK)
	end
	if isCut or age >= END_AT then
		wake = nil
		own.hat(0)
		own.eyes(true)
	end
end

return WakeView
