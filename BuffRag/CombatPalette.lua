local _,F=...
local beast,dragonkin,demon,elemental,undead,humanoid,critter=1,2,3,4,6,7,8
local creatureTargets={}
local LUFFA_ID=19141
local function trinkConfigured(settings,id,slot)
    if type(settings)~='table' or settings.enabled==false then return false end
    if type(settings.defaults)=='table' and settings.defaults[slot]==id then return true end
    if type(settings.items)~='table' then return false end
    for _,entry in ipairs(settings.items)do
        if type(entry)=='table' and entry.id==id and entry.enabled~=false then return true end
    end
    return false
end
local function legacyLuffaCapability()
    local cleanse={Bleed=true}
    local swim=IsSwimming or (C_Unit and C_Unit.IsSwimming)
    local dive=IsSubmerged or (C_Unit and C_Unit.IsSubmerged)
    local swimming=swim and swim('player')
    local submerged=dive and dive('player')
    if issecretvalue then
        if issecretvalue(swimming) then swimming=nil end
        if issecretvalue(submerged) then submerged=nil end
    end
    if swimming==true or submerged==true then cleanse.Poison,cleanse.Disease=true,true end
    return {cleanse=cleanse,label='Luffa'}
end
local function trinkCapability(item)
    local api=_G.TrinkCleanse
    if type(api)=='table' and type(api.Get)=='function' then
        local ok,value=pcall(api.Get,item)
        if ok and type(value)=='table' then return value end
    elseif item==LUFFA_ID then

        return legacyLuffaCapability()
    end
end

local luffaEffects={
    {'Bleed','a bleed','bleeds'},
    {'Disease','a disease','diseases'},
    {'Poison','a poison','poisons'},
}
local dryCleanse={Bleed=true}
local wetCleanse={Bleed=true,Poison=true,Disease=true}



local function carriedLuffa()
    if not (trinkConfigured(TrinkDB,LUFFA_ID,13) or trinkConfigured(TrinkDB,LUFFA_ID,14)) then return false end
    local ok,count=pcall(C_Item.GetItemCount,LUFFA_ID,false)
    return ok and not (issecretvalue and issecretvalue(count)) and type(count)=='number' and count>0
end


local function luffaReadyAt()
    local ok,start,duration,enabled=pcall(C_Item.GetItemCooldown,LUFFA_ID)
    if not ok or (issecretvalue and (issecretvalue(start) or issecretvalue(duration)
        or issecretvalue(enabled))) then return end
    if (enabled~=1 and enabled~=true) or type(start)~='number' or type(duration)~='number' then return end
    if start>0 and duration>2.5 then return start+duration end
    return 0
end



function F:UpdateLuffaWater(preparing)
    local state=self.luffaWater
    if preparing then
        local slot=self:TrinkLuffaSlot()
        if not self.db.enabled or (not slot and not carriedLuffa()) then self.luffaWater=nil;return end
        state=state or {allTypes=wetCleanse}
        state.inBags=not slot
        self.luffaWater=state
    elseif not state then return end
    local capability=trinkCapability(LUFFA_ID)
    local types=capability and capability.cleanse
    local wet=types and (types.Poison or types.Disease) or false
    local readyAt=luffaReadyAt()
    if readyAt~=nil or state.inBags then state.readyAt=readyAt end
    local active=false


    local remind=state.inBags and readyAt and readyAt<=GetTime()
        or not state.inBags and (state.active or (state.readyAt or 0)>GetTime())
    if types and not wet and remind then
        local debuffs=self:DispelSnapshot('player','HARMFUL').types
        active=debuffs.Poison==true or debuffs.Disease==true
    end
    local changed=state.active~=active or state.wet~=wet
    state.active,state.wet=active,wet
    state.cleanse=wet and wetCleanse or dryCleanse
    if changed and not preparing and not InCombatLockdown() then
        self:RequestRefresh('Luffa water reminder')
    end
