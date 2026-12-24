local cloneref = cloneref or function(object) return object end
local function service(name) return cloneref(game:GetService(name)) end

local Players = service("Players")
local UIS = service("UserInputService")
local TweenService = service("TweenService")
local RunService = service("RunService")
local HttpService = service("HttpService")
local TextService = service("TextService")

local LP = Players.LocalPlayer

local Library = {
	LP = LP,
	Players = Players,
	Mouse = LP and LP:GetMouse(),
	Flags = {},
	signals = {},
	objects = {},
	scrollupbutton = Enum.KeyCode.Up,
	scrolldownbutton = Enum.KeyCode.Down,
	Subs = {},
	UnloadCallback = nil,
	Designer = nil,
}
Library.flags = Library.Flags

local Elements, Order = {}, {}
local Windows = {}
local unloaded = false
local gui

local hex = Color3.fromHex
local ThemeKeys = { "Main", "Card", "Inner", "Outline", "Control", "Accent", "Text", "SubText" }
local Presets = {
	Graphite = { "0B0B0C", "1C1C1E", "101011", "38383C", "323236", "E9E9EE", "FAFAFB", "8C8C94" },
	Sakura = { "120B0F", "27181F", "180F14", "4A303B", "442B36", "FFA9C6", "FFF5F8", "B0929E" },
	Midnight = { "080A11", "151A29", "0C0F18", "2A3248", "28304A", "7D9BFF", "F3F5FD", "838DAB" },
	Ocean = { "060D12", "10212C", "0A161D", "1F3D4F", "1D3A4B", "4CC9F0", "F0FAFE", "7F9DAB" },
	Frost = { "0C1015", "1C242D", "12181F", "364453", "31404F", "CFE8FF", "F7FBFF", "8FA0B1" },
	Matrix = { "030604", "0C160F", "060C08", "1A3322", "173020", "39FF7A", "E4FFEC", "6E9A7C" },
	Mint = { "070C0A", "121D19", "0B120F", "243A32", "223A31", "4FE3A0", "F0FAF5", "839D92" },
	Violet = { "0B0811", "1A1428", "100C19", "332A4B", "31274A", "B096FF", "F6F2FD", "9389AB" },
	Crimson = { "0D0809", "201315", "130C0D", "40272B", "3E2529", "FF6369", "FBF3F4", "A38A8E" },
	Sunset = { "110A0C", "271719", "180F10", "4A2E2C", "452A29", "FF9A5C", "FFF6F0", "B09288" },
	Gold = { "0D0B07", "1F1A11", "13100A", "3E3421", "3A301E", "F2C666", "FCF8EF", "A39A85" },
	Storm = { "090B0E", "171C22", "0E1216", "2D3640", "2A333D", "9DB4CC", "F2F5F8", "828E9B" },
}
local PresetNames = { "Graphite", "Sakura", "Midnight", "Ocean", "Frost", "Matrix", "Mint", "Violet", "Crimson", "Sunset", "Gold", "Storm" }

local PresetEffects = {
	Graphite = "None", Sakura = "Petals", Midnight = "Stars", Ocean = "Bubbles", Frost = "Snow", Matrix = "Code", Mint = "Fireflies", Violet = "Stars",
	Crimson = "Embers", Sunset = "Embers", Gold = "Fireflies", Storm = "Rain",
}

local Theme = {}
for index, key in ThemeKeys do Theme[key] = hex(Presets.Graphite[index]) end

local Bound = {}

local function bind(object, property, key)
	local entry = Bound[object]
	if not entry then
		entry = {}
		Bound[object] = entry
	end
	entry[property] = key
end

local wave
local function updatecolors()
	wave = nil
	for object, entry in Bound do
		for property, key in entry do object[property] = Theme[key] end
	end
end

local function spreadcolors(origin)
	local jobs = {}
	for object, entry in Bound do
		local place, delay = object:IsA("GuiObject") and object or object.Parent, 0
		if place and place:IsA("GuiObject") then
			local from, size = place.AbsolutePosition, place.AbsoluteSize
			local near = Vector2.new(math.clamp(origin.X, from.X, from.X + size.X), math.clamp(origin.Y, from.Y, from.Y + size.Y))
			delay = math.min((near - origin).Magnitude / 900, 0.8)
		end
		for property, key in entry do
			if object[property] ~= Theme[key] then table.insert(jobs, { object, property, key, object[property], delay }) end
		end
	end
	wave = { since = os.clock(), jobs = jobs }
end
local function runWave()
	if not wave then return end
	local passed, active = os.clock() - wave.since, false
	for _, job in wave.jobs do
		local object, property, key, from, delay = table.unpack(job, 1, 5)
		local share = math.clamp((passed - delay) / 0.45, 0, 1)
		if share < 1 then active = true end
		if share > 0 and not job.done then
			job.done = share == 1
			local entry = Bound[object]
			if entry and entry[property] == key then object[property] = from:Lerp(Theme[key], 1 - (1 - share) ^ 3) end
		end
	end
	if not active then wave = nil end
end

local function tween(object, time, goal)
	TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play()
end

local function recolor(object, property, key, instant)
	bind(object, property, key)
	if instant then object[property] = Theme[key] else tween(object, 0.18, { [property] = Theme[key] }) end
end

local FONT = "rbxassetid://12187365364"
local Medium = Font.new(FONT, Enum.FontWeight.Medium)
local SemiBold = Font.new(FONT, Enum.FontWeight.SemiBold)
local Bold = Font.new(FONT, Enum.FontWeight.Bold)

local Shapes = {}
local ShapeNames = { "Rounded", "Square" }
local shape = "Rounded"
local onShape = {}

local function setShape(name)
	if not table.find(ShapeNames, name) or name == shape then return end
	shape = name
	local join = name == "Square" and Enum.LineJoinMode.Miter or Enum.LineJoinMode.Round
	for corner, radius in Shapes do
		corner.CornerRadius = UDim.new(0, name == "Square" and 0 or radius)
		if corner.Parent then
			for _, line in corner.Parent:GetChildren() do
				if line:IsA("UIStroke") then line.LineJoinMode = join end
			end
		end
	end
	for _, handler in onShape do handler(name) end
end

local function make(class, parent, properties)
	local object = Instance.new(class)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
		if class ~= "Frame" and class ~= "ScrollingFrame" then object.BackgroundTransparency = 1 end
		if object:IsA("GuiButton") then object.AutoButtonColor = false end
		if class == "TextLabel" or class == "TextButton" or class == "TextBox" then
			object.FontFace = Medium
			object.TextSize = 13
			object.Text = ""
			bind(object, "TextColor3", "Text")
			object.TextColor3 = Theme.Text
		elseif class == "ScrollingFrame" then
			object.BackgroundTransparency = 1
			object.ScrollBarThickness = 2
			object.ScrollingDirection = Enum.ScrollingDirection.Y
			object.CanvasSize = UDim2.new()
			bind(object, "ScrollBarImageColor3", "SubText")
			object.ScrollBarImageColor3 = Theme.SubText
			object.ScrollBarImageTransparency = 0.4
		end
	end
	for property, value in properties or {} do
		if type(value) == "string" and string.sub(value, 1, 1) == "@" and Theme[string.sub(value, 2)] then
			bind(object, property, string.sub(value, 2))
			value = Theme[string.sub(value, 2)]
		end
		object[property] = value
	end
	if class == "UIStroke" and shape == "Square" then object.LineJoinMode = Enum.LineJoinMode.Miter end
	object.Parent = parent
	return object
end

local function release(object)
	if not object then return end
	for _, child in object:GetDescendants() do Bound[child], Shapes[child] = nil, nil end
	Bound[object] = nil
	object:Destroy()
end

local function corner(object, radius)
	local new = make("UICorner", object, { CornerRadius = UDim.new(0, shape == "Square" and 0 or radius) })
	Shapes[new] = radius
	return new
end
local function stroke(object, transparency)
	return make("UIStroke", object, {
		Color = "@Outline", Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end
local function pad(object, x, y)
	return make("UIPadding", object, {
		PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y),
	})
end
local function list(object, gap, horizontal)
	return make("UIListLayout", object, {
		Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
	})
end

local function connect(signal, handler)
	local connection = signal:Connect(handler)
	table.insert(Library.signals, connection)
	return connection
end
local function disconnect(connection)
	connection:Disconnect()
	local index = table.find(Library.signals, connection)
	if index then table.remove(Library.signals, index) end
end

local function fire(callback, ...)
	if type(callback) == "function" then task.spawn(callback, ...) end
end

local function ask(callback, ...)
	local ok, result = pcall(callback, ...)
	if not ok then
		warn("[Noir UI] " .. tostring(result))
		return nil, false
	end
	return result, true
end

local function methods(object, definitions)
	for name, handler in definitions do
		object[name] = function(...)
			if rawequal((...), object) then return handler(select(2, ...)) end
			return handler(...)
		end
	end
	return object
end

local Icons = {}
Library.Icons = Icons
for name, id in string.gmatch([[
accessibility=10709751939 activity=10709752035 air-vent=10709752131 airplay=10709752254 alarm-check=10709752405 alarm-clock-off=10709752508
alarm-clock=10709752630 alarm-minus=10709752732 alarm-plus=10709752825 album=10709752906 alert-circle=10709752996 alert-octagon=10709753064
alert-triangle=10709753149 align-center-horizontal=10709753272 align-center-vertical=10709753421 align-center=10709753570 align-end-horizontal=10709753692 align-end-vertical=10709753808
align-horizontal-distribute-center=10747779791 align-horizontal-distribute-end=10747784534 align-horizontal-distribute-start=10709754118 align-horizontal-justify-center=10709754204 align-horizontal-justify-end=10709754317 align-horizontal-justify-start=10709754436
align-horizontal-space-around=10709754590 align-horizontal-space-between=10709754749 align-justify=10709759610 align-left=10709759764 align-right=10709759895 align-start-horizontal=10709760051
align-start-vertical=10709760244 align-vertical-distribute-center=10709760351 align-vertical-distribute-end=10709760434 align-vertical-distribute-start=10709760612 align-vertical-justify-center=10709760814 align-vertical-justify-end=10709761003
align-vertical-justify-start=10709761176 align-vertical-space-around=10709761324 align-vertical-space-between=10709761434 anchor=10709761530 angry=10709761629 annoyed=10709761722
aperture=10709761813 apple=10709761889 archive-restore=10709762058 archive=10709762233 armchair=10709762327 arrow-big-down=10747796644
arrow-big-left=10709762574 arrow-big-right=10709762727 arrow-big-up=10709762879 arrow-down-circle=10709763034 arrow-down-left=10709767656 arrow-down-right=10709767750
arrow-down=10709767827 arrow-left-circle=10709767936 arrow-left-right=10709768019 arrow-left=10709768114 arrow-right-circle=10709768226 arrow-right=10709768347
arrow-up-circle=10709768432 arrow-up-down=10709768538 arrow-up-left=10709768661 arrow-up-right=10709768787 arrow-up=10709768939 asterisk=10709769095
at-sign=10709769286 award=10709769406 axe=10709769508 axis-3d=10709769598 baby=10709769732 backpack=10709769841
baggage-claim=10709769935 banana=10709770005 banknote=10709770178 bar-chart-2=10709770317 bar-chart-3=10709770431 bar-chart-4=10709770560
bar-chart-horizontal=10709773669 bar-chart=10709773755 barcode=10747360675 baseline=10709773863 bath=10709773963 battery-charging=10709774068
battery-full=10709774206 battery-low=10709774370 battery-medium=10709774513 battery=10709774640 beaker=10709774756 bed-double=10709774864
bed-single=10709774968 bed=10709775036 beer=10709775167 bell-minus=10709775241 bell-off=10709775320 bell-plus=10709775448
bell-ring=10709775560 bell=10709775704 bike=10709775894 binary=10709776050 bitcoin=10709776126 bluetooth-connected=10709776240
bluetooth-off=10709776344 bluetooth-searching=10709776501 bluetooth=10709776655 bold=10747813908 bomb=10709781460 bone=10709781605
book-open=10709781717 book=10709781824 bookmark-minus=10709781919 bookmark-plus=10709782044 bookmark=10709782154 bot=10709782230
box-select=10709782342 box=10709782497 boxes=10709782582 briefcase=10709782662 brush=10709782758 bug=10709782845
building-2=10709782939 building=10709783051 bus=10709783137 cake=10709783217 calculator=10709783311 calendar-check-2=10709783392
calendar-check=10709783474 calendar-clock=10709783577 calendar-days=10709783673 calendar-heart=10709783835 calendar-minus=10709783959 calendar-off=10709788784
calendar-plus=10709788937 calendar-range=10709789053 calendar-search=10709789200 calendar-x-2=10709789329 calendar-x=10709789407 calendar=10709789505
camera-off=10747822677 camera=10709789686 car=10709789810 carrot=10709789960 cast=10709790097 charge=10709790202
check-circle-2=10709790298 check-circle=10709790387 check-square=10709790537 check=10709790644 chef-hat=10709790757 cherry=10709790875
chevron-down=10709790948 chevron-first=10709791015 chevron-last=10709791130 chevron-left=10709791281 chevron-right=10709791437 chevron-up=10709791523
chevrons-down-up=10709791632 chevrons-down=10709796864 chevrons-left-right=10709797006 chevrons-left=10709797151 chevrons-right-left=10709797274 chevrons-right=10709797382
chevrons-up-down=10709797508 chevrons-up=10709797622 chrome=10709797725 circle-dot=10709797837 circle-ellipsis=10709797985 circle-slashed=10709798100
circle=10709798174 citrus=10709798276 clapperboard=10709798350 clipboard-check=10709798443 clipboard-copy=10709798574 clipboard-edit=10709798682
clipboard-list=10709798792 clipboard-signature=10709798890 clipboard-type=10709798999 clipboard-x=10709799124 clipboard=10709799288 clock-10=10709799718
clock-11=10709799818 clock-12=10709799962 clock-1=10709799535 clock-2=10709803876 clock-3=10709803989 clock-4=10709804164
clock-5=10709804291 clock-6=10709804435 clock-7=10709804599 clock-8=10709804784 clock-9=10709804996 clock=10709805144
cloud-cog=10709805262 cloud-drizzle=10709805371 cloud-fog=10709805477 cloud-hail=10709805596 cloud-lightning=10709805727 cloud-moon-rain=10709805838
cloud-moon=10709805942 cloud-off=10709806060 cloud-rain-wind=10709806166 cloud-rain=10709806277 cloud-snow=10709806374 cloud-sun-rain=10709806475
cloud-sun=10709806631 cloud=10709806740 cloudy=10709806859 clover=10709806995 code-2=10709807111 code=10709810463
codepen=10709810534 codesandbox=10709810676 coffee=10709810814 cog=10709810948 coins=10709811110 columns=10709811261
command=10709811365 compass=10709811445 component=10709811595 concierge-bell=10709811706 connection=10747361219 contact=10709811834
contrast=10709811939 cookie=10709812067 copy=10709812159 copyleft=10709812251 copyright=10709812311 corner-down-left=10709812396
corner-down-right=10709812485 corner-left-down=10709812632 corner-left-up=10709812784 corner-right-down=10709812939 corner-right-up=10709813094 corner-up-left=10709813185
corner-up-right=10709813281 cpu=10709813383 croissant=10709818125 crop=10709818245 cross=10709818399 crosshair=10709818534
crown=10709818626 cup-soda=10709818763 curly-braces=10709818847 currency=10709818931 database=10709818996 delete=10709819059
diamond=10709819149 dice-1=10709819266 dice-2=10709819361 dice-3=10709819508 dice-4=10709819670 dice-5=10709819801
dice-6=10709819896 dices=10723343321 diff=10723343416 disc=10723343537 divide-circle=10723343636 divide-square=10723343737
divide=10723343805 dollar-sign=10723343958 download-cloud=10723344088 download=10723344270 droplet=10723344432 droplets=10734883356
drumstick=10723344737 edit-2=10723344885 edit-3=10723345088 edit=10734883598 egg-fried=10723345347 egg=10723345518
electricity-off=10723345643 electricity=10723345749 equal-not=10723345866 equal=10723345990 eraser=10723346158 euro=10723346372
expand=10723346553 external-link=10723346684 eye-off=10723346871 eye=10723346959 factory=10723347051 fan=10723354359
fast-forward=10723354521 feather=10723354671 figma=10723354801 file-archive=10723354921 file-audio-2=10723355026 file-audio=10723355148
file-axis-3d=10723355272 file-badge-2=10723355451 file-badge=10723355622 file-bar-chart-2=10723355746 file-bar-chart=10723355887 file-box=10723355989
file-check-2=10723356100 file-check=10723356210 file-clock=10723356329 file-code=10723356507 file-cog-2=10723356676 file-cog=10723356830
file-diff=10723357039 file-digit=10723357151 file-down=10723357322 file-edit=10723357495 file-heart=10723357637 file-image=10723357790
file-input=10723357933 file-json-2=10723364361 file-json=10723364435 file-key-2=10723364515 file-key=10723364605 file-line-chart=10723364725
file-lock-2=10723364861 file-lock=10723364957 file-minus-2=10723365086 file-minus=10723365254 file-output=10723365457 file-pie-chart=10723365598
file-plus-2=10723365766 file-plus=10723365877 file-question=10723365987 file-scan=10723366167 file-search-2=10723366340 file-search=10723366550
file-signature=10723366741 file-spreadsheet=10723366962 file-symlink=10723367098 file-terminal=10723367244 file-text=10723367380 file-type-2=10723367509
file-type=10723367606 file-up=10723367734 file-video-2=10723367834 file-video=10723373884 file-volume-2=10723374030 file-volume=10723374172
file-warning=10723374276 file-x-2=10723374378 file-x=10723374544 file=10723374641 files=10723374759 film=10723374981
filter=10723375128 fingerprint=10723375250 flag-off=10723375443 flag-triangle-left=10723375608 flag-triangle-right=10723375727 flag=10723375890
flame=10723376114 flashlight-off=10723376365 flashlight=10723376471 flask-conical=10734883986 flask-round=10723376614 flip-horizontal-2=10723376745
flip-horizontal=10723376884 flip-vertical-2=10723377026 flip-vertical=10723377138 flower-2=10723377305 flower=10747830374 focus=10723377537
folder-archive=10723384478 folder-check=10723384605 folder-clock=10723384731 folder-closed=10723384893 folder-cog-2=10723385036 folder-cog=10723385213
folder-down=10723385338 folder-edit=10723385445 folder-heart=10723385545 folder-input=10723385721 folder-key=10723385848 folder-lock=10723386005
folder-minus=10723386127 folder-open=10723386277 folder-output=10723386386 folder-plus=10723386531 folder-search-2=10723386674 folder-search=10723386787
folder-symlink=10723386930 folder-tree=10723387085 folder-up=10723387265 folder-x=10723387448 folder=10723387563 folders=10723387721
form-input=10723387841 forward=10723388016 frame=10723394389 framer=10723394565 frown=10723394681 fuel=10723394846
function-square=10723395041 gamepad-2=10723395215 gamepad=10723395457 gauge=10723395708 gavel=10723395896 gem=10723396000
ghost=10723396107 gift-card=10723396225 gift=10723396402 git-branch-plus=10723396542 git-branch=10723396676 git-commit=10723396812
git-compare=10723396954 git-fork=10723397049 git-merge=10723397165 git-pull-request-closed=10723397268 git-pull-request-draft=10734884302 git-pull-request=10723397431
glass-2=10723397529 glass-water=10723397678 glass=10723397788 glasses=10723397895 globe-2=10723398002 globe=10723404337
grab=10723404472 graduation-cap=10723404691 grape=10723404822 grid=10723404936 grip-horizontal=10723405089 grip-vertical=10723405236
hammer=10723405360 hand-metal=10723405508 hand=10723405649 hard-drive=10723405749 hard-hat=10723405859 hash=10723405975
haze=10723406078 headphones=10723406165 heart-crack=10723406299 heart-handshake=10723406480 heart-off=10723406662 heart-pulse=10723406795
heart=10723406885 help-circle=10723406988 hexagon=10723407092 highlighter=10723407192 history=10723407335 home=10723407389
hourglass=10723407498 ice-cream=10723414308 image-minus=10723414487 image-off=10723414677 image-plus=10723414827 image=10723415040
import=10723415205 inbox=10723415335 indent=10723415494 indian-rupee=10723415642 infinity=10723415766 info=10723415903
inspect=10723416057 italic=10723416195 japanese-yen=10723416363 joystick=10723416527 key=10723416652 keyboard=10723416765
lamp-ceiling=10723416922 lamp-desk=10723417016 lamp-floor=10723417131 lamp-wall-down=10723417240 lamp-wall-up=10723417356 lamp=10723417513
landmark=10723417608 languages=10723417703 laptop-2=10723417797 laptop=10723423881 lasso-select=10723424058 lasso=10723424235
laugh=10723424372 layers=10723424505 layout-dashboard=10723424646 layout-grid=10723424838 layout-list=10723424963 layout-template=10723425187
layout=10723425376 leaf=10723425539 library=10723425615 life-buoy=10723425685 lightbulb-off=10723425762 lightbulb=10723425852
line-chart=10723426393 link-2-off=10723426513 link-2=10723426595 link=10723426722 list-checks=10734884548 list-end=10723426886
list-minus=10723426986 list-music=10723427081 list-ordered=10723427199 list-plus=10723427334 list-start=10723427494 list-video=10723427619
list-x=10723433655 list=10723433811 loader-2=10723433935 loader=10723434070 locate-fixed=10723434236 locate-off=10723434379
locate=10723434557 lock=10723434711 log-in=10723434830 log-out=10723434906 luggage=10723434993 magnet=10723435069
mail-check=10723435182 mail-minus=10723435261 mail-open=10723435342 mail-plus=10723435443 mail-question=10723435515 mail-search=10734884739
mail-warning=10734885015 mail-x=10734885247 mail=10734885430 mails=10734885614 map-pin-off=10734885803 map-pin=10734886004
map=10734886202 maximize-2=10734886496 maximize=10734886735 medal=10734887072 megaphone-off=10734887311 megaphone=10734887454
meh=10734887603 menu=10734887784 message-circle=10734888000 message-square=10734888228 mic-2=10734888430 mic-off=10734888646
mic=10734888864 microscope=10734889106 microwave=10734895076 milestone=10734895310 minimize-2=10734895530 minimize=10734895698
minus-circle=10734895856 minus-square=10734896029 minus=10734896206 monitor-off=10734896360 monitor-speaker=10734896512 monitor=10734896881
moon=10734897102 more-horizontal=10734897250 more-vertical=10734897387 mountain-snow=10734897665 mountain=10734897956 mouse-pointer-2=10734898194
mouse-pointer-click=10734898355 mouse-pointer=10734898476 mouse=10734898592 move-3d=10734898756 move-diagonal-2=10734898934 move-diagonal=10734899164
move-horizontal=10734899414 move-vertical=10734899821 move=10734900011 music-2=10734900215 music-3=10734905665 music-4=10734905823
music=10734905958 navigation-2-off=10734906144 navigation-2=10734906332 navigation-off=10734906580 navigation=10734906744 network=10734906975
newspaper=10734907168 octagon=10734907361 option=10734907649 outdent=10734907933 package-2=10734908151 package-check=10734908384
package-minus=10734908626 package-open=10734908793 package-plus=10734909016 package-search=10734909196 package-x=10734909375 package=10734909540
paint-bucket=10734909847 paintbrush-2=10734910030 paintbrush=10734910187 palette=10734910430 palmtree=10734910680 paperclip=10734910927
party-popper=10734918735 pause-circle=10735024209 pause-octagon=10734919143 pause=10734919336 pen-tool=10734919503 pencil=10734919691
percent=10734919919 person-standing=10734920149 phone-call=10734920305 phone-forwarded=10734920508 phone-incoming=10734920694 phone-missed=10734920845
phone-off=10734921077 phone-outgoing=10734921288 phone=10734921524 pie-chart=10734921727 piggy-bank=10734921935 pin-off=10734922180
pin=10734922324 pipette=10734922497 pizza=10734922774 plane=10734922971 play-circle=10734923214 play=10734923549
plus-circle=10734923868 plus-square=10734924219 plus=10734924532 podcast=10734929553 pointer=10734929723 pound-sterling=10734929981
power-off=10734930257 power=10734930466 printer=10734930632 puzzle=10734930886 quote=10734931234 radio-receiver=10734931402
radio=10734931596 rectangle-horizontal=10734931777 rectangle-vertical=10734932081 recycle=10734932295 redo-2=10734932586 redo=10734932822
refresh-ccw=10734933056 refresh-cw=10734933222 refrigerator=10734933465 regex=10734933655 repeat-1=10734933826 repeat=10734933966
reply-all=10734934132 reply=10734934252 rewind=10734934347 rocket=10734934585 rocking-chair=10734939942 rotate-3d=10734940107
rotate-ccw=10734940376 rotate-cw=10734940654 rss=10734940825 ruler=10734941018 russian-ruble=10734941199 sailboat=10734941354
save=10734941499 scale-3d=10734941739 scale=10734941912 scaling=10734942072 scan-face=10734942198 scan-line=10734942351
scan=10734942565 scissors=10734942778 screen-share-off=10734942967 screen-share=10734943193 scroll=10734943448 search=10734943674
send=10734943902 separator-horizontal=10734944115 separator-vertical=10734944326 server-cog=10734944444 server-crash=10734944554 server-off=10734944668
server=10734949856 settings-2=10734950020 settings=10734950309 share-2=10734950553 share=10734950813 sheet=10734951038
shield-alert=10734951173 shield-check=10734951367 shield-close=10734951535 shield-off=10734951684 shield=10734951847 shirt=10734952036
shopping-bag=10734952273 shopping-cart=10734952479 shovel=10734952773 shower-head=10734952942 shrink=10734953073 shrub=10734953241
shuffle=10734953451 sidebar-close=10734953715 sidebar-open=10734954000 sidebar=10734954301 sigma=10734954538 signal-high=10734954807
signal-low=10734955080 signal-medium=10734955336 signal-zero=10734960878 signal=10734961133 siren=10734961284 skip-back=10734961526
skip-forward=10734961809 skull=10734962068 slack=10734962339 slash=10734962600 slice=10734963024 sliders-horizontal=10734963191
sliders=10734963400 smartphone-charging=10734963671 smartphone=10734963940 smile-plus=10734964188 smile=10734964441 snowflake=10734964600
sofa=10734964852 sort-asc=10734965115 sort-desc=10734965287 speaker=10734965419 sprout=10734965572 square=10734965702
star-half=10734965897 star-off=10734966097 star=10734966248 stethoscope=10734966384 sticker=10734972234 sticky-note=10734972463
stop-circle=10734972621 stretch-horizontal=10734972862 stretch-vertical=10734973130 strikethrough=10734973290 subscript=10734973457 sun-dim=10734973645
sun-medium=10734973778 sun-moon=10734973999 sun-snow=10734974130 sun=10734974297 sunrise=10734974522 sunset=10734974689
superscript=10734974850 swiss-franc=10734975024 switch-camera=10734975214 sword=10734975486 swords=10734975692 syringe=10734975932
table-2=10734976097 table=10734976230 tablet=10734976394 tag=10734976528 tags=10734976739 target=10734977012
tent=10734981750 terminal-square=10734981995 terminal=10734982144 text-cursor-input=10734982297 text-cursor=10734982395 thermometer-snowflake=10734982571
thermometer-sun=10734982771 thermometer=10734983134 thumbs-down=10734983359 thumbs-up=10734983629 ticket=10734983868 timer-off=10734984138
timer-reset=10734984355 timer=10734984606 toggle-left=10734984834 toggle-right=10734985040 tornado=10734985247 toy-brick=10747361919
train=10747362105 trash-2=10747362241 trash=10747362393 tree-deciduous=10747362534 tree-pine=10747362748 trees=10747363016
trending-down=10747363205 trending-up=10747363465 triangle=10747363621 trophy=10747363809 truck=10747364031 tv-2=10747364302
tv=10747364593 type=10747364761 umbrella=10747364971 underline=10747365191 undo-2=10747365359 undo=10747365484
unlink-2=10747397871 unlink=10747365771 unlock=10747366027 upload-cloud=10747366266 upload=10747366434 usb=10747366606
user-check=10747371901 user-cog=10747372167 user-minus=10747372346 user-plus=10747372702 user-x=10747372992 user=10747373176
users=10747373426 utensils-crossed=10747373629 utensils=10747373821 venetian-mask=10747374003 verified=10747374131 vibrate-off=10747374269
vibrate=10747374489 video-off=10747374721 video=10747374938 view=10747375132 voicemail=10747375281 volume-1=10747375450
volume-2=10747375679 volume-x=10747375880 volume=10747376008 wallet=10747376205 wand-2=10747376349 wand=10747376565
watch=10747376722 waves=10747376931 webcam=10747381992 wifi-off=10747382268 wifi=10747382504 wind=10747382750
wrap-text=10747383065 wrench=10747383470 x-circle=10747383819 x-octagon=10747384037 x-square=10747384217 x=10747384394
zoom-in=10747384552 zoom-out=10747384679
]], "([%w%-]+)=(%d+)") do Icons[name] = "rbxassetid://" .. id end

local Glyphs = {}
for _, asset in Icons do Glyphs[asset] = true end

local function avatar(userId) return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId) end

