-- Les cartes dressées du décor (Models/CardModel) : arbres, réverbères, bancs, panneaux. Chacune pivote pour toujours montrer sa face
-- (Framing.swivel). Le serveur les pose, Roblox les charge et les retire selon la distance : on suit leur étiquette.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))

-- Vitesse à laquelle une carte rattrape son retard ; angle trop petit pour la bouger ; au-delà de tant de studs, elle attend son tour
local TURN_SPEED = 7
local STILL = math.rad(0.5)
local FAR, FAR_TURNS = 160, 6

local CardView = {}
local cards: { [BasePart]: any } = {}
local parts, frames = {}, {}
local beat = 0

-- Cette méthode permet de prendre en charge une carte qui arrive chez ce joueur.
local function add(part: Instance)
	if part:IsA("BasePart") then
		cards[part] = {
			at = part.Position,
			home = math.rad(part:GetAttribute(CardModel.TURN) :: number? or 0),
			turn = nil,
			shown = nil,
			-- Les lointaines se partagent les images
			rank = math.random(0, FAR_TURNS - 1),
		}
	end
end

-- Cette méthode permet de suivre les cartes lorsque le client démarre.
function CardView.start()
	CollectionService:GetInstanceAddedSignal(CardModel.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(CardModel.TAG):Connect(function(part)
		cards[part :: BasePart] = nil
	end)
	for _, part in CollectionService:GetTagged(CardModel.TAG) do
		add(part)
	end
end

-- Cette méthode permet de tourner vers la caméra, à chaque image, les cartes qui se montreraient de biais.
function CardView.step(dt: number)
	local camera = workspace.CurrentCamera.CFrame
	beat = (beat + 1) % FAR_TURNS
	table.clear(parts)
	table.clear(frames)
	for part, card in cards do
		local isFar = (camera.Position - card.at).Magnitude > FAR
		if isFar and card.turn and card.rank ~= beat then
			continue
		end
		local step = math.min(dt * TURN_SPEED * (if isFar then FAR_TURNS else 1), 1)
		local turn = Framing.swivel(camera, card.at, card.home, card.turn, step)
		if not card.turn or math.cos(turn - card.shown) < math.cos(STILL) then
			card.shown = turn
			table.insert(parts, part)
			table.insert(frames, CFrame.new(card.at) * CFrame.Angles(0, turn, 0))
		end
		card.turn = turn
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return CardView