end

function F:PrepareLuffaIcon(button,linked)
    button.trinkLuffa=linked
    if not linked then
        if not button.luffaGlow then return end
        button.luffaPulse:Stop()
        button.luffaGlow:Hide()
        return
    end
    if button.luffaGlow then return end
    local glow=button.visual:CreateTexture(nil,'OVERLAY')
    glow:SetTexture('Interface\\Buttons\\UI-ActionButton-Border')
    glow:SetPoint('TOPLEFT',button.visual,'TOPLEFT',-6,6)
    glow:SetPoint('BOTTOMRIGHT',button.visual,'BOTTOMRIGHT',6,-6)
    glow:SetBlendMode('ADD')
    glow:SetVertexColor(.2,.65,1)
    glow:Hide()
    local pulse=glow:CreateAnimationGroup()
    local alpha=pulse:CreateAnimation('Alpha')
    alpha:SetFromAlpha(.28)
    alpha:SetToAlpha(.92)
    alpha:SetDuration(1.1)
    alpha:SetSmoothing('IN_OUT')
    pulse:SetLooping('BOUNCE')
    button.luffaGlow,button.luffaPulse=glow,pulse
end

function F:UpdateLuffaGlow(button)
    local glow,pulse=button.luffaGlow,button.luffaPulse
    if self.luffaWater and self.luffaWater.active then
        if not glow:IsShown() then glow:Show() end
        if not pulse:IsPlaying() then pulse:Play() end
    elseif glow:IsShown() then
        pulse:Stop()
        glow:Hide()
    end
end