local Assets = {}
local function assetImage(id)
	local source = "rbxassetid://" .. id
	if Assets[source] == nil and not Glyphs[source] then
		Assets[source] = false
		task.spawn(function()
			local real = source
			local ok, info = pcall(function() return service("MarketplaceService"):GetProductInfo(tonumber(id)) end)
			if ok and info and info.AssetTypeId == 13 then
				local found, texture = pcall(function() return game:GetObjects(source)[1].Texture end)
				real = found and texture ~= "" and texture or string.format("rbxthumb://type=Asset&id=%s&w=420&h=420", id)
			end
			Assets[source] = real
			if real == source or not gui then return end
			for _, label in gui:GetDescendants() do
				if label:IsA("ImageLabel") and label.Image == source then label.Image = real end
			end
		end)
	end
	return Assets[source] or source
end

local function image(value)
	if value == nil or value == "" then return "" end
	if type(value) == "number" or tonumber(value) then return assetImage(string.format("%d", tonumber(value))) end
	value = tostring(value)
	local id = string.match(value, "^rbxassetid://(%d+)$")
	if id then return assetImage(id) end
	if value == "me" then return avatar(LP.UserId) end
	local place = string.match(value, "^game:?(%d*)$")
	if place then return string.format("rbxthumb://type=GameThumbnail&id=%s&w=768&h=432", place ~= "" and place or string.format("%d", game.PlaceId)) end
	if string.find(value, "://", 1, true) then return value end
	local name = string.gsub(string.gsub(string.lower(value), "[%s_]+", "-"), "^lucide%-", "")
	if not Icons[name] then warn("[Noir UI] There is no Lucide icon named \"" .. value .. "\"") end
	return Icons[name] or ""
end

local function icon(parent, value, size, properties)
	local label = make("ImageLabel", parent, {
		Size = UDim2.fromOffset(size, size), Image = image(value), ScaleType = Enum.ScaleType.Fit, ImageColor3 = "@Text",
	})
	for property, setting in properties or {} do
		if type(setting) == "string" and Theme[string.sub(setting, 2)] then
			recolor(label, property, string.sub(setting, 2), true)
		else
			label[property] = setting
		end
	end
	return label
end

local function fillTile(frame, value)
	release(frame:FindFirstChild("Picture"))
	local source, side = image(value), frame.Size.X.Offset
	local glyph = Glyphs[source]
	local label = icon(frame, value, glyph and math.floor(side * 0.54) or side, {
		Name = "Picture", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	})
	if not glyph then
		label.ScaleType = Enum.ScaleType.Crop
		recolor(label, "ImageColor3", "Text", true)
		Bound[label] = nil
		label.ImageColor3 = Color3.new(1, 1, 1)
		corner(label, Shapes[frame:FindFirstChildOfClass("UICorner")])
	end
	return label
end
local function tile(parent, value, side, properties, radius)
	local frame = make("Frame", parent, { Size = UDim2.fromOffset(side, side), BackgroundColor3 = "@Control", BackgroundTransparency = 0.35 })
	corner(frame, radius or math.floor(side * 0.29))
	stroke(frame, 0.5)
	for property, setting in properties or {} do frame[property] = setting end
	fillTile(frame, value)
	return frame
end

local function toHex(color) return string.upper(color:ToHex()) end
local function fromHex(text)
	text = string.gsub(tostring(text), "[#%s]", "")
	if not string.match(text, "^%x+$") or (#text ~= 6 and #text ~= 3) then return nil end
	return hex(text)
end

local function textOf(item)
	local kind = typeof(item)
	if kind == "Instance" or kind == "EnumItem" then return item.Name end
	if kind == "table" then return tostring(item.Name or item.UserName or item.DisplayName or item) end
	return tostring(item)
end

local function equal(a, b)
	if rawequal(a, b) or a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
	for index, value in a do
		if b[index] ~= value then return false end
	end
	return true
end

local function trimNumber(value, decimals)
	local text = string.format("%." .. math.clamp(decimals or 0, 0, 12) .. "f", value)
	if string.find(text, ".", 1, true) then text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "") end
	return text == "-0" and "0" or text
end
local function round(value, decimals)
	local power = 10 ^ (decimals or 0)
	return math.floor(value * power + 0.5) / power
end
local function decimalsOf(options) return options.Decimals or options.Precision or options.Precise end
local function baseOf(options) return options.Hex and 16 or options.Binary and 2 or options.Base or 10 end

local function numberToText(value, options)
	local base = baseOf(options)
	if base == 10 then return trimNumber(value, decimalsOf(options) or 6) end
	local digits, left, text = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ", math.floor(math.abs(value) + 0.5), ""
	repeat
		local digit = left % base
		text = string.sub(digits, digit + 1, digit + 1) .. text
		left = math.floor(left / base)
	until left == 0
	return (value < 0 and "-" or "") .. text
end

local function textToNumber(text, options)
	if options.PreFormat then text = ask(options.PreFormat, text) end
	local value = text
	if type(text) == "string" then
		local base = baseOf(options)
		text = string.gsub(text, "%s", "")
		if base == 16 then text = string.gsub(string.gsub(text, "^#", ""), "^0[xX]", "") end
		if base == 2 then text = string.gsub(text, "^0[bB]", "") end
		if base == 10 then text = string.gsub(text, ",", ".") end
		value = base == 10 and tonumber(text) or base ~= 10 and tonumber(text, base) or nil
	end
	if type(value) ~= "number" or value ~= value then return nil end
	return value
end

local function encode(value)
	local kind = typeof(value)
	if kind == "nil" then return { t = "nil" } end
	if kind == "Color3" then return { t = "Color3", v = toHex(value) } end
	if kind == "EnumItem" then return { t = "Enum", v = tostring(value.EnumType), n = value.Name } end
	if kind == "Instance" then return { t = "Item", v = value.Name } end
	if kind == "number" and (value ~= value or math.abs(value) == math.huge) then return { t = "nil" } end
	if kind == "table" then
		local items = {}
		for index, item in value do items[index] = type(item) == "table" and { t = "Item", v = textOf(item) } or encode(item) end
		return { t = "List", v = items }
	end
	if kind == "string" or kind == "number" or kind == "boolean" then return value end
	return { t = "Item", v = tostring(value) }
end

local function decode(value, element)
	if type(value) ~= "table" then return value end
	if value.t == "Color3" then return fromHex(value.v) end
	if value.t == "Enum" then
		local ok, item = pcall(function() return (Enum :: any)[value.v][value.n] end)
		return ok and item or nil
	end
	if value.t == "Item" then return element and element._find and element._find(value.v) or nil end
	if value.t == "List" then
		local items = {}
		for _, item in value.v do
			local decoded = decode(item, element)
			if decoded ~= nil then table.insert(items, decoded) end
		end
		return items
	end
	return nil
end

local isTouch = Enum.UserInputType.Touch
local isClick = Enum.UserInputType.MouseButton1

local function pressed(input) return input.UserInputType == isClick or input.UserInputType == isTouch end
local function inside(position, object, margin)
	margin = margin or 0
	local corner1, size = object.AbsolutePosition, object.AbsoluteSize
	return position.X >= corner1.X - margin and position.X <= corner1.X + size.X + margin
		and position.Y >= corner1.Y - margin and position.Y <= corner1.Y + size.Y + margin
end

local function draggable(target, onMove, onStop, sliding)
	local busy = false
	target.InputBegan:Connect(function(input)

		if busy or not pressed(input) or input.UserInputState ~= Enum.UserInputState.Begin then return end
		busy = true
		local touch = input.UserInputType == isTouch
		local start, moved, active = input.Position, false, not (touch and sliding)
		local scroller = sliding and target:FindFirstAncestorOfClass("ScrollingFrame")
		local changing, ending

		local function finish()
			busy = false
			disconnect(changing)
			disconnect(ending)
			if scroller then scroller.ScrollingEnabled = true end
			if onStop then onStop(moved) end
		end
		local function begin()
			active = true
			if scroller then scroller.ScrollingEnabled = false end
		end

		if active then
			begin()
			onMove(start, start)
		end
		changing = connect(UIS.InputChanged, function(change)
			if touch and change ~= input then return end
			if not touch and change.UserInputType ~= Enum.UserInputType.MouseMovement then return end
			local delta = change.Position - start
			if not active then
				if math.abs(delta.Y) > 8 and math.abs(delta.Y) > math.abs(delta.X) then return finish() end
				if math.abs(delta.X) < 6 then return end
				begin()
			end
			if delta.Magnitude > 5 then moved = true end
			onMove(change.Position, start)
		end)
		ending = connect(UIS.InputEnded, function(change)
			if change ~= input and (touch or change.UserInputType ~= isClick) then return end
			if not active then onMove(change.Position, start) end
			finish()
		end)
	end)
end

local Ciphers = {}
local nameHidden = true
local onNameHidden = {}

