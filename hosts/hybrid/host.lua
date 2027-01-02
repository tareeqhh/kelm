-- Host B: Acer ALG AL15G-53 (Intel Core i5-13420H + NVIDIA RTX 3050 Laptop)
-- Drivers: built-in i915 primary + nvidia-open >= 620.85.02 (RTD3 D3cold)
-- Default session binds Intel iGPU only (AQ_DRM_DEVICES=/dev/dri/intel-igpu)
-- Panel: 1920x1080, scale = 1

hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Host-adaptive frosted blur for Intel iGPU on 1080p
hl.config({
    decoration = {
        blur = {
            enabled           = true,
            passes            = 3,
            size              = 7,
            new_optimizations = true,
            xray              = true,
        },
    },
})
