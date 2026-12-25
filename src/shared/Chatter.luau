-- Ce qu'un personnage répond quand il n'a rien à demander, selon l'allure qu'il a gagnée (QuestList, `pose` ; `start` avant toute
-- quête). Une réplique par visite, dans l'ordre, puis on recommence. Une allure absente parle comme `start`.
return table.freeze({
	sket = {
		start = {
			"I can't stop. No, really. I don't know how to brake.",
			"I fell once. Lost a rib. Kept skating.",
			"Wanna race? Three, two... I won.",
		},
	},
	pigeon = {
		start = {
			"You're not on the list. I can't read the list. No eyes.",
			"No.",
			"Go bother the skeleton first. He's easier.",
		},
		head = {
			"I see you. Still no.",
			"I missed my face. It's a very good face.",
			"The bridge is open. Don't thank me. Seriously, don't.",
		},
	},
	mamie = {
		start = {
			"What? WHAT? Speak up, kid!",
			"I was painting trains before your grandpa could walk!",
			"Shoo! Pigeon needs you more than I do. Poor thing lost his head.",
		},
		armed = {
			"Two arms, one spray can. Run, little erasers!",
			"See my silo? That's MY face. Gorgeous.",
			"You paint all right. For a baby.",
		},
	},
	zaza = {
		start = {
			"I see your future! You will meet a ghost. Oh. That's me.",
			"Tomorrow, it will rain soup. Bring a spoon.",
			"I knew you would come! No, wait. I was expecting a horse.",
		},
	},
	smudge = {
		start = {
			"I'm not here. Keep walking.",
			"Did you see a stain? Me neither.",
			"That bin? Never met him. He owes me money.",
		},
	},
	rocky = {
		start = {
			"65 million years ago, THIS was a nice neighborhood.",
			"In my day, we painted with mud. And we liked it!",
			"I'm not small. Everything else got big.",
		},
	},
	loopy = {
		start = {
			"I've flown a thousand times. With my eyes closed. That's why I crash.",
			"How high are we? No! Don't tell me. Tell me. NO!",
			"My plane is folded from my homework. It got a C.",
		},
	},
	bob = {
		start = {
			"No sea, no bob. I just sit now.",
			"My ship is a bathtub. It never sank. It never moved, either.",
			"Big hat, big captain. That's the law of the sea.",
		},
	},
})
