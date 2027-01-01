local _,F=...
local function public(value)return not(issecretvalue and issecretvalue(value))end
local visualAuraLimit=4
local function read(fn,...)
    if not fn then return end
    local ok,value=pcall(fn,...)
    if ok and public(value)then return value end
end
local dispelOverrides={
    [8166]={cleanse={Poison=true}},
    [8170]={cleanse={Disease=true}},
}
function F:ActionMetadata(id)
    if dispelOverrides[id] then return dispelOverrides[id] end
    return (self.actionEffects or {})[id]or {}
end


local restoreMana={
    [436]=true,[437]=true,[438]=true,[2023]=true,[11903]=true,
    [17530]=true,[17531]=true,[21395]=true,[21396]=true,[1309726]=true,
}
local healthstones={}
for _,itemID in ipairs(F.stoneTypes.health.items) do healthstones[itemID]=true end
local function consumableSubclass(itemID)
    if not (C_Item.GetItemInfoInstant and Enum and Enum.ItemClass and Enum.ItemConsumableSubclass) then return end
    local ok,_,_,_,_,_,class,subclass=pcall(C_Item.GetItemInfoInstant,itemID)
    if ok and public(class) and public(subclass) and class==Enum.ItemClass.Consumable then return subclass end
end
local function selfUseOnly(itemID,id,metadata,subclass)
    if metadata.selfHealOnly or restoreMana[id] or (not id and healthstones[itemID]) then return true end
    if metadata.heal or metadata.purge then return false end
    if id and read(C_Spell.IsSelfBuff,id) then return true end
    if not subclass then return false end
    local kinds=Enum.ItemConsumableSubclass
    if subclass~=kinds.Potion and subclass~=kinds.Elixir and subclass~=kinds.Flasksphials
        and subclass~=kinds.Fooddrink then return false end

    return not (read(C_Item.ItemHasRange,itemID) or read(C_Item.IsHarmfulItem,itemID)
        or (id and (read(C_Spell.SpellHasRange,id) or read(C_Spell.IsSpellHarmful,id))))
end
function F:ItemUseSpellID(itemID)
    local effect,id
    if C_Item.GetItemSpell then
        local ok,a,b=pcall(C_Item.GetItemSpell,itemID)
        if ok then effect,id=a,b end
        if not(public(id)and type(id)=='number')then
            id=nil
            if public(effect)and type(effect)=='number'then id=effect
            elseif public(effect)and type(effect)=='table'then
                local parsed,value=pcall(function()return effect.spellID or effect.spellId end)
                if parsed and public(value)and type(value)=='number'then id=value end
            end
        end
    end
    return id
end
function F:ItemCategory(entry)
    local id=self:ItemUseSpellID(entry.id)
    local metadata=id and self:ActionMetadata(id) or {}
    local subclass=not metadata.heal and consumableSubclass(entry.id)
    if subclass and subclass==Enum.ItemConsumableSubclass.Bandage then
        metadata={heal=true}
    end
    local fishing=self:FishingItemKind(entry.id,id)
    local use=fishing and 'fishingpole' or entry.useOn
    local weapon=use=='mainhand' or use=='offhand' or use=='fishingpole'
    local fixedSelf=not weapon and selfUseOnly(entry.id,id,metadata,subclass)
    if fixedSelf then use='self'
    elseif not use or use=='auto'then
        if metadata.heal or metadata.cleanse then use=metadata.purge and 'either'or 'friendly'
        elseif metadata.purge then use='enemy'
        elseif public(id)and type(id)=='number'then
            local help=read(C_Spell.IsSpellHelpful,id)
            local harm=read(C_Spell.IsSpellHarmful,id)
            if help==nil and harm==nil then use='friendly'
            else use=help and(harm and 'either'or 'friendly')or(harm and 'enemy'or 'self') end
        else use='friendly'end
    end
    local role=entry.cleanupRole
    if role=='healing' then role='none' end
    if not role or role=='auto'then role=metadata.cleanse and 'cleansing'or 'none' end
    local types=entry.cleanseTypes
    if not entry.cleanseOverride and(not types or not next(types))then types=metadata.cleanse end
    return {useOn=use,fixedSelf=fixedSelf,selfOnly=weapon or use=='self',
        fixedPole=fishing~=nil,fishing=fishing or (use=='fishingpole' and 'lure' or nil),
        role=role,cleanse=role=='cleansing'and types or nil,purge=metadata.purge}
