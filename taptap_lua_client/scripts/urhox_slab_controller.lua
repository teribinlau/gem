-- TapTap制造 UrhoX 3D Slab Scene & Shader Uniform Controller (v1.2.0)
-- Drives pixel_holo_slab_urhox.glsl uniforms (cHoloMode..cPolish) and touch/gyro
-- spring-damped pitch/yaw rotation. Runs cleanly inside UrhoX OR headless Lua 5.4 tests.

local UrhoXSlabController = {}
UrhoXSlabController.__index = UrhoXSlabController

local HOLO_MODE_BY_RARITY = {
    C = 0, U = 1, R = 2, HR = 3, SR = 4, UR = 5, GRAIL = 6,
}

local function clamp(x, lo, hi)
    if x < lo then return lo end
    if x > hi then return hi end
    return x
end

function UrhoXSlabController.new(urho_node, urho_material)
    local self = setmetatable({}, UrhoXSlabController)
    self.node = urho_node         -- Optional UrhoX Node
    self.material = urho_material -- Optional UrhoX Material using pixel_holo_slab_urhox.glsl
    self.pitch = 0.0
    self.yaw = 0.0
    self.target_pitch = 0.0
    self.target_yaw = 0.0
    self.auto_sway = true
    self.elapsed = 0.0
    self.uniforms = {
        cHoloMode = 3,
        cHoloStrength = 0.85,
        cPatternFreq = 1.0,
        cPaletteSteps = 10.0,
        cParallaxDepth = 0.035,
        cGrime = 0.0,
        cCrease = 0.0,
        cWhitening = 0.0,
        cPolish = 1.0,
    }
    return self
end

function UrhoXSlabController:configure_card(card, blueprint, grade_key)
    local rarity = (card and card.rarity) or "HR"
    local mode = HOLO_MODE_BY_RARITY[rarity] or 3
    local is_bl10 = (grade_key == "BL-10")
    local is_altered = (grade_key == "Altered")

    self.uniforms.cHoloMode = is_altered and 1 or mode
    self.uniforms.cHoloStrength = is_bl10 and 1.15 or ((mode >= 5) and 1.0 or 0.82)
    self.uniforms.cPatternFreq = (card and card.era and card.era >= 4) and 1.35 or 1.0
    self.uniforms.cPaletteSteps = is_bl10 and 8.0 or ((mode >= 5) and 12.0 or 10.0)
    self.uniforms.cParallaxDepth = (blueprint and blueprint.slab_form == "relic_130pt") and 0.055 or 0.035
    self:_push_uniforms()
    return self.uniforms
end

function UrhoXSlabController:set_condition(grime, crease, whitening, polish)
    self.uniforms.cGrime = clamp(grime or 0.0, 0.0, 1.0)
    self.uniforms.cCrease = clamp(crease or 0.0, 0.0, 1.0)
    self.uniforms.cWhitening = clamp(whitening or 0.0, 0.0, 1.0)
    self.uniforms.cPolish = clamp(polish or 1.0, 0.0, 1.0)
    self:_push_uniforms()
end

function UrhoXSlabController:on_touch_drag(dx, dy)
    self.auto_sway = false
    self.target_yaw = clamp(self.target_yaw + dx * 0.28, -28.0, 28.0)
    self.target_pitch = clamp(self.target_pitch + dy * 0.24, -22.0, 22.0)
end

function UrhoXSlabController:update(dt)
    self.elapsed = self.elapsed + (dt or 0.016)
    if self.auto_sway then
        self.target_yaw = math.sin(self.elapsed * 1.35) * 16.0
        self.target_pitch = math.cos(self.elapsed * 0.95) * 9.0
    end
    local k = math.min(1.0, (dt or 0.016) * 8.0)
    self.yaw = self.yaw + (self.target_yaw - self.yaw) * k
    self.pitch = self.pitch + (self.target_pitch - self.pitch) * k

    if self.node and self.node.SetRotation and Quaternion then
        self.node:SetRotation(Quaternion(self.pitch, self.yaw, 0.0))
    end
    return self.pitch, self.yaw
end

function UrhoXSlabController:_push_uniforms()
    if self.material and self.material.SetShaderParameter then
        for name, val in pairs(self.uniforms) do
            self.material:SetShaderParameter(name, Variant and Variant(val) or val)
        end
    end
end

return UrhoXSlabController
