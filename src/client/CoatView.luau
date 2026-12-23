-- Le manteau de Smudge, ouvert : ce qu'il vend contre des trombones, avec la fiche des boutiques (ShopPanel), à qui il l'emprunte. La caméra ne bouge pas : c'est
-- lui qu'on regarde. Ne décide de rien : le serveur vend (server/Clips), et répond par l'événement "clips".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Clips = require(Shared:WaitForChild("Clips"))
local Orders = require(Shared:WaitForChild("Orders"))
local Pocket = require(Shared:WaitForChild("Pocket"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local ShopPanel = require(script.Parent:WaitForChild("ShopPanel"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))

local CoatView = { isOpen = false }

-- L'appui qui ouvre ne compte ni pour sortir, ni pour acheter
local DEAF = 0.25
-- Sa marchandise, dans l'ordre de la doublure : le calque, puis les objets de poche. `id` : ce qu'on demande au serveur
local WARES: { any } = {
	{
		id = "sheet",
		kind = "ware",
		name = "Tracing Paper",
		effect = "Copies 1 scribble you choose",
		price = Clips.sheet.price,
		image = ClipArt.sheet,
		coin = ClipArt.clip,
	},
}
for _, item in Pocket.LIST do
	table.insert(WARES, {
		id = item.id,
		kind = "ware",
		name = item.name,
		effect = item.short,
		price = item.price,
		image = item.image,
		coin = ClipArt.clip,
		isPocket = true,
	})
end

local clock, openedAt, at = 0, 0, 1
local known: any = nil
local ask: any = nil

-- Cette méthode permet de glisser à l'objet voisin (`side` : 1 le suivant, -1 le précédent) ; après le dernier, le premier.
function CoatView.turn(side: number)
	if CoatView.isOpen and #WARES > 1 then
		at = (at - 1 + side) % #WARES + 1
		Audio.play("coin", 0.7)
	end
end

-- Cette méthode permet de connaître le bouton de l'objet qu'on regarde : ses mots, et son genre (ShopPanel).
local function buttonOf(ware): (string, string)
	local counts = Pocket.read(Players.LocalPlayer:GetAttribute("Pocket"))
	if ware.isPocket and counts[ware.id] >= Pocket.most then
		return `You have {Pocket.most}: use one!`, "wait"
	elseif known.count < ware.price then
		return `{known.count} / {ware.price} clips`, "poor"
	end
	return "Buy", "buy"
end

-- Cette méthode permet de presser le bouton : demander l'achat, ou refuser d'un tremblement si les trombones ou la place manquent.
function CoatView.buy()
	if not CoatView.isOpen or not known or clock - openedAt < DEAF then
		return
	end
	local _, mood = buttonOf(WARES[at])
	if mood == "buy" then
		ask("clips", "buy", WARES[at].id)
	else
		ShopPanel.refuse()
		Audio.play("deny")
	end
end

-- Cette méthode permet de refermer le manteau et de rendre la fiche aux boutiques.
function CoatView.close()
	if not CoatView.isOpen then
		return
	end
	CoatView.isOpen = false
	ShopPanel.setShown(false)
	ShopPanel.lend(nil)
	Audio.play("page", 1.6)
end

-- Cette méthode permet de répondre à la touche de sortie, sans compter l'appui qui vient d'ouvrir.
function CoatView.leave()
	if clock - openedAt > DEAF then
		CoatView.close()
	end
end

-- Cette méthode permet de brancher le manteau lorsque le client démarre, une fois les boutiques prêtes ; `request` envoie une demande au serveur.
function CoatView.start(request: (action: string, a: any, b: any) -> boolean)
	ask = request
end

-- Cette méthode permet d'ouvrir le manteau, quand Smudge veut bien.
function CoatView.open()
	if CoatView.isOpen then
		return
	end
	CoatView.isOpen, openedAt, at = true, clock, 1
	ShopPanel.lend({
		previous = function()
			CoatView.turn(-1)
		end,
		next = function()
			CoatView.turn(1)
		end,
		buy = CoatView.buy,
		leave = CoatView.leave,
	})
	ShopPanel.setShown(true)
	Audio.play("page", 1.1)
end

-- Cette méthode permet de fêter un achat accepté par le serveur, ou d'expliquer un refus sur le bouton.
function CoatView.answer(event)
	if not CoatView.isOpen then
		return
	elseif event.ok then
		Audio.play("buy")
		TroopView.cheer(Players.LocalPlayer.UserId, 1.4)
		ShopPanel.cheer()
	else
		ShopPanel.refuse(Album.why(event.reason))
		Audio.play("deny")
	end
end

-- Cette méthode permet de tenir la fiche à jour ; `clips` : ce que le joueur possède (Clips.read), `root` : son corps, nil à terre. S'éloigner ferme.
function CoatView.step(dt: number, clips, root: BasePart?)
	clock += dt
	known = clips
	if not CoatView.isOpen then
		return
	elseif not root or not Story.canTalk(Orders.NPC, {}, root.Position.X, root.Position.Z, Story.LEAVE) then
		CoatView.close()
		return
	end
	local ware = WARES[at]
	local words, mood = buttonOf(ware)
	ShopPanel.step(dt, {
		article = ware,
		key = `coat {ware.id}`,
		effect = ware.effect,
		button = words,
		mood = mood,
		pity = 0,
		promise = "",
		isAlone = #WARES == 1,
		picture = function()
			return nil, nil, nil
		end,
	})
end

return CoatView
