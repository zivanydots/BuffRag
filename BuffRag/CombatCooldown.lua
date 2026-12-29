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


local compactFormatter
local function makeCompactFormatter()
    local formatter=C_StringUtil.CreateNumericRuleFormatter()
    local up=Enum.NumericRuleFormatRounding.Up
    formatter:SetBreakpoints({

        {threshold=0,step=1,rounding=up,max=99,format="%d"},
        {threshold=100,step=60,rounding=up,format="%dm",components={{div=60}}},
        {threshold=3600,step=3600,rounding=up,format="%dh",components={{div=3600}}},
        {threshold=86400,step=86400,rounding=up,format="%dd",components={{div=86400}}},
    })
    return formatter
end
local function setCompactCountdown(clock)
    if clock.SetCountdownFormatter and C_StringUtil and C_StringUtil.CreateNumericRuleFormatter then
        if compactFormatter==nil then
            local ok,formatter=pcall(makeCompactFormatter)
            compactFormatter=ok and formatter or false
        end
        if compactFormatter and pcall(clock.SetCountdownFormatter,clock,compactFormatter) then return end
    end

    if clock.SetCountdownAbbrevThreshold then clock:SetCountdownAbbrevThreshold(60) end
end
function F:CreateCombatCooldown(button)
    local cooldown=CreateFrame("Cooldown",nil,button.visual,"CooldownFrameTemplate")
    cooldown:SetAllPoints(button.visual);cooldown:EnableMouse(false)
    if cooldown.SetDrawEdge then cooldown:SetDrawEdge(true)end
    if cooldown.SetDrawBling then cooldown:SetDrawBling(false)end
    if cooldown.SetHideCountdownNumbers then cooldown:SetHideCountdownNumbers(false)end
    if not (button.isModifierPreview or button.isModifierCastHold or button.ownerHold) then
        setCompactCountdown(cooldown)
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