local NOISE = string.split("* / ] [ - 0 # + = < > % & $ | { } ~ ^ ? ! : ; 1 7 x _ @", " ")
local function noise() return NOISE[math.random(#NOISE)] end
local function escape(text)
	return (string.gsub(text, "[&<>\"']", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }))
end

local HIDDEN_LENGTH = 11

local function paintCipher(entry)
	local letters = #entry.name
	local open = math.floor(entry.open)
	local length = math.floor(HIDDEN_LENGTH + (letters - HIDDEN_LENGTH) * entry.open / math.max(1, letters) + 0.5)
	local light = os.clock() * 11 % (HIDDEN_LENGTH + 9) - 4
	local parts = { escape(entry.before) }
	for index = 1, math.max(length, open) do
		if index <= open then
			table.insert(parts, escape(entry.name[index]))
		else
			if not entry.noise[index] or math.random() < 0.28 then entry.noise[index] = noise() end
			local dim = math.clamp(math.abs(index - light) * 0.16, 0, 0.58)
			table.insert(parts, string.format('<font transparency="%.2f">%s</font>', dim, escape(entry.noise[index])))
		end
	end
	table.insert(parts, escape(entry.after))
	entry.label.Text = table.concat(parts)
end

local function setText(label, text)
	text = tostring(text == nil and "" or text)
	for index = #Ciphers, 1, -1 do
		if Ciphers[index].label == label then table.remove(Ciphers, index) end
	end
	local from, to = string.find(text, "{name}", 1, true)
	if not from then
		label.Text = text
		return
	end
	local letters = {}
	for _, code in utf8.codes(LP.DisplayName) do table.insert(letters, utf8.char(code)) end
	local entry = {
		label = label, before = string.sub(text, 1, from - 1), after = string.sub(text, to + 1), name = letters, noise = {},
		open = nameHidden and 0 or #letters,
	}
	label.RichText = true
	paintCipher(entry)
	table.insert(Ciphers, entry)
end

local function hideName(state)
	if nameHidden == state then return end
	nameHidden = state
	for _, handler in onNameHidden do handler(state) end
end

do
	local last = 0
	connect(RunService.Heartbeat, function()
		if os.clock() - last < 0.06 then return end
		last = os.clock()
		for _, entry in Ciphers do
			local goal = nameHidden and 0 or #entry.name
			if entry.open ~= goal then

				entry.open = goal > entry.open and math.min(goal, entry.open + 0.6) or math.max(goal, entry.open - 0.8)
				paintCipher(entry)
			elseif nameHidden then
				paintCipher(entry)
			end
		end
	end)
end

connect(RunService.Heartbeat, runWave)

local popup

local function closePopup()
	local old = popup
	if not old then return end
	popup = nil
	for _, connection in old.connections do disconnect(connection) end
	release(old.frame)
	if old.onClose then old.onClose() end
end

local function openPopup(owner, anchor, width, height, onClose)
	local again = popup and popup.owner == owner
	closePopup()
	if again then return nil end

	local scale = owner.window.scale
	local frame = make("Frame", gui, {
		Name = "Popup", Size = UDim2.fromOffset(width, height), BackgroundColor3 = "@Card", ZIndex = 50, Active = true,
	})
	corner(frame, 11)
	stroke(frame)
	local scaler = make("UIScale", frame, { Scale = scale })

	local this = { owner = owner, frame = frame, anchor = anchor, connections = {}, onClose = onClose, height = height }
	function this.place()
		local base, area = gui.AbsolutePosition, gui.AbsoluteSize
		local from, size = anchor.AbsolutePosition - base, anchor.AbsoluteSize
		local w, h = width * scale, this.height * scale
		local x = math.clamp(from.X + size.X - w, 8, math.max(8, area.X - w - 8))
		local y = from.Y + size.Y + 6
		if y + h > area.Y - 8 then y = from.Y - h - 6 end
		if y < 8 then y = math.max(8, area.Y - h - 8) end
		frame.Position = UDim2.fromOffset(x, y)
	end
	function this.resize(newHeight)
		this.height = newHeight
		frame.Size = UDim2.fromOffset(width, newHeight)
		this.place()
	end
	this.place()

	table.insert(this.connections, connect(anchor:GetPropertyChangedSignal("AbsolutePosition"), this.place))
	table.insert(this.connections, connect(UIS.InputBegan, function(input)
		if pressed(input) and not inside(input.Position, frame) and not inside(input.Position, anchor) then closePopup() end
	end))
	scaler.Scale = scale * 0.96
	tween(scaler, 0.16, { Scale = scale })
	popup = this
	return this
end

local function inputBox(parent, placeholder, properties)
	local box = make("TextBox", parent, {
		BackgroundTransparency = 0, BackgroundColor3 = "@Inner", PlaceholderText = placeholder or "", PlaceholderColor3 = "@SubText",
		TextSize = 12, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		ClipsDescendants = true,
	})
	corner(box, 7)
	local line = stroke(box)
	pad(box, 9, 0)
	box.Focused:Connect(function() recolor(line, "Color", "Accent") end)
	box.FocusLost:Connect(function() recolor(line, "Color", "Outline") end)
	for property, value in properties or {} do box[property] = value end
	return box
end

local function openList(owner, anchor, config)
	local touch = UIS.TouchEnabled and not UIS.MouseEnabled
	local rowHeight = touch and 36 or 30
	local items = config.items()
	local top = config.search and 44 or 6
	local function heightFor(count) return top + math.clamp(count, 1, 7) * rowHeight + 6 end

	local this = openPopup(owner, anchor, config.width or 210, heightFor(#items))
	if not this then return nil end
	local scale = owner.window.scale

	local scroll = make("ScrollingFrame", this.frame, {
		Position = UDim2.fromOffset(6, top), Size = UDim2.new(1, -12, 1, -top - 6), CanvasSize = UDim2.fromOffset(0, #items * rowHeight),
	})
	local empty = make("TextLabel", this.frame, {
		Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 0, rowHeight), Text = "Nothing here", TextSize = 12,
		TextColor3 = "@SubText", Visible = #items == 0,
	})

	local shown, rows = items, {}
	local function paint()
		local first = math.floor(scroll.CanvasPosition.Y / (rowHeight * scale))
		for index, row in rows do
			local item = shown[first + index]
			row.item = item
			row.button.Visible = item ~= nil
			if item ~= nil then
				local chosen = config.selected and config.selected(item) or false
				row.button.Position = UDim2.fromOffset(0, (first + index - 1) * rowHeight)
				row.label.Text = config.text(item)
				row.hint.Text = config.hint and config.hint(item) or ""
				row.check.Visible = chosen
				if config.image then
					local source = image(config.image(item))
					row.picture.Image = source
					row.picture.ImageColor3 = Glyphs[source] and Theme.Text or Color3.new(1, 1, 1)
				end
				if config.color then
					local color = config.color(item)
					row.dot.Visible = color ~= nil
					if color then row.dot.BackgroundColor3 = color end
				end
				recolor(row.label, "TextColor3", (chosen or not config.selected) and "Text" or "SubText", true)
			end
		end
	end
	for index = 1, 9 do
		local button = make("TextButton", scroll, { Size = UDim2.new(1, -4, 0, rowHeight - 2), BackgroundColor3 = "@Control", Visible = false })
		corner(button, 7)
		local row = { button = button }
		local shift = (config.image and 28 or 0) + (config.color and 15 or 0)
		row.picture = make("ImageLabel", button, {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(20, 20), Visible = config.image ~= nil,
		})
		corner(row.picture, 6)
		if config.color then
			row.dot = make("Frame", button, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, config.image and 36 or 9, 0.5, 0), Size = UDim2.fromOffset(8, 8) })
			corner(row.dot, 4)
		end
		row.label = make("TextLabel", button, {
			Position = UDim2.fromOffset(9 + shift, 0), Size = UDim2.new(1, -34 - shift, config.hint and 0.55 or 1, 0), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = config.hint and Enum.TextYAlignment.Bottom or Enum.TextYAlignment.Center,
		})
		row.hint = make("TextLabel", button, {
			Position = UDim2.new(0, 9 + shift, 0.55, 0), Size = UDim2.new(1, -18 - shift, 0.4, 0), TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = "@SubText", TextTruncate = Enum.TextTruncate.AtEnd,
		})
		row.check = icon(button, "check", 13, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })
		button.MouseEnter:Connect(function() button.BackgroundTransparency = 0.35 end)
		button.MouseLeave:Connect(function() button.BackgroundTransparency = 1 end)
		button.Activated:Connect(function()
			if row.item == nil then return end
			local item = row.item
			if not config.stay then closePopup() end
			config.pick(item)
			if config.stay and popup == this then paint() end
		end)
		rows[index] = row
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(paint)

	if config.search then
		local box = inputBox(this.frame, "Search…", { Position = UDim2.fromOffset(6, 7), Size = UDim2.new(1, -12, 0, 30) })
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local query = config.regex and box.Text or string.lower(box.Text)
			shown = {}
			for _, item in items do
				local text = config.text(item)
				local ok, found = pcall(string.find, config.regex and text or string.lower(text), query, 1, not config.regex)
				if query == "" or (ok and found) then table.insert(shown, item) end
			end
			scroll.CanvasSize = UDim2.fromOffset(0, #shown * rowHeight)
			scroll.CanvasPosition = Vector2.zero
			empty.Visible = #shown == 0
			this.resize(heightFor(#shown))
			paint()
		end)
		if not touch then task.defer(function() if popup == this then box:CaptureFocus() end end) end
	end
	if not config.noKeys then
		table.insert(this.connections, connect(RunService.Heartbeat, function()
			local step = 0
			if UIS:IsKeyDown(config.up or Library.scrollupbutton) then step -= config.rate or 5 end
			if UIS:IsKeyDown(config.down or Library.scrolldownbutton) then step += config.rate or 5 end
			if step ~= 0 then
				local limit = math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y)
				scroll.CanvasPosition = Vector2.new(0, math.clamp(scroll.CanvasPosition.Y + step, 0, limit))
			end
		end))
	end
	paint()
	return this
end

local Binds = {}
local capture

local mouseKeys = { [Enum.UserInputType.MouseButton2] = "M2", [Enum.UserInputType.MouseButton3] = "M3" }
local function keyOf(input)
	if input.KeyCode ~= Enum.KeyCode.Unknown then return input.KeyCode end
	return mouseKeys[input.UserInputType] and input.UserInputType or nil
end
local function asKey(value)
	if typeof(value) == "EnumItem" then return value ~= Enum.KeyCode.Unknown and value or nil end
	if type(value) == "string" then
		local ok, key = pcall(function() return (Enum.KeyCode :: any)[value] end)
		return ok and key or nil
	end
	return nil
end
local function keyText(key, names)
	if not key then return "None" end
	return names and (names[key] or names[key.Name]) or mouseKeys[key] or key.Name
end

connect(UIS.InputBegan, function(input, processed)
	if capture then
		local key = keyOf(input)
		local done = capture
		if pressed(input) or key == Enum.KeyCode.Escape then
			capture = nil
			done(nil, true)
		elseif key then
			capture = nil
			done(key ~= Enum.KeyCode.Backspace and key or nil, false)
		end
		return
	end
	if UIS:GetFocusedTextBox() then return end
	local key = keyOf(input)
	if not key then return end
	for _, entry in Binds do
		if entry.get() == key then entry.began(input, processed) end
	end
end)
connect(UIS.InputEnded, function(input, processed)
	local key = keyOf(input)
	if not key then return end
	for _, entry in Binds do
		if entry.ended and entry.get() == key then entry.ended(input, processed) end
	end
end)

local function keyPill(parent, onKey)
	local pill = make("TextButton", parent, {
		Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = "@Control",
		TextSize = 11, Text = "None", FontFace = SemiBold,
	})
	corner(pill, 6)
	stroke(pill, 0.3)
	pad(pill, 8, 0)
	local label, cancelled = "None", 0
	local function show(text)
		label = text
		pill.Text = text
	end
	pill.Activated:Connect(function()
		if os.clock() - cancelled < 0.3 then return end
		if capture then return end
		pill.Text = "…"
		capture = function(key, stop)
			pill.Text = label
			if stop then cancelled = os.clock() else onKey(key) end
		end
	end)
	return pill, show
end

local Section = {}

local function newRow(section, options, room)
	section.rows += 1
	local row = make("TextButton", section.body, {
		Name = tostring(options.Name or "Row"), Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 1,
		BackgroundColor3 = "@Accent", LayoutOrder = section.rows,
	})
	corner(row, 10)
	row.MouseEnter:Connect(function() tween(row, 0.2, { BackgroundTransparency = 0.965 }) end)
	row.MouseLeave:Connect(function() tween(row, 0.3, { BackgroundTransparency = 1 }) end)
	local rule = make("Frame", row, {
		Size = UDim2.new(1, -24, 0, 1), Position = UDim2.fromOffset(12, 0), BackgroundColor3 = "@Outline", BackgroundTransparency = 0.45,
		Visible = section.rows > 1 and not section.noLine,
	})
	section.noLine = false
	local content = make("Frame", row, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	pad(content, 12, 10)
	list(content, 8)
	local head = make("Frame", content, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	local left = options.Image and 39 or 0
	if options.Image then tile(head, options.Image, 28, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) }) end
	local texts = make("Frame", head, { Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -(room or 0) - left, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	list(texts, 3).VerticalAlignment = Enum.VerticalAlignment.Center
	make("UISizeConstraint", texts, { MinSize = Vector2.new(0, left > 0 and 28 or 20) })

	local function line(text, size, key, order)
		return make("TextLabel", texts, {
			Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, TextSize = size, TextColor3 = "@" .. key,
			TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = order,
		})
	end
	local name = line(tostring(options.Name or ""), 13, "Text", 1)
	name.FontFace = SemiBold
	if options.Description then line(tostring(options.Description), 11, "SubText", 3) end
	return { button = row, content = content, head = head, name = name, line = line, rule = rule }
end

local function rightSide(row, gap)
	local holder = make("Frame", row.head, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
	})
	list(holder, gap or 8, true).HorizontalAlignment = Enum.HorizontalAlignment.Right
	return holder
end

local lookSoon = false
local function lookAgain()
	if lookSoon then return end
	lookSoon = true
	task.defer(function()
		lookSoon = false
		for _, element in Order do
			if element.Options.Show then element.row.Visible = ask(element.Options.Show) == true end
		end
	end)
end

local function newElement(section, kind, options, object, name)
	name = tostring(name or options.Name or kind)
	local id = options.Flag
	if id == nil then
		local base = string.format("%s.%s.%s", section.Tab.Name, section.Name, name)
		id = base
		local copy = 1
		while Elements[id] do
			copy += 1
			id = base .. " #" .. copy
		end
	elseif Elements[id] then
		warn("[Noir UI] The flag \"" .. tostring(id) .. "\" is used twice, only the last element will be saved")
		table.remove(Order, table.find(Order, Elements[id]))
	end
	local element = {
		Options = options, Name = name, Type = kind, Parent = section, Instance = object, Flag = id,
		window = section.window, row = object,
	}
	Elements[id] = element
	table.insert(Order, element)
	methods(element, { SetVisible = function(state) element.row.Visible = state == true end })
	if options.Show then lookAgain() end
	section.window.refreshHeader()
	return element
end

local function giveValue(element, first, clean, paint, changed)
	local options, current = element.Options, nil
	local tables = { Library.Flags, element.window.Flags, element.Parent.Tab.Flags }
	local location, locationFlag = options.Location, options.LocationFlag or element.Flag

	local function store(value)
		current = value
		for _, flags in tables do flags[element.Flag] = value end
		if type(location) == "table" then location[locationFlag] = value end
	end
	local function assign(value, silent, extra)
		local old = current
		value = clean(value, old, extra)
		store(value)
		paint(value, old, false)
		lookAgain()
		if not silent and (options.AllowDuplicateCalls or not equal(value, old)) then
			fire(options.Callback, value, old)
			if changed then changed(value, old) end
		end
		return value
	end
	element._assign = assign

	if first == nil and type(location) == "table" then first = location[locationFlag] end
	store(clean(first, nil))
	element.Default = current
	paint(current, nil, true)

	return methods(element, {
		Set = function(value) return assign(value, false) end,
		RawSet = function(value) return assign(value, true) end,
		Reset = function() return assign(element.Default, false) end,
		Get = function() return current end,
		Update = function()
			paint(current, current, true)
			return current
		end,
	})
end

local function giveLock(element, row)
	local function set(state)
		element.Locked = not not state
		tween(row.name, 0.18, { TextTransparency = element.Locked and 0.55 or 0 })
		return element.Locked
	end
	methods(element, {
		SetLocked = set,
		Lock = function() return set(true) end,
		Unlock = function() return set(false) end,
	})
	set(element.Options.Locked)
end

local Tones = {
	Info = { hex("5B9BFF"), "info" }, Success = { hex("3DD68C"), "check-circle" },
	Warning = { hex("F5B544"), "alert-triangle" }, Error = { hex("FF6369"), "x-circle" },
}

function Section.AddLabel(section, options)
	if type(options) ~= "table" then options = { Text = options } end
	local text = options.Text or options.Value or options.Name or ""
	local tone = Tones[options.Style]
	local row = newRow(section, { Name = text, Description = options.Description, Image = options.Image or tone and tone[2] })
	row.name.FontFace = Medium
	row.name.RichText = true
	recolor(row.name, "TextColor3", tone and "Text" or "SubText", true)
	if tone then
		row.rule.Visible, section.noLine = false, true
		pad(row.button, 7, 4)
		row.content.BackgroundColor3, row.content.BackgroundTransparency = tone[1], 0.88
		make("UIStroke", row.content, { Color = tone[1], Transparency = 0.75, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		corner(row.content, 10)
		corner(make("Frame", row.button, {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 3, 0, 22), BackgroundColor3 = tone[1],
		}), 2)
		local picture = row.head:FindFirstChild("Picture", true)
		if picture and not options.Image then
			Bound[picture] = nil
			picture.ImageColor3 = tone[1]
		end
	end
	local element = newElement(section, "Label", options, row.button, options.Name or text)
	return giveValue(element, text, function(value) return tostring(value == nil and "" or value) end, function(value)
		row.name.Text = value
	end)
end

function Section.AddToggle(section, options)
	local bindOptions = options.Keybind or options.Key or options.KeyBind
	if bindOptions == true then bindOptions = {} end
	if typeof(bindOptions) == "EnumItem" then bindOptions = { Value = bindOptions } end

	local row = newRow(section, options, bindOptions and 110 or 52)
	local side = rightSide(row)
	local element = newElement(section, "Toggle", options, row.button)
	local value, paint = nil, nil

	if options.Style == "Checkbox" then
		local box = make("Frame", side, { Size = UDim2.fromOffset(20, 20), LayoutOrder = 2 })
		corner(box, 6)
		stroke(box)
		local mark = icon(box, "check", 14, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = "@Main" })
		function paint(state, _, instant)
			recolor(box, "BackgroundColor3", state and "Accent" or "Inner", instant)
			recolor(row.name, "TextColor3", state and "Text" or "SubText", instant)
			tween(mark, instant and 0 or 0.18, { ImageTransparency = state and 0 or 1, Size = UDim2.fromOffset(state and 14 or 6, state and 14 or 6) })
		end
	else
		local track = make("Frame", side, { Size = UDim2.fromOffset(36, 20), LayoutOrder = 2 })
		corner(track, 10)
		stroke(track)
		local knob = make("Frame", track, { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0, 0.5) })
		corner(knob, 7)
		function paint(state, _, instant)
			local goal = UDim2.new(state and 1 or 0, state and -17 or 3, 0.5, 0)
			if instant then knob.Position = goal else tween(knob, 0.22, { Position = goal }) end
			recolor(track, "BackgroundColor3", state and "Accent" or "Control", instant)
			recolor(knob, "BackgroundColor3", state and "Main" or "SubText", instant)
			recolor(row.name, "TextColor3", state and "Text" or "SubText", instant)
		end
	end

	local first = options.Value
	if first == nil then first = options.Enabled end
	giveValue(element, first, function(new, old, check)
		new = not not new

		local condition = check == nil and options.Condition or type(check) == "function" and check
		if condition and old ~= nil and not ask(condition, new, old) then return old end
		return new
	end, paint)
	value = element.Get
	methods(element, {
		RawSet = function(new, condition)
			if condition == true then condition = nil elseif condition == nil then condition = false end
			return element._assign(new, true, condition)
		end,
		SetCondition = function(condition)
			options.Condition = condition
			return condition
		end,
	})
	giveLock(element, row)
	row.button.Activated:Connect(function()
		if not element.Locked then element.Set(not value()) end
	end)

	if bindOptions then
		local bindRow = { button = row.button }
		local key = newElement(section, "Keybind", bindOptions, bindRow.button, element.Name .. " key")
		local pill, show = keyPill(side, function(new) key.Set(new) end)
		pill.LayoutOrder = 1
		pill.Visible = UIS.KeyboardEnabled
		giveValue(key, asKey(bindOptions.Value), asKey, function(new) show(keyText(new, bindOptions.KeyNames)) end)
		element.Keybind = key

		local since, before
		table.insert(Binds, {
			get = key.Get,
			began = function()
				if element.Locked then return end
				local mode = bindOptions.Mode or "Dynamic"
				since, before = os.clock(), value()
				element.Set(mode == "Hold" or not before)
				fire(bindOptions.Pressed)
			end,
			ended = function()
				if not since or element.Locked then return end
				local mode, held = bindOptions.Mode or "Dynamic", os.clock() - since
				since = nil
				if mode == "Hold" then
					element.Set(false)
				elseif mode == "Dynamic" and held >= (bindOptions.DynamicTime or 0.65) then
					element.Set(before)
				end
			end,
		})
	end
	return element
end

function Section.AddTextbox(section, options)
	local lines = options.Lines or options.MultiLine
	local numeric = options.Type == "number" or options.Hex or options.Binary or options.Base
	local row = newRow(section, options, lines and 0 or 134)
	local box = inputBox(lines and row.content or row.head, options.Placeholder or (numeric and "Number" or "Text"), {
		Size = lines and UDim2.new(1, 0, 0, 72) or UDim2.fromOffset(126, 26), LayoutOrder = 2,
	})
	if lines then
		box.MultiLine, box.TextWrapped, box.TextTruncate = true, true, Enum.TextTruncate.None
		box.TextYAlignment = Enum.TextYAlignment.Top
		box:FindFirstChildOfClass("UIPadding").PaddingTop = UDim.new(0, 7)
	else
		box.AnchorPoint, box.Position = Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5)
	end
	if options.Rich or options.RichText or options.RichTextBox then box.RichText = true end
	if options.Scaled or options.TextScaled then box.TextScaled = true end
	local face = options.Font or options.TextFont
	if typeof(face) == "Font" then box.FontFace = face elseif face then box.Font = face end
	for property, setting in options.CustomProperties or {} do
		ask(function() box[property] = setting end)
	end

	local element = newElement(section, "Textbox", options, box)
	element.row = row.button
	giveValue(element, options.Value, function(value, old)
		if not numeric then
			value = tostring(value == nil and "" or value)
			if options.PreFormat then value = ask(options.PreFormat, value) end
			if options.PostFormat then value = ask(options.PostFormat, value) end
			return value == nil and (old or "") or value
		end
		if value == nil or value == "" then return nil end
		value = textToNumber(value, options)
		if not value then return old end
		value = math.clamp(value, options.Min or -math.huge, options.Max or math.huge)
		if decimalsOf(options) then value = round(value, decimalsOf(options)) end
		if options.PostFormat then value = ask(options.PostFormat, value) or value end
		return value
	end, function(value)
		box.Text = value == nil and "" or type(value) == "number" and numberToText(value, options) or tostring(value)
	end)
	box.FocusLost:Connect(function() element.Set(box.Text) end)
	row.button.Activated:Connect(function() box:CaptureFocus() end)
	return element
end

