-- Chat 1 autostart boundary.
-- Managed user services (hypridle.service, and future Chat 2-8 units:
-- kelm-shell.service, skwd-walld.service, cliphist.service, hyprpolkitagent.service)
-- are launched by UWSM via graphical-session.target — nothing unbuilt is spawned here.

hl.on("hyprland.start", function()
    -- Placeholder hook reserved for validated compositor-only startup actions.
end)
