local BASE = "https://ultimatechatbot.kambam7yt.workers.dev"
local KEY = "abcd"

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

-- detect who is using it
local player
pcall(function() player = Players.LocalPlayer end)
if not player then
    local all = Players:GetPlayers()
    if #all == 1 then
        player = all[1]
    else
        print("Type !chat in the game chat to open your window")
        local function watch(p)
            p.Chatted:Connect(function(msg)
                if string.lower(msg) == "!chat" and not player then player = p end
            end)
        end
        for _, p in pairs(all) do watch(p) end
        pcall(function() Players.PlayerAdded:Connect(watch) end)
        while not player do wait(0.5) end
    end
end
print("using: " .. player.Name)

local playerGui = player:FindFirstChild("PlayerGui")
for _, old in pairs(playerGui:GetChildren()) do
    if old.Name == "NtfyGui" or old.Name == "UBChat" or old.Name == "UBBubble" then
        old:Destroy()
    end
end

local white = Color3.fromRGB(255, 255, 255)
local panel = Color3.fromRGB(25, 27, 29)
local textColor, myColor, bgColor = {255, 255, 255}, {255, 255, 255}, {25, 27, 29}
local chatFont = Enum.Font.SourceSans
pcall(function() chatFont = Enum.Font.BuilderSansMedium end)
local font = chatFont
local texts, lines, pages = {}, {}, {}

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function text(class, props, parent, keepFont)
    props.TextColor3 = white
    props.Font = props.Font or font
    props.TextSize = props.TextSize or 17
    props.BorderSizePixel = 0
    if props.BackgroundTransparency == nil then
        props.BackgroundTransparency = 0.3
        props.BackgroundColor3 = panel
    end
    local obj = make(class, props, parent)
    make("UICorner", {CornerRadius = UDim.new(0, 6)}, obj)
    table.insert(texts, {obj = obj, keepFont = keepFont})
    return obj
end

local gui = make("ScreenGui", {Name = "UBChat", ResetOnSpawn = false}, nil)

local frame = make("Frame", {Size = UDim2.new(0, 475, 0, 340),
    Position = UDim2.new(0, 492, 0, 4), BackgroundColor3 = panel,
    BackgroundTransparency = 0.3, BorderSizePixel = 0}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, frame)

local function show(name)
    for n, p in pairs(pages) do
        p.frame.Visible = n == name
        p.line.Visible = n == name
    end
end

for i, name in pairs({"Chat", "Settings"}) do
    local tab = text("TextButton", {Text = name, BackgroundTransparency = 1,
        Size = UDim2.new(0.5, 0, 0, 36), Position = UDim2.new((i - 1) * 0.5, 0, 0, 0)}, frame)
    local line = make("Frame", {Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = white, BorderSizePixel = 0}, tab)
    local body = make("Frame", {Size = UDim2.new(1, 0, 1, -40),
        Position = UDim2.new(0, 0, 0, 40), BackgroundTransparency = 1}, frame)
    pages[name] = {frame = body, line = line}
    tab.MouseButton1Click:Connect(function() show(name) end)
end

-- chat
local chat = pages.Chat.frame
local scroller = make("ScrollingFrame", {Size = UDim2.new(1, -16, 1, -52),
    Position = UDim2.new(0, 8, 0, 4), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 6, CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y}, chat)
local log = text("TextLabel", {Text = "Waiting...", BackgroundTransparency = 1, RichText = true,
    Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top}, scroller)
local input = text("TextBox", {Text = "", PlaceholderText = "Type here and press Enter",
    ClearTextOnFocus = false, Size = UDim2.new(1, -20, 0, 36),
    Position = UDim2.new(0, 10, 1, -44)}, chat)

local jump, scrollAt = 0, nil
local function toBottom()
    jump = 1 - jump
    scroller.CanvasPosition = Vector2.new(0, 100000 + jump)
end

local function escape(s)
    s = s:gsub("&", "&amp;"):gsub("<", "&lt;")
    s = s:gsub(">", "&gt;")
    return s
end

