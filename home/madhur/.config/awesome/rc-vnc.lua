-- Minimal awesome config for VNC sessions (no autostart apps)

-- Prevent this instance from claiming the D-Bus notification name,
-- so notify-send goes to the real display's awesome instead.
package.loaded["naughty.dbus"] = { config = {}, get_clients = function() return {} end }

-- 1.5x UI scale for the large virtual screen (read by GTK/Qt/pango apps and awesome).
os.execute("echo 'Xft.dpi: 144' | xrdb -merge; xrandr --dpi 144 >/dev/null 2>&1")

local awful = require("awful")
require("awful.autofocus")
local beautiful = require("beautiful")
local wibox = require("wibox")

-- Same theme and wibar as the real display.
local gears = require("gears")
beautiful.init(gears.filesystem.get_configuration_dir() .. "theme.lua")
awful.util.terminal = "kitty"
awful.util.tagnames = { "1", "2", "3" }
awful.util.smart_wibar_hide = false
awful.util.expanded = true
awful.util.vertical_expanded = false

awful.layout.layouts = { awful.layout.suit.tile, awful.layout.suit.floating }

awful.screen.connect_for_each_screen(function(s)
    awful.tag(awful.util.tagnames, s, awful.layout.layouts[1])
    s.mywibox = require("widgets.wiboxes").get(s)
end)

-- Hotkeys (super+d rofi launcher etc.) come from sxhkd, not awesome. Process name
-- and config paths deliberately avoid the string "sxhkd": the real display's
-- autostart.sh does `pgrep -f sxhkd` and would skip starting its own.
awful.spawn.with_shell("pgrep -u $USER -f '^vnc-hotkeys' >/dev/null || (exec -a vnc-hotkeys ~/bin/sxhkd -c ~/.config/vnchk/main.rc ~/.config/vnchk/extra.rc)")

-- Titlebars with a close button, so windows can be closed without a keybinding.
local ruled = require("ruled")

ruled.client.connect_signal("request::rules", function()
    ruled.client.append_rule {
        id         = "titlebars",
        rule_any   = { type = { "normal", "dialog" } },
        properties = { titlebars_enabled = true },
    }
end)

client.connect_signal("request::titlebars", function(c)
    local buttons = {
        awful.button({}, 1, function()
            c:activate { context = "titlebar", action = "mouse_move" }
        end),
        awful.button({}, 3, function()
            c:activate { context = "titlebar", action = "mouse_resize" }
        end),
    }
    awful.titlebar(c).widget = {
        { awful.titlebar.widget.iconwidget(c), buttons = buttons, layout = wibox.layout.fixed.horizontal },
        { { align = "center", widget = awful.titlebar.widget.titlewidget(c) }, buttons = buttons, layout = wibox.layout.flex.horizontal },
        {
            awful.titlebar.widget.floatingbutton(c),
            awful.titlebar.widget.maximizedbutton(c),
            awful.titlebar.widget.closebutton(c),
            layout = wibox.layout.fixed.horizontal,
        },
        layout = wibox.layout.align.horizontal,
    }
end)

-- Keyring unlock dialogs: gcr-prompter is D-Bus-activated and opens on whatever
-- DISPLAY the activation environment holds. xinitrc.d/50-systemd-user.sh sets
-- that for the real display; do the same for Xvnc. When the real display starts
-- later it overwrites this, so prompts follow the most recently started one.
-- Disabled: it pointed the shared activation env at :1, so xdg-desktop-portal-gtk
-- opened Brave's file dialogs on the VNC display and Brave hung on downloads.
-- awful.spawn.with_shell("dbus-update-activation-environment --systemd DISPLAY=:1")
