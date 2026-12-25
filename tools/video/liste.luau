-- Donne le découpage (plans.luau) en JSON aux outils Node : `lune run tools/video/liste.luau`. Appelé par montage.mjs et sons.mjs.
local serde = require("@lune/serde")

local list = {}
for _, plan in require("./plans") :: any do
	table.insert(list, {
		id = plan.id,
		name = plan.name,
		seconds = plan.seconds,
		speed = plan.speed or 1,
		punch = plan.punch or 1,
		before = plan.before or 0,
		later = plan.later == true,
	})
end
print(serde.encode("json", list))
