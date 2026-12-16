-- SelfTest (ТИМЧАСОВИЙ, лише в тестовій збірці): допомагає клієнтському тесту
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Config"))
Config.INTERMISSION = 5 -- щоб забіги йшли частіше

local cmd = Instance.new("RemoteFunction")
cmd.Name = "TestCmd"
cmd.Parent = RS

cmd.OnServerInvoke = function(p, action, a, b)
	if action == "speed" then
		p.leaderstats["Швидкість"].Value = a
		return true
	elseif action == "force" then
		RS:SetAttribute("ForceEvent", a)
		RS:SetAttribute("ForceTheme", b)
		return true
	elseif action == "intermission" then
		Config.INTERMISSION = a
		return true
	elseif action == "info" then
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return {
			walk = hum and hum.WalkSpeed or -1,
			pos = char and char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position,
			mult = p:GetAttribute("GainMult"),
			total = p.TotalCups.Value,
		}
	end
	return nil
end
print("[T] server helper ready")