function Section.AddSlider(section, options)
	local input = options.Textbox or options.InputBox or options.CustomInput
	local inputOptions = setmetatable(type(input) == "table" and table.clone(input) or {}, { __index = options })
	local low, high = options.Min or 0, options.Max or 100
	local row = newRow(section, options, 92)
	local element = newElement(section, "Slider", options, row.button)

	local readout = make(input and "TextBox" or "TextLabel", row.head, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(0, 20), TextSize = 11,
		AutomaticSize = Enum.AutomaticSize.X, FontFace = SemiBold, TextColor3 = "@SubText", BackgroundTransparency = input and 0.35 or 1,
		BackgroundColor3 = "@Control",
	})
	if input then
		corner(readout, 6)
		pad(readout, 7, 0)
	end
	local touchArea = make("Frame", row.content, { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 2, Active = true })
	local track = make("Frame", touchArea, {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.new(1, -14, 0, 4), BackgroundColor3 = "@Control",
	})
	corner(track, 2)
	local fill = make("Frame", track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = "@Accent" })
	corner(fill, 2)
	local knob = make("Frame", track, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = "@Accent" })
	corner(knob, 8)
	recolor(make("UIStroke", knob, { Thickness = 3 }), "Color", "Inner", true)

	local function show(value, old)
		local alpha = high > low and math.clamp((value - low) / (high - low), 0, 1) or 0
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.fromScale(alpha, 0.5)
		local text = numberToText(value, inputOptions)
		local format = options.Format
		if type(format) == "function" then
			text = tostring(ask(format, value, old) or text)
		elseif type(format) == "string" then
			local ok, result = pcall(string.format, format, text)
			text = ok and result or text
		end
		readout.Text = text
	end
	giveValue(element, options.Value, function(value, old, free)
		value = type(value) == "string" and textToNumber(value, inputOptions) or value
		if type(value) ~= "number" or value ~= value then return old or math.clamp(0, low, math.max(low, high)) end
		if not free then value = math.clamp(value, low, math.max(low, high)) end
		return round(value, decimalsOf(options) or 0)
	end, show)

	draggable(touchArea, function(position)
		local alpha = math.clamp((position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		element.Set(low + (high - low) * alpha)
	end, function() tween(knob, 0.15, { Size = UDim2.fromOffset(12, 12) }) end, true)
	touchArea.MouseEnter:Connect(function() tween(knob, 0.15, { Size = UDim2.fromOffset(15, 15) }) end)
	touchArea.MouseLeave:Connect(function() tween(knob, 0.15, { Size = UDim2.fromOffset(12, 12) }) end)

	if input then
		readout.ClearTextOnFocus = false
		readout.Focused:Connect(function() readout.Text = numberToText(element.Get(), inputOptions) end)
		readout.FocusLost:Connect(function()
			local value = textToNumber(readout.Text, inputOptions)
			if value and inputOptions.PostFormat then value = ask(inputOptions.PostFormat, value) or value end
			if value and math.abs(value) < math.huge then
				element._assign(value, false, inputOptions.IllegalInput)
			else
				element.Update()
			end
		end)
	end

	local function limit(newLow, newHigh)
		low, high = newLow or low, newHigh or high
		options.Min, options.Max = low, high
		local value = element.Get()
		if value < low or value > high then element.Set(value) else element.Update() end
	end
	return methods(element, {
		Update = function(value)
			show(type(value) == "number" and value or element.Get(), element.Get())
			return element.Get()
		end,
		SetConstraints = limit,
		SetMin = function(value) limit(value, nil) end,
		SetMax = function(value) limit(nil, value) end,
	})
end

local function pushButton(parent, text, primary)
	local button = make("TextButton", parent, {
		Text = text, TextSize = 12, BackgroundTransparency = 0, TextTruncate = Enum.TextTruncate.AtEnd,
		FontFace = primary and Bold or SemiBold, BackgroundColor3 = primary and "@Accent" or "@Control", TextColor3 = primary and "@Main" or "@Text",
	})
	corner(button, 9)
	local line = stroke(button, 0.2)
	local press = make("UIScale", button)
	button.MouseEnter:Connect(function()
		recolor(line, "Color", "Accent")
		tween(line, 0.2, { Transparency = 0.45 })
	end)
	button.MouseLeave:Connect(function()
		recolor(line, "Color", "Outline")
		tween(line, 0.3, { Transparency = 0.2 })
		tween(press, 0.25, { Scale = 1 })
	end)
	button.InputBegan:Connect(function(input)
		if pressed(input) then tween(press, 0.12, { Scale = 0.955 }) end
	end)
	button.InputEnded:Connect(function(input)
		if pressed(input) then
			TweenService:Create(press, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
	return button
end

local function buttonLine(row, count)
	local holder = make("Frame", row.content, { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 3 })
	list(holder, 8, true)
	return holder, UDim2.new(1 / count, -8 * (count - 1) / count, 1, 0)
end

function Section.AddButton(section, ...)
	local all = { ... }
	local first = all[1]
	local row = newRow(section, { Name = first.Name, Description = first.Description })
	if first.Description then row.name.Visible = false else row.head.Visible = false end
	local holder, size = buttonLine(row, #all)
	local made = {}

	for index, options in all do
		local button = pushButton(holder, tostring(options.Name or "Button"), options.Style == "Primary")
		button.Size = size
		if options.Image then
			icon(button, options.Image, 14, {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0), ImageColor3 = options.Style == "Primary" and "@Main" or "@SubText",
			})
		end
		local element = newElement(section, "Button", options, button)
		element.row = row.button
		local presses = 0

		local function press(count, ...)
			if element.Locked or (options.Condition and not ask(options.Condition, presses)) then return end
			if count then presses += 1 end
			fire(options.Callback, presses, ...)
		end
		local function lock(state)
			element.Locked = not not state
			tween(button, 0.18, { TextTransparency = element.Locked and 0.6 or 0 })
			return element.Locked
		end
		methods(element, {
			Press = function(...) press(true, ...) end,
			RawPress = function(...) press(false, ...) end,
			Get = function() return options.Callback, presses end,
			Update = function() return button.Text end,
			SetText = function(text)
				element.Name = tostring(text)
				button.Text = element.Name
				return text
			end,
			SetCallback = function(callback)
				options.Callback = callback
				return callback
			end,
			SetCondition = function(condition)
				options.Condition = condition
				return condition
			end,
			SetLocked = lock,
			Lock = function() return lock(true) end,
			Unlock = function() return lock(false) end,
		})
		lock(options.Locked)
		button.Activated:Connect(function() press(true) end)
		button.MouseButton2Click:Connect(function()
			if element.Locked or not options.CallbackRight then return end
			if options.ConditionRight and not ask(options.ConditionRight, presses) then return end
			presses += 1
			fire(options.CallbackRight, presses)
		end)
		button.MouseEnter:Connect(function() fire(options.MouseEnterCallback, presses) end)
		button.MouseLeave:Connect(function() fire(options.MouseLeaveCallback, presses) end)
		made[index] = element
	end
	for index, element in made do made[1][index] = element end
	return unpack(made)
end

function Section.AddDivider(section, options)
	local text = type(options) == "table" and (options.Text or options.Name) or options or ""
	section.rows += 1
	section.noLine = true
	local row = make("Frame", section.body, { Name = "Divider", Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = section.rows })
	pad(row, 12, 0)
	list(row, 9, true)
	local label = make("TextLabel", row, {
		Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Text = string.upper(tostring(text)), TextSize = 10, FontFace = Bold,
		TextColor3 = "@SubText", LayoutOrder = 1, Visible = text ~= "",
	})
	local line = make("Frame", row, { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = "@SubText", BackgroundTransparency = 0.75, LayoutOrder = 2 })
	make("UIFlexItem", line, { FlexMode = Enum.UIFlexMode.Shrink })
	return methods({ Type = "Divider", Name = tostring(text), Parent = section, Instance = row }, {
		Set = function(new)
			label.Text = string.upper(tostring(new))
			label.Visible = new ~= ""
			return new
		end,
	})
end

function Section.AddParagraph(section, options)
	if type(options) ~= "table" then options = { Text = options } end
	local title = tostring(options.Title or options.Name or "")
	local row = newRow(section, { Name = title, Image = options.Image })
	row.name.FontFace, row.name.TextSize, row.name.Visible = Bold, 14, title ~= ""
	local text = row.line("", 12, "SubText", 2)
	text.LineHeight, text.RichText = 1.18, true
	local element = newElement(section, "Paragraph", options, row.button, title)
	giveValue(element, options.Text or options.Content or options.Value, function(value) return tostring(value == nil and "" or value) end, function(value)
		text.Text = value
	end)
	return methods(element, {
		SetTitle = function(value)
			row.name.Text, row.name.Visible = tostring(value), value ~= ""
			return value
		end,
	})
end

function Section.AddImage(section, options)
	local row = newRow(section, { Name = options.Name, Description = options.Description })
	row.head.Visible = options.Name ~= nil
	local picture = make("ImageLabel", row.content, { Size = UDim2.new(1, 0, 0, options.Height or 120), ScaleType = Enum.ScaleType.Crop, LayoutOrder = 2 })
	corner(picture, 9)
	stroke(picture, 0.4)
	local element = newElement(section, "Image", options, picture, options.Name or "Image")
	element.row = row.button
	return giveValue(element, options.Image or options.Value, function(value) return value end, function(value) picture.Image = image(value) end)
end

local function copy(text)
	if not setclipboard then return false end
	local _, ok = ask(setclipboard, text)
	return ok
end
local function web(options)
	local send = request or http_request or (syn and syn.request) or (http and http.request)
	if not send then return nil end
	local ok, answer = pcall(send, options)
	return ok and type(answer) == "table" and answer or nil
end

local function thousands(number)
	local text = string.reverse(string.gsub(string.reverse(tostring(number)), "(%d%d%d)", "%1 "))
	return (string.gsub(text, "^%s+", ""))
end

local LOGO = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAPpklEQVR42u2deZBdRRXGf/e+l6UIIBj2NYRNVgMEEAREIquIqIBEETEWBW5UqgTFKhUpVESlRLSAklJEBRRUFFBIoGSRTYiokUUQIWBQkJAQ9jDzbvvHOZ0c2/smb7nLm0mfqqlk3szc293n69OnT5/zdeKcI8qqK2kcggiAKBEAUSIAokQARIkAiBIBECUCIEoEQJQIgCgRAFEiAKKMaWmOknYmCtZEv88Ap1+D0r7ETChn2jjYAzugp4FW4a3RMJAj9KMxyIAYFABYhWf6ZWVdYBtgE2B3YFfgFOAB8zd1SEPfvRdwNnCvfi0EHgGezVly00ECRJ0AsCazFfxsMvA2/ZoObAesHfzOTcCB+oysRh8qA24G9g9+tgR4UAExF7gTWJoDIOoEQ9UASMyssUpbHdgReKfOpjcD6wR/64K1fxzwduBWVUSrhtnfAg4GrgeGA18gCX7/abVYdwG/Ae4HXsqxDpUueVUBwHduODDrewAzdfZsHPyNH4i8AW2pAm4H9u3QCiQjfJY3CK7D2f97YB/TpjzApjk7rqcUOL8E5gXLRbPNUjiqAOBnu1X6WjrLjwb2C8y600FsN4NC8YMzQ61AwwDGPtMFv9/tFjnJeaYH814KgE621BYQjeCZS4DbgKuAa4EXgjEszSqUAYBwtifquB0NHKuOnFViljMgnUhoBTpp15rGCZuo3wM8D7xu2rS0wzb4tT+c/Z2IB3xoHR4HrgCuVstQqlUoGgDWFK8HfAA4HtglUBwdzvJOBtGpFXgE2AnYVEG2EbABMAmYoEvOZDPY4/VnAC8awA4Di4Fn9P9L9f//UrP9lK7fmyv4KKgfWeAYAtwDXA5cYqxCoU5vkQDwDdsO+BAwC1g/QHujgMEKBy4BlunzV6vId3pF3z2phGf7WW6DdE8oEH4MPFQkCIoCgF+nzgdOVg/dz6a0wpBzaCKTnGhdN5YlzyGsuj/OWIUh4AJgthnz2gHgG3K4OjBlzfaVKYwx/L7QVzpCx7pvEPQLAD+rVtegx4YBYqMUK36X9BSwvVmKXF2ngX4t+qru46Pyqwk9bwp82ViFWiyANz+7IeHOrCDPPkpnO4YE2FO3ij0vBWkfpt/Ld8z3UflUEk73urswCFhVBgAfs56FRMNa0fTXcg4xHTixn/HvZQnwjt8awN804BOzi6oXv919TmMvS3oJead9OH5nIJG2LCqfuo6iHRLhPMv4BaVaAP/S7YA/qdmJjt9gOITTjU5aZVmARF96DhJLj47f4DiE5xn9lLIEeGQdiET9ouM3WA7hfkiEsKvYQDdLgDf/85CcvAgABipCmOoSML2bPMm0ywjUEVH5Ax0h3LVbK9CpBbCzf5ciQpBRBsMKpD3M/qj8MWQFOrEAfvbfGwEwaqzAfUga3kqtQNoBqhySc7dbPO0bFVbAqa727URfaYfBhtn0llkbhdpCxLM7iQmMtAR4078N8FdW5KjFwA8DHx0EScfbHnh0pBzCtIOo3ylIjl8rKp/REh1sqc5OWpme21kAj5iNkRO/SXH2jzorkCAnhVsjdQ+51U7pSnyDmUi+X5z9o9MKTFYdtnUG0xG2EyCVPHHmj25LcOJIxbPpCFuJaUjUL279RveWcBoSGczVYzrCEeOxNZVdRyl+SzirnSUPnUDv+Y8HHgamxIyfUQ+AFKlr3Ap4NcwZSNtYhBlR+YyVtLEMKZTdN0/n7ZR7XFCxGmV0WwEHHJW3DNglIDEVr48h2b4u7gDG9jKQ5liDfVT52QAp35kCyUGmjBvEdnpHfiOEz+h/OAjSHO//3QNy8JMh8WzLE2Sp5IYHZJB9NXQrp51oO1sD0EYHvC+MCIa7gAZS5btNjQ6gMzw8XhYjJEoTkVqECfw/VQw1nb/bdy/Tdr6MsJxNXkm/ql4GFiKh4ddCAKQmm2RejdE/O6B/RkiT5iK8OYt1e7ohUpcwEyGceqNZrpIaBvUV4AbgMiQR4z+6zq6FVPEeAByDlNDVCVhnCkrvWZ5N7JzDOdfUf2c7kSFXvfh3LnTOHe2cS7VNI31t4pw73zwjq6CdmXOupf//iXNu2w7aiXPuIOfcAwMwvqdbnafBmrBfTbO/heQb3KEz5SptU9Osp5aEsaFfC5Hj6qPU7FKyX2DN+Km6XX7YtCevrb4Pc7Vvv9LPWjUVkexrfbzEOZcY2rRHkSPgrGIenBShPDlWTWoz4BccqVNNhDvnEISB05VUruZMPuRxavK7oW6zfbpC+1rlcuCXgGeBqQhLaWIHakfD8lGl8hMF3lGq/EaHyvedGlLf4AbgYyY7toy2NoAvqPLHaTs7fZclzJpJD3V8BViADCkmneZ3galB4D5tiJurkJMQosZeTaP/2+8BvyhhYL2V+gtCh9PsAqR5gAc5ph3upZ6vgMOh6RYA/sP9K17/fQrzr4HfdTnzRxrc09UqpAUPbKIWpt/LKry/80fg4prYzvf0FjQ169DOFQPAv+fcgt7pZ+mjwDUmK6YooN4D3F3QEbkH69dLAuvKssCn6fuH/QcbaKiwKgB4Zf0TKTgp6uDJe98/LLAvXjGXFugf+b4u0NhBVZde+PHYwuvbd2aqRteyCgEAwvK9TE2iK2i2OoSTf6nJiulH+d7Tv6XgELknfZxbwfY1dAQnaDBtOQC2qSn+f1dJz30OeLLAgS36eRZgD9WUJbSzBcD21HNd3YMFD6rNe3u8gGdbU/1SCUTXIEfv1BAe3sEqYruaIoCNEte5RQWCa2mQM1EkAJaU8OxOxmdLy3w9pSYAuFFyKWZagUKqtr6bAxNT5MhyvRrYr2HFPUFJCc8uYleTmF1SUrCT7J+zYU6QqApZB1gv1Qa8gXpky5K83HHAtgUCYGPkeLesLVkdDvhqwEYpcmbdrDj/z79nl4KXAv/cbYHNCuiTX5ffoDulpITlYBrVnwr6OMzmdv3PaliH9tPBLar2MDWx7qSg5/qo36EFTpLERGAPrYFq10+4TdMSzHA3A7AWwjtY1I7Ag/jjBfoWXjEfUbNZxFrtQ78HISlarZpSxTbzSwA1slyeYQYk6fMm9Aw5at29wLN2H/vfDGHdKIIjyffzc9QrU1PjhSY1pSvvCHzWnJL1M6PGIcTJRfsz/sTuVPWeh/uYsT6P4KNIdk4dOYLLdzdpkLlKTSA4C7kHeMjcONbtJdQt4Nu6pBWd0eSdwbWB7/cRH/DZS9sD36zR9C/vV2qub60jC9jmzl2tzpsHQdrhgDqdUV9EzuvLmlE+yeQI4KLgfr+kg376mb8hcJ36P0mN477cAtRd/JmardYtwGEKgswkVTaCr6ZJs5qEHNWeqd+XaU590spJwG81gDZsziCaOe1MTeraHshdw1sMwOwHaKRIjljdLCB+jZ2EJHZerHv5zFTW2K9h5EjzcORE8fg+fYhuzfiwbt/uRa7HnWTaFbYzUwfyTOSC6C0HiGwzS1xF98f3cCHj6zpg1yKp18v083WAvZGikK1rLLaw73wSSUq9Dfi3/my8zvTDgHcYoq1BKrl/fdAA0G25V1bzfUXdvL81iLerDCoAbB5+mIZlizPSASrBzitPy4yTO5Bl9oMMgCgVxuSjRABEiQCIEgEQJQIgyirIIxeFVfJOgSUpQr3CgLNvRSlHXq4TAM7Ezt0qOguH6a8iul8LsKiJlD1RE2tVMyBQaKwCxJTOHFw1cxg8qpQXU+DpPuvdexkAf0T6eeBy5Ki0aXIFx5pVCLkEfWLIRQjhBBUTRXh9P90EXjSpwo2KXvwg8CngZv38bOCTwJHA+jm0KskotAzOnGc0zdg+gxBFfRe4Xz/7A/At5PSwCkvgdf1aCtxksnCGK2IFudIof5wOxMlIweIs0ybLEtbqkpOHGtlNWwFL2JD2aZb28WTt83j9u2uQY++kAoqeYR3zIeBGTxS5N3AJUvzQKqkAIlzr7kLoXG7Tz8cjOQCYiuX3I6nTOyMp2aFJpUYL4QJii9B/eQWYj9T//8xUQmMUAJILeQ6SyVxmrkBmMpceQdLc70yccw2To3+uuV1imGoybK4DvoZwBGKSQofM70xRkB6IFJNMHYEcgoCrr59sJxco2z4/b7l8TAF9I3AnUlZule6MlX0rkmV8ZAVOoNXlD4BPIzeJNbwFsKxa7wK+wYqUrLIihuH5+TW6Lt5ofme8AsE6RxOAnZDrUd+CEB5taczpSOh3PSSrjjSojyHUuncg6WHzkcylMBnUWrYDkDT4gyifQ9iO8cPAabrULNd5eF+AT69eE/iKOmZlb9HCTJm7kSTPnypKrTJczhqZqvO0q1qGKQqITZGq3n6LOl9Ux20h8A/g7/rvfAXAcBvqFwu6dRGm7g8raEPiyTK3mk4t+1nAC4ZH0bW7ONJag4OB84A3VZB7FwLhCd0mnROQKK0MEBbQk1nB2r0eknnsFBgTcxzMhfr9UiWYeBYhcFg0wnvyFG7D7GcjnICTK1B8qKP5CJXurTm6hTZrvHUC56hz8gngM6xg5i7jKrmGMVtDCIHBBPOurI3zlWeufYrWIlYwhVDAuUmas6y0VnLO8poqf5mpd2iUpHjvmyxGKOjOR5jLmyYO0fHl0SFipuhsPKbkhExLH7uDMbGux+KHXpzB0Pnr5/1N4AHkuhZX0nhZPVypPsaCdrO+m+NgG7laoNuyGeqopQblWQnbxDPUEvRK9WYthc3T7+TL/34/rKDecg1pX4qO9GVm25iqTmaojhYEkdWero/PA0sS+AdfMk5NEfEDv37dp17+WDiu9n2Yp45qv+t/uATfrXqYE9wYmhWdEJIZBXn/YC+Epv0u87nrMZbvzP5/NmPnzmLfh9P6jEfYwFdDx/wQ1cEc83mrm0mT9jhLM+P9zkGYxk8AbjeOSNJl6NaD6yKkfq45Rq6t9f26Wbe33TCZZ4ZR3M/423Ws99GxT4yT3OqlLqCoqlkM7fzJwHtM+DYM27ZzZBar47doQG4uK6MAdgGwxggTMAwvg9yGciVwgbnTiSJo8ZMC60IawX15WyBFmycYHqJ2YPChymOQ62IaY/DSat+nmcgRuN2v5ykdhO30QlX+E0HArpC7CZMSCoMagaLX0LXqg+o4TgzA4AspL1WwNGvKkqkSBD/XyODrppTcy6vIAdJlwPUIRW3Xzl2dAAgDJ1aZWyGx8KMRehR//99TyInf82PM9LfzuSYjJNGTjdJvVut3q+E5xvhCrqzawCq84DQHvVMVDMcip4E3jVHT384KvBdhNPmROr0LcrbcpV9Bm1RcG5qaAyfXhodnVZC8vpYVWBsoALTrsFsFM4OTwKHL6ioPJwqxNCxKBECUCIAoEQBRIgCiRABEiQCIEgEQJQIgSgRAlAiAKBEAUcak/Be0AsISMx9O2wAAAABJRU5ErkJggg=="
local LOGO_FILE = "NoirUI-discord.png"
local logoAsset
local function discordLogo()
	if logoAsset or not (getcustomasset and writefile and isfile) then return logoAsset end
	logoAsset = ask(function()
		if not isfile(LOGO_FILE) then
			local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
			local bytes, store, bits = {}, 0, 0
			for letter in string.gmatch(LOGO, "[%w+/]") do
				store, bits = store * 64 + string.find(letters, letter, 1, true) - 1, bits + 6
				if bits >= 8 then
					bits -= 8
					table.insert(bytes, string.char(math.floor(store / 2 ^ bits)))
					store %= 2 ^ bits
				end
			end
			writefile(LOGO_FILE, table.concat(bytes))
		end
		return getcustomasset(LOGO_FILE)
	end)
	return logoAsset
end

function Section.AddDiscord(section, options)
	local code = string.match(tostring(options.Invite or ""), "([%w%-_]+)/?$") or ""
	local link = "https://discord.gg/" .. code
	local blurple, white = hex("5865F2"), Color3.new(1, 1, 1)
	local row = newRow(section, { Name = "" })
	row.head.Visible = false
	local card = make("TextButton", row.content, { Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 0, BackgroundColor3 = hex("5865F2"), ClipsDescendants = true })
	corner(card, 11)
	make("UIStroke", card, { Color = hex("9AA3FF"), Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local press = make("UIScale", card)

	local logo = make("Frame", card, {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = blurple,
	})
	corner(logo, 13)
	make("UIStroke", logo, { Color = white, Transparency = 0.75 })

	local face = options.Image and image(options.Image) or discordLogo() or image("message-circle")
	local whole = options.Image ~= nil and not Glyphs[face]
	local picture = make("ImageLabel", logo, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = whole and UDim2.fromScale(1, 1) or UDim2.fromOffset(28, 28),
		Image = face, ScaleType = whole and Enum.ScaleType.Crop or Enum.ScaleType.Fit,
	})
	corner(picture, whole and 13 or 0)
	local function line(text, size, face, y, height, transparency)
		return make("TextLabel", card, {
			Position = UDim2.fromOffset(65, y), Size = UDim2.new(1, -133, 0, height), Text = text, TextSize = size, FontFace = face, TextColor3 = white,
			TextTransparency = transparency, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
	local name = tostring(options.Name or "Discord server")
	local title = line(name, 14, Bold, 15, 18, 0)
	local text = line(tostring(options.Text or "discord.gg/" .. code), 11, Medium, 34, 15, 0.22)
	local join = make("TextLabel", card, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(56, 28), BackgroundTransparency = 0,
		BackgroundColor3 = white, Text = "Join", TextSize = 12, FontFace = Bold,
	})
	Bound[title], Bound[text], Bound[join] = nil, nil, nil
	join.TextColor3 = hex("4752C4")
	corner(join, 9)

	local element = newElement(section, "Discord", options, card, name)
	element.row = row.button
	local function open()
		if code == "" then return false end
		local copied = copy(link)
		join.Text = copied and "Copied" or "Open"
		task.delay(1.6, function() join.Text = "Join" end)
		fire(options.Callback, link)
		task.spawn(web, {
			Url = "http://127.0.0.1:6463/rpc?v=1", Method = "POST",
			Headers = { ["Content-Type"] = "application/json", Origin = "https://discord.com" },
			Body = HttpService:JSONEncode({ cmd = "INVITE_BROWSER", nonce = HttpService:GenerateGUID(false), args = { code = code } }),
		})
		return copied
	end
	card.MouseEnter:Connect(function() tween(press, 0.25, { Scale = 1.015 }) end)
	card.MouseLeave:Connect(function() tween(press, 0.25, { Scale = 1 }) end)
	card.Activated:Connect(open)

	if code ~= "" and options.Counts ~= false then
		task.spawn(function()
			local answer = web({ Url = "https://discord.com/api/v10/invites/" .. code .. "?with_counts=true", Method = "GET" })
			local ok, data = pcall(HttpService.JSONDecode, HttpService, answer and answer.Body or "")
			if not ok or type(data) ~= "table" or not data.approximate_member_count or not card.Parent then return end
			if not options.Name and data.guild then title.Text = data.guild.name end
			text.Text = string.format("%s / %s online", thousands(data.approximate_presence_count or 0), thousands(data.approximate_member_count))
		end)
	end
	return methods(element, {
		Open = open,
		SetText = function(value)
			text.Text = tostring(value)
			return value
		end,
	})
end

function Section.AddItems(section, options)
	local row = newRow(section, { Name = "" })
	row.head.Visible = false
	local element = newElement(section, "Items", options, row.button, options.Name or "Items")
	local page = section.Tab.page
	local holder = make("Frame", row.content, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 })
	list(holder, 6)
	local empty = make("TextLabel", holder, {
		Size = UDim2.new(1, 0, 0, 18), Text = tostring(options.Empty or "Empty"), TextSize = 12, FontFace = Medium, TextColor3 = "@SubText", TextXAlignment = Enum.TextXAlignment.Left,
	})
	local lines = {}
	local function line(index)
		local made = lines[index]
		if made then return made end
		made = { box = make("Frame", holder, { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = index }) }
		made.picture = make("ImageLabel", made.box, { Size = UDim2.fromOffset(24, 24), ScaleType = Enum.ScaleType.Fit })
		made.name = make("TextLabel", made.box, {
			Position = UDim2.fromOffset(33, 0), Size = UDim2.new(1, -86, 1, 0), TextSize = 13, FontFace = SemiBold,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		})
		made.side = make("TextLabel", made.box, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 50, 1, 0), TextSize = 13, FontFace = Bold, TextXAlignment = Enum.TextXAlignment.Right,
		})
		lines[index] = made
		return made
	end
	local function paint()
		local items = ask(options.Items) or {}
		for index, item in items do
			local made = line(index)
			made.box.Visible = true
			made.name.Text, made.side.Text = tostring(item.Name), tostring(item.Text or "")
			made.picture.Image = image(item.Image or "")
		end
		for index = #items + 1, #lines do lines[index].box.Visible = false end
		empty.Visible = #items == 0
	end
	paint()
	task.spawn(function()
		while row.button.Parent do
			task.wait(options.Rate or 1)
			if row.button.Parent and page.Visible then paint() end
		end
	end)
	return methods(element, { Update = paint })
end

function Section.AddPreview(section, options)
	local row = newRow(section, { Name = "" })
	row.head.Visible = false
	local element = newElement(section, "Preview", options, row.button, options.Name or "Preview")
	local window, page = section.window, section.Tab.page
	local top = make("Frame", row.content, { Size = UDim2.new(1, 0, 0, 92), BackgroundTransparency = 1, LayoutOrder = 1 })
	local stage = make("Frame", top, { Size = UDim2.fromOffset(92, 92), BackgroundColor3 = "@Control", BackgroundTransparency = 0.45 })
	corner(stage, 12)
	stroke(stage, 0.4)
	local view = make("ViewportFrame", stage, {
		Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(205, 205, 205), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1.4, -0.6),
	})
	local camera = make("Camera", view, { FieldOfView = 20 })
	view.CurrentCamera = camera
	local function line(y, height, size, face, key)
		return make("TextLabel", top, {
			Position = UDim2.fromOffset(106, y), Size = UDim2.new(1, -106, 0, height), TextSize = size, FontFace = face, TextColor3 = "@" .. key,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
	local title, text, note = line(13, 22, 18, Bold, "Text"), line(37, 16, 12, Medium, "SubText"), line(60, 16, 12, SemiBold, "Accent")
	local rows = make("Frame", row.content, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 })
	list(rows, 9)
	make("UIPadding", rows, { PaddingTop = UDim.new(0, 12) })

	local bars = {}
	local function bar(index)
		local made = bars[index]
		if made then return made end
		made = {}
		made.box = make("Frame", rows, { Size = UDim2.new(1, 0, 0, 23), BackgroundTransparency = 1, LayoutOrder = index })
		made.name = make("TextLabel", made.box, { Size = UDim2.new(1, -48, 0, 15), TextSize = 12, FontFace = SemiBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		made.share = make("TextLabel", made.box, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(46, 15), TextSize = 12, FontFace = Bold, TextXAlignment = Enum.TextXAlignment.Right })
		local track = make("Frame", made.box, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = "@Control" })
		corner(track, 2)
		made.fill = make("Frame", track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = "@Accent" })
		corner(made.fill, 2)
		bars[index] = made
		return made
	end

	local shown
	local function look(key)
		view:ClearAllChildren()
		camera = make("Camera", view, { FieldOfView = 20 })
		view.CurrentCamera = camera
		local model = key and ask(options.Model, key)
		if typeof(model) ~= "Instance" then return end
		local grip = model:FindFirstChild("Handle", true)
		grip = grip and grip:IsA("BasePart") and grip.Position
		local main
		for _, thing in model:GetDescendants() do
			if thing:IsA("LuaSourceContainer") or thing:IsA("ParticleEmitter") or thing:IsA("Sound") or thing:IsA("BasePart") and thing.Transparency > 0.85 then
				thing:Destroy()
			elseif thing:IsA("BasePart") and (not main or thing.Size.Magnitude > main.Size.Magnitude) then
				main = thing
			end
		end
		if not main then return end
		model.Parent = view
		local place, size = main.CFrame, main.Size
		if model:IsA("Model") then
			local box, whole = model:GetBoundingBox()
			place, size = place - place.Position + box.Position, whole
		end
		local axes = { { main.Size.X, place.RightVector }, { main.Size.Y, place.UpVector }, { main.Size.Z, place.LookVector } }
		table.sort(axes, function(one, two) return one[1] > two[1] end)
		local from, up
		local reach = size.Magnitude * 0.5
		if options.Front and ask(options.Front, key) then
			local pivot = model:GetPivot()
			from, up = pivot.LookVector + pivot.UpVector * 0.22 + pivot.RightVector * 0.4, pivot.UpVector
		elseif size.Magnitude > 1.25 * math.max(axes[2][1], 0.01) and math.max(size.X, size.Y, size.Z) > size.Magnitude * 0.9 then
			local long, side = axes[1][2], axes[2][2]
			if grip and (main.Position - grip):Dot(long) < 0 then long = -long end
			from, up = axes[3][2] + side * 0.35, long + long:Cross(axes[3][2])
			reach = size.Magnitude * 0.37
		else
			local pivot = model:GetPivot()
			from, up = pivot.LookVector + pivot.UpVector * 0.45 + pivot.RightVector * 0.6, pivot.UpVector
		end
		camera.CFrame = CFrame.lookAt(place.Position + from.Unit * (reach / math.tan(math.rad(10))), place.Position, up.Unit)
	end
	local function paint()
		local key = ask(options.Key)
		if key ~= shown then
			shown = key
			look(key)
		end
		title.Text, text.Text, note.Text = tostring(ask(options.Title) or ""), tostring(ask(options.Text) or ""), tostring(ask(options.Note) or "")
		local items = ask(options.Bars) or {}
		for index, item in items do
			local made, share = bar(index), math.clamp(item.Value or 0, 0, 1)
			made.box.Visible = true
			made.name.Text, made.share.Text = tostring(item.Name), string.format("%d%%", share * 100 + 0.5)
			recolor(made.name, "TextColor3", item.Main and "Text" or "SubText")
			recolor(made.share, "TextColor3", item.Main and "Accent" or "SubText")
			recolor(made.fill, "BackgroundColor3", item.Main and "Accent" or "SubText")
			tween(made.fill, 0.35, { Size = UDim2.fromScale(share, 1), BackgroundTransparency = item.Main and 0 or 0.55 })
		end
		for index = #items + 1, #bars do bars[index].box.Visible = false end
		rows.Visible = #items > 0
	end
	paint()
	task.spawn(function()
		while row.button.Parent do
			task.wait(options.Rate or 0.5)
			if row.button.Parent and page.Visible then paint() end
		end
	end)
	return methods(element, { Update = paint })
end

function Section.AddCredits(section, options)
	local row = newRow(section, { Name = "" })
	row.head.Visible = false
	for index, person in options do
		local card = make("TextButton", row.content, {
			Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 0.72, BackgroundColor3 = "@Control", LayoutOrder = index,
		})
		corner(card, 11)
		local rim = stroke(card, 0.5)
		local photo = person.Image or person.UserId and avatar(person.UserId) or "user"
		local round_ = tile(card, photo, 34, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0) }, 17)
		local ring = round_:FindFirstChildOfClass("UIStroke")
		recolor(ring, "Color", "Accent", true)
		local function line(text, size, face, key, y)
			local label = make("TextLabel", card, {
				Position = UDim2.fromOffset(51, y), Size = UDim2.new(1, -84, 0, 16), TextSize = size, FontFace = face,
				TextColor3 = "@" .. key, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			})
			setText(label, text)
		end
		line(person.Name or "Someone", 13, Bold, "Text", 8)
		line(person.Role or "", 11, Medium, "SubText", 24)
		if person.Link then
			local mark = icon(card, "copy", 14, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -13, 0.5, 0), ImageColor3 = "@SubText" })
			card.Activated:Connect(function()
				if not copy(person.Link) then return end
				mark.Image = image("check")
				task.delay(1.4, function() mark.Image = image("copy") end)
			end)
		end
		card.MouseEnter:Connect(function() recolor(rim, "Color", "Accent") end)
		card.MouseLeave:Connect(function() recolor(rim, "Color", "Outline") end)
	end
	return newElement(section, "Credits", options, row.button, "Credits")
