---@diagnostic disable: need-check-nil, missing-parameter, param-type-mismatch
---@omw-context local
local self = require('openmw.self')
local core = require('openmw.core')
local I = require('openmw.interfaces')
local types = require('openmw.types')

local spellcastRecordDecoder = require('scripts.IHaveAMouthAndIDontHaveToScream.utils.spellcastRecordDecoder')

---@type openmw.types.ActorActiveEffects
local effects
local silenced = false

local function shutUp()
    core.sound.stopSay(self)
end

local function onUpdate()
    if not silenced then return end

    if effects:getEffect(core.magic.EFFECT_TYPE.Silence).magnitude == 0
        and effects:getEffect(core.magic.EFFECT_TYPE.Paralyze).magnitude == 0
    then
        silenced = false
        return
    end

    shutUp()
end

local function skipAttack(attack)
    return not attack.successful
        or (
            attack.sourceType ~= I.Combat.ATTACK_SOURCE_TYPES.Melee
            and attack.sourceType ~= I.Combat.ATTACK_SOURCE_TYPES.Ranged
        )
        or attack.ngarde_parry
end

I.Combat.addOnHitHandler(function(attack)
    if skipAttack(attack) then return end
    shutUp()
end)

I.SpellCasting.addApplyMagicEffectsHandler(function(options)
    if silenced then return end

    local record = spellcastRecordDecoder.getMagicRecord(options)

    local mutingSpell = false
    for _, effect in ipairs(record.effects) do
        if effect.id == core.magic.EFFECT_TYPE.Silence
            or effect.id == core.magic.EFFECT_TYPE.Paralyze
        then
            shutUp()
            mutingSpell = true
            break
        end
    end
    silenced = silenced or mutingSpell

    if silenced and not effects then
        effects = types.Actor.activeEffects(self)
    end
end)

return {
    engineHandlers = {
        onUpdate = onUpdate,
    }
}
