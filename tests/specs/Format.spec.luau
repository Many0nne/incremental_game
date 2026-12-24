return function(T, Loader)
	local Format = Loader.new():require("src/shared/Format")

	T.describe("Format.number", function()
		T.it("sépare les milliers et coupe les décimales", function()
			T.expectEqual(Format.number(0), "0")
			T.expectEqual(Format.number(999.9), "999")
			T.expectEqual(Format.number(1500), "1,500")
			T.expectEqual(Format.number(1234567), "1,234,567")
		end)
	end)
end