end

local Boards = {}

local frames, framesSince, fps = 0, os.clock(), 60
connect(RunService.RenderStepped, function()
	frames += 1
	local passed = os.clock() - framesSince
	if passed >= 0.5 then
		fps = frames / passed
		frames, framesSince = 0, os.clock()
	end
end)
connect(RunService.Heartbeat, function(passed)
	for _, update in Boards do update(passed) end
end)

local started = os.clock()
local function clock(seconds)
	seconds = math.floor(seconds)
	local hours, minutes = math.floor(seconds / 3600), math.floor(seconds / 60) % 60
	if hours > 0 then return string.format("%d:%02d:%02d", hours, minutes, seconds % 60) end
	return string.format("%02d:%02d", minutes, seconds % 60)
end
local function short(number)
	local size = math.abs(number)
	for _, unit in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" } } do
		if size >= unit[1] then return trimNumber(number / unit[1], 2) .. unit[2] end
	end
	if size >= 1000 then return (number < 0 and "-" or "") .. thousands(math.floor(size + 0.5)) end
	return trimNumber(number, size < 10 and number % 1 ~= 0 and 1 or 0)
end

local function humanoid() return LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") end
local ReadyStats = {
	Health = {
		Name = "Health", Image = "heart", Life = true,
		Value = function() return humanoid() and humanoid().Health or 0 end, Max = function() return humanoid() and humanoid().MaxHealth or 100 end,
	},
	Speed = {
		Name = "Speed", Image = "wind", Format = "%s st/s",
		Value = function()
			local part = LP.Character and LP.Character.PrimaryPart
			return part and part.AssemblyLinearVelocity.Magnitude or 0
		end,
	},
	FPS = { Name = "FPS", Image = "activity", Graph = true, Value = function() return fps end },
	Ping = {
		Name = "Ping", Image = "signal", Graph = true, Format = "%s ms",
		Value = function()
			local ok, ping = pcall(function() return service("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
			return ok and ping or LP:GetNetworkPing() * 1000
		end,
	},
	Players = {
		Name = "Players", Image = "users", Value = function() return #Players:GetPlayers() end, Max = function() return Players.MaxPlayers end,
		Format = function(value) return string.format("%d / %d", value, Players.MaxPlayers) end,
	},
	Time = { Name = "Menu time", Image = "clock", Value = function() return clock(os.clock() - started) end },
}

local GRAPH = 34

function Section.AddStats(section, options)
	options = options or {}
	local row = newRow(section, { Name = "" })
	row.head.Visible = false
	local element = newElement(section, "Stats", options, row.button, options.Name or "Stats")
	local window, page = section.window, section.Tab.page
	local items, rate = {}, options.Rate or 0.25

	if options.Profile then
		local card = make("Frame", row.content, { Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = "@Control", BackgroundTransparency = 0.68, LayoutOrder = 1 })
		corner(card, 12)
		stroke(card, 0.45)
		local photo = tile(card, "me", 48, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0) }, 24)
		local ring = photo:FindFirstChildOfClass("UIStroke")
		ring.Thickness, ring.Transparency = 2, 0.2
		recolor(ring, "Color", "Accent", true)
		local dot = make("Frame", photo, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 1, -6), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = hex("3DD68C"), ZIndex = 5,
		})
		corner(dot, 6)
		local halo = make("UIStroke", dot, { Color = hex("3DD68C"), Thickness = 0, Transparency = 0.2 })
		TweenService:Create(halo, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1), { Thickness = 6, Transparency = 1 }):Play()
		local function line(size, face, key, y, height)
			return make("TextLabel", card, {
				Position = UDim2.new(0, 72, 0.5, y), Size = UDim2.new(1, -82, 0, height), TextSize = size, FontFace = face, TextColor3 = "@" .. key,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		setText(line(16, Bold, "Text", -20, 20), "{name}")
		local team = line(11, Medium, "SubText", 2, 15)
		table.insert(items, { paint = function() team.Text = LP.Team and "Team " .. LP.Team.Name or "In game" end })
	end

	local grid = make("Frame", row.content, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 })
	local flow = list(grid, 8, true)
	flow.Wraps, flow.VerticalAlignment = true, Enum.VerticalAlignment.Top

	local function addItem(options_)
		local item = { shown = nil, target = nil, history = {} }
		local wide = options_.Graph or options_.Wide
		local text = wide and not options_.Graph and not options_.Max
		local box = make("Frame", grid, {
			Name = tostring(options_.Name), Size = wide and UDim2.new(1, 0, 0, 76) or UDim2.new(0.5, -4, 0, (options_.Image or options_.Max) and 60 or 45), BackgroundColor3 = "@Control",
			BackgroundTransparency = 0.68, LayoutOrder = options_.Order or #items, ClipsDescendants = true,
		})
		corner(box, 11)
		stroke(box, 0.5)
		local left = options_.Image and 43 or 12
		local mark = options_.Image and tile(box, options_.Image, 26, { Position = UDim2.fromOffset(9, 9) })
		make("TextLabel", box, {
			Position = UDim2.fromOffset(left, 7), Size = UDim2.new(1, -left - 7, 0, 13), Text = tostring(options_.Name or ""), TextSize = 10, FontFace = SemiBold,
			TextColor3 = "@SubText", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local value = make("TextLabel", box, {
			Position = UDim2.fromOffset(left, 19), Size = UDim2.new(1, -left - 7, 0, 19), TextSize = 15, FontFace = Bold, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if text then
			box.Size, box.AutomaticSize = UDim2.fromScale(1, 0), Enum.AutomaticSize.Y
			make("UISizeConstraint", box, { MinSize = Vector2.new(0, 45) })
			value.Position, value.Size, value.AutomaticSize = UDim2.fromOffset(left, 21), UDim2.new(1, -left - 10, 0, 0), Enum.AutomaticSize.Y
			value.TextTruncate, value.TextWrapped, value.TextSize = Enum.TextTruncate.None, true, 13
			make("UIPadding", value, { PaddingBottom = UDim.new(0, 9) })
		end

		local fill
		if options_.Max and not options_.Graph then
			local track = make("Frame", box, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -8), Size = UDim2.new(1, -18, 0, 4), BackgroundColor3 = "@Control" })
			corner(track, 2)
			fill = make("Frame", track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = "@Accent" })
			corner(fill, 2)
			if options_.Life then Bound[fill] = nil end
		end
		local columns = {}
		if options_.Graph then
			local graph = make("Frame", box, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -7), Size = UDim2.new(1, -18, 0, 26), BackgroundTransparency = 1 })
			for index = 1, GRAPH do
				local column = make("Frame", graph, {
					AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale((index - 1) / GRAPH, 1), Size = UDim2.new(1 / GRAPH, -2, 0, 2),
					BackgroundColor3 = "@Accent", BackgroundTransparency = 0.85 - 0.75 * index / GRAPH,
				})
				corner(column, 2)
				columns[index] = column
			end
		end

		local function write(number)
			local text = type(number) == "number" and short(number) or tostring(number)
			local format = options_.Format
			if type(format) == "function" then text = tostring(ask(format, number) or text) end
			if type(format) == "string" then
				local ok, result = pcall(string.format, format, text)
				text = ok and result or text
			end
			value.Text = text
		end

		function item.paint()
			local new = ask(options_.Value)
			if new == nil then new = "—" end
			if type(new) ~= "number" or new ~= new then
				item.target = nil
				write(new)
				return
			end
			item.target = new
			if not item.shown then item.shown = new write(new) end
			if fill then
				local limit = type(options_.Max) == "function" and ask(options_.Max) or options_.Max
				local share = type(limit) == "number" and limit > 0 and math.clamp(new / limit, 0, 1) or 0
				tween(fill, 0.4, { Size = UDim2.fromScale(share, 1) })
				if options_.Life then tween(fill, 0.4, { BackgroundColor3 = hex("FF6369"):Lerp(hex("3DD68C"), share) }) end
			end
			if options_.Graph then
				table.insert(item.history, new)
				if #item.history > GRAPH then table.remove(item.history, 1) end

				local top, low = -math.huge, math.huge
				for _, old in item.history do top, low = math.max(top, old), math.min(low, old) end
				local margin = math.max((top - low) * 0.35, math.abs(top) * 0.08, 0.5)
				top, low = top + margin * 0.4, low - margin
				for index, column in columns do
					local old = item.history[#item.history - GRAPH + index]
					tween(column, 0.25, { Size = UDim2.new(1 / GRAPH, -2, old and math.clamp((old - low) / (top - low), 0.08, 1) or 0.08, 0) })
				end
			end
		end

		function item.run(passed)
			if not item.target or not item.shown or item.shown == item.target then return end
			local step = (item.target - item.shown) * math.min(1, passed * 9)
			item.shown = math.abs(item.target - item.shown) < 0.05 and item.target or item.shown + step
			write(item.shown)
		end
		function item.remove()
			local index = table.find(items, item)
			if index then table.remove(items, index) end
			release(box)
		end
		if options_.Source and mark then recolor(mark:FindFirstChildOfClass("UIStroke"), "Color", "Accent", true) end
		table.insert(items, item)
		item.paint()
		return item
	end

	local function addLeaderstats()
		local known = {}
		local function add(value)
			if not value:IsA("ValueBase") or known[value] then return end
			known[value] = addItem({
				Name = value.Name, Image = "trophy", Source = value, Order = 500,
				Value = function()
					local now = value.Value
					return typeof(now) == "Instance" and now.Name or (type(now) == "number" or type(now) == "string") and now or tostring(now)
				end,
			})
		end
		local function watch(folder)
			if folder.Name ~= "leaderstats" then return end
			for _, value in folder:GetChildren() do add(value) end
			connect(folder.ChildAdded, add)
			connect(folder.ChildRemoved, function(value)
				if known[value] then known[value].remove() end
				known[value] = nil
			end)
		end
		for _, child in LP:GetChildren() do watch(child) end
		connect(LP.ChildAdded, watch)
	end

	for _, item in options.Items or { "Health", "Speed", "FPS", "Ping", "Players", "Time", "Leaderstats" } do
		if item == "Leaderstats" then
			addLeaderstats()
		elseif type(item) == "table" then
			addItem(item)
		elseif ReadyStats[item] then
			addItem(ReadyStats[item])
		else
			warn("[Noir UI] There is no ready stat named \"" .. tostring(item) .. "\"")
		end
	end

	local function refresh()
		for _, item in table.clone(items) do item.paint() end
	end
	local since = 0
	refresh()
	table.insert(Boards, function(passed)
		if not window.open or not page.Visible then return end
		since += passed
		if since >= rate then
			since = 0
			refresh()
		end
		for _, item in items do
			if item.run then item.run(passed) end
		end
	end)
	return methods(element, {
		AddItem = function(item)
			local added = addItem(item)
			return { Remove = function() added.remove() end }
		end,
		Refresh = refresh,
	})
end

function Section.AddKeybind(section, options)
	local row = newRow(section, options, 100)
	local element = newElement(section, "Keybind", options, row.button)
	local side = rightSide(row)
	local pill, show = keyPill(side, function(key) element.Set(key) end)
	giveValue(element, options.Value, asKey, function(key) show(keyText(key, options.KeyNames)) end)
	table.insert(Binds, {
		get = element.Get,
		began = function(input, processed) fire(options.Pressed, input, processed) end,
	})
	if not UIS.KeyboardEnabled then

		pill.Visible = false
		local run = pushButton(side, "Tap")
		run.Size = UDim2.fromOffset(52, 24)
		run.InputBegan:Connect(function(input)
			if pressed(input) then fire(options.Pressed, input, false) end
		end)
	end
	return element
end

local function matches(item, filter)
	if type(filter) == "string" then return string.find(textOf(item), filter, 1, true) ~= nil end
	return item == filter
end

local function buildList(options, source)
	if type(source) == "function" then source = ask(source) end
	local method = options.Method
	if method then
		local name, arguments = method, {}
		if type(method) == "table" then
			name = method.Method or method[1]
			arguments = method.Args or method.Arguments or { select(method.Method and 1 or 2, unpack(method)) }
			if type(arguments) ~= "table" then arguments = { arguments } end
		end
		source = ask(function()
			local run = type(name) == "function" and name or source[name]
			return run(source, unpack(arguments))
		end)
	elseif typeof(source) == "Instance" then
		source = source:GetChildren()
	elseif typeof(source) == "Enum" then
		source = source:GetEnumItems()
	end

	local items, filter = {}, options.Filter
	for _, item in type(source) == "table" and source or {} do
		local keep = true
		if type(filter) == "table" then
			keep = false
			for index, wanted in filter do
				if index ~= 0 and matches(item, wanted) then keep = true end
			end
			if filter[0] then keep = not keep end
		elseif type(filter) == "function" then
			keep = ask(filter, item)
		elseif filter ~= nil then
			keep = matches(item, filter)
		end
		if keep then table.insert(items, item) end
	end
	if type(options.Sort) == "function" then
		ask(table.sort, items, options.Sort)
	elseif options.Sort then
		table.sort(items, function(a, b) return string.lower(textOf(a)) < string.lower(textOf(b)) end)
	end
	return items
end

local function chooser(row)
	local side = rightSide(row, 2)
	local label = make("TextLabel", side, {
		Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, FontFace = SemiBold, TextSize = 12, LayoutOrder = 1, TextColor3 = "@SubText",
	})
	icon(side, "chevron-down", 13, { LayoutOrder = 2, ImageColor3 = "@SubText" })
	return label
end

local function addPicker(section, options, kind)
	local multi = options.Multi or options.Multiple or options.MultiSelect
	local blank = options.BlankValue or options.NoValueString or options.Nothing or "None"
	local source, items = options.List or {}, nil
	local row = newRow(section, options, 78)
	local value = row.line(blank, 12, "SubText", 2)
	value.TextWrapped, value.TextTruncate, value.AutomaticSize, value.Size = false, Enum.TextTruncate.AtEnd, Enum.AutomaticSize.None, UDim2.new(1, 0, 0, 15)
	local action = chooser(row)
	local element = newElement(section, kind, options, row.button)
	items = buildList(options, source)

	local colors, colorOf, dot, room = options.Colors, nil, nil, nil
	if colors then
		colorOf = function(item)
			local color
			if type(colors) == "function" then color = ask(colors, item) else color = colors[item] or colors[textOf(item)] end
			return typeof(color) == "Color3" and color or nil
		end
		dot = make("Frame", value, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -14, 0.5, 0), Size = UDim2.fromOffset(8, 8), Visible = false })
		corner(dot, 4)
		room = make("UIPadding", value, {})
	end

	local function clean(new)
		if not multi then return new end
		if new == nil then return {} end
		if type(new) ~= "table" then return { new } end
		local copy = {}
		for key, item in new do

			if type(item) == "boolean" and type(key) ~= "number" then item = item and key or nil end
			if item ~= nil and not table.find(copy, item) then table.insert(copy, item) end
		end
		return copy
	end
	local function paint(new)
		local empty = new == nil or (multi and #new == 0)
		action.Text = empty and "Choose" or "Change"
		if empty then
			value.Text = blank
		elseif not multi then
			value.Text = textOf(new)
		elseif type(multi) == "string" then
			value.Text = string.format("%s (%d)", multi, #new)
		else
			local names = {}
			for index, item in new do names[index] = textOf(item) end
			value.Text = table.concat(names, ", ")
		end
		if dot then
			local color = not empty and not multi and colorOf(new) or nil
			dot.Visible = color ~= nil
			room.PaddingLeft = UDim.new(0, color and 14 or 0)
			if color then dot.BackgroundColor3 = color end
		end
	end
	local function changed(new, old)
		if not multi then return end
		old = old or {}
		local function report(item, state)
			fire(state and (options.ItemAdded or options.AddedCallback) or not state and (options.ItemRemoved or options.RemovedCallback), item, new)
			fire(options.ItemChanged or options.ChangedCallback, item, state, new)
		end
		for _, item in new do
			if not table.find(old, item) then report(item, true) end
		end
		for _, item in old do
			if not table.find(new, item) then report(item, false) end
		end
		if #new == 0 and #old > 0 then fire(options.ItemsCleared or options.ClearedCallback, new, old) end
	end
	giveValue(element, options.Value, clean, paint, changed)

	local function selected(item)
		local current = element.Get()
		if multi then return table.find(current, item) ~= nil end
		return current ~= nil and current == item
	end

	function element._find(name)
		for _, item in items do
			if textOf(item) == name then return item end
		end
		return nil
	end

	local images, pictureOf = options.Images, nil
	if type(images) == "function" then
		pictureOf = function(item) return (ask(images, item)) end
	elseif type(images) == "table" then
		pictureOf = function(item) return images[item] or images[textOf(item)] end
	elseif typeof(source) == "Instance" and source:IsA("Players") then
		pictureOf = function(item) return typeof(item) == "Instance" and item:IsA("Player") and avatar(item.UserId) or nil end
	end
	row.button.Activated:Connect(function()
		openList(element, row.button, {
			items = function()

				if type(source) ~= "table" or options.Method then items = buildList(options, source) end
				return items
			end,
			text = textOf, image = pictureOf, color = colorOf, selected = selected, stay = multi, search = kind == "SearchBox", regex = options.RegEx,
			up = options.ScrollUpButton, down = options.ScrollDownButton, noKeys = options.DisablePrecisionScrolling,
			rate = options.ScrollButtonRate or options.ScrollRate,
			pick = function(item)
				if not multi then return element.Set(item) end
				local new = table.clone(element.Get())
				local index = table.find(new, item)
				if index then table.remove(new, index) else table.insert(new, item) end
				return element.Set(new)
			end,
		})
	end)

	local function validate(replacement)
		local current = element.Get()
		if multi then
			local kept = {}
			for _, item in current do
				if table.find(items, item) then table.insert(kept, item) end
			end
			if #kept == #current then return true end
			element.Set(#kept == 0 and replacement or kept)
			return false
		end
		if current == nil or table.find(items, current) then return true end
		element.Set(replacement)
		return false
	end
	return methods(element, {
		UpdateList = function(new, check)
			if new ~= nil then
				source = new
				options.List = new
			end
			items = buildList(options, source)
			if popup and popup.owner == element then closePopup() end
			if check then validate() end
			return items
		end,
		Validate = validate,
	})
end

function Section.AddDropdown(section, options) return addPicker(section, options, "Dropdown") end
function Section.AddSearchBox(section, options) return addPicker(section, options, "SearchBox") end

local Rainbows = {}
do
	local last = 0
	connect(RunService.Heartbeat, function()
		if not next(Rainbows) or os.clock() - last < 1 / 20 then return end
		last = os.clock()
		local color = Color3.fromHSV(last * 0.15 % 1, 0.75, 1)
		for element in Rainbows do element._assign(color, false, "rainbow") end
	end)
end

local function randomColor() return Color3.fromHSV(math.random(), 0.45 + math.random() * 0.5, 0.75 + math.random() * 0.25) end

function Section.AddColorpicker(section, options)
	local row = newRow(section, options, 52)
	local side = rightSide(row)
	local swatch = make("Frame", side, { Size = UDim2.fromOffset(36, 20) })
	corner(swatch, 6)
	stroke(swatch)
	local element = newElement(section, "Colorpicker", options, row.button)
	local refresh

	local first = options.Value
	if options.Random then first = "random" end
	if options.Rainbow then first = "rainbow" end
	giveValue(element, first, function(value, old, origin)
		if origin ~= "rainbow" then Rainbows[element] = value == "rainbow" or nil end
		if value == "random" then return randomColor() end
		if value == "rainbow" then return old or Color3.fromHSV(0, 0.75, 1) end
		if typeof(value) == "BrickColor" then return value.Color end
		if type(value) == "string" then value = fromHex(value) end
		return typeof(value) == "Color3" and value or old or Color3.new(1, 1, 1)
	end, function(value)
		swatch.BackgroundColor3 = value
		if refresh then refresh(value) end
	end)
	methods(element, {
		SetRainbow = function(state)
			if state == nil then state = not Rainbows[element] end
			Rainbows[element] = state or nil
			if refresh then refresh(element.Get()) end
			return state
		end,
	})
	function element._rainbow() return Rainbows[element] == true end

	row.button.Activated:Connect(function()
		local this = openPopup(element, row.button, 212, 214, function() refresh = nil end)
		if not this then return end
		local hue, saturation, brightness = element.Get():ToHSV()

		local square = make("Frame", this.frame, { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 112), Active = true })
		corner(square, 8)
		local function shade(color, from, to, rotation)
			local layer = make("Frame", square, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color })
			corner(layer, 8)
			make("UIGradient", layer, { Transparency = NumberSequence.new(from, to), Rotation = rotation })
		end
		shade(Color3.new(1, 1, 1), 0, 1, 0)
		shade(Color3.new(), 1, 0, 90)
		local function cursor(parent)
			local dot = make("Frame", parent, {
				Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3,
			})
			corner(dot, 6)
			make("UIStroke", dot, { Color = Color3.new(), Transparency = 0.5, Thickness = 1.5 })
			return dot
		end
		local dot = cursor(square)

		local bar = make("Frame", this.frame, {
			Position = UDim2.fromOffset(10, 131), Size = UDim2.new(1, -20, 0, 12), BackgroundColor3 = Color3.new(1, 1, 1), Active = true,
		})
		corner(bar, 6)
		local stops = {}
		for step = 0, 6 do stops[step + 1] = ColorSequenceKeypoint.new(step / 6, Color3.fromHSV(step / 6 % 1, 1, 1)) end
		make("UIGradient", bar, { Color = ColorSequence.new(stops) })
		local pin = cursor(bar)

		local field = inputBox(this.frame, "Hex", { Position = UDim2.fromOffset(10, 152), Size = UDim2.new(1, -20, 0, 24) })
		local random = pushButton(this.frame, "Random")
		random.Position, random.Size = UDim2.fromOffset(10, 182), UDim2.new(0.5, -14, 0, 24)
		local rainbow = pushButton(this.frame, "Rainbow")
		rainbow.Position, rainbow.Size = UDim2.new(0.5, 4, 0, 182), UDim2.new(0.5, -14, 0, 24)

		function refresh(color)
			local h, s, v = color:ToHSV()
			if color ~= Color3.fromHSV(hue, saturation, brightness) then
				hue, saturation, brightness = s > 0 and v > 0 and h or hue, s, v
			end
			square.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
			dot.Position = UDim2.fromScale(saturation, 1 - brightness)
			pin.Position = UDim2.fromScale(hue, 0.5)
			if not field:IsFocused() then field.Text = "#" .. toHex(color) end
			recolor(rainbow, "BackgroundColor3", Rainbows[element] and "Accent" or "Control", true)
			recolor(rainbow, "TextColor3", Rainbows[element] and "Main" or "Text", true)
		end
		local function apply() element.Set(Color3.fromHSV(hue, saturation, brightness)) end
		draggable(square, function(position)
			local at = (Vector2.new(position.X, position.Y) - square.AbsolutePosition) / square.AbsoluteSize
			saturation, brightness = math.clamp(at.X, 0, 1), 1 - math.clamp(at.Y, 0, 1)
			apply()
		end)
		draggable(bar, function(position)
			hue = math.clamp((position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 0.999)
			apply()
		end)
		field.FocusLost:Connect(function()
			local color = fromHex(field.Text)
			if color then element.Set(color) else element.Update() end
		end)
		random.Activated:Connect(function() element.Set("random") end)
		rainbow.Activated:Connect(function() element.SetRainbow() end)
		refresh(element.Get())
	end)
	return element
end

local hasFiles = writefile ~= nil and readfile ~= nil and isfile ~= nil and makefolder ~= nil and isfolder ~= nil

local function safeName(name)
	name = string.gsub(string.gsub(tostring(name or ""), "%.json$", ""), "[%c\\/:%*%?\"<>|]", "_")
	name = string.gsub(string.gsub(name, "^[%s%.]+", ""), "[%s%.]+$", "")
	return name
end
local function pathFor(folder, name) return folder .. "/" .. name .. ".json" end
local function filesIn(folder)
	local names = {}
	if not hasFiles or not listfiles or not isfolder(folder) then return names end
	for _, path in ask(listfiles, folder) or {} do
		local name = string.match(path, "([^/\\]+)%.json$")
		if name then table.insert(names, name) end
	end
	table.sort(names)
	return names
end

local Saved = { Toggle = true, Textbox = true, Slider = true, Keybind = true, Dropdown = true, SearchBox = true, Colorpicker = true }

local function gather(scope, from)
	local data = {}
	for _, element in Order do
		local kind = element.Type
		local keep = Saved[kind]
		if type(scope) == "table" then
			keep = keep and (table.find(scope, element.Flag) ~= nil or scope[element.Flag] == true)
		else
			keep = keep and not element.Parent.Tab.isDesigner
			if from and scope == 1 then keep = keep and element.window == from.window end
			if from and scope == 2 then keep = keep and element.Parent.Tab == from.Parent.Tab end
			if from and scope == 3 then keep = keep and element.Parent == from.Parent end
		end
		if keep then
			local saved = encode(element.Get())
			if element._rainbow and element._rainbow() then saved = { t = "Color3", v = "FFFFFF", rainbow = true } end
			data[element.Flag] = saved
		end
	end
	return data
end
local function collect(scope, from) return HttpService:JSONEncode(gather(scope, from)) end

local function apply(json, raw)
	local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(data) ~= "table" then
		warn("[Noir UI] This is not a saved config")
		return false
	end
	for _, element in table.clone(Order) do
		local saved = data[element.Flag]
		if saved ~= nil and element.Set then
			local value = decode(saved, element)
			if type(saved) == "table" and saved.rainbow then value = "rainbow" end
			ask(raw and element.RawSet or element.Set, value)
		end
	end
	return true
end

local function save(folder, name, scope, from)
	name = safeName(name)
	if name == "" or not hasFiles then return false end
	local json = collect(scope, from)
	local _, ok = ask(function()
		local path = ""
		for part in string.gmatch(folder, "[^/]+") do
			path = path == "" and part or path .. "/" .. part
			if not isfolder(path) then makefolder(path) end
		end
		writefile(pathFor(folder, name), json)
	end)
	return ok
end
local function load(folder, name, raw)
	name = safeName(name)
	if name == "" or not hasFiles or not isfile(pathFor(folder, name)) then return false end
	local json = ask(readfile, pathFor(folder, name))
	return json ~= nil and apply(json, raw)
end
local function giveJSON(json, handler)
	if handler == true then
		if setclipboard then setclipboard(json) end
	else
		fire(handler, json)
	end
	return json
end

function Section.AddPersistence(section, options)
	local folder = safeName(options.Workspace or section.window.Name)
	if folder == "" then folder = "Noir UI" end
	local suffix = options.Suffix and " " .. tostring(options.Suffix) or ""
	local scope = options.Persistive
	if scope == nil then scope = options.Flags end

	local row = newRow(section, options, 134)
	local element = newElement(section, "Persistence", options, row.button)
	local box = inputBox(row.head, "File name", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(126, 26),
	})
	box:FindFirstChildOfClass("UIPadding").PaddingRight = UDim.new(0, 28)
	local open = make("TextButton", row.head, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(28, 26) })
	icon(open, "chevron-down", 13, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })

	local holder, size = buttonLine(row, 2)
	local saveButton, loadButton = pushButton(holder, "Save" .. suffix, true), pushButton(holder, "Load" .. suffix)
	saveButton.Size, loadButton.Size = size, size
	local function report(button, text, back)
		button.Text = text
		task.delay(1.4, function() button.Text = back end)
	end

	giveValue(element, options.Value, function(value) return safeName(value) end, function(value) box.Text = value end)
	box.FocusLost:Connect(function() element.Set(box.Text) end)
	open.Activated:Connect(function()
		openList(element, open, {
			items = function() return filesIn(folder) end,
			text = textOf, selected = function(item) return item == element.Get() end, pick = function(item) element.Set(item) end,
			up = options.ScrollUpButton, down = options.ScrollDownButton, noKeys = options.DisablePrecisionScrolling,
			rate = options.ScrollButtonRate or options.ScrollRate, width = 180,
		})
	end)

	local function saveFile(name)
		name = safeName(name == nil and element.Get() or name)
		if name == "" then return false end
		local path = pathFor(folder, name)
		if options.SaveCallback then ask(options.SaveCallback, path, name) end
		local ok = save(folder, name, scope, element)
		if ok and options.PostSaveCallback then ask(options.PostSaveCallback, path, name) end
		return ok
	end
	local function loadFile(name, raw)
		name = safeName(name == nil and element.Get() or name)
		if name == "" then return false end
		local path = pathFor(folder, name)
		if options.LoadCallback then ask(options.LoadCallback, path, name) end
		local ok = load(folder, name, raw)
		if ok and options.PostLoadCallback then ask(options.PostLoadCallback, path, name) end
		return ok
	end
	saveButton.Activated:Connect(function()
		local ok = saveFile()
		report(saveButton, ok and "Saved ✓" or not hasFiles and "No file access" or element.Get() == "" and "Enter a name" or "Failed", "Save" .. suffix)
	end)
	loadButton.Activated:Connect(function()
		local ok = loadFile()
		report(loadButton, ok and "Loaded ✓" or element.Get() == "" and "Enter a name" or "Not found", "Load" .. suffix)
	end)
	return methods(element, {
		SaveFile = saveFile,
		LoadFile = function(name) return loadFile(name, false) end,
		LoadFileRaw = function(name) return loadFile(name, true) end,
		LoadJSON = function(json) return apply(json, false) end,
		LoadJSONRaw = function(json) return apply(json, true) end,
		GetJSON = function(handler) return giveJSON(collect(scope, element), handler) end,
	})