end
function F:ItemTargetAllowed(category,unit,scope)
    local friendly=scope=='targetFriendly'or scope=='focusFriendly'or(scope~='target'and scope~='focus')
    if category.selfOnly then return scope=='self' end
    if category.useOn=='enemy'then return not friendly end
    if category.useOn=='friendly'then return friendly end
    return true
end
function F:ItemAction(entry,unit,scope,category)
    local use=(category or self:ItemCategory(entry)).useOn
    if use=='mainhand' or use=='offhand' or use=='fishingpole' then
        return {type='macro',macrotext='/use item:'..entry.id..'\n/use '..(use=='offhand' and 17 or 16),
            mainHandItem=use=='mainhand' and entry.id or nil}
    end
    local qualifier=(scope=='target'or scope=='focus')and 'harm'or 'help'
    if use=='self'then unit='player';qualifier='help'end
    return {type='macro',macrotext='/use [@'..unit..',exists,'..qualifier..',nodead] item:'..entry.id}
end

function F:InvalidateDispelSnapshots(unit)
    if not unit then self.dispelSnapshots={};return end
    for key in pairs(self.dispelSnapshots or {}) do
        local cachedUnit=key:match('^[^:]+')
        local same=read(UnitIsUnit,unit,cachedUnit)
        if unit==cachedUnit or same==true or same==1 or (same==nil and (cachedUnit=='target' or cachedUnit=='focus')) then
            self.dispelSnapshots[key]=nil
        end
    end
end


local function describesBleed(aura,index)
    local api=C_TooltipInfo
    if not api then return false end
    local id=aura.auraInstanceID
    local tip=public(id) and id and read(api.GetUnitDebuffByAuraInstanceID,'player',id)
    if not tip and index then tip=read(api.GetUnitDebuff,'player',index) end
    if not tip or not public(tip.lines) then return false end
    for _,line in ipairs(tip.lines or {}) do
        local text=public(line) and line.leftText
        if public(text) and type(text)=='string' then
            text=text:lower()
            if text:match('^bleeding%.?$') or text:match('^bleeding for ') or text:match('^bleeding,? taking ')
                or text:match('^bleeds? for ') or text:find('bleed damage every',1,true)
                or text:find('bleed damage over',1,true) then return true end
        end
    end
    return false
