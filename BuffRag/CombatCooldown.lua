local _,F=...
local function public(value)return not(issecretvalue and issecretvalue(value))end
function F:GCDSeconds()
    if C_Spell.GetSpellCooldown then
        local ok,info=pcall(C_Spell.GetSpellCooldown,61304)
        if ok and public(info) and info and public(info.duration) and type(info.duration)=="number"and info.duration>0 and info.duration<=2.5 then return info.duration end
    end
    local _,class=UnitClass("player")
    local power=UnitPowerType and UnitPowerType("player")
    if class=="ROGUE"or power==3 then return 1 end
    local ok,haste=pcall(function()return UnitSpellHaste and UnitSpellHaste("player")or 0 end)
    return ok and public(haste)and type(haste)=="number"and math.max(1,1.5/(1+haste/100))or 1.5
end



local function fitCountdown(clock,elapsed)
    clock.fitDelay=(clock.fitDelay or 0)-elapsed
    if clock.fitDelay>0 then return end
    clock.fitDelay=.2
    local label=clock:GetCountdownFontString()
    if not label or not label.GetUnboundedStringWidth or not label.GetTextScale or not label.SetTextScale then return end
    local width=clock:GetWidth()
    local measured=label:GetUnboundedStringWidth()
    if not public(width) or not public(measured) or width<=2 or measured<=0 then return end
    local scale=label:GetTextScale()
    if scale<=0 then return end


    local normal=clock.normalTextScale or scale
    local naturalWidth=measured/scale*normal
    local target=naturalWidth>width and normal*(width-2)/naturalWidth or normal
    if math.abs(scale-target)>.001 then label:SetTextScale(target) end
    clock.normalTextScale=target<normal and normal or nil
end
local function resetCountdown(clock)
    clock.fitDelay=nil
    if clock.normalTextScale then
        local label=clock:GetCountdownFontString()
        if label then label:SetTextScale(clock.normalTextScale) end
        clock.normalTextScale=nil
    end
end
function F:CreateCombatCooldown(button)
    local cooldown=CreateFrame("Cooldown",nil,button.visual,"CooldownFrameTemplate")
    cooldown:SetAllPoints(button.visual);cooldown:EnableMouse(false)
    if cooldown.SetDrawEdge then cooldown:SetDrawEdge(true)end
    if cooldown.SetDrawBling then cooldown:SetDrawBling(false)end
    if cooldown.SetHideCountdownNumbers then cooldown:SetHideCountdownNumbers(false)end
    if cooldown.GetCountdownFontString and not (button.isModifierPreview or button.isModifierCastHold or button.ownerHold) then
        cooldown:HookScript("OnUpdate",fitCountdown)
        cooldown:HookScript("OnHide",resetCountdown)
    end


    if button.portraitModifier and cooldown.SetCountdownFont then
        pcall(cooldown.SetCountdownFont,cooldown,"GameFontHighlightOutline")
    end

    if (button.isModifierPreview or button.isModifierCastHold) and cooldown.GetCountdownFontString then
        local ok,number=pcall(cooldown.GetCountdownFontString,cooldown)
        if ok and number and number.SetTextColor then pcall(number.SetTextColor,number,1,1,1) end
    end
    button.cooldown=cooldown
end
function F:UpdateCombatCooldown(button,preview)
    local cooldown=button.cooldown
    if not cooldown then return end
    if button.cooldownGeneration==(self.cooldownGeneration or 0)then return end
    button.cooldownGeneration=self.cooldownGeneration or 0
    button.castTimerPending=false
    if button.isModifierCastHold and cooldown.SetMinimumCountdownDuration then


        local casting=button.activeCastGUID and self.db and self.db.combatCastTimeFeedback~=false
        pcall(cooldown.SetMinimumCountdownDuration,cooldown,casting and 0 or 2000)
    end
    local badge=button.selfCastBadge
    local badgeCooldown=badge and badge.ownerHold==button and badge.cooldown
    if badgeCooldown and badgeCooldown.Clear then pcall(badgeCooldown.Clear,badgeCooldown) end
    local source=button.castFeedbackSource or {}
    if (not button.combatOnly and not source.itemID)
        or (button.combatOnly and not InCombatLockdown()and not preview and not button.cleanupOnly and not button.outOfCombat)then
        if cooldown.Clear then pcall(cooldown.Clear,cooldown)end
        return
    end
    if button.activeCastGUID and self.db and self.db.combatCastTimeFeedback~=false then
        local unit=button.pet and "pet" or "player"
        local fn=button.activeChannel and UnitChannelDuration or UnitCastingDuration
        if fn and cooldown.SetCooldownFromDurationObject then


            local ok,duration=pcall(fn,unit)
            if ok and (not public(duration) or duration~=nil) then
                local mainSet=pcall(cooldown.SetCooldownFromDurationObject,cooldown,duration)
                local badgeSet=badgeCooldown and badgeCooldown.SetCooldownFromDurationObject
                    and pcall(badgeCooldown.SetCooldownFromDurationObject,badgeCooldown,duration)
                if mainSet or badgeSet then return end
            end
        end
        local info=button.activeChannel and UnitChannelInfo or UnitCastingInfo
        if info then
            local ok,_,_,_,startMs,endMs=pcall(info,unit)
            if ok and public(startMs) and public(endMs) and type(startMs)=="number"
                and type(endMs)=="number" and startMs>=0 and endMs>startMs
                and endMs<math.huge then
                local start,duration=startMs/1000,(endMs-startMs)/1000
                local mainSet=pcall(cooldown.SetCooldown,cooldown,start,duration)
                local badgeSet=badgeCooldown and pcall(badgeCooldown.SetCooldown,badgeCooldown,start,duration)
                if mainSet or badgeSet then return end
            end
        end


        button.castTimerPending=true
        button.cooldownGeneration=nil
        if cooldown.Clear then pcall(cooldown.Clear,cooldown)end
        return
    end
    if button.pet and self:PetSpellSlotMatches(button)and C_SpellBook.GetSpellBookItemCooldownDuration and cooldown.SetCooldownFromDurationObject then
        local ok=pcall(function()cooldown:SetCooldownFromDurationObject(C_SpellBook.GetSpellBookItemCooldownDuration(button.petSlot,button.petBank))end)
        if ok then return end
    end
    if source.itemID and C_Item.GetItemCooldown then
        local ok,start,duration=pcall(C_Item.GetItemCooldown,source.itemID)

        if ok and (not public(duration)or(type(duration)=="number"and duration>0))then
            if pcall(cooldown.SetCooldown,cooldown,start,duration)then return end
        end
        if cooldown.Clear then pcall(cooldown.Clear,cooldown)end
        return
    end
    local id=source.spellID
    if not id then for effect in pairs(button.castFeedbackIDs or {})do id=effect;break end end
    id=id or 61304
    if C_Spell.GetSpellCooldownDuration and cooldown.SetCooldownFromDurationObject then
        local ok=pcall(function()cooldown:SetCooldownFromDurationObject(C_Spell.GetSpellCooldownDuration(id))end)
        if ok then return end
    end
    local ok,info=pcall(C_Spell.GetSpellCooldown,id)
    if ok and public(info)and info and public(info.startTime)and public(info.duration)and type(info.startTime)=="number"and type(info.duration)=="number"then
        pcall(cooldown.SetCooldown,cooldown,info.startTime,info.duration)
    elseif cooldown.Clear then pcall(cooldown.Clear,cooldown)end
end