end

do
	local parent
	if gethui then parent = ask(gethui) end
	gui = Instance.new("ScreenGui")
	gui.Name = HttpService:GenerateGUID(false)
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	if syn and syn.protect_gui then ask(syn.protect_gui, gui) end
	if not parent or not pcall(function() gui.Parent = parent end) then
		if not pcall(function() gui.Parent = service("CoreGui") end) then gui.Parent = LP:WaitForChild("PlayerGui") end
	end
	table.insert(Library.objects, gui)
end

local TAB_HEIGHT, TAB_GAP = 34, 3
local usedTouch = UIS.TouchEnabled and not UIS.MouseEnabled

local createDesigner

local function readTheme(value)
	if Presets[value] then
		local colors = {}
		for index, key in ThemeKeys do colors[key] = Presets[value][index] end
		value = colors
	end
	if type(value) == "string" then value = ask(HttpService.JSONDecode, HttpService, value) end
	if type(value) ~= "table" then return end
	for _, key in ThemeKeys do
		local color = value[key]
		if type(color) == "string" then color = fromHex(color) end
		if typeof(color) == "Color3" then Theme[key] = color end
	end
	updatecolors()
end

local function createSection(tab, options)
	options = options or {}
	local window = tab.window
	local side = string.lower(tostring(options.Side or "Left")) == "right" and "Right" or "Left"
	local section = { Name = tostring(options.Name or "Section"), Side = side, Options = options, Tab = tab, Parent = tab, window = window, rows = 0 }

	local card = make("Frame", nil, {
		Name = section.Name, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = "@Card",
		LayoutOrder = #tab.sections + 1, BackgroundTransparency = 0.42,
	})
	corner(card, 13)
	stroke(card, 0.35)
	pad(card, 8, 8).PaddingBottom = UDim.new(0, 6)
	list(card, 0).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local title = make("TextButton", card, {
		Size = UDim2.new(1, 0, 0, 24), Text = section.Name, TextSize = 14, FontFace = Bold, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1,
	})
	pad(title, 6, 0)
	if options.Image then
		title:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 28)
		icon(title, options.Image, 15, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -22, 0.5, 0), ImageColor3 = "@SubText" })
	end

	local fold = make("Frame", card, {
		Size = UDim2.new(1, 4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = 2,
	})
	local gap = pad(fold, 2, 2)
	gap.PaddingTop = UDim.new(0, 8)
	section.body = make("Frame", fold, {
		Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = "@Inner",
		BackgroundTransparency = 0.38,
	})
	corner(section.body, 10)
	stroke(section.body, 0.55)
	list(section.body, 0)
	section.Instance = card

	local arrow = icon(title, "chevron-down", 14, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), ImageColor3 = "@SubText" })
	local turn = 0
	local function collapse(state, instant)
		state = not not state
		if state == (section.Collapsed or false) then return state end
		section.Collapsed = state
		closePopup()
		turn += 1
		local this, scale = turn, math.max(window.root:FindFirstChildOfClass("UIScale").Scale, 0.01)
		local now, full = fold.AbsoluteSize.Y / scale, section.body.AbsoluteSize.Y / scale + 10
		local goal = { Size = UDim2.new(1, 4, 0, state and 0 or full) }
		local shift = { PaddingTop = UDim.new(0, state and -22 or 8) }
		fold.AutomaticSize = Enum.AutomaticSize.None
		if instant then
			fold.Size, gap.PaddingTop, arrow.Rotation = goal.Size, shift.PaddingTop, state and -90 or 0
			if not state then fold.AutomaticSize, fold.Size = Enum.AutomaticSize.Y, UDim2.new(1, 4, 0, 0) end
			return state
		end
		fold.Size = UDim2.new(1, 4, 0, now)

		local info = TweenInfo.new(math.clamp(0.32 + full / 2200, 0.35, 0.55), Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
		TweenService:Create(gap, info, shift):Play()
		TweenService:Create(arrow, info, { Rotation = state and -90 or 0 }):Play()
		local move = TweenService:Create(fold, info, goal)
		move.Completed:Connect(function()

			if turn == this and not state then fold.AutomaticSize, fold.Size = Enum.AutomaticSize.Y, UDim2.new(1, 4, 0, 0) end
		end)
		move:Play()
		return state
	end
	title.Activated:Connect(function() collapse(not section.Collapsed) end)

	local definitions = { SetCollapsed = collapse }
	for name, add in Section do
		local short = string.sub(name, 4)
		local function run(...) return add(section, ...) end
		for _, alias in { name, "Create" .. short, "New" .. short, short } do definitions[alias] = run end
	end
	methods(section, definitions)
	table.insert(tab.sections, section)
	tab.place()
	if options.Collapsed then collapse(true, true) end
	return section
end

local function createTab(window, options, isDesigner)
	options = options or {}
	local tab = { Name = tostring(options.Name or "Tab"), Options = options, Parent = window, window = window, Flags = {}, sections = {}, isDesigner = isDesigner }

	local button = make("TextButton", window.tabList, {
		Name = tab.Name, Size = UDim2.new(1, 0, 0, TAB_HEIGHT), LayoutOrder = isDesigner and 1e6 or #window.tabs + 1,
	})
	local picture = icon(button, options.Image or "circle", 16, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0) })
	local label = make("TextLabel", button, {
		Position = UDim2.fromOffset(37, 0), Size = UDim2.new(1, -43, 1, 0), Text = tab.Name, FontFace = SemiBold,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	tab.Instance, tab.label, tab.picture = button, label, picture

	local page = make("Frame", window.pages, { Name = tab.Name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local columns = make("Frame", page, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })

	local banner = options.Banner
	if banner then
		if type(banner) ~= "table" then banner = { Image = banner } end
		banner.frame = make("Frame", page, { Size = UDim2.new(1, -4, 0, 92), Position = UDim2.fromOffset(1, 1), BackgroundColor3 = "@Card" })
		corner(banner.frame, 13)
		local cover = make("ImageLabel", banner.frame, { Size = UDim2.fromScale(1, 1), Image = image(banner.Image or "game"), ScaleType = Enum.ScaleType.Crop })
		corner(cover, 13)
		local shade = make("Frame", banner.frame, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = "@Main", ZIndex = 2 })
		corner(shade, 13)
		stroke(shade, 0.35)
		make("UIGradient", shade, { Transparency = NumberSequence.new(0.02, 0.72), Rotation = 12 })
		local left = 16
		if banner.Avatar then
			left = 82
			local photo = tile(shade, "me", 54, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0) }, 27)
			local ring = photo:FindFirstChildOfClass("UIStroke")
			ring.Thickness, ring.Transparency = 2, 0.15
			recolor(ring, "Color", "Accent", true)
		end
		local function line(text, size, face, key, y)
			setText(make("TextLabel", shade, {
				Position = UDim2.new(0, left, 0.5, y), Size = UDim2.new(1, -left - 14, 0, 22), TextSize = size, FontFace = face,
				TextColor3 = "@" .. key, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			}), text)
		end
		line(banner.Title or tab.Name, 19, Bold, "Text", -21)
		line(banner.Text, 12, Medium, "SubText", 1)
	end
	local function column(right)
		local scroll = make("ScrollingFrame", columns, {
			AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.fromScale(right and 1 or 0, 0), Size = UDim2.new(0.5, -4, 1, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
		})
		pad(scroll, 1, 1).PaddingRight = UDim.new(0, 4)
		list(scroll, 10)
		return scroll
	end
	local left, right = column(false), column(true)
	tab.page = page

	function tab.place()
		if banner then
			banner.frame.Visible = window.tall
			local top = window.tall and 102 or 0
			columns.Position, columns.Size = UDim2.fromOffset(0, top), UDim2.new(1, 0, 1, -top)
		end
		local both = false
		for _, section in tab.sections do
			local toRight = section.Side == "Right" and not window.single
			section.Instance.Parent = toRight and right or left
			both = both or toRight
		end
		right.Visible = both
		left.Size = both and UDim2.new(0.5, -4, 1, 0) or UDim2.fromScale(1, 1)
	end
	function tab.setSelected(state, instant)
		page.Visible = state
		recolor(label, "TextColor3", state and "Text" or "SubText", instant)
		recolor(picture, "ImageColor3", state and "Text" or "SubText", instant)
		if state and not instant then
			page.Position = UDim2.fromOffset(0, 18)
			tween(page, 0.4, { Position = UDim2.new() })
			picture.Size = UDim2.fromOffset(12, 12)
			TweenService:Create(picture, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(16, 16) }):Play()
		end
	end
	function tab.scrollTo(object)
		local scroll = object:FindFirstAncestorOfClass("ScrollingFrame")
		if not scroll then return end
		local offset = object.AbsolutePosition.Y - scroll.AbsolutePosition.Y - 40
		local limit = math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y)
		scroll.CanvasPosition = Vector2.new(0, math.clamp(scroll.CanvasPosition.Y + offset, 0, limit))
	end

	button.Activated:Connect(function() window.select(tab) end)
	button.MouseEnter:Connect(function() if window.current ~= tab then recolor(label, "TextColor3", "Text") end end)
	button.MouseLeave:Connect(function() if window.current ~= tab then recolor(label, "TextColor3", "SubText") end end)

	methods(tab, {
		CreateSection = function(section) return createSection(tab, section) end,
		AddSection = function(section) return createSection(tab, section) end,
		Select = function() window.select(tab) end,
	})

	local last = window.tabs[#window.tabs]
	table.insert(window.tabs, last and last.isDesigner and #window.tabs or #window.tabs + 1, tab)
	tab.setSelected(false, true)
	if not window.current or (window.current.isDesigner and not window.touched) then window.select(tab, true) else window.moveSlider(true) end
	return tab
end

local EffectNames = { "None", "Stars", "Snow", "Petals", "Rain", "Bubbles", "Embers", "Fireflies", "Code" }
local Effects = {}
do
	local function between(low, high) return low + math.random() * (high - low) end

	local function dot(parent, width, height, key, transparency)
		local object = make("Frame", parent, {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(width, height), BackgroundColor3 = "@" .. key, BackgroundTransparency = transparency,
		})
		make("UICorner", object, { CornerRadius = UDim.new(1, 0) })
		return object
	end

	local function drift(p, passed, now)
		p.x += p.vx * passed
		p.y += p.vy * passed
		if p.y > 1.12 and p.vy > 0 then p.x, p.y = math.random(), -0.1 end
		if p.y < -0.12 and p.vy < 0 then p.x, p.y = math.random(), 1.1 end
		if p.x < -0.1 then p.x = 1.08 elseif p.x > 1.1 then p.x = -0.08 end
		p.object.Position = UDim2.fromScale(p.x + math.sin(now * p.pace + p.phase) * p.sway, p.y)
	end

	Effects.Snow = { count = 46, step = drift, make = function(parent, p)
		local size = between(2, 5.5)
		p.vy, p.vx, p.sway = 0.02 + size * 0.016, between(-0.01, 0.015), 0.012
		return dot(parent, size, size, "Text", between(0.15, 0.6))
	end }
	Effects.Petals = { count = 26, make = function(parent, p)
		p.width = between(8, 13)
		p.vy, p.vx, p.sway, p.spin = between(0.05, 0.1), between(0.015, 0.045), 0.025, between(-70, 70)
		return dot(parent, p.width, p.width * 0.6, "Accent", between(0.1, 0.5))
	end, step = function(p, passed, now)
		drift(p, passed, now)
		p.object.Rotation = p.phase * 57 + now * p.spin

		p.object.Size = UDim2.fromOffset(p.width, p.width * (0.18 + 0.45 * math.abs(math.cos(now * p.pace * 1.4 + p.phase))))
	end }
	Effects.Rain = { count = 54, step = drift, make = function(parent, p)
		p.vy, p.sway = between(0.9, 1.5), 0
		p.vx = -p.vy * 0.13
		local object = dot(parent, 1, between(12, 26), "Accent", between(0.45, 0.8))
		object.Rotation = 11
		return object
	end }
	Effects.Bubbles = { count = 24, step = drift, make = function(parent, p)
		local size = between(5, 20)
		p.vy, p.vx, p.sway = -between(0.03, 0.09), 0, 0.014
		local object = dot(parent, size, size, "Accent", 0.9)
		make("UIStroke", object, { Color = "@Accent", Transparency = between(0.3, 0.65), Thickness = 1.2 })
		dot(object, size * 0.2, size * 0.2, "Text", 0.25).Position = UDim2.fromScale(0.32, 0.3)
		return object
	end }
	Effects.Embers = { count = 34, make = function(parent, p)
		local size = between(2, 4.5)
		p.vy, p.vx, p.sway = -between(0.05, 0.17), between(-0.01, 0.02), 0.02
		return dot(parent, size, size, "Accent", 0)
	end, step = function(p, passed, now)
		drift(p, passed, now)

		p.object.BackgroundTransparency = math.clamp(0.95 - p.y * 0.85 + math.sin(now * 9 + p.phase * 3) * 0.12, 0, 1)
	end }
	Effects.Fireflies = { count = 18, make = function(parent, p)
		p.left, p.top = math.random(), math.random()
		local object = dot(parent, 4, 4, "Accent", 0)
		p.halo = dot(object, 16, 16, "Accent", 0.8)
		p.halo.Position = UDim2.fromScale(0.5, 0.5)
		return object
	end, step = function(p, _, now)
		local time = now * p.pace * 0.35 + p.phase
		p.object.Position = UDim2.fromScale(p.left + math.sin(time) * 0.09 + math.sin(time * 2.3) * 0.03, p.top + math.cos(time * 1.3) * 0.1)
		local light = math.max(0, math.sin(now * p.pace + p.phase * 2))
		p.object.BackgroundTransparency, p.halo.BackgroundTransparency = 1 - light, 1 - light * 0.22
	end }
	Effects.Stars = { count = 60, make = function(parent, p, index)
		if index == 1 then
			p.start = 1.5
			local object = make("Frame", parent, { AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(90, 2), Rotation = 24, BackgroundColor3 = "@Text", BackgroundTransparency = 1 })
			make("UIGradient", object, { Transparency = NumberSequence.new(1, 0) })
			return object
		end
		local size = math.random() < 0.15 and 3 or between(1, 2)
		return dot(parent, size, size, math.random() < 0.3 and "Accent" or "Text", 0)
	end, step = function(p, passed, now)
		if not p.start then
			p.object.Position = UDim2.fromScale(p.x, p.y)
			p.object.BackgroundTransparency = 0.5 + math.sin(now * p.pace * 1.3 + p.phase) * 0.45
			return
		end
		p.start -= passed
		if p.start > 0 then return end
		local share = -p.start / 0.8
		p.object.Position = UDim2.new(p.x * 0.7, share * 380, p.y * 0.5, share * 170)
		p.object.BackgroundTransparency = math.clamp(math.abs(share - 0.4) * 2, 0, 1)
		if share >= 1 then
			p.start, p.x, p.y = between(2, 6), math.random(), math.random()
			p.object.BackgroundTransparency = 1
		end
	end }
	Effects.Code = { count = 26, make = function(parent, p, index)
		p.vy, p.vx, p.sway, p.signs, p.fresh = between(0.1, 0.3), 0, 0, {}, 0
		p.x = index / 26
		for line = 1, math.random(6, 12) do p.signs[line] = noise() end
		return make("TextLabel", parent, {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 160), Font = Enum.Font.Code, TextSize = 12, TextColor3 = "@Accent", RichText = true,
			TextYAlignment = Enum.TextYAlignment.Bottom, TextTransparency = 0.1,
		})
	end, step = function(p, passed, now)
		local column = p.x
		drift(p, passed, now)
		p.x = column
		p.fresh -= passed
		if p.fresh > 0 then return end
		p.fresh = 0.12
		p.signs[math.random(#p.signs)] = noise()
		local lines = {}
		for line, sign in p.signs do
			lines[line] = string.format('<font transparency="%.2f">%s</font>', 1 - line / #p.signs, escape(sign))
		end
		p.object.Text = table.concat(lines, "\n")
	end }
end

local onEffect = {}

local function giveEffects(window, holder)
	local particles, layer = {}, nil
	window.effect = "None"
	function window.setEffect(name)
		if not table.find(EffectNames, name) or name == window.effect then return end
		window.effect = name
		release(layer)
		layer, particles = nil, {}
		local effect = Effects[name]
		holder.Visible = effect ~= nil
		if not effect then return end
		layer = make("Frame", holder, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		for index = 1, effect.count do
			local p = { x = math.random(), y = math.random(), vx = 0, vy = 0, sway = 0, pace = 0.7 + math.random() * 1.3, phase = math.random() * 6.28 }
			p.object = effect.make(layer, p, index)
			table.insert(particles, p)
		end
		holder.GroupTransparency = 1
		tween(holder, 1.2, { GroupTransparency = 0 })
	end
	connect(RunService.Heartbeat, function(passed)
		local effect = Effects[window.effect]
		if not effect or not window.root.Visible then return end
		local now = os.clock()
		for _, p in particles do effect.step(p, math.min(passed, 0.1), now) end
	end)
end

local function setEffect(name)
	for _, window in Windows do window.setEffect(name) end
	for _, handler in onEffect do handler(name) end
end

local onTheme = {}
local function wear(colors, effect, origin)
	for _, key in ThemeKeys do Theme[key] = colors[key] or Theme[key] end
	local window = Windows[1]
	if window then
		origin = origin or window.root.AbsolutePosition + window.root.AbsoluteSize / 2
		spreadcolors(origin)
		for _, each in Windows do each.ripple(origin) end
	else
		updatecolors()
	end
	for _, handler in onTheme do handler() end
	if effect then setEffect(effect) end
end
local function presetColors(name)
	local colors = {}
	for index, key in ThemeKeys do colors[key] = hex(Presets[name][index]) end
	return colors
end

local function randomTheme()
	local hue = math.random()
	local steps = { 0, 0, 0.5, 0.33, -0.33, 0.08, -0.08 }
	local accent = (hue + steps[math.random(#steps)]) % 1
	local depth = 0.16 + math.random() * 0.24
	if hue > 0.09 and hue < 0.3 then depth *= 0.45 end
	local function tone(saturation, brightness) return Color3.fromHSV(hue, saturation, brightness) end
	return {
		Main = tone(depth, 0.055), Card = tone(depth, 0.145), Inner = tone(depth, 0.085), Outline = tone(depth, 0.27), Control = tone(depth, 0.235),
		Accent = Color3.fromHSV(accent, 0.35 + math.random() * 0.4, 1), Text = tone(0.03, 0.99), SubText = tone(0.17, 0.66),
	}, EffectNames[math.random(2, #EffectNames)]
end
local function setTheme(name)
	if Presets[name] then return wear(presetColors(name), PresetEffects[name]) end
	if name == "Random" then
		local colors, effect = randomTheme()
		return wear(colors, effect)
	end
	readTheme(name)
	for _, handler in onTheme do handler() end
end

local function createWindow(options)
	options = options or {}
	local window = { Name = tostring(options.Name or "Window Name"), Options = options, Flags = {}, tabs = {}, scale = 1, open = true }
	local full = options.Size
	if typeof(full) == "UDim2" then full = Vector2.new(full.X.Offset, full.Y.Offset) end
	if typeof(full) ~= "Vector2" then full = Vector2.new(740, 490) end

	local designer
	for _, value in { options.Theme or false, options.DefaultTheme or false, options.Themeable or false } do
		if type(value) == "string" then
			readTheme(value)
		elseif type(value) == "table" then
			designer = value
			readTheme(value.Theme or value.DefaultTheme)
			if value[ThemeKeys[1]] then readTheme(value) end
		elseif value == true then
			designer = designer or {}
		end
	end

	setShape(options.Shape)

	local root = make("Frame", gui, {
		Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = "@Main",
		BackgroundTransparency = 0.02, Active = true, ZIndex = 10,
	})
	corner(root, 16)

	local rim = make("UIStroke", root, { Color = "@Accent", Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local rimLight = make("UIGradient", rim, {
		Rotation = 35,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.35, 0.78), NumberSequenceKeypoint.new(0.65, 0.78), NumberSequenceKeypoint.new(1, 0.25),
		}),
	})
	TweenService:Create(rimLight, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 395 }):Play()
	local scaler = make("UIScale", root)
	local backdrop = make("ImageLabel", root, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, Visible = false, ZIndex = 0 })
	corner(backdrop, 16)
	window.Instance, window.root, window.backdrop = root, root, backdrop

	local glare = make("CanvasGroup", root, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Visible = options.Glare ~= false })
	corner(glare, 16)
	window.glare = glare
	local function spot(size, strength, from, to, time)
		local center = make("Frame", glare, { Position = from, BackgroundTransparency = 1 })
		local rings = 26
		for ring = 1, rings do
			local share = ring / rings
			local circle = make("Frame", center, {
				AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size * share, size * share), BackgroundColor3 = "@Accent",
				BackgroundTransparency = 1 - strength / rings * (1.6 - share * 1.2),
			})
			make("UICorner", circle, { CornerRadius = UDim.new(0.5, 0) })
		end
		TweenService:Create(center, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = to }):Play()
	end
	spot(620, 0.42, UDim2.fromScale(0.42, 0.08), UDim2.fromScale(0.6, 0.3), 11)
	spot(520, 0.36, UDim2.fromScale(0.98, 0.6), UDim2.fromScale(0.78, 0.86), 14)
	spot(440, 0.28, UDim2.fromScale(0.12, 0.95), UDim2.fromScale(0.34, 0.7), 17)

	local ray = make("Frame", glare, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.4, 0.5), Size = UDim2.new(0, 170, 2.4, 0), Rotation = 24, BackgroundColor3 = "@Text",
	})
	make("UIGradient", ray, {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(1, 1) }),
	})

	local weather = make("CanvasGroup", root, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Visible = false })
	corner(weather, 16)
	giveEffects(window, weather)
	local rings = make("CanvasGroup", root, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Visible = false })
	corner(rings, 16)
	function window.ripple(origin)
		local place = (origin - root.AbsolutePosition) / window.scale
		local ring = make("Frame", rings, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(place.X, place.Y), BackgroundTransparency = 0.8, BackgroundColor3 = Theme.Accent })
		make("UICorner", ring, { CornerRadius = UDim.new(1, 0) })
		local line = make("UIStroke", ring, { Color = Theme.Accent, Thickness = 3 })
		rings.Visible = true
		local info = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(ring, info, { Size = UDim2.fromOffset(1700, 1700), BackgroundTransparency = 1 }):Play()
		TweenService:Create(line, info, { Transparency = 1 }):Play()
		task.delay(1.05, function()
			release(ring)
			if not unloaded then rings.Visible = rings:FindFirstChildOfClass("Frame") ~= nil end
		end)
	end

	local body = make("Frame", root, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 })

	local veil = make("Frame", root, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = "@Main", BackgroundTransparency = 1, ZIndex = 3 })
	corner(veil, 16)
	make("TextButton", root, { Size = UDim2.new(), Modal = true })

	local bar = make("Frame", body, { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, Active = true })
	local logo = options.Image or options.Icon or "moon"
	local isPhoto = not Glyphs[image(logo)]
	local function logoIn(parent, glyphSize, photoSize, radius, properties)
		local label = icon(parent, logo, isPhoto and photoSize or glyphSize, properties)
		if isPhoto then
			Bound[label] = nil
			label.ImageColor3 = Color3.new(1, 1, 1)
			label.ScaleType = Enum.ScaleType.Crop
			corner(label, radius)
		end
		return label
	end

	local mark = logoIn(veil, 30, 76, 16, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1 })
	local spin = isPhoto and 0 or 90

	local heading = make("Frame", bar, { BackgroundTransparency = 1 })
	local headIcon = tile(heading, "circle", 34, { Position = UDim2.fromOffset(-4, 10), BackgroundTransparency = 1 })
	release(headIcon:FindFirstChildOfClass("UIStroke"))
	local headName = make("TextLabel", heading, {
		Position = UDim2.fromOffset(36, 10), Size = UDim2.new(1, -36, 0, 19), TextSize = 16, FontFace = Bold, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local headText = make("TextLabel", heading, {
		Position = UDim2.fromOffset(36, 29), Size = UDim2.new(1, -36, 0, 14), TextSize = 11, TextColor3 = "@SubText", TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local watermark = make("ImageLabel", glare, {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 26, 1, 34), Size = UDim2.fromOffset(250, 250), Rotation = -12, ImageTransparency = 0.93,
		ImageColor3 = "@Accent",
	})

	local function barButton(name, offset)
		local button = make("TextButton", bar, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, offset, 0.5, 0), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = "@Control",
		})
		corner(button, 10)
		local picture = icon(button, name, 17, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = "@Text", ImageTransparency = 0.2 })
		button.MouseEnter:Connect(function()
			tween(button, 0.15, { BackgroundTransparency = 0.4 })
			tween(picture, 0.15, { ImageTransparency = 0 })
		end)
		button.MouseLeave:Connect(function()
			tween(button, 0.25, { BackgroundTransparency = 1 })
			tween(picture, 0.25, { ImageTransparency = 0.2 })
		end)
		return button
	end
	local searchButton, minimize, close = barButton("search", -84), barButton("minus", -47), barButton("x", -10)

	local sidebar = make("Frame", body, { Position = UDim2.fromOffset(10, 10), BackgroundColor3 = "@Card", BackgroundTransparency = 0.42 })
	corner(sidebar, 13)
	stroke(sidebar, 0.35)

	local hero = make("Frame", sidebar, { BackgroundTransparency = 1, Active = true, ZIndex = 2 })
	local cover
	if isPhoto then
		cover = make("ImageLabel", hero, { Size = UDim2.fromScale(1, 1), Image = image(logo), ScaleType = Enum.ScaleType.Crop })
		corner(cover, 13)
		make("UIGradient", cover, {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.06), NumberSequenceKeypoint.new(0.78, 0.72), NumberSequenceKeypoint.new(1, 1),
			}),
		})
	end
	local badge = tile(hero, logo, 34, { Position = UDim2.fromOffset(6, 6) })
	local title = make("TextLabel", hero, {
		Text = window.Name, FontFace = Bold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2,
	})
	local tabScroll = make("ScrollingFrame", sidebar, {
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0,
	})
	local slider = make("Frame", tabScroll, { Size = UDim2.new(1, 0, 0, TAB_HEIGHT), BackgroundColor3 = "@Control", BackgroundTransparency = 0.5, Visible = false })
	corner(slider, 9)
	stroke(slider, 0.3)
	corner(make("Frame", slider, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(3, 16), BackgroundColor3 = "@Accent" }), 2)
	window.tabList = make("Frame", tabScroll, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 2 })
	list(window.tabList, TAB_GAP)

	if options.HideName ~= nil then hideName(options.HideName ~= false) end
	local card = make("TextButton", sidebar, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(1, -12, 0, 44), BackgroundColor3 = "@Control", BackgroundTransparency = 0.7 })
	corner(card, 10)
	local showUser = options.User ~= false
	local photo = showUser and tile(card, "me", 30, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0) }, 15) or nil
	local textLeft = showUser and 45 or 10
	local userName = make("TextLabel", card, {
		Position = UDim2.fromOffset(textLeft, 7), Size = UDim2.new(1, -textLeft - (showUser and 26 or 6), 0, 16), TextSize = 12, FontFace = Bold,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	setText(userName, showUser and "{name}" or window.Name)
	local eye
	if showUser then

		eye = icon(card, nameHidden and "eye-off" or "eye", 13, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), ImageColor3 = "@SubText" })
		table.insert(onNameHidden, function(state) eye.Image = image(state and "eye-off" or "eye") end)
		card.Activated:Connect(function() hideName(not nameHidden) end)
		card.MouseEnter:Connect(function()
			tween(card, 0.2, { BackgroundTransparency = 0.45 })
			recolor(eye, "ImageColor3", "Text")
		end)
		card.MouseLeave:Connect(function()
			tween(card, 0.3, { BackgroundTransparency = 0.7 })
			recolor(eye, "ImageColor3", "SubText")
		end)
	end
	local footer = make("TextLabel", card, {
		Position = UDim2.fromOffset(textLeft, 23), Size = UDim2.new(1, -textLeft - 6, 0, 13), TextSize = 10, TextColor3 = "@SubText",
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	window.pages = make("Frame", body, { BackgroundTransparency = 1, ClipsDescendants = true })

	function window.moveSlider(instant)
		local index = table.find(window.tabs, window.current)
		slider.Visible = index ~= nil
		if not index then return end
		local goal = UDim2.fromOffset(0, (index - 1) * (TAB_HEIGHT + TAB_GAP))
		if instant then slider.Position = goal else tween(slider, 0.28, { Position = goal }) end
	end
	function window.refreshHeader()
		local tab = window.current
		if not tab then return end
		headName.Text = tab.Name

		headText.Text = tostring(tab.Options.Description or "")
		headText.Visible = headText.Text ~= ""
		headName.Position = UDim2.fromOffset(headName.Position.X.Offset, headText.Visible and 10 or 17)
	end
	function window.select(tab, instant)
		if not instant then window.touched = true end
		if window.current == tab then return end
		closePopup()
		if window.current then window.current.setSelected(false) end
		window.current = tab
		tab.setSelected(true, instant)
		local source = tab.Options.Image or "circle"
		local picture = fillTile(headIcon, source)
		if Glyphs[image(source)] then picture.Size = UDim2.fromOffset(22, 22) end
		watermark.Image = Glyphs[image(source)] and image(source) or ""
		window.refreshHeader()
		if not instant then
			local pop = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local goal = picture.Size
			picture.Size, picture.Rotation = UDim2.new(), -60
			TweenService:Create(picture, pop, { Size = goal, Rotation = 0 }):Play()
			for index, label in { headName, headText } do
				label.Position, label.TextTransparency = UDim2.fromOffset(50, label.Position.Y.Offset), 1
				TweenService:Create(label, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, index * 0.04), {
					Position = UDim2.fromOffset(36, label.Position.Y.Offset), TextTransparency = 0,
				}):Play()
			end
			watermark.Position = UDim2.new(1, 26, 1, 70)
			tween(watermark, 0.7, { Position = UDim2.new(1, 26, 1, 34) })
		end
		window.moveSlider(instant)
	end

	local toggleKey = options.ToggleKey == nil and Enum.KeyCode.RightShift or asKey(options.ToggleKey)
	local opener = make("TextButton", gui, {
		Name = "Opener", Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0, 16, 0.32, 0), BackgroundColor3 = "@Card", BackgroundTransparency = 0.05,
		ZIndex = 60, Visible = false,
	})
	corner(opener, 24)
	stroke(opener)
	logoIn(opener, 21, 48, 24, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })

	local function updateOpener(minimized)
		local always = options.MobileButton
		if always == nil then always = usedTouch end
		opener.Visible = always or (minimized and not window.open) or false
	end
	local function setFooter()
		if options.Footer then
			footer.Text = tostring(options.Footer)
		elseif usedTouch then
			footer.Text = "Round button hides"
		else
			footer.Text = toggleKey and keyText(toggleKey) .. " to hide" or ""
		end
	end

	local size, turn, growing = Vector2.zero, 0, false
	local function sweep()
		ray.Position = UDim2.fromScale(-0.4, 0.5)
		TweenService:Create(ray, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = UDim2.fromScale(1.4, 0.5) }):Play()
	end
	local function settle()
		growing = false
		body.Visible, body.Position = true, UDim2.new()
		mark.ImageTransparency = 1
		scaler.Scale = window.scale
		root.Size = UDim2.fromOffset(size.X, size.Y)
	end

	local function ease(object, time, style, direction, goal)
		TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle[style], Enum.EasingDirection[direction]), goal):Play()
	end
	local function begin(quick)
		turn += 1
		local this, pace = turn, quick and 0.45 or 1
		return pace, function(time)
			task.wait(time * pace)
			return turn == this and not unloaded
		end
	end
	local function grow(quick)
		local pace, wait = begin(quick)
		growing = true
		if not root.Visible then
			body.Visible = false
			root.Size = UDim2.fromOffset(76, 76)
			veil.BackgroundTransparency = 0
			mark.Rotation, mark.ImageTransparency = -spin, 1
			scaler.Scale = 0
			root.Visible = true
			ease(scaler, 0.5 * pace, "Back", "Out", { Scale = window.scale })
			ease(mark, 0.5 * pace, "Back", "Out", { Rotation = 0, ImageTransparency = 0 })
			if not wait(0.65) then return end
		elseif not body.Visible then
			tween(mark, 0.15, { Rotation = 0, ImageTransparency = 0 })
		end
		tween(scaler, 0.3 * pace, { Scale = window.scale })
		tween(root, 0.6 * pace, { Size = UDim2.fromOffset(size.X, size.Y) })
		if not wait(0.28) then return end
		tween(mark, 0.25 * pace, { ImageTransparency = 1 })
		if not wait(0.22) then return end
		body.Visible, body.Position = true, UDim2.fromOffset(0, 22)
		tween(body, 0.6 * pace, { Position = UDim2.new() })
		tween(veil, 0.5 * pace, { BackgroundTransparency = 1 })
		sweep()
		for index, tab in window.tabs do
			local info = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, index * 0.045 * pace)
			tab.label.TextTransparency, tab.label.Position = 1, UDim2.fromOffset(57, 0)
			tab.picture.ImageTransparency = 1
			TweenService:Create(tab.label, info, { TextTransparency = 0, Position = UDim2.fromOffset(37, 0) }):Play()
			TweenService:Create(tab.picture, info, { ImageTransparency = 0 }):Play()
		end
		if wait(0.6) then settle() end
	end
	local function shrink(quick)
		local pace, wait = begin(quick)
		growing = true
		sweep()
		tween(body, 0.4 * pace, { Position = UDim2.fromOffset(0, 22) })
		tween(veil, 0.3 * pace, { BackgroundTransparency = 0 })
		if not wait(0.24) then return end
		body.Visible = false
		mark.Rotation = 0
		tween(mark, 0.3 * pace, { ImageTransparency = 0 })
		ease(root, 0.5 * pace, "Quint", "InOut", { Size = UDim2.fromOffset(76, 76) })
		if not wait(0.56) then return end
		ease(scaler, 0.38 * pace, "Back", "In", { Scale = 0 })
		ease(mark, 0.38 * pace, "Back", "In", { Rotation = spin, ImageTransparency = isPhoto and 0 or 1 })
		if not wait(0.4) then return end
		root.Visible = false
	end

	function window.setOpen(state, minimized)
		if window.closing then return end
		window.open = state
		closePopup()
		updateOpener(minimized)
		task.spawn(state and grow or shrink, true)
	end

	function window.close()
		if window.closing then return end
		window.closing, window.open = true, false
		closePopup()
		opener.Visible = false
		shrink(false)
		Library.Unload()
	end
	function window.setKey(key)
		toggleKey = key
		setFooter()
	end
	function window.getKey() return toggleKey end
	table.insert(Binds, { get = window.getKey, began = function() window.setOpen(not window.open) end })

	local openerMoved = false
	do
		local from
		draggable(opener, function(position, start)
			if position == start then from = opener.AbsolutePosition - gui.AbsolutePosition end
			local delta = position - start
			if not from or delta.Magnitude <= 5 then return end
			local area = gui.AbsoluteSize
			openerMoved = true
			opener.Position = UDim2.fromOffset(
				math.clamp(from.X + delta.X, 0, math.max(0, area.X - 48)), math.clamp(from.Y + delta.Y, 0, math.max(0, area.Y - 48)))
		end, function(moved)
			if not moved then window.setOpen(not window.open) end
		end)
	end

	local center, lift = Vector2.zero, 0
	local function moveTo(offset)
		local area = gui.AbsoluteSize

		local halfWidth, halfHeight = size.X * window.scale / 2, size.Y * window.scale / 2
		local x = math.max(0, area.X / 2 + halfWidth - 120)
		local top, bottom = halfHeight - area.Y / 2, area.Y / 2 + halfHeight - 54
		center = Vector2.new(math.clamp(offset.X, -x, x), math.clamp(offset.Y, math.min(top, 0), math.max(bottom, 0)))
		root.Position = UDim2.new(0.5, center.X, 0.5, center.Y - lift)
	end
	local function layout()
		local area = gui.AbsoluteSize
		if area.X < 1 or area.Y < 1 then return end
		closePopup()
		window.scale = options.Scale or (area.Y >= 1300 and math.min(area.Y / 1200, 2) or 1)

		if not options.Scale and area.Y < 330 then window.scale = math.max(0.7, area.Y / 330) end
		if not growing then scaler.Scale = window.scale end
		local width = math.min(full.X, area.X / window.scale - 16)
		local height = math.min(full.Y, area.Y / window.scale - 16)
		if usedTouch and options.MobileButton ~= false then

			if area.X > area.Y then
				width = math.min(width, area.X / window.scale - 128)
			else
				height = math.min(math.max(full.Y, 620), area.Y / window.scale - 140)
			end
		end
		size = Vector2.new(width, height)
		if not growing then root.Size = UDim2.fromOffset(width, height) end
		if not openerMoved then
			local left, top = (area.X - width * window.scale) / 2, (area.Y - height * window.scale) / 2
			opener.Position = left >= 60 and UDim2.new(0, left - 58, 0.5, -24) or UDim2.fromOffset(12, math.max(8, top - 58))
		end

		local compact = width < 560
		local side = compact and 46 or 176
		window.single = width - side - 30 < 420
		window.tall = height >= 430
		sidebar.Size = UDim2.new(0, side, 1, -20)
		local wide = isPhoto and not compact and window.tall
		local top = wide and 108 or 46
		hero.Size = UDim2.new(1, 0, 0, top)
		if cover then cover.Visible = wide end
		badge.Visible = not wide
		title.TextSize = wide and 17 or 14
		title.Position = wide and UDim2.new(0, 13, 1, -28) or UDim2.fromOffset(50, 6)
		title.Size = wide and UDim2.new(1, -24, 0, 22) or UDim2.new(1, -56, 0, 34)
		tabScroll.Position = UDim2.fromOffset(6, top + 4)
		tabScroll.Size = UDim2.new(1, -12, 1, -(top + 4 + 54))
		footer.Visible, userName.Visible, title.Visible = not compact, not compact, not compact
		card.Visible = showUser or not compact
		if eye then eye.Visible = not compact end
		if photo then photo.Position = compact and UDim2.new(0, 2, 0.5, 0) or UDim2.new(0, 7, 0.5, 0) end
		heading.Position = UDim2.fromOffset(side + 21, 0)
		heading.Size = UDim2.new(1, -(side + 21) - 128, 1, 0)
		window.pages.Position = UDim2.fromOffset(side + 20, 54)
		window.pages.Size = UDim2.new(1, -(side + 28), 1, -64)
		for _, tab in window.tabs do
			tab.label.Visible = not compact
			tab.place()
		end
		moveTo(center)
	end
	window.layout = layout

	function window.getState()
		local folded = {}
		for _, tab in window.tabs do
			for _, section in tab.sections do folded[tab.Name .. "/" .. section.Name] = section.Collapsed == true end
		end
		return { x = math.round(center.X), y = math.round(center.Y), tab = window.current and window.current.Name, folded = folded }
	end
	function window.setState(state)
		if type(state) ~= "table" then return end
		moveTo(Vector2.new(tonumber(state.x) or 0, tonumber(state.y) or 0))
		for _, tab in window.tabs do
			for _, section in tab.sections do
				local fold = type(state.folded) == "table" and state.folded[tab.Name .. "/" .. section.Name]
				if type(fold) == "boolean" then section.SetCollapsed(fold, true) end
			end
			if tab.Name == state.tab then window.select(tab, true) end
		end
	end
	connect(gui:GetPropertyChangedSignal("AbsoluteSize"), layout)

	for _, handle in { bar, hero } do
		local from
		draggable(handle, function(position, start)
			if position == start or not from then
				from = center
				if popup then closePopup() end
			end
			local delta = position - start
			moveTo(from + Vector2.new(delta.X, delta.Y))
		end, function() from = nil end)
	end

	local function keyboard()
		lift = 0
		local box = UIS:GetFocusedTextBox()
		if UIS.OnScreenKeyboardVisible and box and box:IsDescendantOf(gui) then
			root.Position = UDim2.new(0.5, center.X, 0.5, center.Y)
			local bottom = box.AbsolutePosition.Y + box.AbsoluteSize.Y + 12
			lift = math.max(0, bottom - UIS.OnScreenKeyboardPosition.Y)
		end
		root.Position = UDim2.new(0.5, center.X, 0.5, center.Y - lift)
	end
	connect(UIS:GetPropertyChangedSignal("OnScreenKeyboardVisible"), keyboard)
	connect(UIS:GetPropertyChangedSignal("OnScreenKeyboardPosition"), keyboard)
	connect(UIS.TextBoxFocused, function() if UIS.OnScreenKeyboardVisible then keyboard() end end)
	connect(UIS.LastInputTypeChanged, function(kind)
		if kind ~= isTouch or usedTouch then return end
		usedTouch = true
		setFooter()
		layout()
		updateOpener(false)
	end)

	local searchOwner = { window = window }
	searchButton.Activated:Connect(function()
		openList(searchOwner, searchButton, {
			width = 250, search = true,
			items = function()
				local items = {}
				for _, element in Order do
					if element.window == window and element.row and element.Name ~= "" and element.Type ~= "Label" then table.insert(items, element) end
				end
				return items
			end,
			text = function(element) return element.Name end,
			image = function(element) return element.Parent.Tab.Options.Image or "circle" end,
			hint = function(element) return element.Parent.Tab.Name .. "  ›  " .. element.Parent.Name end,
			pick = function(element)
				window.select(element.Parent.Tab)
				element.Parent.SetCollapsed(false, true)
				task.wait()
				if unloaded then return end
				element.Parent.Tab.scrollTo(element.row)
				element.row.BackgroundTransparency = 0.6
				tween(element.row, 1.6, { BackgroundTransparency = 1 })
			end,
		})
	end)
	minimize.Activated:Connect(function() window.setOpen(false, true) end)
	close.Activated:Connect(window.close)

	methods(window, {
		CreateTab = function(tab) return createTab(window, tab) end,
		AddTab = function(tab) return createTab(window, tab) end,
		CreateDesigner = function(settings) return createDesigner(window, settings) end,

		MoveTabSlider = function(target)
			for _, tab in window.tabs do
				if tab == target or tab.Instance == target then return window.select(tab) end
			end
		end,
		GoHome = function()
			if window.tabs[1] then window.select(window.tabs[1]) end
		end,
	})

	table.insert(Windows, window)
	setFooter()
	layout()
	window.setEffect(options.Effect or PresetEffects[options.Theme] or PresetEffects[options.DefaultTheme] or "None")
	if designer then createDesigner(window, designer) end
	if options.Intro == false then
		updateOpener(false)
	else
		root.Visible = false
		task.spawn(function()

			local since, source = os.clock(), "rbxassetid://" .. (string.match(tostring(logo), "%d+$") or "")
			while Assets[source] == false and os.clock() - since < 1.5 do task.wait() end
			if not unloaded then grow(false) end
		end)
	end
	return window
