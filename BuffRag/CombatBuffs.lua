local _,F=...
local function public(value) return not (issecretvalue and issecretvalue(value)) end



local function chargeFormatter()
    local formatter=C_StringUtil.CreateNumericRuleFormatter()
    formatter:SetBreakpoints({
        {threshold=0,format=""},
        {threshold=1,format="|cffffa6001|r"},
        {threshold=2,format="%d"},
    })
    return formatter
end

local function configureNativeBuff(state,button,entry,fontSize)
    local container=state.container
    if not container then
        container=CreateFrame("AuraContainer",nil,button,"CustomAuraContainerTemplate")
        state.container=container
        container:Hide()
        container:SetAllPoints(button)
        container:SetMouseClickEnabled(false)
        container:SetMouseMotionEnabled(false)
        container:SetAlpha(0)
    end


    local key=fontSize and "charges"..fontSize or "buff"
    if state.active and state.active~=key then container:SetAuraSlotEnabled(state.active,false) end
    local ids={}
    for _,id in ipairs(entry.ids) do ids[id]=true end
    for _,id in ipairs(entry.auraIDs or {}) do ids[id]=true end
    local filters={includeSpellIDs=ids}
    if state.slots[key] then
        container:SetAuraSlotCandidateFilters(key,filters)
        container:SetAuraSlotEnabled(key,true)
    else
        local formatter
        if fontSize then
            local ok,result=pcall(chargeFormatter)
            if ok then formatter=result end
        end
        container:AddAuraSlot(key,"HELPFUL",{
            candidateFilters=filters,
            initializeFrame=function(frame)
                frame:SetAllPoints(button)
                frame:SetMouseClickEnabled(false)
                frame:SetMouseMotionEnabled(false)
                if not fontSize then
                    frame:SetFrameLevel(button:GetFrameLevel()+1)
                    local shade=frame:CreateTexture(nil,"ARTWORK")
                    shade:SetAllPoints(button.texture)
                    shade:SetColorTexture(0,0,0,.5)
                    return
                end
                frame:SetFrameLevel(button:GetFrameLevel()+4)


                local shade=CreateFrame("StatusBar",nil,frame)
                shade:SetAllPoints(button.texture)
                shade:SetFrameLevel(button:GetFrameLevel()+1)
                shade:EnableMouse(false)
                shade:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
                shade:SetStatusBarColor(0,0,0,.5)
                frame:SetApplicationBar(shade,{minApplications=1,maxApplications=2})
                local count=frame:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                count:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",0,0)
                count:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",fontSize,"THICKOUTLINE")
                count:SetTextColor(1,1,1)
                frame:SetApplicationCount(count,{formatter=formatter})
            end,
        })
        state.slots[key]=true
    end
    container:SetUnit(button.buffUnit)
    state.active,state.entry,state.unit,state.fontSize=key,entry,button.buffUnit,fontSize
    container:SetEnabled(true)
    container:Show()
end

local function prepareNativeBuff(button,entry,fontSize)
    local state=button.nativeBuff
    if not state then
        if not entry or not AuraContainerSortMethod then return end
        state={slots={}}
        button.nativeBuff=state
    end
    if state.failed then return end
    state.visible=false
    if state.container then state.container:SetAlpha(0) end
    if not entry then
        state.entry=nil
        state.container:SetEnabled(false)
        state.container:Hide()
    elseif state.entry~=entry or state.unit~=button.buffUnit or state.fontSize~=fontSize then
        if not pcall(configureNativeBuff,state,button,entry,fontSize) then
            state.failed=true
            if state.container then state.container:Hide() end
        end
    end
end



function F:PrepareCombatBuff(button,entry)
    if entry and (entry.kind=="items" or entry.created or entry.kind=="stoneConsumable" or button.isCreation) then
        entry=nil
    end
    if not entry and not button.combatBuff then return end
    button.combatBuff=entry
    local fontSize=self:PrepareShieldCharges(button,entry)
    local kind=entry and entry.kind
    local aura=not kind or kind=="petSacrifice" or kind=="soul"
    prepareNativeBuff(button,aura and entry or nil,fontSize)
end



local snapshots={}
function F:InvalidateCombatBuffs(unit)
    if not unit or unit=="player" then self.shieldSnapshot=nil end
    if not unit then
        snapshots={}
    else
        snapshots[unit]=nil
        snapshots.target,snapshots.focus=nil,nil
    end
end

function F:CombatBuffSnapshot(unit)
    local state=snapshots[unit]
    if not state then
        local scan=self:ReadHelpfulAuras(unit)
        state={complete=scan.complete,expires={}}


        if #scan.auras==0 and C_Secrets and C_Secrets.ShouldAurasBeSecret then
            local ok,restricted=pcall(C_Secrets.ShouldAurasBeSecret)
            if not ok or not public(restricted) or restricted then state.complete=false end
        end
        if unit=="player" and self.class=="SHAMAN" then state.playerAuras={} end
        for _,aura in ipairs(scan.auras) do
            local id,expires=aura.spellId,aura.expirationTime
            if public(id) and type(id)=="number" then
                local untilTime=public(expires) and type(expires)=="number" and expires>0 and expires or math.huge
                state.expires[id]=math.max(state.expires[id] or 0,untilTime)
                if state.playerAuras then state.playerAuras[id]=aura end
            else
                state.complete=false
            end
        end
        snapshots[unit]=state
    end
    return state
end

local function activeAura(self,entry,unit)
    local state=self:CombatBuffSnapshot(unit)
    local expires=0
    for _,id in ipairs(entry.ids) do expires=math.max(expires,state.expires[id] or 0) end
    for _,id in ipairs(entry.auraIDs or {}) do expires=math.max(expires,state.expires[id] or 0) end
    if expires==0 then return false,not state.complete end
    local early=self:SupportsEarlyReapply(entry) and self.db.reapplyEarly[entry.key] or 0
    return expires>GetTime()+early*60,false
end

function F:UpdateCombatBuff(button,alreadyDim,alpha)
    local entry=button.combatBuff
    local dim,restricted
    if button.shieldEntry then
        dim,restricted=self:UpdateShieldCharges(button)
    elseif entry.kind=="tracking" then
        if C_Minimap and C_Minimap.GetTrackingInfo and C_Minimap.GetNumTrackingTypes then
            local ok,active=pcall(self.Tracking,self,button.buffName,entry)
            dim=ok and public(active) and active==true
        end
    elseif entry.kind=="weapon" or entry.kind=="stoneWeapon" or entry.kind=="poison" then
        if C_Item.GetWeaponEnchantInfo or GetWeaponEnchantInfo then
            local ok,active=pcall(self.WeaponImbued,self,button.weaponSlot or 16)
            dim=ok and public(active) and active==true
        end
    else
        dim,restricted=activeAura(self,entry,button.buffUnit)
    end
    local native=button.nativeBuff
    if native and native.entry and not native.failed then
        local show=restricted and not alreadyDim or false
        if show~=native.visible then
            native.container:SetAlpha(show and alpha or 0)
            native.visible=show
        end
    end
    return dim
end
