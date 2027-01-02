-- Managed user services (kelm-shell.service, awww-daemon.service, hypridle.service,
-- cliphist.service, hyprpolkitagent.service) are launched by UWSM via
-- graphical-session.target — nothing duplicate is spawned here.

hl.on("hyprland.start", function()
    -- Placeholder hook reserved for validated compositor-only startup actions.
end)
