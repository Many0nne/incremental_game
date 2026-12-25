-- Un gribouillis que son coup emporte de point en point (Vrill, Bizou, Flash) : son chemin, le vol qu'en fait MoveView (`ride`), et son retour chez lui.
-- Il part à `START` et arrive avant la fin de son geste (Balance.moves.seconds).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Balance"))

local TroopView = require(script.Parent.Parent:WaitForChild("TroopView"))
local MoveKit = require(script.Parent:WaitForChild("MoveKit"))

local Dash = {}

local START, CROSS = 0.1, 0.48
-- Temps qu'il met à regrandir chez lui
local REGROW = 0.25

export type Course = { points: { Vector3 }, marks: { number }, at: (number) -> (Vector3, number, number) }

-- Cette méthode permet de connaître la part du chemin faite à l'instant `age` du coup, de 0 à 1.
function Dash.share(age: number): number
	return math.clamp((age - START) / CROSS, 0, 1)
end

-- Cette méthode permet de tracer un chemin par `points`, le premier étant là d'où il part. `marks` : part du chemin où il atteint chacun ; `isEven` : autant
-- de temps pour chaque étape, sinon à vitesse égale. `at(share)` : où il est, sur quelle étape, et où il en est de celle-ci.
function Dash.course(points: { Vector3 }, isEven: boolean?): Course
	local marks, total = { 0 }, 0
	for index = 2, #points do
		total += if isEven then 1 else math.max((points[index] - points[index - 1]).Magnitude, 0.01)
		marks[index] = total
	end
	for index in marks do
		marks[index] /= math.max(total, 0.01)
	end
	return {
		points = points,
		marks = marks,
		at = function(share: number): (Vector3, number, number)
			local leg = 1
			while leg < #points - 1 and share > marks[leg + 1] do
				leg += 1
			end
			if #points < 2 then
				return points[1], 1, 1
			end
			local along = math.clamp((share - marks[leg]) / (marks[leg + 1] - marks[leg]), 0, 1)
			return points[leg]:Lerp(points[leg + 1], along), leg, along
		end,
	}
end

-- Cette méthode permet d'emporter le gribouillis sur son chemin (voir `ride` dans MoveView) ; `height` : hauteur de ses bonds d'un point à l'autre.
function Dash.ride(course: Course, height: number)
	local home = course.points[1]
	return {
		toward = course.points[#course.points],
		at = function(age: number): (Vector3, number)
			local share = Dash.share(age)
			if share <= 0 or #course.points < 2 then
				return Vector3.zero, 1
			end
			local spot, _, along = course.at(share)
			-- Au bout, il s'efface : il reparaît chez lui (Dash.home)
			return spot - home + Vector3.new(0, height * 4 * along * (1 - along), 0),
				math.clamp((1 - share) * 8, 0.05, 1)
		end,
	}
end

-- Cette méthode permet de faire regrandir chez lui un gribouillis que son coup a emporté, son geste fini, au lieu de l'y faire surgir.
function Dash.home(show)
	MoveKit.run(function(age): boolean
		local since = (age - Balance.moves.seconds) / REGROW
		if since >= 1 then
			TroopView.setSize(show.owner, show.id, 1)
			return false
		elseif since > 0 then
			TroopView.setSize(show.owner, show.id, math.max(since, 0.05))
		end
		return true
	end)
end

return table.freeze(Dash)