local function luffaHint(button)


    local current=trinkCapability(LUFFA_ID)
    local types=current and current.cleanse or button.effects and button.effects.cleanse
    if type(types)~='table' then return 'Removes a bleed. In water, also removes diseases and poisons.' end
    local snapshot=F:DispelSnapshot('player','HARMFUL')
    local state=F.luffaWater
    if state and state.active and not types.Poison and not types.Disease then
        local poison,disease=snapshot.types.Poison,snapshot.types.Disease
        if poison or disease then
            local what=poison and disease and 'Poison and Disease' or poison and 'Poison' or 'Disease'
            if state.inBags then
                return 'Luffa is in your bags. Jump into water to remove '..what..' once equipped.'
            end
            local waiting=(state.readyAt or 0)>GetTime()
            local bleed=not waiting and snapshot.types.Bleed and 'Left-click to remove a bleed now. ' or ''
            return bleed..'Jump into water to remove '..what..(waiting and ' when Luffa is ready.' or '.')
        end
    end
    local matches={}
    for _,effect in ipairs(luffaEffects) do
        local kind=effect[1]
        if types[kind] and snapshot.types[kind] then matches[#matches+1]=effect end
    end
    if #matches==0 then
        if snapshot.complete then return 'No removable debuffs.' end
        if types.Disease and types.Poison then return 'Can remove bleeds, diseases and poisons.' end
        return 'Can remove a bleed.'
    end
    if #matches==1 then return 'Left-click to remove '..matches[1][2]..'.' end
    if #matches==2 then return 'Left-click to remove '..matches[1][3]..' and '..matches[2][3]..'.' end
    return 'Left-click to remove bleeds, diseases and poisons.'
end

function F.UpdateLuffaTooltip(button)
    GameTooltip:SetText(button.buffName,1,1,1)
    GameTooltip:AddLine(luffaHint(button),1,.82,0,true)
    GameTooltip:Show()
end



function F:CarriedLuffaReminder()
    local state=self.luffaWater
    if state and state.inBags and state.active then
        return {key='trink:luffa',name=C_Item.GetItemNameByID(LUFFA_ID) or 'Luffa',
            itemID=LUFFA_ID,unit='player',trinkLuffa=true,combatOnly=true,
            outOfCombat=true,combatPosition=3.5,action={type=''}}
    end
end



function F:PrepareCarriedLuffa(overlay,config)
    if not (self.luffaWater and self.luffaWater.inBags) then return end
    local marker=overlay.luffaMarker
    if not marker then
        marker=CreateFrame('Frame',nil,overlay.iconMask)
        marker:Hide()
        marker:EnableMouse(false)
        marker:SetMouseMotionEnabled(true)
        marker:SetFrameLevel(PlayerFrame:GetFrameLevel()+21)
        marker.visual=marker
        marker.texture=marker:CreateTexture(nil,'BACKGROUND')
        marker.texture:SetAllPoints()
        self:CreateIconOverlay(marker)
        self:PrepareLuffaIcon(marker,true)
        marker.UpdateTooltip=self.UpdateLuffaTooltip
        marker:SetScript('OnEnter',function(owner)
            GameTooltip:SetOwner(owner,'ANCHOR_RIGHT')
            owner:UpdateTooltip()
        end)
        local function hideTooltip(owner)
            if GameTooltip:GetOwner()==owner then GameTooltip:Hide() end
        end
        marker:SetScript('OnLeave',hideTooltip)
        marker:SetScript('OnHide',hideTooltip)
        overlay.luffaMarker=marker
    end
    marker.buffName=C_Item.GetItemNameByID(LUFFA_ID) or 'Luffa'
    self:PaintIcon(marker,nil,LUFFA_ID)
    local row=overlay.combatLayout
    local edge=config.grow=='left' and 'RIGHT' or 'LEFT'
    local dir=config.grow=='left' and -1 or 1
    local count=#row.displayOrder
    local wrap=config.wrap and config.wrap>0 and config.wrap or count+1
    local above=config.wrapDirection=='above' or (not config.wrapDirection and config.placement=='top')
    local pitch=config.size+self.db.spacing
    local line=math.min(2,math.floor(count/wrap))
    local col=line==2 and 0 or count%wrap
    marker:ClearAllPoints()
    marker:SetSize(config.size,config.size)
    marker:SetPoint(edge,row,edge,dir*col*pitch,(above and 1 or -1)*(line*pitch-(row:GetHeight()-config.size)/2))
end

function F:UpdateCarriedLuffa(marker,combat)
    local state=self.luffaWater
    local active=combat and state and state.inBags and state.active and not self.testUI and not self.conflictPaused
    if active then
        local dead=UnitIsDeadOrGhost('player')
        active=not (issecretvalue and issecretvalue(dead)) and not dead
    end
    if active then
        if not marker:IsShown() then marker:Show() end
        self:UpdateLuffaGlow(marker)
    elseif marker:IsShown() then
        marker.luffaPulse:Stop()
        marker.luffaGlow:Hide()
        marker:Hide()
    end
end
function F:TrinkLuffaSlot()
    local settings=TrinkDB
    if not GetInventoryItemID then return end
    for _,slot in ipairs({13,14})do
        local item=GetInventoryItemID('player',slot)
        if not (issecretvalue and issecretvalue(item)) and item==LUFFA_ID
            and trinkConfigured(settings,item,slot) then return slot end
    end
end
function F:TrinkCleanseCandidates(unit,scope)
    local result={}
    if scope~='self' or not GetInventoryItemID then return result end
    for _,slot in ipairs({13,14})do
        local item=GetInventoryItemID('player',slot)
        if not (issecretvalue and issecretvalue(item)) and type(item)=='number'
            and trinkConfigured(TrinkDB,item,slot) then
            local capability=trinkCapability(item)
            local cleanse=type(capability)=='table' and type(capability.cleanse)=='table'
                and next(capability.cleanse) and capability.cleanse or nil
            local control=type(capability)=='table' and capability.control==true
            if cleanse or control then
                local name=C_Item.GetItemNameByID and C_Item.GetItemNameByID(item)
                    or capability.label or ('Trinket '..item)
                result[#result+1]={key=item==LUFFA_ID and slot==14 and 'trink:luffa'
                        or ('trink:'..item..':'..slot),name=name,itemID=item,unit=unit,profile=scope,
                    combatOnly=true,combatPosition=3.5+(slot-13)*.01,
                    trinkCleanse=true,trinkLuffa=item==LUFFA_ID,trinkControl=control,
                    showOutOfCombat=control,effects=cleanse and {cleanse=cleanse} or {},
                    dispelReminders=cleanse~=nil,targetRule='friendly',
                    action={type='macro',macrotext='/use '..slot}}
            end
        end
    end
    return result
end
function F:TrinkLuffaCandidate(unit,scope)
    for _,candidate in ipairs(self:TrinkCleanseCandidates(unit,scope))do
        if candidate.itemID==LUFFA_ID then return candidate end
    end
end
local function creatureRule(types,ids)
    local allowed={}
    for _,kind in ipairs(types) do allowed[kind]=true end
    for _,id in ipairs(ids) do creatureTargets[id]=allowed end
end
creatureRule({beast},{1462,1513,1515,2908,8955,9901,14326,14327,1324506,1324507,1324510})
creatureRule({beast,dragonkin},{2637,18657,18658})
creatureRule({beast,humanoid,critter},{118,12824,12825,12826,28270,28271,28272,434754})
creatureRule({demon},{1098,11725,11726,1324468})
creatureRule({demon,elemental},{710,18647,1324462,1324463})
creatureRule({demon,undead},{879,5614,5615,10312,10313,10314,1328372,1328373,1328374})
creatureRule({undead},{2878,5627,9484,9485,10326,10955,1324415,1324420,1324422,1324543,1324545,1324546})
creatureRule({humanoid},{453,605,2070,6358,6770,8192,10911,10912,10953,11297,1324482,1324483,1324484})

function F:CombatCreatureType(unit,cache)
    local kind=cache[unit]
    if kind~=nil then return kind end
    if UnitCreatureType then
        local _,id=UnitCreatureType(unit)
        if not (issecretvalue and issecretvalue(id)) and type(id)=="number" and id>0 then kind=id end
    end
    cache[unit]=kind or false
    return cache[unit]
end

function F:CombatScopeFor(unit,context)
    if context=="raidParty"then return "party"end
    if context=="self"or context=="party"or context=="raid"or context=="target"or context=="focus"or context=="targetFriendly"or context=="focusFriendly"then return context end
    return self:ScopeFor(unit,context)
end
function F:CombatScopeSelected(targets,scope,allowed)
    if allowed and not allowed[scope]then return false end
    if targets[scope]then return true end
    return scope=="self" and not(targets.self or targets.party or targets.raid or targets.target or targets.focus)
end
function F:GuardFrameModifierRecipient(button,mouse,down)
    if down then return true end
    local owner=button:GetParent()
    local overlay=self.overlays[owner]
    if not overlay then return true end
    local unit=self:FrameUnit(owner,overlay.frameKind)
    local bound=button:GetAttribute("unit")
    local readable=not (issecretvalue and (issecretvalue(unit) or issecretvalue(bound)))
    local stale=not readable or not unit or unit~=bound
    local reason="Frame unit changed before modifier click"
    if not stale and button.preparedGUID then
        local guid=UnitGUID(unit)
        stale=not (issecretvalue and issecretvalue(guid)) and guid~=button.preparedGUID
    end
    if not stale then
        local modifier,count
        for _,pair in ipairs({{"shift",IsShiftKeyDown},{"ctrl",IsControlKeyDown},{"alt",IsAltKeyDown}}) do
            if pair[2] and pair[2]() then modifier=pair[1];count=(count or 0)+1 end
        end
        if count==1 then
            local mouseIndex=self:CombatMouseIndex(mouse)
            local binding=mouseIndex and self:CombatBindingKey(modifier,mouseIndex)
            if not mouseIndex or not binding then return true end
            local macro=button:GetAttribute(modifier.."-macrotext"..mouseIndex)
            if issecretvalue and issecretvalue(macro) then stale=true
            elseif type(macro)=="string" then
                local recipient=macro:match("/cast%s+%[@([%w]+),")
                    or macro:match("/use%s+%[@([%w]+),")
                if recipient and recipient~=unit then stale=true end
            end



            local source=button.safeButtons and button.safeButtons[binding]
            if not stale and source and not self:IsSelf(unit)
                and self:RangeStatus(unit,source.buffSpellID,source.rangeItem)==false then
                stale=true
                reason="Frame recipient out of range"
            end
        end
    end
    if not stale then return true end


    for _,modifier in ipairs({"shift-","ctrl-","alt-"}) do
        for mouseIndex=1,6 do self:SetMouseAction(button,modifier,mouseIndex,nil) end
    end
    self:RequestRefresh(reason)
    return false
end
function F:BeginFrameCombatCast(frame,mouse,down)
    local combat=InCombatLockdown() or self:IsDuelCombat()
    if not combat and not self:GuardFrameModifierRecipient(frame,mouse,down) then return end
    local mod,count=nil,0
    for _,pair in ipairs({{"shift",IsShiftKeyDown},{"ctrl",IsControlKeyDown},{"alt",IsAltKeyDown}})do
        if pair[2] and pair[2]()then mod=pair[1];count=count+1 end
    end
    if count==1 then
        local mouseIndex=self:CombatMouseIndex(mouse)
        local binding=mouseIndex and self:CombatBindingKey(mod,mouseIndex)
        local buttons=combat and frame.combatButtons or frame.safeButtons
        if combat and frame:GetAttribute('dual-profile')then buttons=frame.combatButtonsByRelation and frame.combatButtonsByRelation[frame:GetAttribute('state-relation')or 'enemy']end
        frame.feedbackCombatButton=buttons and binding and buttons[binding]
        if frame.feedbackCombatButton then
            local overlay=self.overlays[frame:GetParent()]
            frame.feedbackCombatButton.castHoldEligible=overlay and
                (overlay.modifierClick==frame or overlay.click==frame)
            self:BeginIconCast(frame.feedbackCombatButton,mouse,down)
            if frame.feedbackCombatButton.castHoldEligible and not down then
                self:ShowModifierCastHold(overlay,frame.feedbackCombatButton)
            end
        end
    end
end
function F:EndFrameCombatCast(frame,mouse,down)
    if frame.feedbackCombatButton then self:EndIconCast(frame.feedbackCombatButton,mouse,down)end
    frame.feedbackCombatButton=nil
end

local soulstoneItems={}
for _,id in ipairs(F.stoneTypes.soul.items) do soulstoneItems[id]=true end

local function appendSoulstone(result,unit,scope)
    local entry=F.spells.soul
    if not entry or not F.db.targetScopes.soul[scope:gsub("Friendly$","")] then return end



    local binding
    for index=#result,1,-1 do
        local row=result[index]
        if not row.combatModifier and (row.key=="soul" or soulstoneItems[row.itemID]) then
            if row.keybind then binding=row end
            table.remove(result,index)
        end
    end
    if scope=="target" or scope=="focus" then return end


    local candidate=F:BuffCandidate(entry,unit)
    if not candidate or not candidate.itemID then return end


    if unit~="player" then
        local macro=F:TargetMacro(unit,nil,candidate.itemID)
        if not macro then return end
        candidate.action={type="macro",macrotext=macro}
    end
    candidate.combatOnly=true
    candidate.queue=false
    candidate.profile=scope
    candidate.targetRule="friendly"
    candidate.combatPosition=(result[#result] and result[#result].combatPosition or 3)+1
    if binding then candidate.keybind,candidate.keybindOverride=binding.keybind,binding.keybindOverride end
    result[#result+1]=candidate
end



local function queueGroup(self,entry)
    if not entry or entry.kind or not self.combatCatalogue then return end
    local group=self.combatCatalogue["family:"..entry.key]
    if group and group.learned and group.allowed.self and not group.deadTarget then return group end
end

function F:CombatQueueChoices()
    local choices={}
    for _,entry in ipairs(self.catalogue) do
        if queueGroup(self,entry) then
            choices[#choices+1]={value=entry.key,text=entry.label}
        end
    end
    return choices
end

local function prepareCombatQueue(self,result)
    local entry=self.spells[self.db.combatQueueBuff]
    local group=queueGroup(self,entry)
    if not group then return end


    for _,candidate in ipairs(result) do
        if candidate.key==entry.key and candidate.spellID and not candidate.combatModifier then
            candidate.combatQueue=true
            return
        end
    end
    local name,id=self:LearnedSpell(entry.ids)
    if not id then return end
    result[#result+1]={
        key=entry.key,name=name,unit="player",spellID=id,profile="self",
        combatOnly=true,combatQueue=true,queue=false,
        combatPosition=(result[#result] and result[#result].combatPosition or 3)+1,
        action={type="spell",spell=id},
    }
end

function F:BuildCombatCandidates(unit,context,preview,profile,rowCache)
    local result={}
    local scope=profile or self:CombatScopeFor(unit,context)
    local trinkets=self:TrinkCleanseCandidates(unit,scope)
    if not self.db.combatClicks and not preview then
        for _,candidate in ipairs(trinkets)do result[#result+1]=candidate end
        return result
    end
    local rows=rowCache and rowCache[scope]
    if not rows then
        rows=self:CombatRowsForScope(scope)
        if rowCache then rowCache[scope]=rows end
    end
    for _,row in ipairs(rows)do
        local group,config=row.group,row.config
        if group and group.itemPlaceholder then
            local base=scope:gsub('Friendly$','')
            for index,item in ipairs(self.db.items)do
                local selected=item.enabled and item.combat and self:CombatScopeSelected(item,base)
                local category=selected and self:ItemCategory(item)
                if category and (not category.selfOnly or item.self~=false) and self:ItemTargetAllowed(category,unit,scope)then
                    local data=self:CustomItemData(item.id,unit,category)
                    if data.usable and not data.hidden then result[#result+1]={key='items',name=data.name,itemID=item.id,customItem=item.id,itemIndex=index,unit=unit,
                        combatOnly=true,combatPosition=row.combatPosition+index/(#self.db.items+1),profile=scope,
                        effects=category,dispelReminders=item.dispelReminders~=false,targetRule=scope:find('Friendly',1,true)and 'friendly'or((scope=='target'or scope=='focus')and 'enemy'or nil),
                        action=self:ItemAction(item,unit,scope,category)}end
                end
            end
        elseif group and group.learned and (preview or not group.pet or group.available) then
            local id=self:CombatChosenRank(group,scope,not preview)
            local function add(candidate,extra)
                if not candidate then return end
                candidate.combatOnly=true;candidate.queue=false
                if group.hasRanks and row.frame.showRankBadge then
                    for _,rank in ipairs(group.ranks) do
                        if rank.id==id then
                            candidate.rankBadge=rank.label:match("[Rr]ank%s*(%d+)")
                            break
                        end
                    end
                end
                candidate.showOutOfCombat=self:CombatModifierInBuffMode(group,row.modifier)
                    or (self:CombatSupportsOutOfCombat(group) and row.frame.outOfCombat==true)
                candidate.keybind=not extra and not row.modifier and row.frame.keybind or nil
                if candidate.keybind then candidate.keybindOverride=row.frame.keybindOverride end
                candidate.combatModifier=not extra and row.modifier or nil
                candidate.combatMouse=candidate.combatModifier and 1 or nil
                candidate.combatPosition=row.combatPosition+(extra and .001 or 0)
                candidate.profile=scope;candidate.effects=candidate.itemID and self:ItemCategory({id=candidate.itemID})or self:ActionMetadata(id)
                candidate.creatureTargets=creatureTargets[id]
                if (id==2878 or id==5627 or id==10326) and C_Spell.GetOverrideSpell then
                    local override=C_Spell.GetOverrideSpell(id)
                    if not (issecretvalue and issecretvalue(override)) then
                        candidate.creatureTargets=creatureTargets[override] or candidate.creatureTargets
                    end
                end
                candidate.dispelReminders=row.frame.dispelReminders~=false
                candidate.pet=group.pet;candidate.petSlot=group.petSlot;candidate.petBank=group.petBank
                if group.pet then for _,rank in ipairs(group.ranks)do if rank.id==id then candidate.petSlot,candidate.petBank=rank.petSlot,rank.petBank end end end
                candidate.targetRule=(unit=="target"or unit=="focus")and(scope:find('Friendly',1,true)and 'friendly'or 'enemy')or nil
                candidate.allowDead=group.deadTarget
                candidate.combatRes=group.deadTarget and self:IsBattleResurrection(id)
                result[#result+1]=candidate
            end
            local source=group.source
            if source and source.kind then
                if source.kind=="poison" and self.db.poisonHands[source.key]=="both"then
                    add(self:PoisonCandidate(source,unit,true,16))
                    add(self:PoisonCandidate(source,unit,true,17),true)
                else
                    local candidate
                    if source.created then candidate=self:CreatedItemCandidate(source,false,true,id)
                    else candidate=self:BuffCandidate(source,unit,true,id) end
                    if candidate and candidate.creation then
                        candidate.spellID=id;candidate.action={type="spell",spell=id}
                    end
                    add(candidate)
                end
            else
                add({key=source and source.key or group.key,name=group.name,spellID=id,unit=unit,action=self:CombatSpellAction(group,unit,id,scope)})
            end
        end
    end
    local slots=self.db.combatClickSlots and self.db.combatClickSlots[scope]
    if slots then
        for _,modifier in ipairs({"shift","ctrl","alt"}) do
            for mouseIndex,mouse in ipairs(self.combatMouseByIndex) do
                local binding=modifier.."-"..mouse
                local slot=slots[binding]
                local group=slot and slot.key and self.combatCatalogue[slot.key]
                if self:CombatMouseEnabled(mouse) and slot and slot.action=="spell" and group and group.learned
                    and group.allowed[scope] and self:CombatGroupVisible(group,scope)
                    and (preview or not group.pet or group.available) then
                    local id=slot.rankID or self:CombatChosenRank(group,scope,not preview)
                    local rankLearned=not slot.rankID
                    for _,rank in ipairs(group.ranks) do
                        if rank.id==slot.rankID and rank.learned then rankLearned=true end
                    end
                    if id and rankLearned then
                        local effects=self:ActionMetadata(id)
                        local rankBadge
                        if group.hasRanks and slot.rankID and slot.showRankBadge~=false then
                            for _,rank in ipairs(group.ranks) do
                                if rank.id==id then
                                    rankBadge=rank.label:match("[Rr]ank%s*(%d+)")
                                    break
                                end
                            end
                        end
                        result[#result+1]={key=slot.key,name=group.name,spellID=id,unit=unit,rankBadge=rankBadge,
                            action=self:CombatSpellAction(group,unit,id,scope),combatOnly=true,
                            showOutOfCombat=self:CombatModifierInBuffMode(group,modifier),
                            combatModifier=modifier,combatMouse=mouseIndex,
                            combatPosition=3+(mouseIndex-1)*.01,profile=scope,
                            effects=effects,dispelReminders=true,pet=group.pet,
                            petSlot=group.petSlot,petBank=group.petBank,
                            targetRule=(unit=="target" or unit=="focus") and
                                (scope:find("Friendly",1,true) and "friendly" or "enemy") or nil,
                            allowDead=group.deadTarget,
                            combatRes=group.deadTarget and self:IsBattleResurrection(id)}
                    end
                end
            end
        end
    end
    for _,candidate in ipairs(trinkets)do result[#result+1]=candidate end
    table.sort(result,function(a,b)return a.combatPosition<b.combatPosition end)
    if scope=="self" and self.db.combatClicks and self.db.combatQueueBuff then
        prepareCombatQueue(self,result)
    end
    appendSoulstone(result,unit,scope)
    return result
end
function F:FrameOutOfCombatCandidates(unit,kind,combatCandidates,cleanup,previewProfile)
    local result=cleanup or {}
    local profile=previewProfile or self:CombatScopeFor(unit,kind)
    if not previewProfile and (kind=='target' or kind=='focus') then
        local friendly=UnitIsFriend('player',unit)
        if not (issecretvalue and issecretvalue(friendly)) and friendly then profile=kind..'Friendly' end
        if profile==kind and UnitCanAttack then
            local hostile=UnitCanAttack('player',unit)
            if (issecretvalue and issecretvalue(hostile)) or not hostile then return result end
        end
    end
    local dead=UnitIsDeadOrGhost(unit)
    if issecretvalue and issecretvalue(dead) then return result end
    local recoveryPositions,types
    if cleanup then
        recoveryPositions={}
        for _,candidate in ipairs(cleanup) do recoveryPositions[candidate.combatPosition]=true end
    end
    for _,candidate in ipairs(combatCandidates or self:BuildCombatCandidates(unit,kind,false,profile)) do


        local waterHint=not previewProfile and candidate.trinkLuffa and self.luffaWater and self.luffaWater.active
        if (candidate.showOutOfCombat or waterHint) and candidate.profile==profile and (candidate.allowDead==true)==(dead==true)
            and not (recoveryPositions and recoveryPositions[candidate.combatPosition]) then
            local allowed=candidate.creatureTargets
            local kind
            if allowed and not previewProfile then
                types=types or {}
                kind=self:CombatCreatureType(unit,types)
            end
            if not kind or allowed[kind] then
                local copy=self:CopySettings(candidate)
                copy.outOfCombat=true
                result[#result+1]=copy
            end
        end
    end
    return result
end
function F:ReportCombatSetup()
    self:Print("v"..self.version.." combat mode "..(self.db.combatClicks and "enabled"or "disabled").."; combat "..(InCombatLockdown()and "active"or "inactive")..".")
    self:Print("Duel mode "..(self:IsDuelCombat() and "active" or "inactive")..".")
    local overlay=self.overlays[PlayerFrame]
    local icons=overlay and overlay.combatLayout and overlay.combatLayout.displayOrder or {}
    for _,icon in ipairs(icons)do
        self:Print(icon.buffName.."; position="..icon.combatPosition.."; "..(icon.combatModifier and icon.combatModifier:upper()or "direct click").."; prepared="..(icon.buffSpellID or "item")..".")
    end
    self:Print("Prepared self combat icons: "..#icons..". The buff queue runs outside combat.")
    local button=self.combatQueueIcon
    self:Print("Queue key in combat: "..(button and button.buffName or "None")..".")
    local state=self.shieldSnapshot
    if state then
        local shield=state.key and self.spells[state.key]
        local detail=shield and (shield.label..", charges "..(state.count or "unavailable"))
            or (state.missing and "missing" or "aura data incomplete")
        local native=button and button.shieldEntry and button.nativeBuff
        if native and native.visible then detail=detail..", Blizzard charge display active"
        elseif native and native.failed then detail=detail..", Blizzard charge display unavailable" end
        self:Print("Shield status: "..detail..".")
    end
end
