local _, F = ...

local friendlyScopes={party=true,raid=true,targetFriendly=true,focusFriendly=true}
local modifierNames={shift="SHIFT",ctrl="CTRL",alt="ALT"}

function F:CurrentSelfCastModifier()
    if type(GetModifiedClick)~="function" then return nil end
    local key=GetModifiedClick("SELFCAST")
    if type(key)~="string" then return nil end
    key=key:lower()
    return modifierNames[key] and key or nil
end

function F:DisableSelfCastKey()
    if InCombatLockdown() then return false,"Wait until combat ends, then try again." end
    local previous=self:CurrentSelfCastModifier()
    if not previous then
        if self.selfCastWarning then self.selfCastWarning:Hide() end
        return true
    end
    if type(SetModifiedClick)~="function" or type(SaveBindings)~="function"
        or type(GetCurrentBindingSet)~="function" then
        return false,"WoW's keybinding controls are unavailable. Use WoW Options > Gameplay > Combat instead."
    end
    local bindingSet=GetCurrentBindingSet()
    local changed=pcall(SetModifiedClick,"SELFCAST","NONE")
    if not changed or GetModifiedClick("SELFCAST")~="NONE" then
        pcall(SetModifiedClick,"SELFCAST",modifierNames[previous])
        return false,"WoW did not accept the key change. Please try again outside combat."
    end
    local saved,result=pcall(SaveBindings,bindingSet)
    if not saved or result==false then
        pcall(SetModifiedClick,"SELFCAST",modifierNames[previous])
        return false,"WoW could not save the key change. Please try again."
    end
    self.selfCastWarned,self.selfCastWarningPending=nil,nil
    if self.selfCastWarning then self.selfCastWarning:Hide() end
    return true
end

function F:ShowSelfCastWarning(modifier,force)
    if not modifierNames[modifier] then return false end
    if InCombatLockdown() then
        self.selfCastWarningPending=modifier
        return false
    end
    if self.selfCastWarned==modifier and not force then return false end
    if not self.selfCastWarning then
        local prompt=CreateFrame("Frame","BuffRagSelfCastWarning",UIParent,"BasicFrameTemplateWithInset")
        prompt:SetSize(510,220)
        prompt:SetPoint("CENTER")
        prompt:SetFrameStrata("FULLSCREEN_DIALOG")
        prompt:SetClampedToScreen(true)
        prompt:SetMovable(true)
        prompt:EnableMouse(true)
        prompt:RegisterForDrag("LeftButton")
        prompt:SetScript("OnDragStart",function(frame)
            if not InCombatLockdown() then frame:StartMoving() end
        end)
        prompt:SetScript("OnDragStop",function(frame) frame:StopMovingOrSizing() end)
        prompt:SetScript("OnHide",function(frame) frame:StopMovingOrSizing() end)
        prompt.TitleText:SetText("Self Cast key conflict")
        local message=prompt:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        message:SetPoint("TOPLEFT",22,-45)
        message:SetWidth(466)
        message:SetJustifyH("LEFT")
        local dismiss=CreateFrame("Button",nil,prompt,"UIPanelButtonTemplate")
        dismiss:SetSize(110,26)
        dismiss:SetPoint("BOTTOMRIGHT",-20,20)
        dismiss:SetText("Keep for now")
        dismiss:SetScript("OnClick",function() prompt:Hide() end)
        local disable=CreateFrame("Button",nil,prompt,"UIPanelButtonTemplate")
        disable:SetSize(180,26)
        disable:SetPoint("BOTTOMLEFT",20,20)
        disable:SetText("Disable Self Cast Key")
        disable:SetScript("OnClick",function()
            local ok,reason=F:DisableSelfCastKey()
            if not ok then
                prompt:Show()
                prompt.message:SetText(prompt.baseMessage.."\n\n|cffff5555"..reason.."|r")
            end
        end)
        tinsert(UISpecialFrames,"BuffRagSelfCastWarning")
        prompt.message,prompt.disable=message,disable
        self.selfCastWarning=prompt
    end
    local name=modifierNames[modifier]
    self.selfCastWarning.baseMessage="WoW's Self Cast Key is "..name..", which conflicts with Buff Rag's "..name.." action on another player's frame. The spell may cast on you instead.\n\nChoose Disable Self Cast Key to set WoW's key to None. Auto Self Cast stays as it is. You can also change the key under WoW Options > Gameplay > Combat."
    self.selfCastWarning.message:SetText(self.selfCastWarning.baseMessage)
    self.selfCastWarning:Show()
    self.selfCastWarned=modifier
    self.selfCastWarningPending=nil
    return true
end

function F:WarnSelfCastAssignment(scope,value)
    if not friendlyScopes[scope] or value~=self:CurrentSelfCastModifier() then return false end
    return self:ShowSelfCastWarning(value,true)
end

function F:CheckSavedSelfCastConflict(force)
    local modifier=self:CurrentSelfCastModifier()
    if not modifier then
        self.selfCastWarned,self.selfCastWarningPending=nil,nil
        if self.selfCastWarning then self.selfCastWarning:Hide() end
        return false
    end
    if not self.db or not self.combatCatalogue then return false end
    if not self.db.combatClicks then
        self.selfCastWarned,self.selfCastWarningPending=nil,nil
        if self.selfCastWarning then self.selfCastWarning:Hide() end
        return false
    end
    for key,config in pairs(self.db.combatRows or {}) do
        local group=self.combatCatalogue[key]
        if group and group.learned and not group.itemPlaceholder and config.bindings and config.frames then
            for scope in pairs(friendlyScopes) do
                local frame=config.frames[scope]
                if frame and frame.enabled and config.bindings[scope]==modifier
                    and group.allowed and group.allowed[scope] and self:CombatGroupVisible(group,scope) then
                    self:ShowSelfCastWarning(modifier,force)
                    return true
                end
            end
        end
    end
    for scope,slots in pairs(self.db.combatClickSlots or {}) do
        if friendlyScopes[scope] and type(slots)=="table" then
            for _,mouse in ipairs(self.combatMouseByIndex) do
                local slot=slots[modifier.."-"..mouse]
                local group=slot and slot.key and self.combatCatalogue[slot.key]
                if self:CombatMouseEnabled(mouse) and slot and slot.action=="spell" and group and group.learned
                    and group.allowed[scope] and self:CombatGroupVisible(group,scope) then
                    self:ShowSelfCastWarning(modifier,force)
                    return true
                end
            end
        end
    end
    self.selfCastWarned,self.selfCastWarningPending=nil,nil
    if self.selfCastWarning then self.selfCastWarning:Hide() end
    return false
end

local watcher=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","UPDATE_BINDINGS"}) do
    watcher:RegisterEvent(event)
end
watcher:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_ENTERING_WORLD" then
        C_Timer.After(2,function() F:CheckSavedSelfCastConflict() end)
    elseif event=="PLAYER_REGEN_DISABLED" then
        if F.selfCastWarning and F.selfCastWarning:IsShown() then
            F.selfCastWarningPending=F:CurrentSelfCastModifier()
            F.selfCastWarning:Hide()
        end
    elseif event=="PLAYER_REGEN_ENABLED" then
        F:CheckSavedSelfCastConflict(F.selfCastWarningPending~=nil)
    else
        F:CheckSavedSelfCastConflict()
    end
end)
