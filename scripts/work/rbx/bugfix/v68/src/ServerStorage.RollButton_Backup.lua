--[[
	ROLL BUTTON  (test button, made by Tab for Nguyen)

	HOW TO USE
	1. In Studio: StarterGui > + > LocalScript. Paste this whole script in it.
	2. Press Play. The ROLL button shows up at the bottom of the screen.
	3. Hover = it grows + tick sound. Click = it squishes, then springs back.

	Works right away with NO uploads (built from Roblox UI objects).
	Want the exact PNG art instead (with the diamond pattern)?
	Upload roll_button.png (Asset Manager / Creator Hub > Decals),
	copy its ID, and paste it into BUTTON_IMAGE below.
]]

---------------- SETTINGS (change these) ----------------
local BUTTON_TEXT   = "ROLL"
local BUTTON_IMAGE  = ""        -- e.g. "rbxassetid://1234567890" to use the PNG art. Leave "" for the built-in look.
local BUTTON_SIZE   = UDim2.fromOffset(256, 90)   -- art is 1024x360, same shape
local BUTTON_POS    = UDim2.new(0.5, 0, 1, -110)  -- bottom middle of the screen

-- Sounds. volume_slider.ogg ships inside every Roblox client, so it always works.
-- PLACEHOLDER: for a different click, paste a Creator Store sound ID like "rbxassetid://123..."
local HOVER_SOUND_ID = "rbxasset://sounds/volume_slider.ogg"
local CLICK_SOUND_ID = "rbxasset://sounds/volume_slider.ogg"

local HOVER_SCALE = 1.08   -- how big it gets on hover
local PRESS_SCALE = 0.93   -- how small it gets when pressed

-- What happens when you click ROLL. Put your real roll code here.
local function onRoll()
	print("ROLL!")
end
----------------------------------------------------------

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

-- Colors picked from the TikTok's "good" button
local BLUE_TOP    = Color3.fromRGB(8, 168, 255)
local BLUE_BOTTOM = Color3.fromRGB(140, 228, 255)
local RIM_CYAN    = Color3.fromRGB(0, 236, 255)
local PALE        = Color3.fromRGB(205, 246, 255)
local TEAL_LIP    = Color3.fromRGB(24, 122, 128)
local INK         = Color3.fromRGB(8, 10, 18)

-- small helper to make UI objects quickly
local function make(className, props, parent)
	local obj = Instance.new(className)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	return obj
end