local function draw()
    local mine = player.Name .. ": "
    local out = {}
    for i = 1, #lines do
        local s = escape(lines[i])
        if string.sub(lines[i], 1, #mine) == mine then
            s = string.format('<font color="#%02X%02X%02X">%s</font>',
                myColor[1], myColor[2], myColor[3], s)
        end
        table.insert(out, s)
    end
    log.Text = #out > 0 and table.concat(out, "\n") or "No messages yet"
end

-- stacked bubbles over senders (only on your screen)
local stacks = {}

local function layout(stack)
    local y = 0
    for _, item in pairs(stack.items) do
        item.label.Position = UDim2.new(0.5, -item.width / 2, 0, y)
        y = y + item.height + 4
    end
    stack.gui.Size = UDim2.new(0, 220, 0, math.max(0, y - 4))
end

local function showBubble(line)
    local name, message = string.match(line, "^(.-): (.*)$")
    if not name then return end
    local sender = Players:FindFirstChild(name)
    local head = sender and sender.Character and sender.Character:FindFirstChild("Head")
    if not head then return end

    local stack = stacks[name]
    if not stack then
        stack = {items = {}, gui = make("BillboardGui", {Name = "UBBubble",
            AlwaysOnTop = true, ResetOnSpawn = false, SizeOffset = Vector2.new(0, 0.5),
            StudsOffset = Vector3.new(0, 1.2, 0)}, playerGui)}
        stacks[name] = stack
    end
    stack.gui.Adornee = head

    message = string.sub(message, 1, 100)
    local estimate = #message * 8
    local width = math.max(36, math.min(220, estimate + 16))
    local height = math.max(1, math.ceil(estimate / 200)) * 17 + 6

    local label = make("TextLabel", {Size = UDim2.new(0, width, 0, height), Text = message,
        TextWrapped = true, TextSize = 16, Font = chatFont,
        TextColor3 = Color3.fromRGB(20, 20, 20),
        BackgroundColor3 = white, BorderSizePixel = 0}, stack.gui)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, label)

    table.insert(stack.items, {label = label, width = width, height = height, born = os.clock()})
    if #stack.items > 4 then
        table.remove(stack.items, 1).label:Destroy()
    end
    layout(stack)
end

local function updateBubbles()
    for name, stack in pairs(stacks) do
        local removed = false
        for i = #stack.items, 1, -1 do
            local item = stack.items[i]
            local age = os.clock() - item.born
            if age >= 10 then
                item.label:Destroy()
                table.remove(stack.items, i)
                removed = true
            elseif age > 8 then
                local fade = (age - 8) / 2
                item.label.BackgroundTransparency = fade
                item.label.TextTransparency = fade
            end
        end
        if removed then layout(stack) end
    end
end

-- settings
local settings = pages.Settings.frame
local fontButton = text("TextButton", {Text = "Font: BuilderSansMedium  v",
    Size = UDim2.new(1, -20, 0, 36), Position = UDim2.new(0, 10, 0, 6)}, settings)

local rows = {}
for i, name in pairs({"Text color", "My messages", "Background"}) do
    local y = 52 + (i - 1) * 44
    local values = ({textColor, myColor, bgColor})[i]
    text("TextLabel", {Text = name, BackgroundTransparency = 1,
        Size = UDim2.new(0, 130, 0, 36), Position = UDim2.new(0, 10, 0, y)}, settings)
    rows[i] = {}
    for j = 1, 3 do
        rows[i][j] = text("TextBox", {Text = tostring(values[j]), ClearTextOnFocus = false,
            Size = UDim2.new(0, 100, 0, 36),
            Position = UDim2.new(0, 145 + (j - 1) * 108, 0, y)}, settings)
    end
end
local apply = text("TextButton", {Text = "Apply colors", Size = UDim2.new(0, 222, 0, 36),
    Position = UDim2.new(0, 10, 0, 192)}, settings)
local reset = text("TextButton", {Text = "Reset colors", Size = UDim2.new(0, 222, 0, 36),
    Position = UDim2.new(0, 243, 0, 192)}, settings)
text("TextLabel", {Text = "Credits: made by chewygray2", BackgroundTransparency = 1,
    Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 246)}, settings)

local function paint()
    for i, values in pairs({textColor, myColor, bgColor}) do
        for j = 1, 3 do
            local v = tonumber(rows[i][j].Text) or values[j]
            values[j] = math.floor(math.max(0, math.min(255, v)))
            rows[i][j].Text = tostring(values[j])
        end
    end
    for _, t in pairs(texts) do
        t.obj.TextColor3 = Color3.fromRGB(textColor[1], textColor[2], textColor[3])
    end
    frame.BackgroundColor3 = Color3.fromRGB(bgColor[1], bgColor[2], bgColor[3])
    draw()
end
apply.MouseButton1Click:Connect(paint)
reset.MouseButton1Click:Connect(function()
    local defaults = {{255, 255, 255}, {255, 255, 255}, {25, 27, 29}}
    for i = 1, 3 do
        for j = 1, 3 do rows[i][j].Text = tostring(defaults[i][j]) end
    end
    paint()
end)