end

function createDesigner(window, options)
	if window.Designer then return window.Designer end
	options = type(options) == "table" and options or {}
	local tab = createTab(window, { Name = options.Name or "Theme", Image = options.Image or "palette" }, true)
	local designer = { Options = options, Parent = window, Name = "Designer", Type = "Designer", Instance = tab.page, Tab = tab }
	local prefix = "__Designer." .. (#Windows > 1 and #Windows .. "." or "")
	local names = {}

	local style = createSection(tab, { Name = "Themes", Side = "Left" })
	local pickers = {}
	local function middle(object) return object.AbsolutePosition + object.AbsoluteSize / 2 end
	local function currentPreset()
		for _, name in PresetNames do
			local same = true
			for index, key in ThemeKeys do same = same and toHex(Theme[key]) == Presets[name][index] end
			if same then return name end
		end
		return nil
	end
	local preset
	preset = style.AddDropdown({
		Name = "Theme", List = PresetNames, Value = currentPreset(), Flag = prefix .. "Preset", BlankValue = "Custom",
		Callback = function(name)
			if Presets[name] then wear(presetColors(name), PresetEffects[name], middle(preset.Instance)) end
		end,
	})
	local function refresh() preset.RawSet(currentPreset()) end

	local surprise
	surprise = style.AddButton({ Name = "Random Theme", Style = "Primary", Callback = function()
		local tones, effect = randomTheme()
		wear(tones, effect, middle(surprise.Instance))
	end })
	local form = style.AddDropdown({ Name = "Shape", List = ShapeNames, Value = shape, Flag = prefix .. "Shape", Callback = setShape })
	table.insert(onShape, function(name) form.RawSet(name) end)
	local effects = style.AddDropdown({ Name = "Effect", List = EffectNames, Value = window.effect, Flag = prefix .. "Effect", Callback = setEffect })
	table.insert(onEffect, function(name) effects.RawSet(name) end)
	table.insert(names, prefix .. "Shape")
	table.insert(names, prefix .. "Effect")

	local colors = createSection(tab, { Name = "Colors", Side = "Left", Collapsed = true })
	local titles = { Main = "Window", Card = "Panels", Inner = "Panel insides", SubText = "Second text" }
	for _, key in ThemeKeys do
		local flag = prefix .. "Color." .. key
		table.insert(names, flag)
		pickers[key] = colors.AddColorpicker({
			Name = titles[key] or key, Value = Theme[key], Flag = flag,
			Callback = function(color)
				Theme[key] = color
				updatecolors()
				refresh()
			end,
		})
	end
	table.insert(onTheme, function()
		for _, key in ThemeKeys do pickers[key].RawSet(Theme[key]) end
		refresh()
	end)
	refresh()
	colors.AddButton({
		Name = "Reset Colors",
		Callback = function()
			for _, key in ThemeKeys do pickers[key].Reset() end
		end,
	})

	local backdrop = window.backdrop
	local settings = options.Background or options.Backdrop or options.Grahpic or options.Graphic
	if type(settings) ~= "table" then settings = { settings } end
	local function percent(value)
		value = tonumber(value) or 0.5
		return math.clamp(value > 1 and value or value * 100, 0, 100)
	end
	local asset, transparency, visible = settings[1] or settings.Asset, settings[2] or settings.Transparency, settings[3]
	if visible == nil then visible = settings.Visible end
	if visible == nil then visible = asset ~= nil end

	local background = createSection(tab, { Name = "Background", Side = "Right" })
	local controls = {}
	local function redraw()
		if not (controls.asset and controls.transparency and controls.visible) then return end
		local value = controls.asset.Get()
		backdrop.Image = image(value)
		backdrop.ImageTransparency = controls.transparency.Get() / 100
		backdrop.Visible = controls.visible.Get() and value ~= ""
	end
	controls.asset = background.AddTextbox({
		Name = "Image", Description = "Asset id from Roblox", Placeholder = "rbxassetid://", Value = asset and tostring(asset) or "",
		Flag = prefix .. "Background.Asset", Callback = redraw,
	})
	controls.transparency = background.AddSlider({
		Name = "Transparency", Min = 0, Max = 100, Value = percent(transparency), Format = "%s%%", Textbox = true,
		Flag = prefix .. "Background.Transparency", Callback = redraw,
	})
	controls.visible = background.AddToggle({
		Name = "Enabled", Value = visible == true or visible == 1, Flag = prefix .. "Background.Visible", Callback = redraw,
	})
	background.AddToggle({
		Name = "Glare", Value = window.glare.Visible, Flag = prefix .. "Glare",
		Callback = function(state) window.glare.Visible = state end,
	})
	table.insert(names, prefix .. "Glare")
	for _, control in controls do table.insert(names, control.Flag) end
	redraw()

	local files = createSection(tab, { Name = "Theme Files", Side = "Right" })
	files.AddPersistence({
		Name = "File", Flag = prefix .. "File", Suffix = "theme", Workspace = safeName(window.Name) .. " themes", Flags = names,
		PostLoadCallback = redraw,
	})

	local menu = createSection(tab, { Name = "Menu", Side = "Right" })
	if UIS.KeyboardEnabled then
		menu.AddKeybind({
			Name = "Menu Key", Value = window.getKey(), Flag = prefix .. "MenuKey",
			Callback = function(key) window.setKey(key) end,
		})
	end
	local hide = menu.AddToggle({ Name = "Hide Name", Value = nameHidden, Flag = prefix .. "HideName", Callback = hideName })
	table.insert(onNameHidden, function(state) hide.RawSet(state) end)
	local info = options.Info
	for _, text in type(info) == "table" and info or { info } do menu.AddLabel({ Text = text }) end
	if options.Credit ~= false then menu.AddLabel({ Text = "API by Pepsi's UI Library · icons by Lucide" }) end
	menu.AddButton({ Name = "Unload", Callback = window.close })

	methods(designer, {

		SetBackground = function(first, second, third)
			local newAsset, newTransparency, newVisible
			if type(first) == "boolean" then
				newVisible = first
			elseif type(first) == "number" and first <= 100 then
				newTransparency = first
			else
				newAsset = first
			end
			if type(second) == "boolean" then newVisible = second elseif second ~= nil then newTransparency = second end
			if third ~= nil then newVisible = third == true or third == 1 end
			if first == nil and second == nil and third == nil then newVisible = not controls.visible.Get() end
			if newAsset ~= nil then controls.asset.RawSet(newAsset) end
			if newTransparency ~= nil then controls.transparency.RawSet(percent(newTransparency)) end
			if newVisible ~= nil then controls.visible.RawSet(newVisible) end
			redraw()
		end,
		GetTheme = function()
			local colorsNow = {}
			for _, key in ThemeKeys do colorsNow[key] = toHex(Theme[key]) end
			return HttpService:JSONEncode(colorsNow)
		end,
	})
	window.Designer = designer
	Library.Designer = Library.Designer or designer
	return designer
end

local Toasts = {}
local toastHolder
Tones.Loading = { hex("8C8C94"), "loader-2" }

local function notify(options)
	if unloaded then return nil end
	if type(options) ~= "table" then options = { Text = options } end
	if options.Key ~= nil then
		for _, toast in Toasts do
			if toast.key == options.Key then
				toast.count(options)
				return toast.api
			end
		end
	end
	local area, scale = gui.AbsoluteSize, Windows[1] and Windows[1].scale or 1
	local narrow = area.X < 560
	if not toastHolder then
		toastHolder = make("Frame", gui, { Name = "Notifications", BackgroundTransparency = 1, ZIndex = 80 })
		list(toastHolder, 0)
		make("UIScale", toastHolder)
	end
	toastHolder.UIScale.Scale = scale
	toastHolder.AnchorPoint = narrow and Vector2.new(0.5, 0) or Vector2.new(1, 1)
	toastHolder.Position = narrow and UDim2.new(0.5, 0, 0, 10) or UDim2.new(1, -20, 1, -14)
	toastHolder.Size = UDim2.new(0, math.min(330, area.X / scale - 24), 0, area.Y / scale - 24)
	toastHolder.UIListLayout.VerticalAlignment = narrow and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom

	local face = options.Font
	local toast = { left = 0, time = 0, hover = false, key = options.Key, total = options.Count or 1 }
	local slot = make("Frame", toastHolder, { Size = UDim2.fromScale(1, 0), BackgroundTransparency = 1, LayoutOrder = os.clock() * 100 % 1e9 })
	local side = narrow and 0.5 or 1
	local home, away = UDim2.fromScale(side, 0), narrow and UDim2.new(0.5, 0, 0, -140) or UDim2.new(2, 60, 0, 0)

	local card = make("TextButton", slot, {
		AnchorPoint = Vector2.new(side, 0), Position = away, AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 0.12, BackgroundColor3 = "@Main",
	})
	local content = make("Frame", card, { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1 })
	pad(content, 12, 8)
	list(content, 9)
	local head = make("Frame", content, { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 1 })
	list(head, 11, true)
	local mark = make("Frame", head, { BackgroundTransparency = 1, LayoutOrder = 1 })
	local texts = make("Frame", head, { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 2 })
	list(texts, 1)
	local widest = math.min(330, area.X / scale - 24) - 110
	local function line(size, font, key, order)
		return make("TextLabel", texts, {
			AutomaticSize = Enum.AutomaticSize.Y, TextSize = size, FontFace = font, TextColor3 = "@" .. key, RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order,
		})
	end
	local title = line(face and 18 or 14, face or Bold, "Text", 1)
	local text = line(face and 15 or 12, face and Font.new(face.Family, Enum.FontWeight.Medium) or Medium, "SubText", 2)
	local count = make("TextLabel", head, {
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextSize = face and 22 or 17, FontFace = face or Bold, LayoutOrder = 3, Visible = false,
	})
	local pop = make("UIScale", count)
	local function write(label, value)
		setText(label, value)
		label.Visible = label.Text ~= ""
		label.TextWrapped = false
		local wide = label.TextBounds.X
		label.TextWrapped = wide > widest
		label.Size = UDim2.fromOffset(math.min(math.ceil(wide) + 2, widest), 0)
	end

	local corners = {}
	for index = 0, 3 do
		local x, y = index % 2, index // 2
		local hook = make("Frame", card, { AnchorPoint = Vector2.new(x, y), Position = UDim2.new(x, x * 20 - 10, y, y * 20 - 10), Size = UDim2.fromOffset(9, 9), BackgroundTransparency = 1, ZIndex = 3 })
		for turn = 0, 1 do
			table.insert(corners, make("Frame", hook, {
				AnchorPoint = Vector2.new(x, y), Position = UDim2.fromScale(x, y), Size = turn == 0 and UDim2.new(1, 0, 0, 2) or UDim2.new(0, 2, 1, 0),
			}))
		end
		task.delay(0.22, function()
			if hook.Parent then tween(hook, 0.3, { Position = UDim2.new(x, x * 4 - 2, y, y * 4 - 2) }) end
		end)
	end

	local spin
	local function show(new)
		for key, value in new do options[key] = value end
		local tone = Tones[options.Style]
		local loading = options.Style == "Loading"
		local color = options.Color or tone and tone[1]
		write(title, options.Title or options.Name or "")
		write(text, options.Text or options.Content or "")
		release(mark:FindFirstChild("Picture"))
		local source = options.Image or tone and tone[2] or "bell"
		local glyph = Glyphs[image(source)]
		local room = glyph and 20 or 38
		mark.Size = UDim2.fromOffset(room, glyph and 24 or 34)
		local picture = icon(mark, source, room, { Name = "Picture", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		if not glyph or color then
			Bound[picture] = nil
			picture.ImageColor3 = glyph and color or Color3.new(1, 1, 1)
		end
		for _, part in corners do
			if color then
				Bound[part] = nil
				part.BackgroundColor3 = color
			else
				recolor(part, "BackgroundColor3", "Accent", true)
			end
		end
		if options.Color then
			Bound[title] = nil
			title.TextColor3 = options.Color
		end
		if spin then spin:Cancel() end
		if loading then
			spin = TweenService:Create(picture, TweenInfo.new(0.9, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 })
			spin:Play()
		end
		toast.time = options.Time or not loading and 5 or 0
		toast.left = toast.time
	end
	local function counted()
		count.Visible = toast.total > 1
		count.Text = "×" .. toast.total
	end
	function toast.count(new)
		toast.total += new.Count or 1
		new.Count = nil
		show(new)
		counted()
		pop.Scale = 1.35
		tween(pop, 0.25, { Scale = 1 })
	end
	show({})
	counted()

	if options.Buttons then
		local holder = make("Frame", content, { Size = UDim2.fromOffset(240, 28), BackgroundTransparency = 1, LayoutOrder = 2 })
		list(holder, 8, true)
		local count = #options.Buttons
		for _, button in options.Buttons do
			local object = pushButton(holder, tostring(button.Name or "OK"), button.Style == "Primary")
			object.Size = UDim2.new(1 / count, -8 * (count - 1) / count, 1, 0)
			object.Activated:Connect(function()
				toast.close()
				fire(button.Callback)
			end)
		end
	end

	local function fit(time)
		if toast.closed then return end
		tween(slot, time or 0.3, { Size = UDim2.new(1, 0, 0, card.AbsoluteSize.Y / scale + 14) })
	end
	function toast.close()
		if toast.closed then return end
		toast.closed = true
		local index = table.find(Toasts, toast)
		if index then table.remove(Toasts, index) end
		TweenService:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Position = away }):Play()
		task.delay(0.26, function() tween(slot, 0.25, { Size = UDim2.fromScale(1, 0) }) end)
		task.delay(0.55, function()
			if spin then spin:Cancel() end
			setText(title, "")
			setText(text, "")
			release(slot)
		end)
	end
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	card.MouseEnter:Connect(function()
		toast.hover = true
		tween(card, 0.15, { BackgroundTransparency = 0 })
	end)
	card.MouseLeave:Connect(function()
		toast.hover = false
		tween(card, 0.15, { BackgroundTransparency = 0.12 })
	end)
	card.Activated:Connect(function()
		toast.close()
		fire(options.Callback)
	end)

	table.insert(Toasts, toast)
	if #Toasts > 5 then Toasts[1].close() end
	task.defer(function()
		if toast.closed then return end
		fit(0.25)
		TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = home }):Play()
	end)
	toast.api = methods({ Type = "Notification", Instance = card }, {

		Set = function(new)
			if toast.closed then return end
			if type(new) ~= "table" then new = { Text = new } end
			if new.Style and new.Time == nil then options.Time = nil end
			show(new)
		end,
		Close = toast.close,
	})
	return toast.api
