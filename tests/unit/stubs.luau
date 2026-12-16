-- Заглушки Roblox для чистого Luau: рівно стільки, скільки треба Config.luau
Color3 = {
	fromRGB = function(r, g, b)
		return { R = r / 255, G = g / 255, B = b / 255, __type = "Color3" }
	end,
	new = function(r, g, b)
		return { R = r or 0, G = g or 0, B = b or 0, __type = "Color3" }
	end,
}
ColorSequenceKeypoint = {
	new = function(time, color)
		return { Time = time, Value = color }
	end,
}
ColorSequence = {
	new = function(a)
		return { Keypoints = a, __type = "ColorSequence" }
	end,
}
