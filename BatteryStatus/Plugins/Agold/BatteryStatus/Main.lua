import "Turbine";
import "Turbine.UI";
import "Turbine.UI.Lotro";
import "Agold.BatteryStatus.BatteryWindow";

-- Key written by the host-side helper (helper/battery-feeder.sh) into
-- PluginData/<account>/AllServers/BatteryStatus.plugindata
DATA_KEY = "BatteryStatus";
SETTINGS_KEY = "BatteryStatusSettings";

local defaults = { left = 200, top = 200, visible = true };

local function LoadSettings()
    local ok, data = pcall(Turbine.PluginData.Load, Turbine.DataScope.Character, SETTINGS_KEY);
    local s = {};
    if ok and type(data) == "table" then
        s.left = tonumber(data.left);
        s.top = tonumber(data.top);
        if data.visible ~= nil then s.visible = (data.visible == "true"); end
    end
    for k, v in pairs(defaults) do
        if s[k] == nil then s[k] = v; end
    end
    return s;
end

local function SaveSettings(win)
    -- Store as strings: numeric plugindata breaks on clients with ',' decimal locales.
    Turbine.PluginData.Save(Turbine.DataScope.Character, SETTINGS_KEY, {
        left = tostring(win:GetLeft()),
        top = tostring(win:GetTop()),
        visible = tostring(win:IsVisible()),
    });
end

local settings = LoadSettings();
local window = BatteryWindow(settings.left, settings.top);
window:SetVisible(settings.visible);

-- /battery [show|hide|toggle|reset]
local command = Turbine.ShellCommand();
function command:Execute(cmd, args)
    args = string.lower(args or "");
    if args == "show" then
        window:SetVisible(true);
    elseif args == "hide" then
        window:SetVisible(false);
    elseif args == "reset" then
        window:SetPosition(defaults.left, defaults.top);
        window:SetVisible(true);
    else
        window:SetVisible(not window:IsVisible());
    end
    SaveSettings(window);
end
function command:GetHelp()
    return "/battery [show|hide|toggle|reset] - battery status window";
end
function command:GetShortHelp()
    return "Battery status window";
end
Turbine.Shell.AddCommand("battery", command);

plugin.Unload = function()
    SaveSettings(window);
    Turbine.Shell.RemoveCommand(command);
end

Turbine.Shell.WriteLine("BatteryStatus loaded. Use /battery to toggle, drag to move.");
