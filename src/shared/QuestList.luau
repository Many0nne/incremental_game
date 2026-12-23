-- Quêtes du monde à colorier, dans l'ordre où on les vit, et rien que des données : le serveur les fait avancer
-- (server/Quests), le client dessine la bulle. Ajouter une quête, c'est ajouter une entrée ici et ses pièces dans Balance.
--
-- `id` : nom enregistré dans la sauvegarde, à ne jamais changer ni réutiliser.
-- `npc` : personnage qui demande et à qui on la rend (sa place est dans Layout.CHARACTERS).
-- `goal`, au choix (`count` : nombre de cases à cocher, 1 par défaut) :
--   { scenery = "ramp1" }             un élément du décor colorié ;
--   { stat = "pagesTurned" }          une valeur du joueur dans la simulation, déjà atteinte ou non ;
--   { on = "pop", where = { ... } }   des événements de la partie (Sim:emit) dont tous les champs cités correspondent, comptés
--                                     depuis le début de la quête ; `samePage` : repart de zéro à chaque page.
-- `needs` : genres de dessins que la page doit toujours contenir tant qu'il en manque.
-- `icon` : image montrée dans la bulle. `line` : réplique facultative du personnage.
-- `pose` : allure du personnage une fois la quête rendue, pour toujours.
local QuestList = {
	{
		id = "sketRamp",
		npc = "sket",
		goal = { scenery = "ramp1" },
		icon = "decor/rampe_rempli",
		line = "No legs, still the best. Color my ramp!",
		pose = "legs",
	},
	{
		id = "sketSkates",
		npc = "sket",
		goal = { on = "pop", where = { kind = "skate" }, count = 3 },
		needs = { "skate" },
		icon = "page/skate_rempli",
		line = "I break three boards a day. Bring me more!",
		pose = "skating",
	},
	{
		id = "sketPages",
		npc = "sket",
		goal = { stat = "pagesTurned", count = 2 },
		icon = "dragon/dragon_rempli",
		line = "Two big ones on the wall, or you're a poser!",
	},
}

return table.freeze(QuestList)
