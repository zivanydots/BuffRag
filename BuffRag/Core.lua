local _, F = ...
BuffRag = F
F.version = "0.2.77"
F.headerHeight = 72
F.itemsIcon = "Interface\\Icons\\INV_Misc_Bag_08"
F.maxIndicators = 15
F.defaults = {
    enabled=true,linkIconSizes=true,linkRaidIconSize=false,size=20,selfSize=20,spacing=3,offset=31,selfOffset=15,
    itemsEnabled=true,collapseBagItems=false,items={},iconVertical=0,selfIconVertical=0,queueGlow=false,groupedSelfIcons="group",
    windowScale=.85,windowZoom=85,windowWidth=1160,windowHeight=678,headerLayoutVersion=1,combatClicks=true,combatMouseButtons=3,combatOpacity=100,combatFeedback=false,combatCastTimeFeedback=true,collapseBuffQueue=true,minimapEnabled=true,
    combatRows={},combatOrders={},combatClickSlots={},combatOrder={"__shift","__ctrl","__alt"},
    grow="right",selfGrow="right",raidPartyGrow="right",raidGrow="right",targetGrow="right",focusGrow="right",
    wrap=6,selfWrap=6,raidPartyWrap=6,raidWrap=6,targetWrap=6,focusWrap=6,
    collapseSecondRow=true,selfCollapseSecondRow=true,raidPartyCollapseSecondRow=true,raidCollapseSecondRow=true,targetCollapseSecondRow=true,focusCollapseSecondRow=true,
    wrapDirection="center",selfWrapDirection="above",raidPartyWrapDirection="center",raidWrapDirection="center",targetWrapDirection="below",focusWrapDirection="below",
    placement="right",selfPlacement="right",topAlign="right",selfTopAlign="right",vertical=3,selfVertical=3,
    raidPartyPlacement="right",raidPartySize=20,raidPartyOffset=31,raidPartyIconVertical=0,raidPartyTopAlign="right",raidPartyVertical=3,
    raidPlacement="center",raidSize=15,raidOffset=-20,raidIconVertical=-12,raidTopAlign="right",raidVertical=3,
    focusPlacement="right",focusSize=20,focusOffset=31,focusIconVertical=0,focusTopAlign="right",focusVertical=3,
    targetPlacement="right",targetSize=20,targetOffset=31,targetIconVertical=0,targetTopAlign="right",targetVertical=3,
    combatSelfSize=20,combatPartySize=20,combatRaidPartySize=20,combatRaidSize=15,
    combatTargetSize=20,combatFocusSize=20,modifierIconPositions={},modifierPreviewLayouts={},
    drEnabled=false,drEstimates=false,drOpacity=70,drNameplates=false,drTargetFrame=true,drFocusFrame=true,
    drTargetPlacement="top",drTargetAlign="right",drTargetGap=3,drTargetSize=20,drTargetOffset=0,drTargetVertical=0,drTargetGrow="right",
    drNameplatePlacement="top",drNameplateAlign="center",drNameplateGap=6,drNameplateSize=20,drNameplateOffset=0,drNameplateVertical=0,drNameplateGrow="right",
    drFocusPlacement="top",drFocusAlign="right",drFocusGap=3,drFocusSize=20,drFocusOffset=0,drFocusVertical=0,drFocusGrow="right",
}
F.overlays = {}
F.modifierPreviewDriver=
    "[mod:shift,nomod:ctrl,nomod:alt] shift; [mod:ctrl,nomod:shift,nomod:alt] ctrl; [mod:alt,nomod:shift,nomod:ctrl] alt; none"
local function public(value) return not (issecretvalue and issecretvalue(value)) end
function F:IsDuelCombat()
    return self.duelActive and self.db and self.db.combatClicks and not self.testUI
end
function F:IsSelf(unit)
    if not public(unit) or not unit then return false end
    if unit == "player" then return true end
    local same = UnitIsUnit(unit, "player")


    return public(same) and (same==true or same==1) or false
end
function F:FrameUnit(frame,kind)
    if kind=="target" or kind=="focus" then return kind end
    if frame==PlayerFrame then return "player" end
    return frame.unit or frame:GetAttribute("unit")
end
function F:QueueCombatFrameTabSelection(frame,kind)
    local panel=self.options
    if not panel or not self.db or not self.db.combatClicks or not panel:IsShown()
        or panel.collapsed or panel.selectedTab~=3
        or not panel.SelectCombatScope or InCombatLockdown() then return end
    local scope=kind=="raidParty" and "party" or kind
    if scope~="self" and scope~="party" and scope~="raid"
        and scope~="target" and scope~="focus" then return end
    local profile
    if scope=="target" or scope=="focus" then
        local unit=self:FrameUnit(frame,kind)
        local friendly=unit and UnitIsFriend("player",unit)
        if public(friendly) then
            if friendly then profile="friendly"
            elseif UnitCanAttack then
                local hostile=UnitCanAttack("player",unit)
                if public(hostile) and hostile then profile="enemy" end
            end
        end
    end
    C_Timer.After(0,function()
        if panel~=F.options or not F.db or not F.db.combatClicks or not panel:IsShown()
            or panel.collapsed or panel.selectedTab~=3
            or InCombatLockdown() then return end
        if panel.combatFrameScope==scope and (not profile or panel.combatProfile==profile) then return end
        local changed=profile and panel.combatProfiles[scope]~=profile
        if profile then panel.combatProfiles[scope]=profile end
        panel:SelectCombatScope(scope)
        if changed and F.testUI then F:RefreshTestUI() end
    end)
end
function F:FixedPortraitModifier(kind)
    return kind=="self" or kind=="target" or kind=="focus" or kind=="party"