-- ScreenGui
local gui = make("ScreenGui", { Name = "RollButtonGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

-- Holder keeps the spot on screen; the button inside it is what bounces
local holder = make("Frame", {
	Name = "RollHolder", AnchorPoint = Vector2.new(0.5, 0.5),
	Position = BUTTON_POS, Size = BUTTON_SIZE, BackgroundTransparency = 1,
}, gui)

local button
if BUTTON_IMAGE ~= "" then
	-- PNG version: the whole look is in the image
	button = make("ImageButton", {
		Image = BUTTON_IMAGE, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
	}, holder)
else
	-- Built-in version: gradient face + thick black outline + teal 3D lip + shine + pixel text
	button = make("TextButton", { Text = "", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, holder)

	make("UIGradient", { -- blue to light blue, top to bottom
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BLUE_TOP),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(60, 198, 255)),
			ColorSequenceKeypoint.new(1, BLUE_BOTTOM),
		}),
	}, button)

	make("UIStroke", { -- the thick black outline
		Color = INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button)

	-- bright cyan line along the top
	make("Frame", { Name = "TopRim", Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = RIM_CYAN, BorderSizePixel = 0, ZIndex = 3 }, button)
	-- pale strip + dark teal lip at the bottom (the 3D edge)
	make("Frame", { Name = "Pale", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 0.885, 0), Size = UDim2.new(1, 0, 0.045, 0), BackgroundColor3 = PALE, BorderSizePixel = 0, ZIndex = 3 }, button)
	make("Frame", { Name = "Lip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0.115, 0), BackgroundColor3 = TEAL_LIP, BorderSizePixel = 0, ZIndex = 3 }, button)

	-- diagonal shine stripes (a white layer, made see-through in stripes)
	local shine = make("Frame", { Name = "Shine", Size = UDim2.new(1, 0, 0.84, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2 }, button)
	make("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),     NumberSequenceKeypoint.new(0.06, 1),
			NumberSequenceKeypoint.new(0.061, 0.72), NumberSequenceKeypoint.new(0.15, 0.72),
			NumberSequenceKeypoint.new(0.151, 1), NumberSequenceKeypoint.new(0.19, 1),
			NumberSequenceKeypoint.new(0.191, 0.76), NumberSequenceKeypoint.new(0.22, 0.76),
			NumberSequenceKeypoint.new(0.221, 1), NumberSequenceKeypoint.new(0.76, 1),
			NumberSequenceKeypoint.new(0.761, 0.78), NumberSequenceKeypoint.new(0.82, 0.78),
			NumberSequenceKeypoint.new(0.821, 1), NumberSequenceKeypoint.new(0.86, 1),
			NumberSequenceKeypoint.new(0.861, 0.82), NumberSequenceKeypoint.new(0.88, 0.82),
			NumberSequenceKeypoint.new(0.881, 1), NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	-- pixel font (Press Start 2P ships with Roblox)
	local pixelFont = Font.new("rbxasset://fonts/families/PressStart2P.json", Enum.FontWeight.Regular)
	local function label(name, color, offsetY, z)
		local t = make("TextLabel", {
			Name = name, Text = BUTTON_TEXT, FontFace = pixelFont, TextColor3 = color, TextScaled = true,
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.42, offsetY), Size = UDim2.new(0.72, 0, 0.4, 0), ZIndex = z,
		}, button)
		make("UIStroke", { Color = INK, Thickness = 2.5, LineJoinMode = Enum.LineJoinMode.Miter }, t)
		return t
	end
	label("TextShadow", INK, 4, 4)            -- black drop shadow under the text
	label("Text", Color3.new(1, 1, 1), 0, 5)  -- white text on top
end

button.Name = "RollButton"
button.AutoButtonColor = false
button.AnchorPoint = Vector2.new(0.5, 0.5)
button.Position = UDim2.fromScale(0.5, 0.5)
button.Size = UDim2.fromScale(1, 1)

-- UIScale makes the whole button (text, outline, everything) grow/shrink together
local scaler = make("UIScale", { Scale = 1 }, button)

-- sounds
local function makeSound(id, volume, speed)
	return make("Sound", { SoundId = id, Volume = volume, PlaybackSpeed = speed }, gui)
end
local hoverSound = makeSound(HOVER_SOUND_ID, 0.35, 1.5)  -- higher, lighter tick
local clickSound = makeSound(CLICK_SOUND_ID, 0.8, 0.9)   -- lower, punchier pop

-- tween helper
local function tween(obj, time, style, dir, goal)
	local t = TweenService:Create(obj, TweenInfo.new(time, style, dir), goal)
	t:Play()
	return t
end

local hovering = false

-- HOVER: grow with a little overshoot (Back easing)
button.MouseEnter:Connect(function()
	hovering = true
	hoverSound:Play()
	tween(scaler, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = HOVER_SCALE })
end)

-- LEAVE: settle back to normal size
button.MouseLeave:Connect(function()
	hovering = false
	tween(scaler, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
	tween(button, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromScale(1, 1) })
end)

-- PRESS: quick squish (shrinks and gets a bit wider + shorter)
button.MouseButton1Down:Connect(function()
	clickSound:Play()
	tween(scaler, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = PRESS_SCALE })
	tween(button, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Size = UDim2.fromScale(1.06, 0.86) })
end)

-- RELEASE: springy bounce back (Elastic easing)
local function release()
	local target = hovering and HOVER_SCALE or 1
	tween(scaler, 0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, { Scale = target })
	tween(button, 0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, { Size = UDim2.fromScale(1, 1) })
end
button.MouseButton1Up:Connect(release)

-- CLICK: run your code (works with mouse, touch and controller)
button.Activated:Connect(function()
	release() -- phones don't always fire MouseButton1Up, so bounce back here too
	onRoll()
end)
