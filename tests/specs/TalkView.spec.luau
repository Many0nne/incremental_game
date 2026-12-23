-- D'où se voient les « ! » et « ? » des personnages : de près seulement, sauf le tout premier, que l'on voit de toute la première page.
return function(T)
	local Stage = require("../lib/Stage")
	local roblox = require("@lune/roblox")

	local stage: any = Stage.new({}, 1280, 720, { "Audio" })
	local Fields = stage.loader:require("src/shared/Fields")
	local Layout = stage.loader:require("src/shared/Layout")
	local QuestList = stage.loader:require("src/shared/QuestList")
	local Story = stage.loader:require("src/shared/Story")
	local TalkView = stage.loader:require("src/client/TalkView")

	-- Cette méthode permet de lire ce qu'on voit d'un signe depuis (x, z).
	local function seen(npc: string, x: number, z: number, isFirst: boolean): number
		local home = Layout.CHARACTERS[npc]
		return TalkView.opacity(roblox.Vector3.new(x, 3, z), roblox.Vector3.new(home.x, 0, home.z), isFirst)
	end

	T.describe("Signes des personnages", function()
		T.it("entiers à 38 studs du joueur, rien à 48, en fondu entre les deux", function()
			for npc, home in Layout.CHARACTERS do
				T.expectEqual(seen(npc, home.x, home.z + 37, false), 1, npc)
				T.expectEqual(seen(npc, home.x + 49, home.z, false), 0, npc)
				local half = seen(npc, home.x, home.z + 43, false)
				T.expect(half > 0.3 and half < 0.7, `{npc} : {half}`)
			end
			T.expectEqual(TalkView.opacity(nil, roblox.Vector3.zero, true), 0, "sans personnage")
		end)

		T.it("un nouveau joueur voit Sket de toute sa première page ; ensuite, plus que de près", function()
			local first, page = QuestList[1], Fields.LIST[1]
			local hidden = 0
			for _, x in { page.x - page.halfX, page.x, page.x + page.halfX } do
				for _, z in { page.z - page.halfZ, page.z, page.z + page.halfZ } do
					T.expectEqual(seen(first.npc, x, z, true), 1, `{x}, {z}`)
					hidden += if seen(first.npc, x, z, false) == 0 then 1 else 0
				end
			end
			-- Sans cette exception, il ne le verrait presque de nulle part
			T.expect(hidden >= 7, `{hidden} places sur 9`)
			T.expect(Story.isFirstMeeting(first.npc, { [first.id] = { state = "offer" } }))
			T.expect(not Story.isFirstMeeting(first.npc, { [first.id] = { state = "going" } }), "acceptée")
			T.expect(not Story.isFirstMeeting(first.npc, { [first.id] = { state = "done" } }), "rendue")
			T.expect(not Story.isFirstMeeting(first.npc, {}), "sauvegarde pas encore là")
			T.expect(not Story.isFirstMeeting("mamie", { [first.id] = { state = "offer" } }), "un autre")
		end)
	end)
end
