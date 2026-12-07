-- Small draggable window: [battery icon] 95% +  2:13

local POLL_SECONDS = 5;    -- how often the plugindata file is re-read
local STALE_SECONDS = 45;  -- no new stamp from the helper for this long => "no data"

local WIDTH, HEIGHT = 150, 22;
local ICON_W, ICON_H = 28, 12;

local function Color(r, g, b) return Turbine.UI.Color(1, r, g, b); end
local COLOR_OK   = Color(0.35, 0.85, 0.35);
local COLOR_MID  = Color(0.95, 0.80, 0.25);
local COLOR_LOW  = Color(0.95, 0.30, 0.25);
local COLOR_GREY = Color(0.60, 0.60, 0.60);
local COLOR_TEXT = Color(0.95, 0.95, 0.90);

BatteryWindow = class(Turbine.UI.Window);

function BatteryWindow:Constructor(left, top)
    Turbine.UI.Window.Constructor(self);

    self:SetSize(WIDTH, HEIGHT);
    self:SetPosition(left, top);
    self:SetBackColor(Turbine.UI.Color(0.6, 0, 0, 0));
    self:SetMouseVisible(true);

    -- battery outline
    local iconTop = math.floor((HEIGHT - ICON_H) / 2);
    self.frame = Turbine.UI.Control();
    self.frame:SetParent(self);
    self.frame:SetPosition(5, iconTop);
    self.frame:SetSize(ICON_W, ICON_H);
    self.frame:SetBackColor(COLOR_TEXT);
    self.frame:SetMouseVisible(false);

    self.inner = Turbine.UI.Control();
    self.inner:SetParent(self.frame);
    self.inner:SetPosition(1, 1);
    self.inner:SetSize(ICON_W - 2, ICON_H - 2);
    self.inner:SetBackColor(Color(0.05, 0.05, 0.05));
    self.inner:SetMouseVisible(false);

    self.fill = Turbine.UI.Control();
    self.fill:SetParent(self.inner);
    self.fill:SetPosition(1, 1);
    self.fill:SetSize(0, ICON_H - 4);
    self.fill:SetMouseVisible(false);

    -- battery tip
    self.tip = Turbine.UI.Control();
    self.tip:SetParent(self);
    self.tip:SetPosition(5 + ICON_W, iconTop + 3);
    self.tip:SetSize(2, ICON_H - 6);
    self.tip:SetBackColor(COLOR_TEXT);
    self.tip:SetMouseVisible(false);

    self.label = Turbine.UI.Label();
    self.label:SetParent(self);
    self.label:SetPosition(ICON_W + 12, 0);
    self.label:SetSize(WIDTH - ICON_W - 14, HEIGHT);
    self.label:SetFont(Turbine.UI.Lotro.Font.Verdana14);
    self.label:SetFontStyle(Turbine.UI.FontStyle.Outline);
    self.label:SetOutlineColor(Color(0, 0, 0));
    self.label:SetTextAlignment(Turbine.UI.ContentAlignment.MiddleLeft);
    self.label:SetMouseVisible(false);

    -- dragging
    self.MouseDown = function(sender, args)
        if args.Button == Turbine.UI.MouseButton.Left then
            self.dragging = true;
            self.dragX, self.dragY = args.X, args.Y;
        end
    end
    self.MouseMove = function(sender, args)
        if self.dragging then
            self:SetPosition(self:GetLeft() + args.X - self.dragX,
                             self:GetTop() + args.Y - self.dragY);
        end
    end
    self.MouseUp = function(sender, args)
        self.dragging = false;
    end

    -- polling
    self.lastPoll = 0;
    self.lastStamp = nil;
    self.lastStampChange = Turbine.Engine.GetGameTime();
    self.Update = function(sender, args)
        local now = Turbine.Engine.GetGameTime();
        if now - self.lastPoll >= POLL_SECONDS then
            self.lastPoll = now;
            self:Refresh(now);
        end
    end
    self:SetWantsUpdates(true);

    self:Refresh(Turbine.Engine.GetGameTime());
end

function BatteryWindow:ShowNoData(text)
    self.fill:SetSize(0, ICON_H - 4);
    self.label:SetForeColor(COLOR_GREY);
    self.label:SetText(text);
end

function BatteryWindow:Refresh(now)
    local ok, data = pcall(Turbine.PluginData.Load, Turbine.DataScope.Account, DATA_KEY);
    if not ok or type(data) ~= "table" then
        self:ShowNoData("no helper");
        return;
    end

    -- Detect a dead helper: the stamp must keep changing.
    if data.stamp ~= self.lastStamp then
        self.lastStamp = data.stamp;
        self.lastStampChange = now;
    elseif now - self.lastStampChange > STALE_SECONDS then
        self:ShowNoData("stale");
        return;
    end

    local percent = tonumber(data.percent);
    if percent == nil then
        self:ShowNoData("no battery");
        return;
    end
    percent = math.max(0, math.min(100, percent));

    local status = tostring(data.status or "");
    local color = COLOR_OK;
    if percent <= 20 then color = COLOR_LOW;
    elseif percent <= 50 then color = COLOR_MID; end

    local fillMax = ICON_W - 6;
    self.fill:SetSize(math.floor(fillMax * percent / 100 + 0.5), ICON_H - 4);
    self.fill:SetBackColor(color);

    -- + charging, - discharging, = plugged in / full
    local sign = "=";
    if status == "Charging" then sign = "+";
    elseif status == "Discharging" then sign = "-"; end

    local text = string.format("%d%% %s", percent, sign);
    local minutes = tonumber(data.minutes);
    if minutes ~= nil and minutes > 0 then
        text = text .. string.format("  %d:%02d", math.floor(minutes / 60), minutes % 60);
    end

    self.label:SetForeColor(color);
    self.label:SetText(text);
end
