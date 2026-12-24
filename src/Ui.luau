-- Ui: спільні дрібниці для вікон на екрані: створити деталь, створити напис, не тримати двох вікон одне на одному.
local Ui = {}

function Ui.make(class: string, parent, props, radius: number?): any
	local item: any = Instance.new(class :: any)
	for key, value in props do
		item[key] = value
	end
	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = item
	end
	item.Parent = parent
	return item
end

-- Напис, який сам зменшується, щоб улізти у своє місце, але не більший за maxSize
function Ui.makeText(class: string, parent, props, maxSize: number, radius: number?): any
	local item = Ui.make(class, parent, {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
	}, radius)
	for key, value in props do
		item[key] = value
	end
	Ui.make("UITextSizeConstraint", item, { MaxTextSize = maxSize })
	return item
end

-- Вікна, записані сюди, закривають одне одного: відкрилось нове — сховались решта
local windows = {}
function Ui.window(panel)
	table.insert(windows, panel)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			for _, other in windows do
				if other ~= panel then
					other.Visible = false
				end
			end
		end
	end)
end

function Ui.anyOpen()
	for _, panel in windows do
		if panel.Visible then
			return true
		end
	end
	return false
end

return Ui