local list = make("ScrollingFrame", {Size = UDim2.new(1, -20, 0, 240),
    Position = UDim2.new(0, 10, 0, 44), BackgroundColor3 = panel, BorderSizePixel = 0,
    ScrollBarThickness = 8, Visible = false, ZIndex = 10}, settings)
local fonts = {"BuilderSansMedium", "BuilderSans", "SourceSans", "SourceSansBold",
    "Gotham", "GothamBold", "Arial", "ArialBold", "Roboto", "RobotoMono", "Ubuntu",
    "Nunito", "TitilliumWeb", "Oswald", "Michroma", "Jura", "JosefinSans",
    "Merriweather", "Garamond", "Bodoni", "Antique", "Fantasy", "Code", "Arcade",
    "SciFi", "Highway", "Cartoon", "Legacy", "FredokaOne", "LuckiestGuy", "Bangers",
    "Creepster", "PermanentMarker", "IndieFlower", "Kalam", "PatrickHand",
    "SpecialElite", "DenkOne", "Fondamento", "GrenzeGotisch", "Sarpanch", "AmaticSC"}
local count = 0
for _, name in pairs(fonts) do
    local ok, choice = pcall(function() return Enum.Font[name] end)
    if ok then
        local option = text("TextButton", {Text = name, Size = UDim2.new(1, -10, 0, 30),
            Position = UDim2.new(0, 0, 0, count * 30), ZIndex = 11, Font = choice}, list, true)
        count = count + 1
        option.MouseButton1Click:Connect(function()
            font = choice
            for _, t in pairs(texts) do
                if not t.keepFont then t.obj.Font = font end
            end
            fontButton.Text = "Font: " .. name .. "  v"
            list.Visible = false
        end)
    end
end
list.CanvasSize = UDim2.new(0, 0, 0, count * 30)
fontButton.MouseButton1Click:Connect(function() list.Visible = not list.Visible end)

show("Chat")
gui.Parent = playerGui

-- networking
local function newStart(old, new)
    for shift = 0, #old do
        local same = #old - shift <= #new
        for i = 1, #old - shift do
            if same and old[shift + i] ~= new[i] then same = false end
        end
        if same then return #old - shift + 1 end
    end
    return 1
end

local loaded = false
local function refresh()
    local ok, result = pcall(function()
        return HttpService:GetAsync(BASE .. "/messages?key=" .. KEY, true)
    end)
    if not ok then
        log.Text = "Error: " .. escape(tostring(result))
        return
    end
    local latest = {}
    for line in string.gmatch(result, "[^\n]+") do table.insert(latest, line) end
    local first = newStart(lines, latest)
    local changed = first <= #latest
    lines = latest
    draw()
    if changed or not loaded then
        toBottom()
        scrollAt = os.clock() + 0.5
    end
    if changed and loaded then
        for i = first, #latest do showBubble(latest[i]) end
    end
    loaded = true
end

local lastSend = 0
local function send(message)
    if message == "" or os.clock() - lastSend < 2 then return false end
    lastSend = os.clock()
    local ok, err = pcall(function()
        HttpService:PostAsync(BASE, HttpService:JSONEncode({
            key = KEY, content = player.Name .. ": " .. string.sub(message, 1, 200)}))
    end)
    if ok then refresh() else print("send failed: " .. tostring(err)) end
    return ok
end

input.FocusLost:Connect(function(enter)
    if enter and send(input.Text) then input.Text = "" end
end)
player.Chatted:Connect(function(msg)
    local command = string.lower(msg)
    if command == "!c" then
        frame.Visible = not frame.Visible
    elseif command ~= "!chat" and string.sub(msg, 1, 1) == "!" then
        send(string.sub(msg, 2))
    end
end)

local function chatOpen()
    local ok, value = pcall(function()
        return game:GetService("StarterGui"):GetCore("ChatActive")
    end)
    if ok then return value end
end

local wasOpen
local lastRefresh = -3
print("chat running")
while gui.Parent do
    local open = chatOpen()
    if type(open) == "boolean" and open ~= wasOpen then
        frame.Visible = open
        wasOpen = open
    end
    if os.clock() - lastRefresh >= 3 then
        lastRefresh = os.clock()
        refresh()
    end
    if scrollAt and os.clock() >= scrollAt then
        toBottom()
        scrollAt = nil
    end
    updateBubbles()
    wait(0.1)
end