end
function F:ModifierPortraitRegion(frame,kind)
    if not self:FixedPortraitModifier(kind) or not frame then return end
    local container=frame.PlayerFrameContainer or frame.TargetFrameContainer
    local candidates={}
    local function add(region) if region then candidates[#candidates+1]=region end end


    if kind=="self" and container then add(container.PlayerPortraitMask) end
    if (kind=="target" or kind=="focus") and container then add(container.PortraitMask) end
    add(frame.PortraitMask)
    if kind=="self" and container then add(container.PlayerPortrait) end
    if (kind=="target" or kind=="focus") and container then add(container.Portrait) end
    add(frame.Portrait);add(frame.portrait)
    if kind=="self" then add(_G.PlayerPortrait) end
    if kind=="target" then add(_G.TargetFramePortrait) end
    if kind=="focus" then add(_G.FocusFramePortrait) end
    if frame.GetPortrait then
        local ok,portrait=pcall(frame.GetPortrait,frame)
        if ok then add(portrait) end
    end
    for _,portrait in ipairs(candidates) do
        if public(portrait) and portrait and portrait.GetWidth and portrait.GetHeight then
            local ok,width,height=pcall(function() return portrait:GetWidth(),portrait:GetHeight() end)
            if ok and public(width) and public(height) and type(width)=="number" and type(height)=="number"
                and width>1 and height>1 then return portrait end
        end
    end
end
function F:ModifierPortraitAnchor(frame,kind)
    self.modifierPortraitAnchors=self.modifierPortraitAnchors or setmetatable({},{__mode="k"})
    local cached=self.modifierPortraitAnchors[frame]
    if InCombatLockdown() then
        if cached and cached.kind==kind then return cached.anchor,cached.size,cached.x,cached.y end


        return frame,24,0,0
    end
    local function remember(anchor,size,x,y)
        self.modifierPortraitAnchors[frame]={kind=kind,anchor=anchor,size=size,x=x,y=y}
        return anchor,size,x,y
    end
    local portrait=self:ModifierPortraitRegion(frame,kind)
    if portrait then
        local ok,width,height,portraitX,portraitY,frameX,frameY,portraitScale,frameScale=pcall(function()
            local px,py=portrait:GetCenter()
            local fx,fy=frame:GetCenter()
            return portrait:GetWidth(),portrait:GetHeight(),px,py,fx,fy,
                portrait:GetEffectiveScale(),frame:GetEffectiveScale()
        end)
        local values={width,height,portraitX,portraitY,frameX,frameY,portraitScale,frameScale}
        local usable=ok
        for index=1,8 do
            local value=values[index]
            if not public(value) or type(value)~="number" or value~=value
                or value<=-math.huge or value>=math.huge then usable=false;break end
        end
        if usable and width>1 and height>1 and portraitScale>0 and frameScale>0 then


            local ratio=portraitScale/frameScale


            local size=math.min(width,height)*ratio
            local x=(portraitX*portraitScale-frameX*frameScale)/frameScale
            local y=(portraitY*portraitScale-frameY*frameScale)/frameScale
            return remember(frame,size,x,y)
        end
    end


    local ok,width,height=pcall(function()return frame:GetWidth(),frame:GetHeight()end)
    if not ok or not public(width)or not public(height)or type(width)~="number"
        or type(height)~="number" then
        if cached and cached.kind==kind then return cached.anchor,cached.size,cached.x,cached.y end
        return frame,24,0,0
    end
    local size=math.max(18,math.floor(math.min(height*.6,60)+.5))
    local inset=kind=="party" and math.min(height*.4,24) or math.min(height*.5,54)
    local x=(kind=="target" or kind=="focus") and width/2-inset or -width/2+inset
    local y=height/2-(kind=="party" and 3 or 19)-size/2
    return remember(frame,size,x,y)
end
function F:ModifierLevelBadgeRegions(overlay)
    if not overlay then return end
    local kind=overlay.frameKind
    if kind~="self" and kind~="target" and kind~="focus" then return end
    local frame=overlay.modifierClick and overlay.modifierClick:GetParent()
    local content=frame and (kind=="self" and frame.PlayerFrameContent or frame.TargetFrameContent)
    local main=content and (kind=="self" and content.PlayerFrameContentMain or content.TargetFrameContentMain)
    local circle=main and main.LevelBackgroundCircle
    local levelText=kind=="self" and (_G.PlayerLevelText or main and main.LevelText)
        or main and main.LevelText
    return frame,circle,levelText
end
function F:RefreshSelfModifierLevelBadge(overlay)
    local frame,circle,levelText=self:ModifierLevelBadgeRegions(overlay)
    if not circle and not levelText then return end
    local active=false
    local hold=overlay.castHold
    if hold then
        local ok,shown=pcall(hold.IsShown,hold)
        active=ok and public(shown) and shown==true
    end
    if not active then
        local host=overlay.previewHost
        if host then
            local ok,shown=pcall(host.IsShown,host)
            if ok and public(shown) and shown==true then
                for _,slot in pairs(overlay.modifierPreviews or {}) do
                    local slotOK,slotShown=pcall(slot.IsShown,slot)
                    if slotOK and public(slotShown) and slotShown==true then active=true;break end
                end
            end
        end
    end
    if not active and self.testUI then
        local row=self.previews and self.previews[frame]
        for _,handle in pairs(row and row.modifierHandles or {}) do
            local ok,visible=pcall(handle.IsVisible,handle)
            if ok and public(visible) and visible==true then active=true;break end
        end
    end
    if active and not overlay.levelBadgeRestores then
        local restores={}
        local regions={}
        if circle then regions[#regions+1]=circle end
        if levelText then regions[#regions+1]=levelText end
        for _,region in ipairs(regions) do
            if region and region.GetAlpha and region.SetAlpha then
                local ok,alpha=pcall(region.GetAlpha,region)
                if ok and public(alpha) and type(alpha)=="number" then
                    restores[#restores+1]={region,alpha}
                    pcall(region.SetAlpha,region,0)
                end
            end
        end
        overlay.levelBadgeRestores=restores
    elseif not active and overlay.levelBadgeRestores then
        for _,saved in ipairs(overlay.levelBadgeRestores) do
            pcall(saved[1].SetAlpha,saved[1],saved[2])
        end
        overlay.levelBadgeRestores=nil
    end
end
function F:LayoutSelfModifierCastBadge(overlay)
    local badge=overlay and overlay.selfCastBadge
    if not badge then return end
    local frame=overlay.modifierClick:GetParent()
    local kind=overlay.frameKind
    local geometry=overlay.selfCastBadgeGeometry
    if not InCombatLockdown() then
        local _,circle=self:ModifierLevelBadgeRegions(overlay)
        if circle then
            local ok,width,height,circleX,circleY,frameX,frameY,circleScale,frameScale=pcall(function()
                local cx,cy=circle:GetCenter()
                local fx,fy=frame:GetCenter()
                return circle:GetWidth(),circle:GetHeight(),cx,cy,fx,fy,
                    circle:GetEffectiveScale(),frame:GetEffectiveScale()
            end)
            local values={width,height,circleX,circleY,frameX,frameY,circleScale,frameScale}
            local usable=ok
            for index=1,8 do
                local value=values[index]
                if not public(value) or type(value)~="number" or value~=value
                    or value<=-math.huge or value>=math.huge then usable=false;break end
            end
            if usable and width>1 and height>1 and circleScale>0 and frameScale>0 then
                local ratio=circleScale/frameScale
                geometry={size=math.min(width,height)*ratio,
                    x=(circleX*circleScale-frameX*frameScale)/frameScale,
                    y=(circleY*circleScale-frameY*frameScale)/frameScale}
            end
        end
        if not geometry then
            local _,portraitSize,portraitX,portraitY=self:ModifierPortraitAnchor(frame,kind)
            local side=kind=="self" and -1 or 1
            geometry={size=portraitSize*.5,x=portraitX+side*portraitSize*.48,
                y=portraitY-portraitSize*.48}
        end
        overlay.selfCastBadgeGeometry=geometry
    end
    if not geometry then return end
    if badge.anchorX~=geometry.x or badge.anchorY~=geometry.y then
        badge:ClearAllPoints()
        badge:SetPoint("CENTER",frame,"CENTER",geometry.x,geometry.y)
        badge.anchorX,badge.anchorY=geometry.x,geometry.y
    end
    if badge:GetWidth()~=geometry.size or badge:GetHeight()~=geometry.size then
        badge:SetSize(geometry.size,geometry.size)
        badge.mark:SetSize(geometry.size*.68,geometry.size*.68)
    end
    local scale=self:ModifierPortraitScale(frame,UIParent)
    if badge:GetScale()~=scale then badge:SetScale(scale) end



    local hold=overlay.castHold
    if hold then
        local ok,holdLevel=pcall(hold.GetFrameLevel,hold)
        if ok and public(holdLevel) and type(holdLevel)=="number" then
            local level=holdLevel+10
            if badge:GetFrameLevel()~=level then badge:SetFrameLevel(level) end
            if badge.cooldown:GetFrameLevel()~=level+1 then badge.cooldown:SetFrameLevel(level+1) end
            if badge.feedbackLayer:GetFrameLevel()~=level+3 then
                badge.feedbackLayer:SetFrameLevel(level+3)
            end
        end
    end
end
function F:RefreshSelfModifierCastBadge(hold)
    local badge=hold and hold.selfCastBadge
    if not badge then return end
    local shown=hold:IsShown()
    local timer=shown and hold.activeCastGUID and self.db and self.db.combatCastTimeFeedback~=false
    local result=shown and hold.badgeResult and self.db and self.db.combatFeedback
    if timer or result then
        badge:SetAlpha(hold:GetAlpha())
        badge:Show()
    else
        badge:Hide()
    end
end
function F:ModifierPortraitScale(anchor,parent)
    self.modifierPortraitScales=self.modifierPortraitScales or setmetatable({},{__mode="k"})
    local ok,anchorScale,parentScale=pcall(function()return anchor:GetEffectiveScale(),parent:GetEffectiveScale()end)
    if ok and public(anchorScale) and public(parentScale) and type(anchorScale)=="number"
        and type(parentScale)=="number" and parentScale>0 then
        local scale=anchorScale/parentScale
        self.modifierPortraitScales[anchor]=scale
        return scale
    end
    return self.modifierPortraitScales[anchor] or 1
end
function F:CropPortraitModifierArtwork(icon)



    if icon and icon.texture then
        icon.texture:SetTexCoord(.078125,.921875,.078125,.921875)
    end
end
function F:RoundPortraitModifierIcon(icon,frame,kind)
    local atlas=kind=="self" and "UI-HUD-UnitFrame-Player-Portrait-Mask" or "CircleMask"
    if not InCombatLockdown() and frame then
        local region=self:ModifierPortraitRegion(frame,kind)
        if region and region.IsObjectType and region.GetAtlas then
            local ok,isMask=pcall(region.IsObjectType,region,"MaskTexture")
            if ok and public(isMask) and isMask then
                local atlasOK,nativeAtlas=pcall(region.GetAtlas,region)
                if atlasOK and public(nativeAtlas) and type(nativeAtlas)=="string" and nativeAtlas~="" then
                    atlas=nativeAtlas
                end
            end
        end
    elseif icon.portraitMaskAtlas then atlas=icon.portraitMaskAtlas end
    if not icon.portraitMask then
        local mask=icon:CreateMaskTexture(nil,"OVERLAY")
        mask:SetAllPoints(icon.texture)
        icon.texture:AddMaskTexture(mask)
        icon.portraitMask=mask
    end
    if icon.portraitMaskAtlas~=atlas then
        icon.portraitMask:SetAtlas(atlas)
        icon.portraitMaskAtlas=atlas
    end
    self:CropPortraitModifierArtwork(icon)
    if icon.border then icon.border:Hide() end
    if icon.cooldown then
        if icon.cooldown.SetDrawEdge then icon.cooldown:SetDrawEdge(false) end
        if icon.cooldown.SetSwipeTexture then
            icon.cooldown:SetSwipeTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        end
    end
end
function F:NeutralModifierPortrait(kind)
    return kind=="party" or kind=="target" or kind=="focus"
end
function F:LayoutNeutralModifierPortrait(overlay)
    local backing=overlay and overlay.modifierPortraitBacking
    if not backing or InCombatLockdown() then return end
    local owner=overlay.modifierClick:GetParent()
    local anchor,size,x,y=self:ModifierPortraitAnchor(owner,overlay.frameKind)
    if backing.anchorFrame~=anchor or backing.anchorX~=x or backing.anchorY~=y then
        backing:ClearAllPoints()
        backing:SetPoint("CENTER",anchor,"CENTER",x,y)
        backing.anchorFrame,backing.anchorX,backing.anchorY=anchor,x,y
    end
    if backing:GetWidth()~=size or backing:GetHeight()~=size then backing:SetSize(size,size) end
    local scale=self:ModifierPortraitScale(anchor,UIParent)
    if backing:GetScale()~=scale then backing:SetScale(scale) end



    local level=owner:GetFrameLevel()+219
    if backing:GetFrameLevel()~=level then backing:SetFrameLevel(level) end
    self:RoundPortraitModifierIcon(backing,owner,overlay.frameKind)
end
function F:RefreshNeutralModifierPortrait(overlay)
    local backing=overlay and overlay.modifierPortraitBacking
    if not backing then return end
    local function visibleArt(icon)
        local ok,shown=pcall(icon.IsShown,icon)
        if not ok or not public(shown) or shown~=true then return false end


        local alphaOK,alpha=pcall(icon.GetAlpha,icon)
        if alphaOK and public(alpha) and type(alpha)=="number" and alpha<=0 then return false end
        if icon.texture then
            local textureOK,textureAlpha=pcall(icon.texture.GetAlpha,icon.texture)
            if textureOK and public(textureAlpha) and type(textureAlpha)=="number"
                and textureAlpha<=0 then return false end
        end
        return true
    end
    local active=visibleArt(overlay.castHold)
    if not active then
        local ok,shown=pcall(overlay.previewHost.IsShown,overlay.previewHost)
        local owner=overlay.modifierClick:GetParent()
        local ownerOK,ownerVisible=pcall(owner.IsVisible,owner)
        if ok and public(shown) and shown==true
            and (not ownerOK or not public(ownerVisible) or ownerVisible==true) then
            for _,slot in pairs(overlay.modifierPreviews) do
                if visibleArt(slot) then active=true;break end
            end
        end
    end
    backing:SetShown(active)
end
local function publicBoolean(value)
    if public(value) and type(value)=="boolean" then return value end
end
function F:RememberRefreshUnit(unit)
    if self.refreshUnits[unit] then return end
    local exists=UnitExists(unit)
    if not public(exists) or not exists then return end
    local state={
        dead=publicBoolean(UnitIsDeadOrGhost(unit)),
        connected=publicBoolean(UnitIsConnected(unit)),
        friendly=publicBoolean(UnitIsFriend("player",unit)),
        hostile=UnitCanAttack and publicBoolean(UnitCanAttack("player",unit)),
    }
    self.refreshUnits[unit]=state
    local guid=UnitGUID(unit)
    if public(guid) and guid then self.refreshUnitGUIDs[guid]=state end
end
function F:RefreshUnitStateChanged(unit,healthOnly)
    if not self.refreshUnits or not public(unit) or not unit then return false end
    local state=self.refreshUnits[unit]
    if not state then
        local guid=UnitGUID(unit)
        if public(guid) and guid then state=self.refreshUnitGUIDs[guid] end
    end
    if not state then return false end
    local dead=publicBoolean(UnitIsDeadOrGhost(unit))
    if dead~=nil and dead~=state.dead then return true end
    if healthOnly then return false end
    local connected=publicBoolean(UnitIsConnected(unit))
    local friendly=publicBoolean(UnitIsFriend("player",unit))
    local hostile=UnitCanAttack and publicBoolean(UnitCanAttack("player",unit))
    return (connected~=nil and connected~=state.connected)
        or (friendly~=nil and friendly~=state.friendly)
        or (hostile~=nil and hostile~=state.hostile)
end
function F:ResetDefaults()
    self:ResetDisplayedDefaults()
end
function F:CarriedStone(kind)
    for _, id in ipairs(self.stoneTypes[kind].items) do
        if C_Item.GetItemCount(id) > 0 then return id end
    end
end
local function createCreationMark(parent)
    local mark=CreateFrame("Frame",nil,parent)
    mark:EnableMouse(false)
    mark:SetPoint("CENTER",parent,"CENTER",0,0)
    mark:SetSize(20,20)
    for layer,stroke in ipairs({{10,4,0},{8,2,1}}) do
        local length,width,shade=stroke[1],stroke[2],stroke[3]
        local horizontal=mark:CreateTexture(nil,"OVERLAY",nil,layer)
        local vertical=mark:CreateTexture(nil,"OVERLAY",nil,layer)
        horizontal:SetPoint("CENTER")
        vertical:SetPoint("CENTER")
        horizontal:SetSize(length,width)
        vertical:SetSize(width,length)
        horizontal:SetSnapToPixelGrid(false)
        vertical:SetSnapToPixelGrid(false)
        horizontal:SetColorTexture(shade,shade,shade,1)
        vertical:SetColorTexture(shade,shade,shade,1)
    end
    return mark
end
function F:PaintIcon(square, spellID, itemID, creation)
    local texture
    if itemID and C_Item.GetItemIconByID then texture = C_Item.GetItemIconByID(itemID) end
    if not texture and spellID then
        if C_Spell.GetSpellTexture then texture = C_Spell.GetSpellTexture(spellID) end
        if not texture then
            local info = C_Spell.GetSpellInfo(spellID)
            texture = info and info.iconID
        end
    end
    square.texture:SetTexture(public(texture) and texture and texture~=0 and texture~="" and texture or "Interface\\Icons\\INV_Misc_QuestionMark")

    square.texture:SetAlpha(creation and .75 or 1)
    square.text:SetText("")
    if creation and not square.creationMark then square.creationMark=createCreationMark(square.visual) end
    if square.creationMark then square.creationMark:SetShown(creation==true) end
end
function F:CreateIconOverlay(square)
    square.text=square.visual:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    square.text:SetPoint("CENTER")
    square.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",11,"THICKOUTLINE")
    square.text:SetTextColor(1,1,1)
end
function F:ItemReady(id)
    local start,duration,enabled=C_Item.GetItemCooldown(id)
    return public(start) and public(duration) and public(enabled)
        and (enabled == true or enabled == 1)
        and (start == 0 or start + duration <= GetTime())
end
function F:SetMouseAction(button,prefix,mouseIndex,action)
    for _, key in ipairs({"type", "spell", "item", "macrotext"}) do
        local attribute=prefix..key..mouseIndex
        local value=action and action[key] or (key=="type" and "" or nil)
        if button:GetAttribute(attribute)~=value then button:SetAttribute(attribute,value) end
    end
end
function F:SetAction(button, prefix, action)
    self:SetMouseAction(button,prefix,1,action)
end
function F:SetQueueMouseAction(button,mouseIndex,action)
    for _,key in ipairs({"type","spell","item","macrotext"}) do
        local attribute=key..mouseIndex
        local value=action and action[key] or (key=="type" and "" or nil)
        if button:GetAttribute(attribute)~=value then button:SetAttribute(attribute,value) end
    end
end
function F:UpdateActivation()
    if not self.activate then
        local button = CreateFrame("Button", "BuffRagActivateButton", UIParent,
            "SecureActionButtonTemplate,SecureHandlerStateTemplate")
        button:SetSize(1,1); button:SetPoint("TOPLEFT"); button:SetAlpha(0); button:EnableMouse(false)


        button:RegisterForClicks("AnyDown")
        button:SetScript("PreClick",function(_,mouse)
            if InCombatLockdown() or F:IsDuelCombat() then
                if F.combatQueueIcon then F:BeginIconCast(F.combatQueueIcon,mouse,false) end
            elseif mouse=="LeftButton" then F:WarnFishingPole(F.selfAction) end
        end)
        button:SetScript("PostClick",function(_,mouse)
            if F.combatQueueIcon and (InCombatLockdown() or F:IsDuelCombat()) then
                F:EndIconCast(F.combatQueueIcon,mouse,false)
            end
        end)
        button:SetAttribute("useOnKeyDown", true)
        button:SetAttribute("unit", "player")
        button:SetAttribute("checkselfcast", false)
        button:SetAttribute("checkfocuscast", false)
        button:SetAttribute("_onstate-combat", [[
            local source = newstate == "combat" and "combat-" or "safe-"
            local configured = self:GetAttribute("combat-type1") ~= ""
            for j = 1, 4 do
                local key = j == 1 and "type1" or (j == 2 and "spell1" or (j == 3 and "item1" or "macrotext1"))
                local value = self:GetAttribute(source .. key)
                self:SetAttribute(key, value)
                self:SetAttribute("*" .. key, configured and value or nil)
            end
        ]])
        RegisterStateDriver(button, "combat", "[combat] combat; safe")
        self.activate = button
    end
    local button = self.activate


    local override = self.combatQueueIcon and self.combatQueueIcon.castAction
    self:SetAction(button,"combat-",override)
    local action = self:IsDuelCombat() and override or self.selfAction
    self:SetAction(button, "", action)
    self:SetAction(button, "*", override and action or nil)
    for _,prefix in ipairs({"shift-","ctrl-","alt-"}) do
        if override then button:SetAttribute(prefix.."type1",nil)
        else button:SetAttribute(prefix.."type1","") end
    end
    for _,key in ipairs({"type1","spell1","item1","macrotext1"}) do
        button:SetAttribute("safe-"..key,button:GetAttribute(key))
    end
end
function F:Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd200Buff Rag:|r " .. message)
end


function F:IndexMinimapTrackers()
    local names,known={},{}
    for id,key in pairs(self.trackerByID) do
        local spell=C_Spell.GetSpellInfo(id)
        if spell and spell.name then names[spell.name]=key end
    end
    if C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo then
        for index=1,C_Minimap.GetNumTrackingTypes() do
            local info=C_Minimap.GetTrackingInfo(index)
            local key=info and (self.trackerByID[info.spellID] or names[info.name])
            if key and self.spells[key] then
                known[self.trackerByID[info.spellID] and info.spellID or self.spells[key].ids[1]]=true
            end
        end
    end

    local previous=self.minimapKnown
    self.minimapKnown,self.trackerByName=known,names
    for id in pairs(self.trackerByID) do
        if not previous or previous[id]~=known[id] then return true end
    end
    return false
end
function F:Tracking(name,entry)
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then return true end
    local gatheringActive=false
    for index = 1, C_Minimap.GetNumTrackingTypes() do
        local info = C_Minimap.GetTrackingInfo(index)
        if info and info.active then
            if info.name==name then return true end
            if entry and entry.trackerSource then
                local key=self.trackerByID[info.spellID] or (self.trackerByName and self.trackerByName[info.name])
                if key==entry.key then return true end
                local other=self.spells[key]
                if entry.profession and other and other.profession then gatheringActive=true end
            end
        end
    end
    return false,gatheringActive
end
function F:TargetMacro(unit, spellID, itemID)
    if not unit or not (unit == "player" or unit == "target" or unit == "focus" or unit:match("^party%d+$") or unit:match("^raid%d+$")) then return end
    local condition = "[@" .. unit .. ",exists,help,nodead] "
    if itemID then return "/use " .. condition .. "item:" .. itemID end
    local info = C_Spell.GetSpellInfo(spellID)
    if not info then return end
    local rank = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(spellID)
    local spell = info.name .. (rank and rank ~= "" and ("(" .. rank .. ")") or "")
    return "/cast " .. condition .. spell
end
function F:RangeStatus(unit, spellID, itemID)
    if self:IsSelf(unit) then return true end
    local exists = UnitExists(unit)
    if public(exists) and not exists then return false end
    if UnitIsVisible then
        local visible = UnitIsVisible(unit)
        if public(visible) and not visible then return false end
    end
    local result
    if itemID and C_Item.IsItemInRange then result = C_Item.IsItemInRange(itemID, unit)
    elseif spellID and C_Spell.IsSpellInRange then result = C_Spell.IsSpellInRange(spellID, unit) end
    if public(result) and result ~= nil then return result end

    if UnitInRange then
        local inRange, checked = UnitInRange(unit)
        if public(inRange) and public(checked) and checked and not inRange then return false end
    end
end
function F:UpdateRange(fromRefresh)
    if not self.db then return end
    if not fromRefresh and self.luffaWater then self:UpdateLuffaWater() end
    local locked=InCombatLockdown()
    local combat=locked or self:IsDuelCombat()
    local perf=self.perfRecording and not fromRefresh and self:BeginPerfRange()
    local icons=0
    local opacity=self.db.combatOpacity/100
    local creatureTypes
    local function updateVisual(button)
        if not button:IsVisible() or not button.buffUnit then return end
        if perf then icons=icons+1 end
        local inRange
        if button.pet then
            local exists,dead=UnitExists("pet"),UnitIsDeadOrGhost("pet")
            if (public(exists)and not exists)or(public(dead)and dead)then inRange=false
            elseif C_SpellBook and C_SpellBook.IsSpellBookItemInRange and self:PetSpellSlotMatches(button)then
                local ok,result=pcall(C_SpellBook.IsSpellBookItemInRange,button.petSlot,button.petBank,button.buffUnit)
                if ok and public(result)then inRange=result end
            end
        else inRange=self:RangeStatus(button.buffUnit,button.buffSpellID,button.rangeItem)end

        button.outOfRange=inRange==false
        local out=public(inRange) and inRange==false
        local wrongType=false
        if combat and button.combatOnly and button.creatureTargets then
            creatureTypes=creatureTypes or {}
            local kind=self:CombatCreatureType(button.buffUnit,creatureTypes)
            wrongType=kind and not button.creatureTargets[kind]
        end
        button.wrongCreatureType=wrongType
        if button.customItem then self:UpdateCustomItemVisual(button) end
        if button.isModifierPreview and button.sourceSquare then
            button.activeCastGUID=button.sourceSquare.activeCastGUID
            button.activeChannel=button.sourceSquare.activeChannel
            button.castFeedbackIDs=button.sourceSquare.castFeedbackIDs
        end
        self:UpdateCombatCooldown(button)
        if button.trinkLuffa then self:UpdateLuffaGlow(button) end
        self:UpdateDispelReminder(button)
        local combatIcon=combat and button.combatOnly
        local alpha=combatIcon and opacity or 1
        local buffDim=combatIcon and button.combatBuff and self:UpdateCombatBuff(button,out or wrongType,alpha)
        if combatIcon and alpha>0 and button.dispelReminders~=false and button.effects
            and (button.effects.cleanse or button.effects.purge) then
            self:SetDispelOpacity(button,alpha,locked,out or wrongType)
        else
            button.visual:SetAlpha((out or wrongType or buffDim or button.needsDemon) and alpha*.5 or alpha)
        end
        if not locked and not button.isModifierPreview and not button.isQueueButton then
            local actionType=out and "" or (button:GetAttribute("buff-action") or "")
            if button:GetAttribute("type1")~=actionType then button:SetAttribute("type1",actionType) end
        end
    end
    for _, overlay in pairs(self.overlays) do
        if overlay.luffaMarker then self:UpdateCarriedLuffa(overlay.luffaMarker,combat) end
        if overlay.iconMask:IsShown() then
            for _,button in ipairs(overlay.indicators.squares) do updateVisual(button) end
            updateVisual(overlay.queueButton)
            updateVisual(overlay.bagCollapseButton)
        end


        if overlay.previewHost:IsShown() then
            for _,slot in pairs(overlay.modifierPreviews) do updateVisual(slot) end
        end
        self:RefreshNeutralModifierPortrait(overlay)
        local glow
        local queue=overlay.click.buffQueue
        if self.db.queueGlow and not combat and queue then
            local action,_,_,square=self:SelectFrameQueueAction(queue,overlay.indicators.squares)
            if action and overlay.collapseBuffQueue and overlay.queueButton:IsVisible() then
                glow=overlay.queueButton
            elseif square and square:IsVisible() then glow=square end
        end
        if glow~=overlay.queueGlow then
            if overlay.queueGlow then overlay.queueGlow.nextQueueGlow:Hide() end
            overlay.queueGlow=glow
            if glow then
                if not glow.nextQueueGlow then
                    local texture=glow.visual:CreateTexture(nil,"OVERLAY")
                    texture:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
                    texture:SetPoint("TOPLEFT",glow.visual,"TOPLEFT",-6,6)
                    texture:SetPoint("BOTTOMRIGHT",glow.visual,"BOTTOMRIGHT",6,-6)
                    texture:SetBlendMode("ADD")
                    texture:SetVertexColor(1,.76,.18)
                    glow.nextQueueGlow=texture
                end
                glow.nextQueueGlow:Show()
            end
        end
    end
    if perf then self:EndPerfRange(perf,icons,combat) end
end
function F:RequestRefresh(reason)
    if self.perfRecording then self:NotePerfRefreshRequest(reason) end
    if self.refreshPending then return end
    self.refreshPending=true
    C_Timer.After(0,function()
        self.refreshPending=false
        local capture=self.perfRecording
        local triggers=capture and capture.pendingRefreshTriggers
        if capture then capture.pendingRefreshTriggers={} end
        self:Refresh(triggers)
    end)
end
function F:EnsureIndicators(frame,indicators,needed)
    for i = #indicators.squares+1, needed do
        local square = CreateFrame("Button", nil, indicators,
            "SecureActionButtonTemplate,SecureHandlerStateTemplate")
        square:SetFrameLevel(frame:GetFrameLevel() + 21)
        square:RegisterForClicks("AnyUp", "AnyDown")
        square:SetAttribute("useOnKeyDown", false)
        square:SetAttribute("checkselfcast", false)
        square:SetAttribute("checkfocuscast", false)


        square:SetAttribute("_onstate-combat", [[
            if newstate == "combat" then
                if self:GetAttribute("combat-clicks") then
                    self:SetAttribute("type1", self:GetAttribute("buff-action") or "")
                else
                    self:SetAttribute("type1", "")
                end
                self:SetAlpha(1)
            else
                self:SetAttribute("type1", self:GetAttribute("buff-action") or "")
                self:SetAlpha(1)
            end
        ]])
        RegisterStateDriver(square, "combat", "[combat] combat; safe")
        square:SetScript("OnEnter", function(button)
            if not button.buffName then return end
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            if button.UpdateTooltip then
                button:UpdateTooltip()
                return
            end
            GameTooltip:SetText(button.buffName, 1, 1, 1)
            if button.needsDemon then
                GameTooltip:AddLine("Summon a demon to use Demonic Sacrifice.",1,.82,0,true)
                GameTooltip:Show()
                return
            end
            if not button.combatOnly and button.rankBadge then
                GameTooltip:AddLine("Rank "..button.rankBadge.." selected for this player's level.",1,.82,0)
            end
            if button.combatOnly then GameTooltip:AddLine(button.outOfCombat and "Out-of-combat action" or "Combat action",1,.82,0)end
            if button.cleanupOnly then GameTooltip:AddLine('Post-combat: dispel or resurrection available.',1,.82,0,true)end
            if button.pet then GameTooltip:AddLine("Cast by your summoned pet.",1,.82,0)end
            if button.combatOnly and not button.outOfCombat and button.combatModifier then
                local mouse=button.combatMouse==2 and "right" or button.combatMouse==3 and "middle"
                    or (button.combatMouse and button.combatMouse>=4 and "Mouse "..button.combatMouse) or "left"
                GameTooltip:AddLine(button.combatModifier:upper().." + "..mouse.."-click this frame, or click this icon.",.8,.8,.8,true)
            end
            if button==F.combatQueueIcon then
                local key=GetBindingKey and GetBindingKey("CLICK BuffRagActivateButton:LeftButton")
                GameTooltip:AddLine(key and ("Self-buff queue key: "..key) or "Self-buff queue key unbound",.8,.8,.8)
            end
            if button.keybind then GameTooltip:AddLine("Keybind: "..button.keybind,.8,.8,.8)end
            if (not button.customItem or button.customParty) and button.buffUnit then
                local name,surname=UnitName(button.buffUnit)
                if public(name) and type(name)=="string" and name~="" then
                    if public(surname) and type(surname)=="string" and surname~="" then
                        name=NameUtil and NameUtil.GetFullNameWithoutRealm
                            and NameUtil.GetFullNameWithoutRealm(name,surname) or (name.." "..surname)
                    end
                    GameTooltip:AddLine("Target: " .. name, .8, .8, .8)
                end
            end
            if button.poison then
                GameTooltip:AddLine((button.weaponSlot==17 and "Off hand" or "Main hand").." poison. "..self:CustomItemCount(button.customItem).." carried.",.8,.8,.8)
                GameTooltip:AddLine(button.itemMissing and "No poison carried. Craft or buy more before applying." or "Left-click to coat the selected weapon. Existing poison is preserved until it expires or runs out of charges.",.8,.8,.8,true)
            elseif button.customItem then
                local data=F:CustomItemData(button.customItem,button.buffUnit)
                GameTooltip:AddLine(not data.usable and data.status or (data.count==0 and "Not carried." or
                    (button.customParty and "Left-click to use on this unit." or "Left-click to use from your bags.")),.8,.8,.8)
                if data.usable and data.count>0 then GameTooltip:AddLine(data.status,.8,.8,.8) end
                if button.buffKey=="items" and data.count==0 and not InCombatLockdown() then
                    GameTooltip:AddLine("Right-click to disable or remove this Bag Items entry.",.8,.8,.8,true)
                end
            end
            if InCombatLockdown() and not F.db.combatClicks then
                GameTooltip:AddLine("Casting disabled in combat.", .8, .8, .8)
            elseif button.wrongCreatureType then
                GameTooltip:AddLine("Cannot affect this creature type.", 1, .4, .2)
            elseif button.outOfRange then
                GameTooltip:AddLine("Out of range.", 1, .4, .2)
            elseif button.customItem then

            elseif button.isCreation then
                GameTooltip:AddLine("Left-click to create this item. Reagents may be required.", .85, .85, .85)
                if button.onDemand then
                    GameTooltip:AddLine("Outside combat, this icon changes to item use after creation. During combat it keeps its prepared creation action.", .8, .8, .8, true)
                end
            elseif button.weaponItem then
                GameTooltip:AddLine("Left-click to apply to your main-hand weapon.", .85, .85, .85)
            elseif button.consumeItem then
                GameTooltip:AddLine("Left-click to use this item.", .85, .85, .85)
            else
                GameTooltip:AddLine(button.combatOnly and "Left-click to cast this ability."or "Left-click to apply this buff.", .85, .85, .85)
            end
            local entry=F.spells[button.buffKey]
            if entry and entry.singleRecipient then GameTooltip:AddLine("Choose this recipient. Your active Oath is preserved until it ends; this spell has no cooldown.",.8,.8,.8,true) end
            if entry and entry.cooldownLimited then GameTooltip:AddLine("Available on eligible frames while ready; hidden everywhere during its cooldown.",.8,.8,.8,true) end
            if button.buffKey == "soul" and not button.isCreation then
                GameTooltip:AddLine("Uses a Soulstone already in your bags.", .8, .8, .8)
            end
            GameTooltip:Show()
        end)
        square:SetScript("OnLeave", function() GameTooltip:Hide() end)
        square:SetScript("OnHide", function(button)
            if GameTooltip:GetOwner() == button then GameTooltip:Hide() end
        end)
        square.visual = CreateFrame("Frame", nil, square)
        square.visual:SetAllPoints()
        square.texture = square.visual:CreateTexture(nil, "BACKGROUND")
        square.texture:SetAllPoints()
        self:CreateIconOverlay(square)
        self:CreateItemSlash(square)
        self:CreateCastFeedbackVisual(square)
        self:CreateCombatCooldown(square)
        self:UpdateDispelReminder(square)
        square:SetScript("PreClick",function(button,mouseButton,down) F:BeginIconCast(button,mouseButton,down) end)
        square:SetScript("PostClick",function(button,mouseButton,down)
            if public(mouseButton) and mouseButton=="RightButton" and public(down) and not down then F:OpenMissingItemMenu(button)
            else F:EndIconCast(button,mouseButton,down) end
        end)
        square:HookScript("PostClick",function(_,_,down)
            if not down then
                local overlay=F.overlays[frame]
                F:QueueCombatFrameTabSelection(frame,overlay and overlay.frameKind)
            end
        end)
        indicators.squares[i] = square
    end
end
function F:CreateFrameQueueButton(frame,indicators)
    local button=CreateFrame("Button",nil,indicators,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    button.isQueueButton=true
    button:SetFrameLevel(frame:GetFrameLevel()+21)
    button:RegisterForClicks("AnyUp","AnyDown")
    button:SetAttribute("useOnKeyDown",false)
    button:SetAttribute("checkselfcast",false)
    button:SetAttribute("checkfocuscast",false)
    button:SetAttribute("type1","")
    button:SetAttribute("type2","")
    button.visual=CreateFrame("Frame",nil,button)
    button.visual:SetAllPoints()
    button.texture=button.visual:CreateTexture(nil,"BACKGROUND")
    button.texture:SetAllPoints()
    button.texture:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    button.border=button.visual:CreateTexture(nil,"OVERLAY")
    button.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    button.border:SetPoint("TOPLEFT",button,"TOPLEFT",-5,5)
    button.border:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",5,-5)
    button.border:SetBlendMode("ADD")
    button.border:SetVertexColor(1,.76,.18)
    button.text=button.visual:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    button.text:SetPoint("CENTER")
    button.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",12,"THICKOUTLINE")
    button.text:SetTextColor(1,1,1)
    self:CreateCombatCooldown(button)
    button:SetScript("PreClick",function(square,mouse,down) F:PrepareBuffQueueClick(square,frame,mouse,down) end)
    button:SetScript("OnEnter",function(square)
        GameTooltip:SetOwner(square,"ANCHOR_RIGHT")
        GameTooltip:SetText("Buff queue",1,.82,0)
        GameTooltip:AddLine("Left-click to apply the next eligible queued buff to this unit.",.9,.9,.9,true)
        GameTooltip:AddLine("You can also middle-click the unit frame.",.9,.9,.9,true)
        if square.nextQueueName then GameTooltip:AddLine("Next: "..square.nextQueueName,.8,.8,.8,true) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    button:SetScript("OnHide",function(square)
        if GameTooltip:GetOwner()==square then GameTooltip:Hide() end
    end)
    button:Hide()
    return button
end
function F:CreateBagItemFlyout(button)
    local flyout=CreateFrame("Frame",nil,button)
    flyout.owner=button
    flyout.buttons={}
    flyout:SetPoint("BOTTOMLEFT",button,"TOPLEFT",0,2)
    flyout:SetSize(198,1)
    flyout:SetFrameLevel(button:GetFrameLevel()+3)
    flyout:SetClampedToScreen(true)
    flyout:EnableMouse(true)
    flyout:SetScript("OnUpdate",function(panel,elapsed)
        if InCombatLockdown() then return end
        if panel.owner:IsMouseOver() or panel:IsMouseOver() then
            panel.leaveTime=0
        else
            panel.leaveTime=(panel.leaveTime or 0)+elapsed
            if panel.leaveTime>.15 then panel:Hide() end
        end
    end)
    flyout:SetScript("OnHide",function(panel)panel.leaveTime=0 end)
    flyout:Hide()
    button.bagFlyout=flyout
    return flyout
end
function F:UpdateBagItemFlyout(button,candidates)
    local flyout=button.bagFlyout
    if not flyout then return end
    local count=candidates and #candidates or 0
    for index=1,count do
        local candidate=candidates[index]
        local row=flyout.buttons[index]
        if not row then
            row=CreateFrame("Button",nil,flyout,"SecureActionButtonTemplate")
            row:RegisterForClicks("AnyUp")
            row:SetAttribute("useOnKeyDown",false)
            row:SetAttribute("checkselfcast",false)
            row:SetAttribute("checkfocuscast",false)
            row:SetSize(194,24)
            row:SetPoint("TOPLEFT",flyout,"TOPLEFT",2,-2-(index-1)*26)
            row:SetFrameLevel(flyout:GetFrameLevel()+1)
            row.backing=row:CreateTexture(nil,"BACKGROUND")
            row.backing:SetAllPoints()
            row.backing:SetColorTexture(.08,.07,.06,.96)
            row.icon=row:CreateTexture(nil,"ARTWORK")
            row.icon:SetPoint("LEFT",row,"LEFT",2,0)
            row.icon:SetSize(20,20)
            row.label=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
            row.label:SetPoint("LEFT",row.icon,"RIGHT",5,0)
            row.label:SetWidth(134)
            row.label:SetJustifyH("LEFT")
            row.count=row:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            row.count:SetPoint("RIGHT",row,"RIGHT",-4,0)
            row:SetScript("OnEnter",function(itemButton)
                itemButton.backing:SetColorTexture(.22,.16,.07,.98)
                GameTooltip:SetOwner(itemButton,"ANCHOR_RIGHT")
                GameTooltip:SetText(itemButton.itemName or "Bag Item",1,.82,0)
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave",function(itemButton)
                itemButton.backing:SetColorTexture(.08,.07,.06,.96)
                if GameTooltip:GetOwner()==itemButton then GameTooltip:Hide() end
            end)
            row:SetScript("PreClick",function(itemButton,mouse,down)
                if down or InCombatLockdown() then return end
                local queue=button.buffQueue
                local unit=queue and F:FrameUnit(flyout.frame,queue.kind)
                local validUnit=public(unit) and type(unit)=="string"
                local guid=validUnit and UnitGUID(unit)
                local exists=validUnit and UnitExists(unit)
                local dead=validUnit and UnitIsDeadOrGhost(unit)
                local friendly=validUnit and (F:IsSelf(unit) or UnitIsFriend("player",unit))
                if not validUnit or unit~=itemButton.buffUnit
                    or not public(exists) or not exists or not public(dead) or dead
                    or not public(friendly) or not friendly
                    or (queue.guid and public(guid) and guid~=queue.guid)
                    or F:CustomItemCount(itemButton.itemID)==0 then
                    F:SetQueueMouseAction(itemButton,1,nil)
                    F:RequestRefresh("Bag Item target changed")
                elseif mouse=="LeftButton" then
                    F:WarnFishingPole(itemButton.castAction)
                end
            end)
            row:SetScript("PostClick",function(_,_,down)
                if not down then
                    if not InCombatLockdown() then flyout:Hide() end
                    F:RequestRefresh("Bag Item used")
                end
            end)
            flyout.buttons[index]=row
        end
        row.buffUnit=candidate.unit
        row.castAction=candidate.action
        row.itemID=candidate.itemID
        row.itemName=public(candidate.name) and type(candidate.name)=="string" and candidate.name or ("Item #"..candidate.itemID)
        row.label:SetText(row.itemName)
        row.icon:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(candidate.itemID) or self.itemsIcon)
        row.count:SetText(tostring(self:CustomItemCount(candidate.itemID)))
        self:SetQueueMouseAction(row,1,candidate.action)
        row:Show()
    end
    for index=count+1,#flyout.buttons do
        local row=flyout.buttons[index]
        self:SetQueueMouseAction(row,1,nil)
        row:Hide()
    end
    flyout:SetSize(198,math.max(1,count*26+2))
    if count==0 then flyout:Hide() end
end
function F:ConfigureModifierPreview(overlay,key,square)
    local slot=overlay.modifierPreviews[key]
    local fixedPortrait=self:FixedPortraitModifier(overlay.frameKind)
    if square and not slot then




        local parent=overlay.modifierPortraitBacking and UIParent or overlay.previewHost
        slot=CreateFrame("Frame",nil,parent,"SecureFrameTemplate")
        slot.isModifierPreview=true
        slot.portraitModifier=fixedPortrait
        slot.visual=slot
        slot:EnableMouse(false)
        local anchor=key:sub(1,7)=="combat-" and overlay.combatModifierAnchor or overlay.previewHost
        slot:SetPoint("CENTER",anchor,"CENTER")
        slot.texture=slot:CreateTexture(nil,"ARTWORK")
        slot.texture:SetAllPoints()
        slot.border=slot:CreateTexture(nil,"OVERLAY")
        slot.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        slot.border:SetPoint("TOPLEFT",slot,"TOPLEFT",-5,5)
        slot.border:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",5,-5)
        slot.border:SetBlendMode("ADD")
        slot.border:SetVertexColor(1,.45,.1)
        slot.text=slot:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        slot.text:SetPoint("CENTER")
        slot.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",12,"THICKOUTLINE")
        slot.text:SetTextColor(1,1,1)
        self:CreateCombatCooldown(slot)
        if overlay.selfCastBadge and slot.cooldown.SetHideCountdownNumbers then
            slot.cooldown:SetHideCountdownNumbers(true)
        end
        self:CreateItemSlash(slot)
        local feedback=CreateFrame("Frame",nil,slot)
        feedback:SetAllPoints(slot)
        feedback:SetFrameLevel(slot:GetFrameLevel()+3)
        slot.feedbackMark=feedback:CreateTexture(nil,"OVERLAY")
        slot.feedbackMark:SetAllPoints(feedback)
        slot.feedbackMark:SetAlpha(0)


        feedback:SetScript("OnUpdate",function()
            if slot.sourceSquare then F:UpdateCastFeedbackFade(slot.sourceSquare) end
        end)
        slot.feedbackLayer=feedback
        slot.selfCastBadge=overlay.selfCastBadge
        slot:Hide()
        overlay.modifierPreviews[key]=slot
        if overlay.modifierPortraitBacking then
            local refreshBacking=function() F:RefreshNeutralModifierPortrait(overlay) end
            slot:HookScript("OnShow",refreshBacking)
            slot:HookScript("OnHide",refreshBacking)
        end
        if overlay.selfCastBadge then
            local refreshBadge=function() F:RefreshSelfModifierLevelBadge(overlay) end
            slot:HookScript("OnShow",refreshBadge)
            slot:HookScript("OnHide",refreshBadge)
        end
        overlay.modifierClick:SetFrameRef("preview-"..key,slot)
    end
    overlay.modifierClick:SetAttribute("preview-ready-"..key,square~=nil)
    if not slot then return end
    if slot.sourceSquare and slot.sourceSquare~=square then
        slot.sourceSquare.modifierPreviewVisual=nil
    end
    slot.sourceSquare=square
    if square then
        local frame=overlay.modifierClick:GetParent()
        local anchor,point,y=overlay.previewHost,"CENTER",0
        local mode=key:sub(1,7)=="combat-" and "combat" or "buffs"
        local modifier=key:match("([^-]+)$")
        local x,customY,size
        if fixedPortrait then
            anchor,size,x,y=self:ModifierPortraitAnchor(frame,overlay.frameKind)
            point="CENTER"
            if overlay.selfCastBadge then self:LayoutSelfModifierCastBadge(overlay) end
        else
            x,customY=self:ModifierIconPosition(overlay.frameKind,mode,modifier)
            if x then
                anchor,point,y=frame,"CENTER",customY
            elseif overlay.compact then
                anchor,point,y=frame,"BOTTOM",1
            else


                local placement=self:FrameLayout(frame,overlay.frameKind,"combat").placement
                anchor=overlay.combatModifierAnchor
                point=placement=="top" and "BOTTOM" or placement=="bottom" and "TOP" or "CENTER"
                y=placement=="top" and 5 or placement=="bottom" and -5 or 0
            end
        end
        x=x or 0
        if slot.anchorFrame~=anchor or slot.anchorPoint~=point or slot.anchorX~=x or slot.anchorY~=y then
            slot:ClearAllPoints()
            slot:SetPoint(point,anchor,point,x,y)
            slot.anchorFrame,slot.anchorPoint,slot.anchorX,slot.anchorY=anchor,point,x,y
        end
        local width,height=frame:GetWidth(),frame:GetHeight()
        size=size or (overlay.compact and math.max(12,math.floor(height*.62+.5))
            or math.min(42,math.max(22,math.floor(math.min(width,height)*.58+.5))))
        slot:SetSize(size,size)
        overlay.castHold:SetSize(size,size)
        if fixedPortrait then
            slot:SetScale(self:ModifierPortraitScale(anchor,slot:GetParent()))
            if slot:GetFrameStrata()~="HIGH" then slot:SetFrameStrata("HIGH") end
            slot:SetFrameLevel(frame:GetFrameLevel()+220)
            self:RoundPortraitModifierIcon(slot,frame,overlay.frameKind)
            self:RoundPortraitModifierIcon(overlay.castHold,frame,overlay.frameKind)
            self:LayoutNeutralModifierPortrait(overlay)
        else
            slot:SetScale(1)
        end


        overlay.castHold:SetScale(self:ModifierPortraitScale(fixedPortrait and anchor or frame,UIParent))
        slot.buffUnit,slot.buffSpellID,slot.rangeItem=square.buffUnit,square.buffSpellID,square.rangeItem
        slot.combatOnly,slot.outOfCombat,slot.cleanupOnly=square.combatOnly,square.outOfCombat,square.cleanupOnly
        slot.creatureTargets,slot.effects=square.creatureTargets,square.effects
        slot.dispelRelation,slot.dispelReminders=square.dispelRelation,square.dispelReminders
        slot.customItem,slot.poison=square.customItem,square.poison
        slot.pet,slot.petSlot,slot.petBank=square.pet,square.petSlot,square.petBank
        slot.castFeedbackSource,slot.castFeedbackIDs=square.castFeedbackSource,square.castFeedbackIDs
        slot.cooldownGeneration=nil
        slot.paintedDispelTypes,slot.paintedDispelSnapshot=nil,nil
        slot.missingSlash:Hide()
        slot:SetAlpha(key:sub(1,7)=="combat-" and self.db.combatOpacity/100 or 1)
        slot.texture:SetTexture(square.texture:GetTexture())
        if fixedPortrait then self:CropPortraitModifierArtwork(slot) end
        slot.texture:SetAlpha(square.texture:GetAlpha())
        slot.text:SetText(square.rankBadge and ("R"..square.rankBadge) or "")
        if square.isCreation and not slot.creationMark then slot.creationMark=createCreationMark(slot) end
        if slot.creationMark then
            slot.creationMark:SetShown(square.isCreation==true)
            if square.isCreation then slot.creationMark:SetScale(size/20) end
        end
        if slot.nativeDispel or (slot.combatOnly and slot.effects and (slot.effects.cleanse or slot.effects.purge)) then
            self:PrepareNativeDispel(slot,slot.combatOnly and not slot.cleanupOnly and not slot.outOfCombat)
        end
        self:UpdateDispelReminder(slot,slot.combatOnly and not slot.cleanupOnly and not slot.outOfCombat)
        square.modifierPreviewVisual=slot
        slot.feedbackMark:SetTexture(square.castFeedbackMark and square.castFeedbackMark:GetTexture())
        slot.feedbackMark:SetAlpha(overlay.frameKind=="self" and 0
            or (square.castFeedbackMark and square.castFeedbackMark:GetAlpha() or 0))
    else
        slot.buffUnit,slot.effects,slot.castFeedbackSource=nil,nil,nil
        if slot.nativeDispel then self:PrepareNativeDispel(slot,false) end
        slot:Hide()
    end
    self:RefreshNeutralModifierPortrait(overlay)
end
function F:ShowModifierCastHold(overlay,source)
    local hold=overlay and overlay.castHold
    if not hold or not source then return end
    self:UpdateModifierCastHoldLayer(overlay)
    if hold.selfCastBadge then
        hold.badgeResult=nil
        hold.selfCastBadge.mark:SetAlpha(0)
        hold.selfCastBadge.cooldown:Clear()
        hold.selfCastBadge:Hide()
    end
    if hold.sourceSquare and hold.sourceSquare~=source then hold.sourceSquare.castHoldVisual=nil end
    hold.sourceSquare=source
    source.castHoldVisual=hold
    hold.fadeStart=nil
    hold.ownerHiddenAt=nil
    hold.createdAt=GetTime()
    hold.activeCastGUID=source.activeCastGUID
    hold:SetAlpha(1)
    hold:ClearAllPoints()
    local preview=source.modifierPreviewVisual
    if not preview and source.combatModifier then
        local relation=source.dispelRelation=="enemy" and "enemy" or "friendly"
        local key=source.outOfCombat and ("safe-"..source.combatModifier)
            or ("combat-"..relation.."-"..source.combatModifier)
        preview=overlay.modifierPreviews[key]
    end
    local anchor=preview or overlay.modifierClick:GetParent()
    local anchorX,anchorY=0,0
    if self:FixedPortraitModifier(overlay.frameKind) then
        local size
        anchor,size,anchorX,anchorY=self:ModifierPortraitAnchor(overlay.modifierClick:GetParent(),overlay.frameKind)
        hold:SetSize(size,size)
        hold.anchorMode="portrait"
    else hold.anchorMode=preview and "preview-slot" or "owner" end
    hold:SetPoint("CENTER",anchor,"CENTER",anchorX,anchorY)
    hold.anchorFrame=anchor
    hold.texture:SetTexture(source.texture:GetTexture())
    if self:FixedPortraitModifier(overlay.frameKind) then self:CropPortraitModifierArtwork(hold) end
    hold.texture:SetAlpha(source.texture:GetAlpha())
    hold.text:SetText(source.rankBadge and ("R"..source.rankBadge) or "")
    hold.feedbackMark:SetAlpha(0)
    hold.buffUnit,hold.buffSpellID,hold.rangeItem=source.buffUnit,source.buffSpellID,source.rangeItem
    hold.combatOnly,hold.outOfCombat,hold.cleanupOnly=source.combatOnly,source.outOfCombat,source.cleanupOnly
    hold.pet,hold.petSlot,hold.petBank=source.pet,source.petSlot,source.petBank
    hold.castFeedbackSource,hold.castFeedbackIDs=source.castFeedbackSource,source.castFeedbackIDs
    hold.cooldownGeneration=nil
    self:UpdateCombatCooldown(hold)
    hold:Show()


    if not InCombatLockdown() then
        overlay.modifierClick:SetAttribute("cast-hold-visible",true)
        overlay.iconMask:Hide()
    end
    self:RefreshSelfModifierCastBadge(hold)
    if source.castFeedbackState=="success" or source.castFeedbackState=="failed"
        or source.castFeedbackState=="unknown" then
        self:FinishModifierCastHold(source,source.castFeedbackState)
    end
end
function F:UpdateModifierCastHoldLayer(overlay)
    local hold=overlay and overlay.castHold
    if not hold then return end



    local owner=overlay.modifierClick:GetParent()
    local strataOK,strata=pcall(owner.GetFrameStrata,owner)
    if not strataOK or not public(strata) then strata=hold:GetFrameStrata() end
    local fixedPortrait=self:FixedPortraitModifier(overlay.frameKind)
    if overlay.compact or fixedPortrait then strata="HIGH" end
    if public(strata) and hold:GetFrameStrata()~=strata then hold:SetFrameStrata(strata) end
    local ownerOK,ownerLevel=pcall(owner.GetFrameLevel,owner)
    local previewOK,previewLevel=pcall(overlay.previewHost.GetFrameLevel,overlay.previewHost)
    if ownerOK and public(ownerLevel) and type(ownerLevel)=="number" then
        local level=ownerLevel+(fixedPortrait and 230 or overlay.compact and 130 or 80)
        if previewOK and public(previewLevel) and type(previewLevel)=="number" then
            level=math.max(level,previewLevel+(fixedPortrait and 170 or overlay.compact and 70 or 20))
        end
        if hold:GetFrameLevel()~=level then hold:SetFrameLevel(level) end
    end
    if fixedPortrait then
        local anchor,size,x,y=self:ModifierPortraitAnchor(owner,overlay.frameKind)
        if hold.anchorFrame~=anchor then
            hold:ClearAllPoints()
            hold:SetPoint("CENTER",anchor,"CENTER",x,y)
            hold.anchorFrame=anchor
        end
        if hold:GetWidth()~=size or hold:GetHeight()~=size then hold:SetSize(size,size) end
        local scale=self:ModifierPortraitScale(anchor,UIParent)
        if hold:GetScale()~=scale then hold:SetScale(scale) end
        if overlay.selfCastBadge then self:LayoutSelfModifierCastBadge(overlay) end
        self:LayoutNeutralModifierPortrait(overlay)
    end
end
function F:Attach(frame, kind)
    if kind==true then kind="raidParty" end
    local compact=kind=="raidParty" or kind=="raid"
    if self.overlays[frame] then
        if kind then self.overlays[frame].frameKind=kind; self.overlays[frame].compact=compact end
        return
    end
    local iconMask=CreateFrame("Frame",nil,frame,"SecureFrameTemplate")
    iconMask:SetAllPoints(frame)
    iconMask:EnableMouse(false)
    local indicators = CreateFrame("Frame", nil, iconMask)
    indicators:SetPoint("LEFT", frame, "RIGHT", 3, 0)
    indicators:SetSize(1, 1)
    indicators.squares = {}
    self:EnsureIndicators(frame,indicators,self:IndicatorCapacity(frame))
    local queueButton=self:CreateFrameQueueButton(frame,indicators)
    local bagCollapseButton=self:CreateFrameQueueButton(frame,indicators)
    bagCollapseButton.isBagCollapseButton=true
    self:CreateBagItemFlyout(bagCollapseButton).frame=frame
    bagCollapseButton:SetScript("PreClick",function(button,mouse,down)
        if mouse=="LeftButton" then
            F:PrepareBuffQueueClick(button,frame,mouse,down)
        end
    end)
    bagCollapseButton:SetScript("PostClick",function(button,mouse,down)
        if mouse=="RightButton" and not down and not InCombatLockdown() then
            local flyout=button.bagFlyout
            if flyout then
                flyout.leaveTime=0
                flyout:SetShown(not flyout:IsShown())
            end
        end
    end)
    bagCollapseButton:SetScript("OnEnter",function(button)
        GameTooltip:SetOwner(button,"ANCHOR_LEFT")
        GameTooltip:SetText("Bag Items",1,.82,0)
        GameTooltip:AddLine("Left: next queued item. Right: choose an item.",.9,.9,.9,true)
        GameTooltip:Show()
    end)
    local previewHost=CreateFrame("Frame",nil,frame,"SecureFrameTemplate")
    previewHost:SetAllPoints(frame)
    if self:NeutralModifierPortrait(kind) then previewHost:SetFrameStrata("HIGH") end
    previewHost:SetFrameLevel(frame:GetFrameLevel()+60)
    previewHost:EnableMouse(false)
    previewHost:Hide()
    local combatModifierAnchor=CreateFrame("Frame",nil,frame)
    combatModifierAnchor:SetSize(1,1)
    combatModifierAnchor:SetPoint("CENTER",frame,"CENTER")
    combatModifierAnchor:EnableMouse(false)


    local castHold=CreateFrame("Frame",nil,UIParent)
    castHold:SetPoint("CENTER",frame,"CENTER")
    castHold:SetFrameStrata(compact and "HIGH" or frame:GetFrameStrata())
    castHold:SetFrameLevel(frame:GetFrameLevel()+(compact and 130 or 61))
    castHold:EnableMouse(false)
    castHold.visual=castHold
    castHold.isModifierCastHold=true
    castHold.portraitModifier=self:FixedPortraitModifier(kind)
    castHold.owner=frame
    castHold.texture=castHold:CreateTexture(nil,"ARTWORK")
    castHold.texture:SetAllPoints()
    castHold.border=castHold:CreateTexture(nil,"OVERLAY")
    castHold.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    castHold.border:SetPoint("TOPLEFT",castHold,"TOPLEFT",-5,5)
    castHold.border:SetPoint("BOTTOMRIGHT",castHold,"BOTTOMRIGHT",5,-5)
    castHold.border:SetBlendMode("ADD")
    castHold.border:SetVertexColor(1,.45,.1)
    castHold.text=castHold:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    castHold.text:SetPoint("CENTER")
    castHold.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",12,"THICKOUTLINE")
    castHold.text:SetTextColor(1,1,1)
    self:CreateCombatCooldown(castHold)
    castHold.feedbackMark=castHold:CreateTexture(nil,"OVERLAY")
    castHold.feedbackMark:SetAllPoints()
    castHold.feedbackMark:SetAlpha(0)
    if (kind=="self" or kind=="target" or kind=="focus")
        and castHold.cooldown.SetHideCountdownNumbers then
        castHold.cooldown:SetHideCountdownNumbers(true)
    end
    castHold:SetScript("OnUpdate",function(visual)
        if visual:IsShown() then F:UpdateModifierCastHoldLayer(F.overlays[visual.owner]) end
        if visual.castTimerPending and not visual.fadeStart then
            local now=GetTime()
            if not visual.castTimerRetryAt or now>=visual.castTimerRetryAt then
                visual.castTimerRetryAt=now+.1
                F:UpdateCombatCooldown(visual)
            end
        end
        if not visual.owner:IsVisible() then


            visual.ownerHiddenAt=visual.ownerHiddenAt or GetTime()
            if GetTime()-visual.ownerHiddenAt<1 then return end
            visual:Hide()
            if visual.sourceSquare and visual.sourceSquare.castHoldVisual==visual then
                visual.sourceSquare.castHoldVisual=nil
            end
            visual.sourceSquare=nil
            visual.fadeStart=nil
            return
        end
        visual.ownerHiddenAt=nil
        if not visual.fadeStart and not visual.activeCastGUID and visual.createdAt
            and GetTime()-visual.createdAt>=3 then


            visual.fadeStart=GetTime()
            visual.fadeDuration=F:GCDSeconds()
        end
        if not visual.fadeStart then return end
        local alpha=math.max(0,1-(GetTime()-visual.fadeStart)/visual.fadeDuration)
        visual:SetAlpha(alpha)
        if visual.selfCastBadge and visual.selfCastBadge:IsShown() then
            visual.selfCastBadge:SetAlpha(alpha)
        end
        if alpha==0 then
            visual:Hide()
            if visual.sourceSquare and visual.sourceSquare.castHoldVisual==visual then
                visual.sourceSquare.castHoldVisual=nil
            end
            visual.sourceSquare=nil
            visual.fadeStart=nil
        end
    end)
    castHold:Hide()
    local selfCastBadge
    if kind=="self" or kind=="target" or kind=="focus" then
        selfCastBadge=CreateFrame("Frame",nil,UIParent)
        selfCastBadge.ownerHold=castHold
        selfCastBadge:SetSize(32,32)
        selfCastBadge:SetFrameStrata("HIGH")
        selfCastBadge:SetFrameLevel(frame:GetFrameLevel()+240)
        selfCastBadge:EnableMouse(false)
        selfCastBadge.visual=selfCastBadge
        selfCastBadge.background=selfCastBadge:CreateTexture(nil,"BACKGROUND")
        selfCastBadge.background:SetAllPoints()
        selfCastBadge.background:SetAtlas("UI-HUD-UnitFrame-SmallCircle")
        selfCastBadge.background:SetVertexColor(.9,.9,.9)
        self:CreateCombatCooldown(selfCastBadge)
        if selfCastBadge.cooldown.SetSwipeTexture then
            selfCastBadge.cooldown:SetSwipeTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        end
        if selfCastBadge.cooldown.SetDrawEdge then selfCastBadge.cooldown:SetDrawEdge(false) end



        if selfCastBadge.cooldown.SetMinimumCountdownDuration then
            pcall(selfCastBadge.cooldown.SetMinimumCountdownDuration,selfCastBadge.cooldown,0)
        end
        if selfCastBadge.cooldown.SetCountdownFont then


            pcall(selfCastBadge.cooldown.SetCountdownFont,selfCastBadge.cooldown,"GameFontHighlightOutline")
        end
        local feedbackLayer=CreateFrame("Frame",nil,selfCastBadge)
        feedbackLayer:SetAllPoints(selfCastBadge)
        feedbackLayer:SetFrameLevel(selfCastBadge:GetFrameLevel()+3)
        feedbackLayer:EnableMouse(false)
        selfCastBadge.feedbackLayer=feedbackLayer
        selfCastBadge.mark=feedbackLayer:CreateTexture(nil,"OVERLAY")
        selfCastBadge.mark:SetPoint("CENTER")
        selfCastBadge.mark:SetSize(22,22)
        selfCastBadge.mark:SetAlpha(0)
        selfCastBadge:Hide()
        castHold.selfCastBadge=selfCastBadge
    end


    local click = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate,SecureHandlerStateTemplate")
    click:SetAllPoints(frame)
    click:SetFrameLevel(frame:GetFrameLevel() + 20)
    click:RegisterForClicks("AnyUp", "AnyDown")
    click:SetAttribute("useOnKeyDown", false)
    click:SetAttribute("checkselfcast", false)
    click:SetAttribute("checkfocuscast", false)
    click:SetAttribute("type2", "togglemenu")


    click:SetAttribute("_onstate-combat", [[
        for i = 1, 3 do
            local modifier = i == 1 and "shift" or (i == 2 and "ctrl" or "alt")
            for mouse = 1, 6 do
                for j = 1, 4 do
                    local field = j == 1 and "type" or (j == 2 and "spell" or (j == 3 and "item" or "macrotext"))
                    local attribute = modifier .. "-" .. field .. mouse
                    if newstate == "combat" then
                        local profile = self:GetAttribute("dual-profile") and ((self:GetAttribute("state-relation") or "enemy") .. "-") or ""
                        self:SetAttribute(attribute, self:GetAttribute("combat-" .. profile .. attribute) or (field == "type" and "" or nil))
                    else
                        self:SetAttribute(attribute, self:GetAttribute("safe-" .. attribute))
                    end
                end
            end
        end
        for j = 1, 4 do
            local key = j == 1 and "type3" or (j == 2 and "spell3" or (j == 3 and "item3" or "macrotext3"))
            if newstate == "combat" then self:SetAttribute(key, j == 1 and "" or nil)
            else self:SetAttribute(key, self:GetAttribute("safe-" .. key)) end
        end
    ]])
    click:SetAttribute('_onstate-relation',[[
        if self:GetAttribute('state-combat') == 'combat' and self:GetAttribute('dual-profile') then
            for i = 1, 3 do
                local modifier = i == 1 and 'shift' or (i == 2 and 'ctrl' or 'alt')
                for mouse = 1, 6 do
                    for j = 1, 4 do
                        local field = j == 1 and 'type' or (j == 2 and 'spell' or (j == 3 and 'item' or 'macrotext'))
                        local attribute = modifier .. '-' .. field .. mouse
                        self:SetAttribute(attribute, self:GetAttribute('combat-' .. newstate .. '-' .. attribute) or (field == 'type' and '' or nil))
                    end
                end
            end
        end
    ]])
    RegisterStateDriver(click, "combat", "[combat] combat; safe")
    click.combatState="[combat] combat; safe"
    click.isFrameQueueButton=true
    local function middleUsesQueue(button)
        local count=0
        for _,pair in ipairs({{"shift",IsShiftKeyDown},{"ctrl",IsControlKeyDown},{"alt",IsAltKeyDown}}) do
            if pair[2] and pair[2]() then count=count+1 end
        end
        return count==0
    end
    click:SetScript("PreClick",function(button,mouse,down)
        if mouse=="MiddleButton" and middleUsesQueue(button) then F:PrepareBuffQueueClick(button,frame,mouse,down)
        else F:BeginFrameCombatCast(button,mouse,down) end
    end)
    click:SetScript("PostClick",function(button,mouse,down)F:EndFrameCombatCast(button,mouse,down)end)
    local modifierClick = CreateFrame("Button", nil, frame,
        "SecureActionButtonTemplate,SecureHandlerStateTemplate,SecureHandlerEnterLeaveTemplate,SecureHandlerShowHideTemplate")
    modifierClick:SetAllPoints(frame)



    modifierClick:SetFrameLevel(frame:GetFrameLevel() + 201)
    modifierClick:RegisterForClicks("AnyUp", "AnyDown")
    modifierClick:SetAttribute("useOnKeyDown", false)
    modifierClick:SetAttribute("checkselfcast", false)
    modifierClick:SetAttribute("checkfocuscast", false)
    modifierClick:SetAttribute("type1", "")
    modifierClick:SetAttribute("type2", "togglemenu")



    modifierClick:SetFrameRef("iconMask",iconMask)
    modifierClick:SetFrameRef("previewHost",previewHost)
    modifierClick:SetFrameRef("unitFrame",frame)
    if compact then



        if not self.compactHoverRegistry then
            self.compactHoverRegistry=CreateFrame("Frame",nil,UIParent,"SecureHandlerBaseTemplate")
            self.compactHoverCount=0
        end
        self.compactHoverCount=self.compactHoverCount+1
        local index=self.compactHoverCount
        self.compactHoverRegistry:SetFrameRef("member-"..index,modifierClick)
        modifierClick:SetFrameRef("compactHoverRegistry",self.compactHoverRegistry)
        modifierClick:SetAttribute("compact-hover-index",index)
    end



    modifierClick:SetAttribute("_pointer-inside",[[
        local unitFrame=self:GetFrameRef("unitFrame")
        -- Portrait artwork for standard Party frames lives on UIParent so it
        -- can draw above Blizzard's portrait. A hidden owner must never keep
        -- that independent artwork active when Raid Style replaces it.
        if not unitFrame:IsVisible() then return false,true end
        local x,y=unitFrame:GetMousePosition()
        local byPosition=x~=nil and y~=nil
        local byFrame=unitFrame:IsUnderMouse()
        -- A nil mouse position also means the client withheld the frame's
        -- rectangle. Only treat a negative position as a definite exit when
        -- the restricted frame geometry is readable.
        local left,bottom,width,height=unitFrame:GetRect()
        local scale=unitFrame:GetEffectiveScale()
        local known=left~=nil and bottom~=nil and width~=nil and height~=nil
            and width>0 and height>0 and scale~=nil and scale>0
        if self:GetAttribute("debug-hover") then
            local status=(byPosition and "position" or "no-position")
                .."/"..(byFrame and "under-mouse" or "not-under-mouse")
                .."/"..(known and "known" or "unknown")
            if self:GetAttribute("debug-pointer")~=status then self:SetAttribute("debug-pointer",status) end
        end
        return byPosition or byFrame,known
    ]])
    modifierClick:SetAttribute("_clear-preview",[[
        local mask=self:GetFrameRef("iconMask")
        local host=self:GetFrameRef("previewHost")
        local previous=self:GetAttribute("active-preview")
        if previous then
            local icon=self:GetFrameRef("preview-"..previous)
            if icon then icon:Hide() end
        end
        self:SetAttribute("active-preview",nil)
        host:Hide()
        if self:GetAttribute("cast-hold-visible") then mask:Hide() else mask:Show() end
    ]])
    modifierClick:SetAttribute("_claim-compact-hover",[[
        local registry=self:GetFrameRef("compactHoverRegistry")
        if not registry then return end
        local index=self:GetAttribute("compact-hover-index")
        local previous=registry:GetAttribute("active-index")
        if previous~=index then
            if previous then
                local prior=registry:GetFrameRef("member-"..previous)
                if prior then
                    prior:SetAttribute("hover-tracked",nil)
                    prior:RunAttribute("_clear-preview")
                end
            end
            registry:SetAttribute("active-index",index)
        end
    ]])
    modifierClick:SetAttribute("_release-compact-hover",[[
        local registry=self:GetFrameRef("compactHoverRegistry")
        if registry and registry:GetAttribute("active-index")==self:GetAttribute("compact-hover-index") then
            registry:SetAttribute("active-index",nil)
        end
    ]])
    modifierClick:SetAttribute("_update-preview",[[
        local mask=self:GetFrameRef("iconMask")
        local host=self:GetFrameRef("previewHost")
        local unitFrame=self:GetFrameRef("unitFrame")
        local previous=self:GetAttribute("active-preview")
        if previous then
            local previousFrame=self:GetFrameRef("preview-"..previous)
            if previousFrame then previousFrame:Hide() end
        end
        -- Visibility and modpreview are separate state drivers. Blizzard may
        -- update either first on a key press, so read the held keys here and
        -- use modpreview only to trigger this secure update.
        local shift,ctrl,alt=IsShiftKeyDown(),IsControlKeyDown(),IsAltKeyDown()
        local modifier="none"
        if shift and not ctrl and not alt then modifier="shift"
        elseif ctrl and not shift and not alt then modifier="ctrl"
        elseif alt and not shift and not ctrl then modifier="alt" end
        local mode=self:GetAttribute("state-combat") or "safe"
        local relation=self:GetAttribute("state-relation") or "friendly"
        local key=mode=="combat" and ("combat-"..relation.."-"..modifier) or ("safe-"..modifier)
        local selected=self:GetFrameRef("preview-"..key)
        -- IsUnderMouse can be false when a tooltip or sibling icon has focus.
        -- A motion-only tracker stays over the frame before the modifier is
        -- pressed. Its secure enter state bridges Blizzard's non-motion
        -- OnEnter when the action button appears beneath a stationary cursor.
        local pointer,known=self:RunAttribute("_pointer-inside")
        if known and not pointer then self:SetAttribute("hover-tracked",nil) end
        local inside=pointer or (not known and self:GetAttribute("hover-tracked"))
        local registry=self:GetFrameRef("compactHoverRegistry")
        if inside and registry then
            local active=registry:GetAttribute("active-index")
            if not active then self:RunAttribute("_claim-compact-hover")
            elseif active~=self:GetAttribute("compact-hover-index") then inside=false end
        end
        if self:GetAttribute("debug-hover") then
            local status="key="..key.." state="..(self:GetAttribute("state-modpreview") or "nil")
                .." inside="..(inside and "yes" or "no")
                .." ready="..(self:GetAttribute("preview-ready-"..key) and "yes" or "no")
                .." slot="..(selected and "yes" or "no")
                .." shown="..(self:IsShown() and "yes" or "no")
            if self:GetAttribute("debug-gate")~=status then self:SetAttribute("debug-gate",status) end
        end
        -- State drivers update in separate passes. In the live client the
        -- modifier state arrives before visibility, and even _onshow can run
        -- while IsShown still reports false. The tracked pointer and a
        -- prepared preview are sufficient to display the icon immediately.
        if inside and modifier~="none"
            and self:GetAttribute("preview-ready-"..key) and selected then
            self:SetAttribute("active-preview",key)
            mask:Hide()
            selected:Show()
            host:Show()
        else
            self:RunAttribute('_clear-preview')
        end
    ]])
    modifierClick:SetAttribute("_onstate-combat",click:GetAttribute("_onstate-combat")
        .."\nif newstate == 'combat' then self:SetAttribute('cast-hold-visible',nil) end\nself:RunAttribute('_update-preview')")
    modifierClick:SetAttribute("_onstate-relation",click:GetAttribute("_onstate-relation").."\nself:RunAttribute('_update-preview')")
    modifierClick:SetAttribute("_onenter",[[
        self:SetAttribute("hover-tracked",true)
        self:RunAttribute('_claim-compact-hover')
        self:RunAttribute('_update-preview')
    ]])
    modifierClick:SetAttribute("_onleave",[[
        if self:RunAttribute('_pointer-inside') then self:RunAttribute('_update-preview')
        else
            self:SetAttribute("hover-tracked",nil)
            self:RunAttribute('_release-compact-hover')
            self:RunAttribute('_clear-preview')
        end
    ]])



    modifierClick:WrapScript(modifierClick,"OnLeave",[[
        if self:RunAttribute('_pointer-inside') then self:RunAttribute('_update-preview')
        else
            self:SetAttribute("hover-tracked",nil)
            self:RunAttribute('_release-compact-hover')
            self:RunAttribute('_clear-preview')
        end
    ]])
    modifierClick:WrapScript(modifierClick,"OnHide",[[
        self:RunAttribute('_release-compact-hover')
        self:RunAttribute('_clear-preview')
        self:SetAttribute("preview-showing",nil)
    ]])



    local trackHover=[[
        if newstate=="none" then self:RunAttribute('_clear-preview')
        else self:RunAttribute('_update-preview') end
    ]]
    modifierClick:SetAttribute("_onshow",[[
        self:SetAttribute("preview-showing",true)
        self:RunAttribute('_update-preview')
    ]])
    modifierClick:SetAttribute("_onstate-modpreview",trackHover)
    modifierClick:SetAttribute("_onhide",[[
        self:RunAttribute('_release-compact-hover')
        self:RunAttribute('_clear-preview')
        self:SetAttribute("preview-showing",nil)
    ]])
    modifierClick:SetAttribute("state-modpreview","none")
    local function hideCoveredTooltip(button)
        local modifier=button:GetAttribute("state-modpreview")
        local shown=button:IsShown()
        if not public(modifier) or modifier==nil or modifier=="none" or
            not public(shown) or not shown or not GameTooltip:IsShown() then return end
        local owner=GameTooltip:GetOwner()
        if not public(owner) then return end
        local over=frame.IsMouseOver and frame:IsMouseOver()
        if owner==frame or owner==button or owner==click or (public(over) and over) then
            GameTooltip:Hide()
        end
    end
    modifierClick:HookScript("OnAttributeChanged",function(button,name)
        if name=="state-modpreview" then hideCoveredTooltip(button) end
    end)
    modifierClick:HookScript("OnShow",hideCoveredTooltip)
    modifierClick:HookScript("OnEnter",hideCoveredTooltip)
    modifierClick.isFrameQueueButton=true
    modifierClick:SetScript("PreClick",function(button,mouse,down)
        if mouse=="MiddleButton" and middleUsesQueue(button) then F:PrepareBuffQueueClick(button,frame,mouse,down)
        else F:BeginFrameCombatCast(button,mouse,down) end
    end)
    modifierClick:SetScript("PostClick",function(button,mouse,down)F:EndFrameCombatCast(button,mouse,down)end)
    modifierClick:Hide()
    local hoverTracker=CreateFrame("Frame",nil,frame,
        "SecureHandlerEnterLeaveTemplate,SecureHandlerShowHideTemplate")
    hoverTracker:SetAllPoints(frame)
    hoverTracker:SetFrameLevel(frame:GetFrameLevel()+200)
    hoverTracker:EnableMouse(true)
    hoverTracker:SetMouseClickEnabled(false)
    hoverTracker:SetMouseMotionEnabled(true)
    hoverTracker:SetPropagateMouseMotion(true)
    hoverTracker:SetFrameRef("modifierClick",modifierClick)
    hoverTracker:SetAttribute("_onenter",[[
        local button=self:GetFrameRef("modifierClick")
        button:SetAttribute("hover-tracked",true)
        button:RunAttribute("_claim-compact-hover")
        button:RunAttribute("_update-preview")
    ]])
    hoverTracker:SetAttribute("_onleave",[[
        local button=self:GetFrameRef("modifierClick")
        if button:RunAttribute("_pointer-inside") then
            button:SetAttribute("hover-tracked",true)
            button:RunAttribute("_update-preview")
        else
            button:SetAttribute("hover-tracked",nil)
            button:RunAttribute("_release-compact-hover")
            button:RunAttribute("_clear-preview")
        end
    ]])
    hoverTracker:SetAttribute("_onshow",[[
        local button=self:GetFrameRef("modifierClick")
        if button:RunAttribute("_pointer-inside") then
            button:SetAttribute("hover-tracked",true)
            button:RunAttribute("_update-preview")
        end
    ]])
    hoverTracker:SetAttribute("_onhide",[[
        local button=self:GetFrameRef("modifierClick")
        button:SetAttribute("hover-tracked",nil)
        button:RunAttribute("_release-compact-hover")
        button:RunAttribute("_clear-preview")
    ]])
    hoverTracker:Hide()
    self.overlays[frame] = { indicators = indicators, iconMask=iconMask, queueButton=queueButton,bagCollapseButton=bagCollapseButton,
        previewHost=previewHost,combatModifierAnchor=combatModifierAnchor,
        modifierPreviews={},castHold=castHold,selfCastBadge=selfCastBadge,click = click, modifierClick = modifierClick,
        hoverTracker=hoverTracker,
        compact = compact, frameKind=kind or "party" }
    local function selectCombatTab(_,_,down)
        if not down then F:QueueCombatFrameTabSelection(frame,F.overlays[frame].frameKind) end
    end
    for _,button in ipairs({click,modifierClick,queueButton,bagCollapseButton}) do
        button:HookScript("PostClick",selectCombatTab)
    end
    frame:HookScript("OnMouseUp",function()
        F:QueueCombatFrameTabSelection(frame,F.overlays[frame].frameKind)
    end)
    castHold:HookScript("OnHide",function()


        if not InCombatLockdown() then
            modifierClick:SetAttribute("cast-hold-visible",nil)
            if not modifierClick:GetAttribute("active-preview") then iconMask:Show() end
        end
    end)
    if self:NeutralModifierPortrait(kind) then



        local backing=CreateFrame("Frame",nil,UIParent)
        backing:SetFrameStrata("MEDIUM")
        backing:EnableMouse(false)
        backing.texture=backing:CreateTexture(nil,"ARTWORK")
        backing.texture:SetAllPoints()
        backing.texture:SetColorTexture(.08,.08,.08,1)
        backing:Hide()
        local overlay=self.overlays[frame]
        overlay.modifierPortraitBacking=backing
        local refreshBacking=function() F:RefreshNeutralModifierPortrait(overlay) end
        previewHost:HookScript("OnShow",refreshBacking)
        previewHost:HookScript("OnHide",refreshBacking)
        castHold:HookScript("OnShow",refreshBacking)
        castHold:HookScript("OnHide",refreshBacking)
        frame:HookScript("OnShow",refreshBacking)
        frame:HookScript("OnHide",refreshBacking)
        self:LayoutNeutralModifierPortrait(overlay)
    end
    if kind=="party" then
        frame:HookScript("OnHide",function()



            if InCombatLockdown() then return end
            modifierClick:SetAttribute("active-preview",nil)
            modifierClick:SetAttribute("hover-tracked",nil)
            for _,slot in pairs(self.overlays[frame].modifierPreviews) do slot:Hide() end
            previewHost:Hide()
            iconMask:Show()
            castHold:Hide()
            if castHold.sourceSquare and castHold.sourceSquare.castHoldVisual==castHold then
                castHold.sourceSquare.castHoldVisual=nil
            end
            castHold.sourceSquare=nil
            castHold.fadeStart=nil
        end)
    end
    if selfCastBadge then
        local overlay=self.overlays[frame]
        local refreshBadge=function() F:RefreshSelfModifierLevelBadge(overlay) end
        previewHost:HookScript("OnShow",refreshBadge)
        previewHost:HookScript("OnHide",refreshBadge)
        castHold:HookScript("OnShow",refreshBadge)
        castHold:HookScript("OnHide",function()
            selfCastBadge:Hide()
            refreshBadge()
        end)
        self:LayoutSelfModifierCastBadge(overlay)
    end
    if self.TrackModifierOverlay then self:TrackModifierOverlay(self.overlays[frame]) end
end
function F:Discover()
    local function consider(frame, kind)
        if not frame or frame:IsForbidden() then return end
        local unit=frame.unit or frame:GetAttribute("unit")
        if public(unit) and not self:IsGroupPreviewFrame(kind,unit) then self:Attach(frame, kind) end
    end
    consider(PlayerFrame,"self")
    consider(TargetFrame,"target")
    consider(FocusFrame,"focus")
    if CompactPartyFrame and CompactPartyFrame.memberUnitFrames then
        for _, member in ipairs(CompactPartyFrame.memberUnitFrames) do consider(member, "raidParty") end
    end
    for i = 1, 4 do
        consider(_G["PartyMemberFrame" .. i],"party")
        if PartyFrame then consider(PartyFrame["MemberFrame" .. i],"party") end
    end
    for i = 1, 5 do consider(_G["CompactPartyFrameMember" .. i], "raidParty") end
    for i = 1, 40 do consider(_G["CompactRaidFrame" .. i], "raid") end
    for group = 1, 8 do
        local raidGroup = _G["CompactRaidGroup" .. group]
        if raidGroup and raidGroup.memberUnitFrames then
            for _, member in ipairs(raidGroup.memberUnitFrames) do consider(member, "raid") end
        end
        for member = 1, 5 do consider(_G["CompactRaidGroup" .. group .. "Member" .. member], "raid") end
    end
end
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
local duelCountdownPattern
if type(DUEL_COUNTDOWN)=="string" then
    local prefix,suffix=DUEL_COUNTDOWN:match("^(.-)%%[%d%$]*d(.*)$")
    if prefix then
        local function escape(text) return (text:gsub("(%W)","%%%1")) end
        duelCountdownPattern="^"..escape(prefix).."%d+"..escape(suffix).."$"
    end
end
events:SetScript("OnEvent", function(_, event, name, success, spellID)
    if event=="CHAT_MSG_SYSTEM" then
        if not F.db or not F.db.combatClicks or not duelCountdownPattern or not public(name) or type(name)~="string"
            or not name:match(duelCountdownPattern) then return end
        if F.duelActive then return end
        F.duelActive=true
    elseif event=="DUEL_INBOUNDS" then
        if F.duelActive or not F.db or not F.db.combatClicks then return end
        F.duelActive=true
    elseif event=="DUEL_FINISHED" or event=="PLAYER_ENTERING_WORLD" then
        F.duelActive=nil
    end
    if event=="UNIT_PET" and (not public(name) or name~="player") then return end
    if event=="UNIT_AURA" then
        F:InvalidateCombatBuffs(public(name) and name or nil)
    elseif event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_FOCUS_CHANGED" then
        F:InvalidateCombatBuffs(event=="PLAYER_TARGET_CHANGED" and "target" or "focus")
    elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD"
        or event=="GROUP_ROSTER_UPDATE" then
        F:InvalidateCombatBuffs()
    end
    local trackersChanged=false
    if event=="SKILL_LINES_CHANGED" or event=="MINIMAP_UPDATE_TRACKING" or (event=="PLAYER_REGEN_ENABLED" and F.trackersPending) then
        if InCombatLockdown() then
            F.trackersPending=true
            return
        end
        F.trackersPending=nil
        trackersChanged=F:IndexMinimapTrackers()
        if event=="SKILL_LINES_CHANGED" and not trackersChanged then return end
    end
    local perf=F.perfRecording and F:BeginPerfTransition(event)
    local cooldownEvent=event=="SPELL_UPDATE_COOLDOWN"or event=="SPELL_UPDATE_CHARGES"or event=="BAG_UPDATE_COOLDOWN"or event=="PET_BAR_UPDATE_COOLDOWN"or event=="UNIT_PET"or event=="PLAYER_REGEN_DISABLED"or event=="PLAYER_REGEN_ENABLED"
    if cooldownEvent then F.cooldownGeneration=(F.cooldownGeneration or 0)+1 end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then F:RecordSingleRecipientCast(name,spellID) end
    if event=="SPELLS_CHANGED" or event=="PLAYER_TALENT_UPDATE" or trackersChanged then
        F.spellCacheDirty=true;F.combatBookDirty=true
        if F.perfRecording then
            F:NotePerfCacheInvalidation("spellbook",event)
            F:NotePerfCacheInvalidation("combatBook",event)
        end
    end
    if event=="PET_BAR_UPDATE" or event=="UNIT_PET" then F.petBookDirty=event end
    if event=="UNIT_INVENTORY_CHANGED" and (not public(name) or name~="player") then return end
    if event=="GET_ITEM_INFO_RECEIVED" and F.itemRequests then F.itemRequests[name]=success and "loaded" or "failed" end
    if event == "ADDON_LOADED" then
        F:NoteAddonLoaded(name)
        if name ~= "BuffRag" then
            if F.db then F:CheckAddonConflicts() end
            return
        end
        local _, class = UnitClass("player")
        F.class = class
        BuffRagDB = F:UpgradeSettings(BuffRagDB or {})
        BuffRagDB.enabled = true
        BuffRagDB.healthstoneLimit = nil

        if BuffRagDB.selfSize == nil then BuffRagDB.selfSize = BuffRagDB.size end
        if BuffRagDB.selfOffset == nil then BuffRagDB.selfOffset = BuffRagDB.offset end
        F.db = BuffRagDB
        for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "UNIT_AURA", "UNIT_LEVEL",
            "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "UNIT_HEALTH", "UNIT_FLAGS", "UNIT_CONNECTION", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
            "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "PLAYER_EQUIPMENT_CHANGED",
            "CHAT_MSG_SYSTEM", "DUEL_INBOUNDS", "DUEL_FINISHED",
            "MINIMAP_UPDATE_TRACKING", "PLAYER_ROLES_ASSIGNED", "GET_ITEM_INFO_RECEIVED", "UNIT_INVENTORY_CHANGED", "WEAPON_ENCHANT_CHANGED", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_PET", "PET_BAR_UPDATE", "PET_BAR_UPDATE_COOLDOWN", "UNIT_SPELLCAST_SUCCEEDED", "SPELL_UPDATE_CHARGES", "BAG_UPDATE_COOLDOWN", "UPDATE_BINDINGS" }) do pcall(events.RegisterEvent,events,e) end
        C_Timer.NewTicker(0.2, function() F:UpdateRange() end)
        F:CreateOptions()
        F:CreateLauncher()
        F:Print("v" .. F.version .. " loaded. /brag for settings and frame-click modifiers.")
        F:StartVersionCheck()
        C_Timer.After(0,function() F:CheckAddonConflicts() end)
    end
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then
        F.spellCacheDirty=true;F.combatBookDirty=true
        F:CheckAddonConflicts()
        C_Timer.After(1,function() F:CheckAddonConflicts();if not InCombatLockdown() then F:RequestRefresh("Login follow-up") end end)
        C_Timer.After(3,function() F:CheckAddonConflicts() end)
    elseif event=="PLAYER_REGEN_ENABLED" then
        F:CheckAddonConflicts()
        if F.resumeOptionsAfterCombat or F.combatHiddenWindows then
            C_Timer.After(0,function() F:RestoreOptionsAfterCombat() end)
        end
    end
    if event == "PLAYER_REGEN_DISABLED" then
        F:HideOptionsForCombat()
        if F.testUI then F:SetTestUI(false) end
        F:DeferAddonConflictPrompt()
        F.awaitingOptionsDecision = false
        if F.savePrompt then F.savePrompt:Hide() end

        GameTooltip:Hide()
    end
    if InCombatLockdown() then
        if event=='UNIT_AURA' and public(name) and name then F:InvalidateDispelSnapshots(name)
        elseif event=='PLAYER_REGEN_DISABLED' or event=='PLAYER_TARGET_CHANGED' or event=='PLAYER_FOCUS_CHANGED' or event=='GROUP_ROSTER_UPDATE' then F:InvalidateDispelSnapshots() end
        if perf then F:EndPerfTransition(event,perf) end
        return
    end
    if perf then F:EndPerfTransition(event,perf) end
    if event=="UNIT_HEALTH" then
        if not F:RefreshUnitStateChanged(name,true) then return end
    elseif event=="SPELL_UPDATE_USABLE" then
        if not F:BuffSpellUsabilityChanged() then return end
    elseif event=="UNIT_FLAGS" or event=="UNIT_CONNECTION" then
        local changed=F:RefreshUnitStateChanged(name)
        if not changed and event=="UNIT_FLAGS" and public(name) and name=="player" then
            changed=F:RefreshUnitStateChanged("target") or F:RefreshUnitStateChanged("focus")
        end
        if not changed then return end
    end
    F:RequestRefresh(event)
end)
BINDING_HEADER_BUFFRAG = "Buff Rag"
_G["BINDING_NAME_CLICK BuffRagActivateButton:LeftButton"] = "Activate Buff Rag (Buffs order)"