end
function F:DispelSnapshot(unit,filter)
    self.dispelSnapshots=self.dispelSnapshots or {}
    local key=unit..':'..filter
    if self.dispelSnapshots[key]then return self.dispelSnapshots[key]end
    local snapshot={types={},unreadableIDs={},complete=false}
    self.dispelSnapshots[key]=snapshot
    if unit~='player' and self:IsSelf(unit) then
        snapshot=self:DispelSnapshot('player',filter)
        self.dispelSnapshots[key]=snapshot
        return snapshot
    end
    local unreadable=false
    local auraAPI=C_UnitAuras
    local combat=InCombatLockdown()
    if combat and auraAPI and auraAPI.GetAuraDispelTypeColor and auraAPI.GetUnitAuraInstanceIDs then
        local dispellable=AuraUtil and AuraUtil.AuraFilters and AuraUtil.AuraFilters.Dispellable or 'DISPELLABLE'
        local ids=read(auraAPI.GetUnitAuraInstanceIDs,unit,filter..'|'..dispellable,visualAuraLimit)
        if type(ids)=='table' then
            snapshot.nativeIDs={}
            pcall(function()
                for _,id in ipairs(ids) do
                    if public(id) and type(id)=='number' then
                        snapshot.nativeIDs[#snapshot.nativeIDs+1]=id
                        if #snapshot.nativeIDs==visualAuraLimit then break end
                    end
                end
            end)
        end
    end
    local checkBleeds=not combat and unit=='player' and filter=='HARMFUL'
        and self.luffaWater and not self.luffaWater.inBags
    local function collect(aura,id,index)
        if not public(aura) then
            unreadable=true
            if id then snapshot.unreadableIDs[id]=true end
        elseif aura then
            local parsed,kind=pcall(function()
                local value=aura.dispelName
                if public(value) and (value==nil or value=='' or value=='None') then value=aura.dispelType end
                if checkBleeds and not snapshot.types.Bleed and public(value)
                    and (value==nil or value=='' or value=='None' or value==0)
                    and describesBleed(aura,index) then return 'Bleed' end
                return value
            end)
            if not parsed or not public(kind) then
                unreadable=true
                id=id or read(function() return aura.auraInstanceID end)
                if type(id)=='number' then snapshot.unreadableIDs[id]=true end
            else
                if type(kind)=='number' then
                    local enum=Enum and Enum.DispelType
                    kind=(enum and enum.Bleed==kind and 'Bleed') or ({[1]='Magic',[2]='Curse',[3]='Disease',[4]='Poison',[9]='Enrage'})[kind]
                end
                if type(kind)=='string' then snapshot.types[kind]=true
                elseif combat then
                    id=id or read(function() return aura.auraInstanceID end)
                    if type(id)=='number' then snapshot.unreadableIDs[id]=true end
                end
            end
        elseif combat and id then
            snapshot.unreadableIDs[id]=true
        end
    end
    if C_UnitAuras and C_UnitAuras.GetUnitAuras then
        local ok,auras=pcall(C_UnitAuras.GetUnitAuras,unit,filter)
        if ok and public(auras) and type(auras)=='table' then
            local listed=false
            local scanned=pcall(function()
                for index,aura in ipairs(auras) do listed=true;collect(aura,nil,index) end
            end)
            if scanned and not unreadable and (not combat or listed) then
                snapshot.complete=true;return snapshot
            end
        end
    end
    if snapshot.nativeIDs and #snapshot.nativeIDs>0 then return snapshot end
    local ids=auraAPI and read(auraAPI.GetUnitAuraInstanceIDs,unit,filter)
    if type(ids)=='table' then
        local scanned=pcall(function()
            for _,id in ipairs(ids) do
                if public(id) then
                    local ok,aura=pcall(auraAPI.GetAuraDataByAuraInstanceID,unit,id)
                    if ok then collect(aura,id) else unreadable=true end
                    if not ok or not public(aura) then snapshot.unreadableIDs[id]=true end
                else unreadable=true end
            end
        end)
        if not scanned then unreadable=true end
    end
    local api=auraAPI and auraAPI.GetAuraDataByIndex
    if not api then return snapshot end
    for index=1,255 do
        local ok,aura=pcall(api,unit,index,filter)
        if not ok then return snapshot end
        if public(aura) and aura==nil then snapshot.complete=not unreadable;return snapshot end
        collect(aura,nil,index)
    end
    return snapshot
end
function F:MatchingDispel(types,snapshot)
    for kind in pairs(types or {})do if snapshot.types[kind]then return true end end
    if snapshot.complete then return false end
end

local function availablePetCure(self,group,id)

    self:RememberRefreshUnit('pet')
    local state=self.refreshUnits.pet
    if not state or state.dead~=false then return end
    for _,rank in ipairs(group.ranks) do
        if rank.id==id and rank.available and self:PetSpellSlotMatches({
            petSlot=rank.petSlot,petBank=rank.petBank,buffSpellID=id}) then
            return rank
        end
    end
end



function F:AddSelfCures(candidates)
    local groups=self.selfCureGroups
    if not groups or #groups==0 or InCombatLockdown() then return end
    local snapshot=self:DispelSnapshot('player','HARMFUL')
    if not next(snapshot.types) then return end
    local needed={}
    for kind in pairs(snapshot.types) do needed[kind]=true end
    for _,candidate in ipairs(candidates) do
        if candidate.spellID and not candidate.itemID and not candidate.combatModifier
            and candidate.effects and candidate.effects.cleanse then
            for kind in pairs(candidate.effects.cleanse) do needed[kind]=nil end
        end
    end
    for index,group in ipairs(groups) do
        if not next(needed) then break end
        local frame=self:CombatFrameSettings(group.key,'self')
        local id=frame and frame.dispelReminders~=false and self:CombatChosenRank(group,'self',true)
        local effects=id and self:ActionMetadata(id)
        for kind in pairs(effects and effects.cleanse or {}) do
            if needed[kind] then
                local petRank=group.pet and availablePetCure(self,group,id)
                if group.pet and not petRank then break end
                candidates[#candidates+1]={key=group.key,name=group.name,spellID=id,unit='player',
                    combatOnly=true,outOfCombat=true,combatPosition=index,profile='self',
                    pet=group.pet,petSlot=petRank and petRank.petSlot,petBank=petRank and petRank.petBank,
                    effects=effects,action=self:CombatSpellAction(group,'player',id,'self')}
                for covered in pairs(effects.cleanse) do needed[covered]=nil end
                break
            end
        end
    end
end

function F:CleanupCandidates(unit,candidates)
    if InCombatLockdown() then return nil end
    local friend=read(UnitIsFriend,'player',unit)
    if not self:IsSelf(unit)and friend~=true then return nil end
    local dead=read(UnitIsDeadOrGhost,unit)
    local snapshot
    local result={}
    for _,candidate in ipairs(candidates)do
        local effects=candidate.effects or {}
        local relevant=false
        if dead==true then relevant=candidate.allowDead==true
        elseif dead==false and not candidate.allowDead and not candidate.showOutOfCombat
            and effects.cleanse and candidate.dispelReminders~=false then
            snapshot=snapshot or self:DispelSnapshot(unit,'HARMFUL')
            relevant=self:MatchingDispel(effects.cleanse,snapshot)==true
        end
        if candidate.customItem and self:CustomItemCount(candidate.customItem)==0 then relevant=false end
        if relevant then
            candidate=self:CopySettings(candidate)
            candidate.cleanupOnly=true;candidate.queue=false;candidate.prioritySelected=false
            result[#result+1]=candidate
        end
    end
    return #result>0 and result or nil
end
local dispelStyles={
    {"Magic","M",{.2,.6,1},1},
    {"Curse","C",{.65,.28,1},2},
    {"Disease","D",{.78,.54,.22},3},
    {"Poison","P",{.1,.8,.3},4},
    {"Bleed","B",{.9,.22,.22}},
    {"Enrage","E",{1,.52,.1},9},
}
local dispelCurves={}
local enrageIcon='Interface\\TargetingFrame\\UI-RaidTargetingIcon_2'
local function dispelCurve(id)
    if not dispelCurves[id] then
        local curve=C_CurveUtil.CreateColorCurve()
        curve:SetType(Enum.LuaCurveType.Step)
        curve:AddPoint(id-1,CreateColor(1,1,1,0))
        curve:AddPoint(id,CreateColor(1,1,1,1))
        curve:AddPoint(id+1,CreateColor(1,1,1,0))
        dispelCurves[id]=curve
    end
    return dispelCurves[id]
end

local function createDispelSymbol(parent,style)
    local icon=parent:CreateTexture(nil,"OVERLAY",nil,4)
    icon:SetSize(13,13)
    local text=parent:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    text:SetPoint("CENTER",icon,"CENTER",0,0)
    text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",10,"OUTLINE")
    local atlas=AuraUtil and AuraUtil.GetAuraDispelTypeIcon and AuraUtil.GetAuraDispelTypeIcon(style[1])
    if style[1]=='Enrage' then
        icon:SetTexture(enrageIcon)
    elseif atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        icon:SetAtlas(atlas)
        text:SetText("")
    else
        local color=style[3]
        text:SetText(style[2])
        text:SetTextColor(color[1],color[2],color[3])
    end
    return {icon=icon,text=text}
end

function F:CreateDispelExamples(parent,y,hunter)
    for index,style in ipairs(dispelStyles) do
        local enrage=style[1]=="Enrage"
        local left,top=(index-1)%3*128,y+math.floor((index-1)/3)*38
        if enrage then left,top=0,0 end
        local sample=CreateFrame('Frame',nil,enrage and hunter or parent)
        sample:SetPoint('TOPLEFT',left,-top)
        sample:SetSize(32,32)
        local background=sample:CreateTexture(nil,'BACKGROUND')
        background:SetAllPoints()

        background:SetTexture(enrage and 136020 or 'Interface\\Icons\\Spell_Holy_DispelMagic')
        sample.visual=sample
        self:PaintDispelTypes(sample,{[style[1]]=true})
        local symbol=sample.dispelSymbols and sample.dispelSymbols[style[1]]
        if symbol then
            symbol.icon:SetSize(19,19)
            symbol.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",15,"OUTLINE")
        end
        if not enrage then self:AddOptionsText(parent,style[1],left+40,-top-9,80) end
    end
end

function F:PaintDispelTypes(button,types,capabilities,snapshot,unit)
    local symbols=button.dispelSymbols
    if not symbols then
        if InCombatLockdown() then return end
        symbols={}
        button.dispelSymbols=symbols
        for _,style in ipairs(dispelStyles) do
            symbols[style[1]]=createDispelSymbol(button.visual,style)
        end
    end
    local native=C_UnitAuras and C_UnitAuras.GetAuraDispelTypeColor and C_CurveUtil and C_CurveUtil.CreateColorCurve
        and CreateColor and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step
    local nativeIDs=snapshot and snapshot.nativeIDs
    local filteredIDs=nativeIDs and #nativeIDs>0
    local opaque=native and InCombatLockdown() and snapshot and (filteredIDs or next(snapshot.unreadableIDs)~=nil)
    local positions=opaque and capabilities or types
    local count=0
    for _,style in ipairs(dispelStyles) do if positions and positions[style[1]] then count=count+1 end end
    local index=0
    for _,style in ipairs(dispelStyles) do
        local kind,id=style[1],style[4]
        local symbol=symbols[kind]
        local capable=capabilities and capabilities[kind]
        local show=types and types[kind]==true
        if native and capable and id and not symbol.native and not InCombatLockdown() then
            symbol.native={}
            for i=1,visualAuraLimit do symbol.native[i]=createDispelSymbol(button.visual,style) end
        end
        local offset=0
        if positions and positions[kind] then
            index=index+1
            offset=(index-(count+1)/2)*12
        end
        if show then
            symbol.icon:ClearAllPoints()
            symbol.icon:SetPoint("CENTER",button.visual,"CENTER",offset,0)
        end
        symbol.icon:SetShown(show==true)
        symbol.text:SetShown(show==true)
        if symbol.native then


            local auraID=opaque and capable and not show and (filteredIDs and nativeIDs[1] or next(snapshot.unreadableIDs)) or nil
            for layerIndex,layer in ipairs(symbol.native) do
                local ok,alpha
                if auraID then
                    snapshot.nativeColorAttempted=true
                    ok,alpha=pcall(function()
                        local color=C_UnitAuras.GetAuraDispelTypeColor(unit,auraID,dispelCurve(id))
                        local _,_,_,value=color:GetRGBA()
                        return value
                    end)
                    if ok then snapshot.nativeColorApplied=true end
                    if filteredIDs then auraID=nativeIDs[layerIndex+1]
                    else auraID=next(snapshot.unreadableIDs,auraID) end
                end
                layer.icon:ClearAllPoints()
                layer.icon:SetPoint("CENTER",button.visual,"CENTER",offset,0)
                if not ok then alpha=0 end
                layer.icon:SetAlpha(alpha)
                layer.text:SetAlpha(alpha)
            end
        end
    end
end
function F:UpdateDispelReminder(button,prepareOnly)
    local water=button.trinkLuffa and self.luffaWater
    local native=button.nativeDispel
    if native and native.unit and InCombatLockdown() then
        if not water then return end


        local fallback=(native.types.Poison==true)~=water.wet
        if fallback~=native.waterFallback then
            native.container:SetAlpha(fallback and 0 or 1)
            native.waterFallback=fallback
        end
        if not fallback then prepareOnly=true end
    end
    local matches,types,snapshot,unit
    local effects=button.effects or {}
    if button.buffUnit and button.dispelReminders~=false and(effects.cleanse or effects.purge)then
        local friend
        if button.dispelRelation then friend=button.dispelRelation=="friendly"
        elseif self:IsSelf(button.buffUnit) then friend=true
        else friend=read(UnitIsFriend,'player',button.buffUnit) end
        types=friend==true and effects.cleanse or(friend==false and effects.purge or nil)
        if water then types=prepareOnly and water.allTypes or water.cleanse end
        if types then
            unit=self:IsSelf(button.buffUnit) and 'player' or button.buffUnit
            if not prepareOnly then snapshot=self:DispelSnapshot(unit,friend and 'HARMFUL'or 'HELPFUL') end
        end
    end
    if types==button.paintedDispelTypes and snapshot==button.paintedDispelSnapshot then return end
    button.paintedDispelTypes,button.paintedDispelSnapshot=types,snapshot
    if snapshot then
        matches={}
        for kind in pairs(types) do if snapshot.types[kind] then matches[kind]=true end end
    end
    if effects.cleanse or effects.purge or button.dispelSymbols then self:PaintDispelTypes(button,matches,types,snapshot,unit) end
end



local function setDispelLayers(button,state,alpha,brighten)
    local strength=button.customItem and button.itemMissing and .4 or 1
    button.texture:SetAlpha(brighten and strength*.5 or strength)
    local boost=brighten and strength/(2-alpha*strength) or 0
    if state.boost~=boost then
        state.artContainer:SetAlpha(boost)
        state.boost=boost
    end
end



function F:SetDispelOpacity(button,alpha,locked,dim)
    local native=button.nativeDispel
    if native and native.unit and native.artContainer then
        local useSlot=locked and not native.waterFallback
        setDispelLayers(button,native,alpha,useSlot and not dim)
        if useSlot then
            button.visual:SetAlpha(dim and alpha*.5 or alpha)
            return
        end
    end

    local types,snapshot=button.paintedDispelTypes,button.paintedDispelSnapshot
    local active=not types or (snapshot and self:MatchingDispel(types,snapshot))
    button.visual:SetAlpha((dim or not active) and alpha*.5 or alpha)
end

local function dispelContainer(visual)
    local container=CreateFrame('AuraContainer',nil,visual,'CustomAuraContainerTemplate')
    container:Hide()
    container:SetPoint('CENTER',visual,'CENTER')
    container:SetSize(1,1)
    container:SetMouseClickEnabled(false)
    container:SetMouseMotionEnabled(false)
    return container
end



local function setNativeDispelSlot(state,button,container,key,filter,candidates)
    if state.slots[key] then
        container:SetAuraSlotFilterString(key,filter)
        container:SetAuraSlotCandidateFilters(key,candidates)
        container:SetAuraSlotEnabled(key,true)
        return
    end
    local styles=Enum.CustomAuraButtonDispelTypeTextureStyle
    container:AddAuraSlot(key,filter,{
        sortMethod=AuraContainerSortMethod.UnitFrameDebuff,
        candidateFilters=candidates,
        initializeFrame=function(frame)
            frame:SetPoint('CENTER',button.visual,'CENTER')
            frame:SetSize(13,13)
            frame:SetMouseClickEnabled(false)
            frame:SetMouseMotionEnabled(false)
            frame:SetFrameLevel(button.visual:GetFrameLevel())
            if container==state.artContainer then

                local art=frame:CreateTexture(nil,'ARTWORK',nil,1)
                art:SetAllPoints(button.texture)
                art:SetTexture(button.texture:GetTexture())
                if button.portraitMaskAtlas then
                    local mask=frame:CreateMaskTexture(nil,'OVERLAY')
                    mask:SetAllPoints(art)
                    mask:SetAtlas(button.portraitMaskAtlas)
                    art:AddMaskTexture(mask)
                    F:CropPortraitModifierArtwork({texture=art})
                end
                return
            end
            local icon=frame:CreateTexture(nil,'OVERLAY')
            icon:SetAllPoints()
            if key=='enrage' then
                icon:SetTexture(enrageIcon)
                frame:AddDispelTypeTexture(icon,{
                    style=styles.PreserveAsset,showWhenHelpful=true,showWithoutDispelType=true,
                    customDispelColorCurve=dispelCurve(9),
                })
            else
                frame:AddDispelTypeTexture(icon,{style=styles.Icon,showWhenHelpful=true})
            end
        end,
    })
    state.slots[key]=true
end



local function configureDispelSlots(state,button,kind,filter,candidates,artwork)
    local old=state.activeArt[kind]
    local key=candidates and (kind..':'..artwork)
    if old and old~=key then state.artContainer:SetAuraSlotEnabled(old,false) end
    if candidates then
        setNativeDispelSlot(state,button,state.container,kind,filter,candidates)
        setNativeDispelSlot(state,button,state.artContainer,key,filter,candidates)
    elseif old then
        state.container:SetAuraSlotEnabled(kind,false)
    end
    state.activeArt[kind]=key
end

local function prepareDispelArtwork(state,button)

    local alpha=F.db.combatOpacity/100
    setDispelLayers(button,state,alpha,true)
    button.visual:SetAlpha(alpha)
end

local function sameDispelTypes(first,second)
    if first==second then return true end
    if not first or not second then return false end
    for kind in pairs(first) do if not second[kind] then return false end end
    for kind in pairs(second) do if not first[kind] then return false end end
    return true
end

function F:PrepareNativeDispel(button,combatOnly)
    local friendly=button.dispelRelation~='enemy'
    local effects=button.effects or {}
    local types=combatOnly and button.dispelReminders~=false
        and (friendly and effects.cleanse or (not friendly and effects.purge))
    local unit=types and button.buffUnit or nil
    if unit and self:IsSelf(unit) then unit='player' end
    local state=button.nativeDispel
    if state and state.waterFallback then
        state.container:SetAlpha(1)
        state.waterFallback=nil
    end
    if not unit then
        if state and state.unit then
            state.container:SetEnabled(false)
            state.container:Hide()
            state.artContainer:SetEnabled(false)
            state.artContainer:Hide()
            state.unit=nil
        end
        return
    end
    local filter
    if button.customItem then filter=friendly and 'HARMFUL|DISPELLABLE' or 'HELPFUL|DISPELLABLE'
    else filter=friendly and 'HARMFUL|RAID' or 'HELPFUL|RAID_PLAYER_DISPELLABLE' end
    if state and state.error then return end
    local artwork=tostring(button.texture:GetTexture())..':'..(button.portraitMaskAtlas or '')
    local sameSlots=state and state.artwork==artwork and state.filter==filter and sameDispelTypes(state.types,types)
    if sameSlots and state.unit==unit then
        prepareDispelArtwork(state,button)
        return
    end
    local styles=Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    local sort=AuraContainerSortMethod and AuraContainerSortMethod.UnitFrameDebuff
    state=state or {slots={},activeArt={}}
    button.nativeDispel=state
    if not styles or styles.Icon==nil or sort==nil then
        state.error='API unavailable'
        return
    end
    local ok=pcall(function()
        if not state.container then
            state.container=dispelContainer(button.visual)
            state.artContainer=dispelContainer(button.visual)
        end
        if not sameSlots then
            local named={}
            for _,style in ipairs(dispelStyles) do
                local kind=style[1]
                if kind~='Enrage' and types[kind] then named[kind]=true end
            end
            configureDispelSlots(state,button,'dispel',filter,next(named) and {includeDispelTypes=named},artwork)
            configureDispelSlots(state,button,'enrage',filter,not friendly and types.Enrage and {
                excludeDispelTypes={Magic=true,Curse=true,Disease=true,Poison=true,Bleed=true},
            },artwork)
        end
        prepareDispelArtwork(state,button)
        for _,container in ipairs({state.container,state.artContainer}) do
            container:SetUnit(unit)
            container:SetEnabled(true)
            container:Show()
        end
    end)
    if ok then
        state.unit,state.types,state.filter,state.artwork=unit,self:CopySettings(types),filter,artwork
    else
        if state.container then state.container:Hide() end
        if state.artContainer then state.artContainer:Hide() end
        state.unit=nil
        state.error='setup failed'
    end
end
function F:FrameCombatCandidates(unit,kind,rowCache)
    local all={}
    local profiles=(kind=='target'or kind=='focus')and {kind,kind..'Friendly'}or {self:CombatScopeFor(unit,kind)}
    for _,profile in ipairs(profiles)do
        for _,candidate in ipairs(self:BuildCombatCandidates(unit,kind,false,profile,rowCache))do all[#all+1]=candidate end
    end
    return all
end
function F:FrameCleanupCandidates(unit,kind,candidates)
    local selected={}
    local profile=(kind=='target'or kind=='focus')and(kind..'Friendly')or self:CombatScopeFor(unit,kind)
    for _,candidate in ipairs(candidates)do if candidate.profile==profile then selected[#selected+1]=candidate end end
    return self:CleanupCandidates(unit,selected)
end
function F:ReportPostCombat()
    local combat=InCombatLockdown()
    self:Print('v'..self.version..' Post-combat diagnostics ('..(combat and 'in combat' or 'out of combat')..').')
    if not combat then self.dispelSnapshots={} end
    for frame,overlay in pairs(self.overlays) do
        local unit=overlay.frameKind=='self' and 'player' or frame.unit
        if public(unit) and unit and frame:IsVisible() and read(UnitExists,unit) then
            local names,nativeOverlays={},{}
            for _,button in ipairs(overlay.indicators.squares) do
                if button:IsShown() and (button.cleanupOnly or button.outOfCombat or (combat and button.combatOnly)) then
                    names[#names+1]=button.buffName
                    local native=button.nativeDispel
                    if native and (native.unit or native.error) then
                        nativeOverlays[#nativeOverlays+1]=button.buffName..' '..(native.unit and 'ready' or native.error)
                    end
                end
            end
            local snapshot=self:DispelSnapshot(unit,'HARMFUL')
            local auraTypes={}
            for kind in pairs(snapshot.types) do auraTypes[#auraTypes+1]=kind end
            table.sort(auraTypes)
            self:Print(overlay.frameKind..' ['..unit..']: actions '..(#names>0 and table.concat(names,', ') or 'none')
                ..'; readable harmful types '..(#auraTypes>0 and table.concat(auraTypes,', ') or 'none')
                ..'; aura scan '..(snapshot.complete and 'complete' or 'restricted/incomplete')
                ..(combat and ('; filtered dispel IDs '..#(snapshot.nativeIDs or {})
                 ..'; native colour '..(snapshot.nativeColorApplied and 'applied' or (snapshot.nativeColorAttempted and 'unavailable' or 'not used'))
                 ..(#nativeOverlays>0 and ('; Blizzard overlays '..table.concat(nativeOverlays,', ')) or '')) or '')..'.')
        end
    end
end
function F:CombatVisibility(candidate,unit,duel)
    local dual=unit=="target" or unit=="focus"
    local relation=dual and (candidate.targetRule=="enemy" and "harm," or "help,noharm,") or ""
    local condition='[@'..unit..',exists,'..relation..(candidate.allowDead and 'dead'or 'nodead')..']'
    if candidate.cleanupOnly or candidate.outOfCombat then return '[combat] hide; '..condition..' show; hide'end
    if candidate.allowDead and not candidate.combatRes then return 'hide'end
    return "["..(duel and "" or "combat,").."@"..unit..",exists,"..relation..(candidate.allowDead and "dead" or "nodead").."] show; hide"
end
