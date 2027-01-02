-- Host A: Lenovo 81H5 (AMD A6-9225 / Stoney Radeon R4, built-in amdgpu)
-- Packages: mesa >= 26.2.1, vulkan-radeon, amd-ucode
-- Panel: 1366x768 @ 60Hz, scale = 1 (single AMD iGPU; AQ_DRM_DEVICES auto)

hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Host-adaptive frosted blur tuned for smooth 60fps window motion on Radeon R4
hl.config({
    decoration = {
        blur = {
            enabled           = true,
            passes            = 2,
            size              = 5,
            new_optimizations = true,
            xray              = true,
        },
    },
})