end

connect(RunService.Heartbeat, function(passed)
	for _, toast in table.clone(Toasts) do
		if toast.time > 0 and not toast.hover then
			toast.left -= passed
			if toast.left <= 0 then toast.close() end
		end
	end
end)

local function mainFolder()
	local name = safeName(Windows[1] and Windows[1].Name)
	return name ~= "" and name or "Noir UI"
end

local autoSave
local function snapshot()
	local data = gather("all")
	local look = {}
	for _, element in Order do

		if element.Parent.Tab.isDesigner and not string.find(element.Flag, "%.Preset$") and not string.find(element.Flag, "%.File$") then
			table.insert(look, element.Flag)
		end
	end
	for flag, value in gather(look) do data[flag] = value end
	data.__Window = Windows[1] and Windows[1].getState()
	return data
end
local function saveNow(force)
	if not autoSave or not hasFiles then return false end
	if not force and Library.Flags[autoSave.flag] == false and autoSave.off then return false end
	autoSave.off = Library.Flags[autoSave.flag] == false
	local json = HttpService:JSONEncode(snapshot())
	if json == autoSave.last and not force then return true end
	local _, ok = ask(function()
		if not isfolder(autoSave.folder) then makefolder(autoSave.folder) end
		writefile(pathFor(autoSave.folder, autoSave.name), json)
	end)
	if ok then autoSave.last = json end
	return ok
end
local function startAutoSave(name)
	if autoSave then return autoSave.found end
	local window = Windows[1]
	name = safeName(name or "autosave")
	autoSave = { name = name, folder = mainFolder(), flag = "__Designer.AutoSave" }

	if window and window.Designer then
		local config = createSection(window.Designer.Tab, { Name = "Config", Side = "Right" })
		config.Instance.LayoutOrder = 0
		config.AddToggle({ Name = "Auto Save", Value = true, Flag = autoSave.flag })
		config.AddPersistence({ Name = "Config", Flag = "__Designer.Config.File" })
		local reset
		reset = config.AddButton({ Name = "Reset Config", Callback = function()
			if not autoSave.sure then
				autoSave.sure = true
				reset.SetText("Click Again")
				task.delay(3, function()
					autoSave.sure = false
					reset.SetText("Reset Config")
				end)
				return
			end
			autoSave.sure = false
			reset.SetText("Reset Config")
			Library.ResetAll()
		end })
	end

	local path = pathFor(autoSave.folder, name)
	if hasFiles and isfile(path) then
		local data = ask(function() return HttpService:JSONDecode(readfile(path)) end)
		if type(data) == "table" then
			autoSave.found = true

			local now = snapshot()
			for flag, value in data do
				if string.find(flag, "^__Designer") and now[flag] ~= nil and HttpService:JSONEncode(now[flag]) == HttpService:JSONEncode(value) then data[flag] = nil end
			end
			apply(HttpService:JSONEncode(data), false)
			if window then window.setState(data.__Window) end
		else
			ask(function() writefile(pathFor(autoSave.folder, name .. " (broken)"), readfile(path)) end)
		end
	end
	autoSave.off = Library.Flags[autoSave.flag] == false
	autoSave.last = HttpService:JSONEncode(snapshot())
	task.spawn(function()
		while not unloaded do
			task.wait(1)
			if not unloaded then saveNow() end
		end
	end)
	return autoSave.found == true
end

local function unload()
	if unloaded then return end
	if autoSave then ask(saveNow) end
	unloaded = true
	capture = nil
	table.clear(Rainbows)
	for _, element in Order do
		local options = element.Options
		if options.UnloadValue ~= nil and element.Set then ask(element.Set, options.UnloadValue) end
		if options.UnloadFunc then ask(options.UnloadFunc) end
	end
	if type(Library.UnloadCallback) == "function" then ask(Library.UnloadCallback) end
	closePopup()
	for _, connection in table.clone(Library.signals) do
		pcall(function() connection:Disconnect() end)
	end
	for _, object in Library.objects do
		pcall(function() object:Destroy() end)
	end
	for _, storage in { Library.signals, Library.objects, Binds, Bound, Elements, Order, Windows, Ciphers, Boards, onNameHidden, Toasts, Shapes, onShape, onTheme, onEffect } do table.clear(storage) end
end

methods(Library, {
	CreateWindow = createWindow,
	Notify = notify,
	SetShape = setShape,
	SetTheme = setTheme,
	SetEffect = setEffect,
	AutoSave = startAutoSave,
	SaveNow = function() return saveNow(true) end,
	Unload = unload,
	ResetAll = function()
		for _, element in table.clone(Order) do
			if element.Reset and element.Type ~= "Persistence" then element.Reset() end
		end
	end,
	SaveFile = function(name) return save(mainFolder(), name, "all") end,
	LoadFile = function(name) return load(mainFolder(), name, false) end,
	LoadFileRaw = function(name) return load(mainFolder(), name, true) end,
	LoadJSON = function(json) return apply(json, false) end,
	LoadJSONRaw = function(json) return apply(json, true) end,
	GetJSON = function(handler) return giveJSON(collect("all"), handler) end,
})

methods(Library.Subs, {
	updatecolors = updatecolors,

	Wait = function(time)
		if unloaded then return false end
		task.wait(time)
		return not unloaded
	end,
	removeSpaces = function(text) return (string.gsub(tostring(text), "%s", "")) end,
	Color3ToHex = toHex,
	Color3FromHex = fromHex,
	textToSize = function(text)
		if typeof(text) == "Instance" then
			return TextService:GetTextSize(text.Text, text.TextSize, text.Font, Vector2.new(math.huge, math.huge))
		end
		return TextService:GetTextSize(tostring(text), 13, Enum.Font.GothamMedium, Vector2.new(math.huge, math.huge))
	end,
	Instance_new = function(class, parent)
		local object = Instance.new(class)
		if syn and syn.protect_gui and object:IsA("ScreenGui") then ask(syn.protect_gui, object) end
		table.insert(Library.objects, object)
		object.Parent = parent
		return object
	end,
})

return Library
