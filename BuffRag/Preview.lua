local _, F = ...
local topPoints = {left="TOPLEFT", center="TOP", right="TOPRIGHT"}
local bottomPoints = {left="BOTTOMLEFT", center="BOTTOM", right="BOTTOMRIGHT"}
local unitFrameTopInset=19
local function hasTopInset(kind)
    return kind=="self" or kind=="target" or kind=="focus"
        or kind=="drTarget" or kind=="drFocus"
end
function F:TintPreviewIcon(texture,combat,dr)
    if dr then texture:SetColorTexture(.15,.85,.24,.35)
    elseif combat then texture:SetColorTexture(1,.42,.06,.27)
    else texture:SetColorTexture(.15,.48,1,.27) end
end
F.frameIconLayouts = {
    self = {"selfPlacement","selfTopAlign","selfVertical","selfSize","selfOffset","selfIconVertical","selfGrow","selfWrap","selfWrapDirection","selfCollapseSecondRow"},
    party = {"placement","topAlign","vertical","size","offset","iconVertical","grow","wrap","wrapDirection","collapseSecondRow"},
    raidParty = {"raidPartyPlacement","raidPartyTopAlign","raidPartyVertical","raidPartySize","raidPartyOffset","raidPartyIconVertical","raidPartyGrow","raidPartyWrap","raidPartyWrapDirection","raidPartyCollapseSecondRow"},
    raid = {"raidPlacement","raidTopAlign","raidVertical","raidSize","raidOffset","raidIconVertical","raidGrow","raidWrap","raidWrapDirection","raidCollapseSecondRow"},
    target = {"targetPlacement","targetTopAlign","targetVertical","targetSize","targetOffset","targetIconVertical","targetGrow","targetWrap","targetWrapDirection","targetCollapseSecondRow"},
    focus = {"focusPlacement","focusTopAlign","focusVertical","focusSize","focusOffset","focusIconVertical","focusGrow","focusWrap","focusWrapDirection","focusCollapseSecondRow"},
    drTarget = {"drTargetPlacement","drTargetAlign","drTargetGap","drTargetSize","drTargetOffset","drTargetVertical","drTargetGrow"},
    drFocus = {"drFocusPlacement","drFocusAlign","drFocusGap","drFocusSize","drFocusOffset","drFocusVertical","drFocusGrow"},
    drNameplate = {"drNameplatePlacement","drNameplateAlign","drNameplateGap","drNameplateSize","drNameplateOffset","drNameplateVertical","drNameplateGrow"},
}
F.combatFrameSizeKeys={self="combatSelfSize",party="combatPartySize",raidParty="combatRaidPartySize",
    raid="combatRaidSize",target="combatTargetSize",focus="combatFocusSize"}
F.drLayoutKinds={target="drTarget",focus="drFocus",nameplate="drNameplate"}
function F:ModifierIconPosition(kind,mode,modifier)
    if self:FixedPortraitModifier(kind) then return end
    local positions=self.db and self.db.modifierIconPositions
    if type(positions)=="table" then



        for _,savedMode in ipairs({"buffs","combat"}) do
            local group=positions[savedMode]
            local frame=type(group)=="table" and group[kind]
            local position=type(frame)=="table" and frame[modifier]
            if type(position)=="table" and type(position.x)=="number" and type(position.y)=="number" then
                return position.x,position.y
            end
        end
    end
end

function F:SetModifierIconPosition(kind,mode,modifier,x,y)
    if self:FixedPortraitModifier(kind) then return end
    local positions=self.db.modifierIconPositions
    if type(positions)~="table" then positions={};self.db.modifierIconPositions=positions end
    x=math.max(-600,math.min(600,math.floor(x+.5)))
    y=math.max(-600,math.min(600,math.floor(y+.5)))
    for _,savedMode in ipairs({"buffs","combat"}) do
        if type(positions[savedMode])~="table" then positions[savedMode]={} end
        if type(positions[savedMode][kind])~="table" then positions[savedMode][kind]={} end
        positions[savedMode][kind][modifier]={x=x,y=y}
    end
end

function F:ModifierPreviewLayout(kind)
    if self:FixedPortraitModifier(kind) then return "stack" end
    local layouts=self.db and self.db.modifierPreviewLayouts
    local value=type(layouts)=="table" and layouts[kind]
    if value=="separate" or value=="row" or value=="stack" then return value end
    if kind=="raidParty" or kind=="raid" then



        local firstX,firstY,count
        count=0
        for _,modifier in ipairs({"shift","ctrl","alt"}) do
            local x,y=self:ModifierIconPosition(kind,nil,modifier)
            if x then
                count=count+1
                if firstX==nil then firstX,firstY=x,y
                elseif x~=firstX or y~=firstY then return "separate" end
            end
        end
        if count>0 and count<3 then return "separate" end
        return "stack"
    end
    return "separate"
end

function F:DefaultModifierPreviewCenter(frame,kind,size)
    if kind=="raidParty" or kind=="raid" then

        return 0,1+(size-frame:GetHeight())/2
    end
    local overlay=self.overlays and self.overlays[frame]
    local anchor=overlay and overlay.combatModifierAnchor
    local anchorX,anchorY
    if anchor then anchorX,anchorY=anchor:GetCenter() end
    local frameX,frameY=frame:GetCenter()
    local frameScale=frame:GetEffectiveScale()
    if anchorX and frameX and frameScale>0 then
        local anchorScale=anchor:GetEffectiveScale()
        return (anchorX*anchorScale-frameX*frameScale)/frameScale,
            (anchorY*anchorScale-frameY*frameScale)/frameScale
    end
    return 0,0
end

function F:SetModifierPreviewLayout(kind,layout,frame,row)
    if self:FixedPortraitModifier(kind) then return end
    if layout~="separate" and layout~="row" and layout~="stack" then return end
    local size=math.min(42,math.max(22,math.floor(math.min(frame:GetWidth(),frame:GetHeight())*.58+.5)))
    if kind=="raidParty" or kind=="raid" then size=math.max(12,math.floor(frame:GetHeight()*.62+.5)) end
    local cx,cy,count=0,0,0
    for _,modifier in ipairs({"shift","ctrl","alt"}) do
        local x,y=self:ModifierIconPosition(kind,nil,modifier)
        if x then cx,cy,count=cx+x,cy+y,count+1 end
    end
    if count>0 then cx,cy=cx/count,cy/count
    else cx,cy=self:DefaultModifierPreviewCenter(frame,kind,size) end
    local step=layout=="row" and size+2 or layout=="separate" and size+8 or 0
    for index,modifier in ipairs({"shift","ctrl","alt"}) do
        self:SetModifierIconPosition(kind,nil,modifier,cx+(index-2)*step,cy)
    end
    self.db.modifierPreviewLayouts=self.db.modifierPreviewLayouts or {}
    self.db.modifierPreviewLayouts[kind]=layout
end

function F:HideModifierLayoutPopover()
    if self.modifierLayoutPopover then self.modifierLayoutPopover:Hide() end
end

local function showIconLayoutTooltip(icon)
    if not icon.previewLayoutTitle or (IsMouseButtonDown and IsMouseButtonDown("LeftButton")) then return end

    if F.modifierLayoutPopover and F.modifierLayoutPopover:IsShown() then
        F:ScheduleModifierLayoutPopoverHide(icon)
        return
    end
    GameTooltip:SetOwner(icon,"ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("BOTTOMLEFT",icon,"TOPRIGHT",0,0)
    GameTooltip:SetText(icon.previewLayoutTitle,1,.82,0)
    GameTooltip:AddLine("Drag to move this row.",.9,.9,.9)
    GameTooltip:Show()
end

local function hideIconLayoutTooltip(icon)
    if GameTooltip:GetOwner()==icon then GameTooltip:Hide() end
end

function F:ScheduleModifierLayoutPopoverHide(nextIcon)
    local popover=self.modifierLayoutPopover
    if not popover or not popover:IsShown() then return end
    popover.hideSerial=(popover.hideSerial or 0)+1
    local serial=popover.hideSerial
    C_Timer.After(.12,function()
        if not popover:IsShown() or popover.hideSerial~=serial then return end
        local handle=popover.handle
        if not popover:IsMouseOver() and not (handle and handle:IsVisible() and handle:IsMouseOver()) then
            popover:Hide()
            if nextIcon and nextIcon:IsVisible() and nextIcon:IsMouseOver() then showIconLayoutTooltip(nextIcon) end
        end
    end)
end

function F:ShowModifierLayoutPopover(handle)
    if not handle or not handle:IsVisible() then return end
    if self:FixedPortraitModifier(handle.previewKind) then
        self:HideModifierLayoutPopover()
        return
    end
    local popover=self.modifierLayoutPopover
    if not popover then
        popover=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        popover:SetSize(256,88)
        popover:SetFrameStrata("TOOLTIP")
        popover:SetClampedToScreen(true)
        popover:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        popover:SetBackdropColor(.055,.055,.055,.98)
        popover:SetBackdropBorderColor(.65,.52,.2,1)
        popover:EnableMouse(true)
        popover.title=popover:CreateFontString(nil,"OVERLAY","GameFontNormal")
        popover.title:SetPoint("TOPLEFT",10,-8)
        popover.title:SetTextColor(1,.82,0)
        popover.title:SetText("Frame modifier icon layout")
        popover.info=popover:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        popover.info:SetPoint("TOPLEFT",10,-30)
        popover.buttons={}
        for index,choice in ipairs({"Separate","Row","Stack"}) do
            local value=choice:lower()
            local button=self:CreateOptionsTab(popover,choice,76,22)
            button:SetPoint("BOTTOMLEFT",9+(index-1)*79,9)
            button:SetScript("OnClick",function()
                local icon=popover.handle
                if not icon or InCombatLockdown() then return end
                local row=icon.ownerRow
                F:SetModifierPreviewLayout(icon.previewKind,value,icon.ownerFrame,row)
                F:Refresh()
                local options=F.options and F.options.iconOptions
                if options then options:Sync() end
                local current=row and row.modifierHandles and row.modifierHandles[icon.modifier]
                if current and current:IsVisible() then F:ShowModifierLayoutPopover(current) end
            end)
            popover.buttons[value]=button
        end
        popover:SetScript("OnEnter",function(self)
            self.hideSerial=(self.hideSerial or 0)+1
        end)
        popover:SetScript("OnLeave",function() F:ScheduleModifierLayoutPopoverHide() end)
        popover:SetScript("OnHide",function(self) self.handle=nil end)
        popover:Hide()
        self.modifierLayoutPopover=popover
    end
    GameTooltip:Hide()
    popover.hideSerial=(popover.hideSerial or 0)+1
    popover.handle=handle
    local layout=self:ModifierPreviewLayout(handle.previewKind)
    popover.info:SetText(layout=="separate" and "Drag this icon. Choose a layout:"
        or "Drag to move the group. Choose a layout:")
    for value,button in pairs(popover.buttons) do self:SelectOptionsTab(button,value==layout) end
    popover:ClearAllPoints()
    popover:SetPoint("BOTTOMLEFT",handle,"TOPRIGHT",0,0)
    popover:Show()
end

function F:ShowModifierPlacementPreview(row,frame,kind,mode,candidates)
    row.modifierHandles=row.modifierHandles or {}
    row:SetScript("OnUpdate",nil)
    local fixedPortrait=self:FixedPortraitModifier(kind)
    if (kind=="self" or kind=="target" or kind=="focus") and not row.selfBadgeHooked then
        local refreshBadge=function() F:RefreshSelfModifierLevelBadge(F.overlays[frame]) end
        row:HookScript("OnShow",refreshBadge)
        row:HookScript("OnHide",refreshBadge)
        row.selfBadgeHooked=true
    end
    local size=math.min(42,math.max(22,math.floor(math.min(frame:GetWidth(),frame:GetHeight())*.58+.5)))
    if kind=="raidParty" or kind=="raid" then
        size=math.max(12,math.floor(frame:GetHeight()*.62+.5))
    elseif fixedPortrait then
        local _,portraitSize=self:ModifierPortraitAnchor(frame,kind)
        size=portraitSize
    end
    local centerX,centerY=self:DefaultModifierPreviewCenter(frame,kind,size)
    local layout=self:ModifierPreviewLayout(kind)
    if layout~="stack" then row.modifierCycle=nil end
    local step=layout=="row" and size+2 or layout=="separate" and size+8 or 0
    local shown={}
    for index,modifier in ipairs({"shift","ctrl","alt"}) do
        local handle=row.modifierHandles[modifier]
        local candidate=candidates and candidates[modifier]
        if candidate and not handle then
            handle=CreateFrame("Frame",nil,row)
            handle:EnableMouse(not fixedPortrait)



            handle:SetFrameStrata("HIGH")
            handle.visual=handle
            if kind=="self" or kind=="target" or kind=="focus" then
                local refreshBadge=function() F:RefreshSelfModifierLevelBadge(F.overlays[frame]) end
                handle:HookScript("OnShow",refreshBadge)
                handle:HookScript("OnHide",refreshBadge)
            end
            handle.texture=handle:CreateTexture(nil,"ARTWORK")
            handle.texture:SetAllPoints()
            self:CreateIconOverlay(handle)
            handle.border=handle:CreateTexture(nil,"OVERLAY")
            handle.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
            handle.border:SetPoint("TOPLEFT",-4,4)
            handle.border:SetPoint("BOTTOMRIGHT",4,-4)
            handle.border:SetBlendMode("ADD")
            handle.border:SetVertexColor(1,.45,.1)
            handle.label=handle:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            handle.label:SetPoint("BOTTOM",handle,"TOP",0,2)
            handle.label:SetTextColor(1,.82,0)
            if not fixedPortrait then
                handle:SetScript("OnEnter",function(icon)
                    F:ShowModifierLayoutPopover(icon)
                end)
                handle:SetScript("OnLeave",function() F:ScheduleModifierLayoutPopoverHide() end)
                handle:SetScript("OnMouseDown",function(icon,button)
                    local options=F.options and F.options.iconOptions
                    if button=="LeftButton" and options and options:IsShown() then
                        F:HideModifierLayoutPopover()
                        options:StartModifierDrag(icon)
                    end
                end)
            end
            row.modifierHandles[modifier]=handle
        end
        if candidate then
            handle.ownerFrame,handle.ownerRow,handle.previewKind,handle.previewMode,handle.modifier=frame,row,kind,mode,modifier
            handle:SetFrameLevel(frame:GetFrameLevel()+(fixedPortrait and 220 or 67)+index)
            handle:SetSize(size,size)
            handle:SetAlpha(1)
            handle.label:SetText(modifier:upper())
            self:PaintIcon(handle,candidate.spellID,candidate.itemID,candidate.creation)
            local anchor,x,y
            if fixedPortrait then
                anchor,_,x,y=self:ModifierPortraitAnchor(frame,kind)
                handle.hasCustomPosition=false
                handle:SetScale(self:ModifierPortraitScale(anchor,row))
                self:RoundPortraitModifierIcon(handle,frame,kind)
            else
                anchor=frame
                handle:SetScale(1)
                x,y=self:ModifierIconPosition(kind,mode,modifier)
                handle.hasCustomPosition=x~=nil
            end
            handle:ClearAllPoints()
            handle:SetPoint("CENTER",anchor,"CENTER",x or centerX+(index-2)*step,y or centerY)
            handle:Show()
            shown[#shown+1]=handle
        elseif handle then
            if self.modifierLayoutPopover and self.modifierLayoutPopover.handle==handle then
                self:HideModifierLayoutPopover()
            end
            handle:Hide()
        end
    end
    if layout=="stack" and #shown>1 then return shown end
end


local function cycleModifierStacks(stacks)
    local row=stacks[1][1].ownerRow
    local count=#stacks[1]
    local elapsed=row.modifierCycle or 0
    local lastFirst,lastFade
    local function update(_,dt)
        elapsed=elapsed+dt
        row.modifierCycle=elapsed
        local phase=(elapsed/2.2)%count
        local first=math.floor(phase)+1
        local fade=math.max(0,math.min(1,(phase-math.floor(phase)-.62)/.38))
        if first==lastFirst and fade==lastFade then return end
        lastFirst,lastFade=first,fade
        local nextIndex=first%count+1
        for _,stack in ipairs(stacks) do
            for index,handle in ipairs(stack) do
                handle:SetAlpha(index==first and 1-fade or index==nextIndex and fade or 0)
            end
        end
    end
    update(row,0)
    row:SetScript("OnUpdate",update)
end
function F:FrameIconOffsetBounds(anchor,gap,kind)
    local minX=(anchor=="left" or anchor=="right") and 0 or -400
    local minY=anchor=="top" and -gap-(hasTopInset(kind) and unitFrameTopInset or 0) or -200
    local maxY=anchor=="bottom" and gap or 200
    return minX,200,minY,maxY
end
function F:NormalizeFrameIconOffsets(settings,kind)
    local keys=self.frameIconLayouts[kind]
    settings[keys[3]]=math.max(0,math.min(80,tonumber(settings[keys[3]]) or self.defaults[keys[3]]))
    local minX,maxX,minY,maxY=self:FrameIconOffsetBounds(settings[keys[1]],settings[keys[3]],kind)
    settings[keys[5]]=math.max(minX,math.min(maxX,tonumber(settings[keys[5]]) or self.defaults[keys[5]]))
    settings[keys[6]]=math.max(minY,math.min(maxY,tonumber(settings[keys[6]]) or self.defaults[keys[6]]))
    if keys[8] then settings[keys[8]]=math.max(0,math.min(15,math.floor(tonumber(settings[keys[8]]) or self.defaults[keys[8]]))) end
    if keys[9] and settings[keys[9]]~="above" and settings[keys[9]]~="below" and settings[keys[9]]~="center" then settings[keys[9]]=self.defaults[keys[9]] end
end


function F:FrameIconSnap(frame,x,y,groupWidth,groupHeight,previousGrow)
    local left,top=frame:GetLeft(),frame:GetTop()
    if not left or not top then return end
    local scale=frame:GetEffectiveScale()
    local width,height=frame:GetWidth()*scale,frame:GetHeight()*scale
    left,top=left*scale,top*scale
    local cx,cy=left+width/2,top-height/2
    local dx=(x-cx)/math.max(width/2,1)
    local dy=(y-cy)/math.max(height/2,1)
    local outsideX=math.abs(x-cx)-(width+(groupWidth or 0))/2
    local outsideY=math.abs(y-cy)-(height+(groupHeight or 0))/2


    if (frame==PlayerFrame or frame==TargetFrame or frame==FocusFrame) and y>cy then
        outsideY=outsideY+unitFrameTopInset*scale
    end
    local placement
    if outsideX<=0 and outsideY<=0 then placement="center"
    elseif outsideX/math.max(width,1)>=outsideY/math.max(height,1) then placement=dx<0 and "left" or "right"
    else placement=dy>0 and "top" or "bottom" end
    local align=dx<-.33 and "left" or dx>.33 and "right" or "center"



    local flipDistance=math.max(19,(width-(groupWidth or 0))/2)
    local grow
    if placement=="left" or placement=="right" then grow=placement
    elseif previousGrow and math.abs(x-cx)<=flipDistance then grow=previousGrow
    else grow=x>cx and "left" or "right" end
    local wrapDirection=placement=="top" and "above" or placement=="bottom" and "below"
        or dy>.4 and "above" or dy<-.4 and "below" or "center"
    return placement,align,grow,wrapDirection,left,top,width,height
end



function F:PlaceDraggedIconRow(row,frame,kind,mode,x,y,allowAutoSize)
    local rowScale=row:GetEffectiveScale()
    local keys=self.frameIconLayouts[kind]
    local db=self.db
    local placement,align,grow,wrapDirection,left,top,width,height=self:FrameIconSnap(frame,x,y,
        row:GetWidth()*rowScale,row:GetHeight()*rowScale,db[keys[7]])
    if not placement then return false end
    local oldPlacement=db[keys[1]]
    db[keys[1]],db[keys[2]],db[keys[7]]=placement,align,grow
    if keys[9] then db[keys[9]]=wrapDirection end
    local iconSizeKey=mode=="combat" and self.combatFrameSizeKeys[kind] or keys[4]
    if allowAutoSize and placement=="center" and oldPlacement~="center" and keys[8]
        and db[iconSizeKey]==self.defaults[iconSizeKey] then
        local count=#(row.displayOrder or {})
        local columns=db[keys[8]]>0 and math.min(count,db[keys[8]]) or count
        if columns>0 then
            local fit=math.floor((width/frame:GetEffectiveScale()-(columns-1)*db.spacing)/columns)
            if fit<db[iconSizeKey] then db[iconSizeKey]=math.max(10,fit) end
        end
    end
    db[keys[5]],db[keys[6]]=0,0
    self:LayoutIndicators(row,frame,false,row.displayOrder or {},kind,mode)
    local config=self:FrameLayout(frame,kind,mode)
    local rowWidth,rowHeight=row:GetWidth(),row:GetHeight()
    local cx,cy=left+width/2,top-height/2
    local extra=(rowHeight-config.size)/2
    local above=config.wrapDirection=="above" or not config.wrapDirection and placement=="top"
    local correction=config.wrapDirection=="center" and 0 or (above and extra or -extra)
    local baseX,baseY
    if placement=="left" then
        baseX=left-rowWidth*rowScale/2
        baseY=cy+correction*rowScale
    elseif placement=="right" then
        baseX=left+width+rowWidth*rowScale/2
        baseY=cy+correction*rowScale
    elseif placement=="center" then
        baseX=cx+(grow=="left" and (config.size-rowWidth)/2 or (rowWidth-config.size)/2)*rowScale
        baseY=cy+correction*rowScale
    else
        local anchorX=(align=="left" and left) or (align=="right" and left+width) or cx
        baseX=anchorX+(grow=="left" and (config.size-rowWidth)/2 or (rowWidth-config.size)/2)*rowScale
        baseY=(placement=="top" and top+(config.gap-extra+correction+rowHeight/2)*rowScale)
            or top-height+(-config.gap+extra+correction-rowHeight/2)*rowScale
    end
    local offset=(x-baseX)/rowScale
    if placement=="left" then offset=-offset end
    db[keys[5]]=math.floor(offset+.5)
    db[keys[6]]=math.floor((y-baseY)/rowScale+.5)
    self:NormalizeFrameIconOffsets(db,kind)
    self:PositionIconRow(row,frame,self:FrameLayout(frame,kind,mode))
    return oldPlacement~=placement
end
function F:FrameLayout(frame,kind,mode)
    if kind~="target" and kind~="focus" and frame==PlayerFrame then kind="self" end
    kind=kind==true and "raidParty" or kind
    local keys=self.frameIconLayouts[kind] or self.frameIconLayouts.party
    local db=self.db
    local sizeKey=mode=="combat" and self.combatFrameSizeKeys[kind] or nil
    return {placement=db[keys[1]],align=db[keys[2]],gap=db[keys[3]],size=db[sizeKey or keys[4]],offset=db[keys[5]],shift=db[keys[6]],grow=db[keys[7]],wrap=keys[8] and db[keys[8]],wrapDirection=keys[9] and db[keys[9]]}
end
local function iconPage(row,pager,index)
    local page=CreateFrame("Frame",nil,pager,row.isPreviewRow and nil or "SecureHandlerBaseTemplate")
    page:SetAllPoints(pager)
    local switch=CreateFrame("Button",nil,page,row.isPreviewRow and nil or "SecureHandlerClickTemplate")
    switch:RegisterForClicks("LeftButtonUp")
    switch.texture=switch:CreateTexture(nil,"BACKGROUND")
    switch.texture:SetAllPoints()
    switch.texture:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    local shade=switch:CreateTexture(nil,"ARTWORK")
    shade:SetAllPoints()
    shade:SetColorTexture(0,0,0,.6)
    switch.text=switch:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    switch.text:SetPoint("CENTER")
    switch.text:SetTextColor(1,.82,0)
    switch:SetScript("OnEnter",function(button)
        GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
        GameTooltip:SetText("More frame icons",1,.82,0)
        GameTooltip:AddLine("Click to view the other configured icons for this frame.",.9,.9,.9,true)
        GameTooltip:Show()
    end)
    switch:SetScript("OnLeave",function()GameTooltip:Hide()end)
    switch:Hide()
    page.switch=switch
    pager.pages[index]=page
    if not row.isPreviewRow then pager:SetFrameRef("page"..index,page) end
    return page
end
local function iconPager(row)
    local pager=row.iconPager
    if pager then return pager end
    pager=CreateFrame("Frame",nil,row,row.isPreviewRow and nil or "SecureHandlerStateTemplate")
    pager:SetAllPoints(row)
    pager.pages={}
    if not row.isPreviewRow then
        pager:SetAttribute("_onstate-combat",[[
            local count=self:GetAttribute("page-count") or 0
            for i=1,count do
                local page=self:GetFrameRef("page"..i)
                if page then
                    if i==1 then page:Show() else page:Hide() end
                end
            end
        ]])
        RegisterStateDriver(pager,"combat","[combat] combat; safe")
    end
    row.iconPager=pager
    return pager
end
function F:BuffIconLimit(kind,wrap)
    if type(wrap)~="number" or wrap<1 then return end
    local keys=self.frameIconLayouts[kind]
    return keys and self.db[keys[10]]==false and wrap or 2*wrap
end
function F:CollapseQueueIcons(buttons,limit,marker)
    if not limit or limit<1 or #buttons<=limit then return buttons,{},0 end
    local manual=0
    for _,button in ipairs(buttons) do
        if not button[marker] then manual=manual+1 end
    end
    if manual>=limit then return buttons,{},0 end
    local queuedSlots=limit-1-manual
    local kept,hidden={},{}
    for _,button in ipairs(buttons) do
        if not button[marker] then
            kept[#kept+1]=button
        elseif queuedSlots>0 then
            kept[#kept+1]=button
            queuedSlots=queuedSlots-1
        else
            hidden[#hidden+1]=button
        end
    end
    return kept,hidden,#hidden
end
function F:LayoutIndicators(row, frame, isSelf, buttons, kind, mode)
    local config=self:FrameLayout(frame,kind,mode)
    local size=config.size
    for index,button in ipairs(buttons) do button.layoutIndex=index end
    local combat=buttons[1] and buttons[1].combatOnly and not buttons[1].outOfCombat
    if combat then
        table.sort(buttons,function(a,b)return a.combatPosition<b.combatPosition end)
    elseif isSelf then
        table.sort(buttons,function(a,b)
            local aQueue=a.isQueueButton==true and a.isBagCollapseButton~=true
            local bQueue=b.isQueueButton==true and b.isBagCollapseButton~=true
            if aQueue~=bQueue then return bQueue==true end
            if a.outOfCombat~=b.outOfCombat then return a.outOfCombat==true end
            if a.outOfCombat then return a.layoutIndex<b.layoutIndex end
            local first=F:SelfActionScore(a.buffKey,{itemIndex=a.itemIndex})
            local second=F:SelfActionScore(b.buffKey,{itemIndex=b.itemIndex})
            return first<second or (first==second and a.layoutIndex<b.layoutIndex)
        end)
    end
    local count=#buttons
    local wrapped=config.wrap and config.wrap>0
    local columns=wrapped and math.min(count,config.wrap) or count
    local overflow=wrapped and count>2*config.wrap
    local pageCapacity=overflow and 2*config.wrap-1 or count
    local pageCount=overflow and math.ceil(count/pageCapacity) or 1
    local rows=overflow and 2 or columns>0 and math.ceil(count/columns) or 1
    local height=rows*size+(rows-1)*self.db.spacing
    local above=config.wrapDirection=="above" or not config.wrapDirection and config.placement=="top"
    local firstY=above and -(height-size)/2 or (height-size)/2
    local rowDirection=above and 1 or -1
    local edge=config.grow=="left" and "RIGHT" or "LEFT"
    local direction=edge=="RIGHT" and -1 or 1
    local pager=row.iconPager
    if overflow then pager=iconPager(row) end
    if pager then
        while #pager.pages<pageCount do iconPage(row,pager,#pager.pages+1) end
        if not row.isPreviewRow then pager:SetAttribute("page-count",#pager.pages) end
        local active=row.isPreviewRow and pager.mode==mode and pager.lastCount==count
            and math.min(pager.activePage or 1,pageCount) or 1
        pager.activePage,pager.mode,pager.lastCount=active,mode,count
        for index,page in ipairs(pager.pages) do
            if index==active then page:Show() else page:Hide() end
            local switch=page.switch
            if overflow and index<=pageCount then
                local visible=math.min(pageCapacity,count-(index-1)*pageCapacity)
                switch.text:SetText("+"..(count-visible))
                switch.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",
                    math.max(9,math.min(16,math.floor(size*.5))),"THICKOUTLINE")
                switch:SetSize(size,size)


                switch:SetFrameLevel(buttons[1] and buttons[1]:GetFrameLevel() or row:GetFrameLevel())
                switch:ClearAllPoints()
                local slot=visible
                local column=slot%columns
                local line=math.floor(slot/columns)
                switch:SetPoint(edge,row,edge,direction*column*(size+self.db.spacing),
                    firstY+rowDirection*line*(size+self.db.spacing))
                local nextPage=pager.pages[index%pageCount+1]
                if row.isPreviewRow then
                    switch:SetScript("OnClick",function()
                        page:Hide();nextPage:Show();pager.activePage=index%pageCount+1
                    end)
                    switch:Show()
                else
                    switch:SetFrameRef("current",page)
                    switch:SetFrameRef("next",nextPage)
                    switch:SetAttribute("_onclick",[[
                        local current=self:GetFrameRef("current")
                        local nextPage=self:GetFrameRef("next")
                        if current and nextPage then current:Hide();nextPage:Show() end
                    ]])
                    local visibility=buttons[1] and buttons[1].paletteVisibility
                        or (mode=="combat" and "[combat] show; hide" or "[combat] hide; show")
                    if switch.overflowDriver~=visibility then
                        switch:Show()
                        RegisterStateDriver(switch,"visibility",visibility)
                        switch.overflowDriver=visibility
                    end
                end
            elseif row.isPreviewRow then switch:Hide()
            elseif switch.overflowDriver~="hide" then
                RegisterStateDriver(switch,"visibility","hide")
                switch.overflowDriver="hide"
            end
        end
        row.overflowButton=overflow and pager.pages[1].switch or nil
    end
    for index,button in ipairs(buttons) do
        local pageIndex=overflow and math.floor((index-1)/pageCapacity)+1 or 1
        if pager and button:GetParent()~=pager.pages[pageIndex] then
            button:SetParent(pager.pages[pageIndex])
        end
        button:ClearAllPoints()
        button:SetSize(size,size)
        if button.text and (button.rankBadge or button.isQueueButton) then
            button.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",math.max(8,math.min(16,math.floor(size*.5))),"THICKOUTLINE")
        end
        if button.creationMark and button.creationMark:IsShown() then
            button.creationMark:SetScale(size/20)
        end
        local slot=overflow and (index-1)%pageCapacity or index-1
        local column=slot%columns
        local line=math.floor(slot/columns)
        button:SetPoint(edge,row,edge,direction*column*(size+self.db.spacing),firstY+rowDirection*line*(size+self.db.spacing))
    end
    row.displayOrder=buttons
    row:SetSize(math.max(1,columns*size+math.max(0,columns-1)*self.db.spacing),height)
    self:PositionIconRow(row,frame,config)
end
function F:PositionIconRow(row,frame,config)
    row:ClearAllPoints()
    local placement,offset,verticalShift=config.placement,config.offset,config.shift
    local extra=(row:GetHeight()-config.size)/2
    local above=config.wrapDirection=="above" or not config.wrapDirection and placement=="top"
    local correction=config.wrapDirection=="center" and 0 or (above and extra or -extra)
    if placement=="top" then
        local growsLeft=config.grow=="left"
        row:SetPoint(growsLeft and "BOTTOMRIGHT" or "BOTTOMLEFT",frame,
            topPoints[config.align] or topPoints.right,
            offset+(growsLeft and config.size/2 or -config.size/2),
            config.gap+verticalShift-extra+correction)
    elseif placement=="bottom" then
        local growsLeft=config.grow=="left"
        row:SetPoint(growsLeft and "TOPRIGHT" or "TOPLEFT",frame,
            bottomPoints[config.align] or bottomPoints.right,
            offset+(growsLeft and config.size/2 or -config.size/2),
            verticalShift-config.gap+extra+correction)
    elseif placement=="center" then
        local growsLeft=config.grow=="left"
        local edge=growsLeft and "RIGHT" or "LEFT"
        row:SetPoint(edge,frame,"CENTER",offset+(growsLeft and config.size/2 or -config.size/2),verticalShift+correction)
    elseif placement=="left" then
        row:SetPoint("RIGHT",frame,"LEFT",-offset,verticalShift+correction)
    else
        row:SetPoint("LEFT",frame,"RIGHT",offset,verticalShift+correction)
    end
end
local nameplatePreviewEvents=CreateFrame("Frame")
local watchingNameplates
local temporaryResourceDisplay
local resourceDisplayPoints

local function positionPreviewNameplate(frame)
    local offset=UIParent:GetHeight()*UIParent:GetEffectiveScale()/frame:GetEffectiveScale()/4
    frame:ClearAllPoints()
    frame:SetPoint("CENTER",UIParent,"TOP",0,-offset)
end

local function visiblePreviewFrame(frame,excluded)
    return not (issecretvalue and issecretvalue(frame)) and frame and frame~=excluded
        and not frame:IsForbidden() and frame:IsVisible()
end

local function previewResourceDisplay(excluded)
    local frame=PersonalResourceDisplayFrame
    if not frame or frame==excluded or frame:IsForbidden() then return end
    if not frame:IsVisible() and not frame.isInEditMode and frame.SetIsInEditMode and not InCombatLockdown() then
        temporaryResourceDisplay=frame
        pcall(frame.SetIsInEditMode,frame,true)
        if frame:IsVisible() and not (frame.IsProtected and frame:IsProtected()) then
            resourceDisplayPoints={}
            for index=1,frame:GetNumPoints() do
                resourceDisplayPoints[index]={frame:GetPoint(index)}
            end
            positionPreviewNameplate(frame)
        end
    end
    if frame:IsVisible() then return frame,"player" end
end

local function previewSampleNameplate(api)
    local frame=F.sampleDRNameplate
    if not frame then
        frame=CreateFrame("Frame",nil,UIParent)
        frame:SetFrameStrata("MEDIUM")
        frame:SetFrameLevel(1)
        local bar=frame:CreateTexture(nil,"BACKGROUND")
        bar:SetAllPoints()
        bar:SetColorTexture(.45,.12,.12,.95)
        local label=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        label:SetPoint("CENTER")
        label:SetText("Sample nameplate")
        F.sampleDRNameplate=frame
    end
    local width,height
    if api and api.GetNamePlateSize then width,height=api.GetNamePlateSize() end
    if (issecretvalue and issecretvalue(width)) or type(width)~="number" or width<=0 then width=110 end
    if (issecretvalue and issecretvalue(height)) or type(height)~="number" or height<=0 then height=16 end
    frame:SetSize(width,height)
    positionPreviewNameplate(frame)
    frame:Show()
    return frame,"player"
end

local function visibleNameplatePreview(excluded)
    local api=C_NamePlate
    if api and api.GetNamePlateForUnit then
        local plate=api.GetNamePlateForUnit("player")
        if visiblePreviewFrame(plate,excluded) then
            local unit=plate.GetUnit and plate:GetUnit()
            if issecretvalue and issecretvalue(unit) then unit=nil end
            return plate,unit or "player"
        end
    end
    local focusPlate,focusUnit
    if api and api.GetNamePlates then
        local plates=api.GetNamePlates()
        if not (issecretvalue and issecretvalue(plates)) and type(plates)=="table" then
            for _,plate in ipairs(plates) do
                if visiblePreviewFrame(plate,excluded) and plate.GetUnit then
                    local unit=plate:GetUnit()
                    if not (issecretvalue and issecretvalue(unit)) and type(unit)=="string" then
                        local target,focus=UnitIsUnit(unit,"target"),UnitIsUnit(unit,"focus")
                        if not (issecretvalue and issecretvalue(target)) and target then return plate,unit end
                        if not (issecretvalue and issecretvalue(focus)) and focus then focusPlate,focusUnit=plate,unit end
                    end
                end
            end
        end
    end
    if focusPlate then return focusPlate,focusUnit end
    local resource,unit=previewResourceDisplay(excluded)
    if resource then return resource,unit end
    return previewSampleNameplate(api)
end

local function watchNameplatePreview(enabled)
    enabled=enabled==true
    if enabled==watchingNameplates then return end
    watchingNameplates=enabled
    if enabled then
        nameplatePreviewEvents:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        nameplatePreviewEvents:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    else
        nameplatePreviewEvents:UnregisterAllEvents()
        if F.sampleDRNameplate then F.sampleDRNameplate:Hide() end
        if temporaryResourceDisplay then
            if resourceDisplayPoints then
                temporaryResourceDisplay:ClearAllPoints()
                for _,point in ipairs(resourceDisplayPoints) do
                    temporaryResourceDisplay:SetPoint(point[1],point[2],point[3],point[4],point[5])
                end
            end
            local edit=EditModeManagerFrame
            if not (edit and edit.IsEditModeActive and edit:IsEditModeActive()) then
                temporaryResourceDisplay:SetIsInEditMode(false)
            end
            temporaryResourceDisplay,resourceDisplayPoints=nil,nil
        end
    end
end
nameplatePreviewEvents:SetScript("OnEvent",function(_,event,unit)
    if event=="NAME_PLATE_UNIT_ADDED" then F:RefreshTestUI();return end
    if issecretvalue and issecretvalue(unit) then return end
    local frame=F.nameplatePreviewFrame
    if frame and frame~=F.sampleDRNameplate and F.nameplatePreviewUnit==unit then
        F:RefreshTestUI(frame)
    end
end)

function F:SetTestMode(mode)
    if mode~="buffs" and mode~="combat" and mode~="dr" then mode=nil end
    if mode and InCombatLockdown()then return end
    self.testMode=mode;self.testUI=mode~=nil
    if not self.testUI then
        self:HideModifierLayoutPopover()
        watchNameplatePreview(false)
        self.nameplatePreviewFrame,self.nameplatePreviewUnit=nil,nil
        for _,preview in pairs(self.previews or {})do
            preview:SetScript("OnUpdate",nil);preview.modifierCycle=nil;preview:Hide()
        end
        if self.groupPreviewHost and not InCombatLockdown() then self.groupPreviewHost:Hide() end
    end
    if not InCombatLockdown() then self:Refresh() else self:RefreshDR() end
end
function F:SetTestUI(enabled)
    self:SetTestMode(enabled and "buffs"or nil)
end
function F:PreviewBuffEnabled(entry,scope)
    if entry.kind=="items" then return true end
    local targets=self.db.targetScopes[entry.key]
    return not entry.passive and not entry.buffStockOnly and targets and targets[scope] and (not entry.selfOnly or scope=="self")
end
function F:IsGroupPreviewFrame(kind,unit)
    local edit=EditModeManagerFrame
    if not edit or not edit.IsEditModeActive or not edit:IsEditModeActive() then return false end
    if kind=="raid" then
        return edit.AreRaidFramesForcedShown and edit:AreRaidFramesForcedShown()
            and (not unit or not unit:match("^raid%d+$") or not UnitExists(unit))
    end
    if kind=="party" or kind=="raidParty" then
        return edit.ArePartyFramesForcedShown and edit:ArePartyFramesForcedShown()
            and (not unit or not UnitExists(unit) or (unit=="player" and not IsInGroup()))
    end
    return false
end
local previewNames={party="BuffRagStandardPartyPreview",raidParty="BuffRagRaidStylePartyPreview",raid="BuffRagRaidPreview"}

local function fillPreviewBar(bar)
    if not bar then return end

    bar:SetMouseMotionEnabled(false)
    bar:SetMinMaxValues(0,1)
    bar:SetValue(1)
    bar:Show()
end

local function compactDimension(method,groupType,fallback)
    local manager=EditModeManagerFrame
    if not manager or not manager[method] or not groupType then return fallback end
    local ok,value=pcall(manager[method],manager,groupType,fallback)
    if ok and type(value)=="number" and value>0 then return value end
    return fallback
end

local function configureGroupMember(host,kind,name)
    local standard=kind=="party"
    local template=standard and "PartyMemberFrameTemplate" or "CompactUnitFrameTemplate"
    local member=CreateFrame("Button",name,host,template)



    if standard then member.unit="player" end
    member:UnregisterAllEvents()
    member:SetScript("OnUpdate",nil)
    member:SetScript("OnShow",nil)
    member:SetScript("OnHide",nil)


    member:SetScript("OnEnter",nil)
    member:SetScript("OnLeave",nil)
    member.UpdateTooltip=nil
    member:EnableMouse(false)
    member:SetFrameStrata("MEDIUM")
    local name=UnitName("player")
    if standard then
        if member.Name then member.Name:SetText(name) end
        if member.Portrait then SetPortraitTexture(member.Portrait,"player") end
        if member.Texture then member.Texture:Show() end
        if member.HealthBarContainer then fillPreviewBar(member.HealthBarContainer.HealthBar) end
        fillPreviewBar(member.ManaBar)
    else
        local types=CompactRaidGroupTypeEnum
        member.groupType=types and (kind=="raidParty" and types.Party or types.Raid)
        member:SetSize(compactDimension("GetRaidFrameWidth",member.groupType,72),
            compactDimension("GetRaidFrameHeight",member.groupType,36))
        local bar=member.healthBar
        if bar then
            bar:ClearAllPoints()
            bar:SetPoint("TOPLEFT",1,-1)
            bar:SetPoint("BOTTOMRIGHT",-1,1)
            bar:SetStatusBarColor(.12,.56,.22)
            fillPreviewBar(bar)
        end
        if member.name then
            member.name:ClearAllPoints()
            member.name:SetPoint("CENTER")
            member.name:SetText(name)
        end
        if member.powerBar then member.powerBar:Hide() end
        if member.selectionHighlight then member.selectionHighlight:Hide() end
        if member.aggroHighlight then member.aggroHighlight:Hide() end
    end
    return member
end

function F:ShowGroupIconPreview(kind,count)
    local host=self.groupPreviewHost
    if not kind then
        if host then host:Hide() end
        return
    end
    if not host then
        host=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
        host:SetAllPoints(UIParent)
        host:EnableMouse(false)
        host:SetAttribute("_onstate-combat",[[if newstate=="combat" then self:Hide() end]])
        RegisterStateDriver(host,"combat","[combat] combat; safe")
        host.members={}
        host:Hide()
        self.groupPreviewHost=host
    end

    local native=kind=="raid" and CompactRaidFrameContainer or PartyFrame
    local scale=native and native:GetEffectiveScale()
    local left,top
    if native then left,top=native:GetLeft(),native:GetTop() end
    scale=scale or host:GetEffectiveScale()
    if not left or not top then
        left,top=80,UIParent:GetHeight()*.70
        scale=host:GetEffectiveScale()
    end

    for key,members in pairs(host.members) do
        for index,member in ipairs(members) do
            if member and (key~=kind or index>count) then member:Hide() end
        end
    end
    local members=host.members[kind] or {}
    host.members[kind]=members
    local visible={}
    for index=1,count do
        if members[index]==nil then
            local name=previewNames[kind]..index
            local ok,member=pcall(configureGroupMember,host,kind,name)
            members[index]=ok and member or false
            if not members[index] then
                self.groupPreviewError=not ok and tostring(member) or "Template creation returned no frame"
                local incomplete=_G[name]
                if incomplete then incomplete:UnregisterAllEvents(); incomplete:Hide() end
            end
        end
        local member=members[index]
        if member then
            member:SetScale(scale/host:GetEffectiveScale())
            if member.PetFrame then member.PetFrame:Hide() end
            local row=(index-1)%5
            local column=math.floor((index-1)/5)
            local verticalGap=kind=="party" and 10 or 2
            member:ClearAllPoints()
            member:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",
                left+column*(member:GetWidth()+8),top-row*(member:GetHeight()+verticalGap))
            member:Show()
            visible[#visible+1]=member
        end
    end
    host:SetShown(#visible>0)
    return visible
end

local previewFrameClickHooks=setmetatable({},{__mode="k"})

local function hookPreviewFrameClick(frame,kind)
    if InCombatLockdown() then return end
    local hooks=previewFrameClickHooks[frame]
    if not hooks then
        hooks={}
        previewFrameClickHooks[frame]=hooks
    end
    hooks.kind=kind
    local function selectFrame()
        if not F.testUI then return end
        local selectedKind=hooks.kind


        C_Timer.After(0,function()
            local window=F.options and F.options.iconOptions
            if window then window:SelectPreviewFrame(selectedKind) end
            F:QueueCombatFrameTabSelection(frame,selectedKind)
        end)
    end
    if not hooks.frame then
        frame:HookScript("OnMouseUp",function(_,button)
            if button=="LeftButton" then selectFrame() end
        end)
        hooks.frame=true
    end
    local overlay=F.overlays and F.overlays[frame]
    if overlay then
        for _,button in ipairs({overlay.click,overlay.modifierClick}) do
            if button and not hooks[button] then
                button:HookScript("PostClick",function(_,mouse,down)
                    if mouse=="LeftButton" and not down then selectFrame() end
                end)
                hooks[button]=true
            end
        end
    end
end

function F:RefreshTestUI(excludedNameplate)
    if not self.testUI then return end
    self.previews = self.previews or {}
    local retainedPopover=self.modifierLayoutPopover
    local retainedHandle=retainedPopover and retainedPopover:IsShown() and retainedPopover.handle
    for _, preview in pairs(self.previews) do preview:SetScript("OnUpdate",nil);preview:Hide() end
    local window=self.options.iconOptions
    local canDrag=window and window:IsShown() and not InCombatLockdown()
    local combatRows={}
    local drPreview=F.testMode=="dr"
    local selected=window and window:IsShown() and window.kind
    local modifierStacks={}
    local function draw(frame,kind,unit,isSample)
        local isSelf=kind=="self" or (not isSample and kind~="target" and kind~="focus" and F:IsSelf(unit))
        local scope=(kind=="raidParty" and "party") or (isSelf and "self") or kind
        local row=self.previews[frame]
        if not row then
            row=CreateFrame("Frame",nil,UIParent); row:SetFrameStrata("MEDIUM"); row:SetFrameLevel(1); row:EnableMouse(false)
            row.squares={}; self.previews[frame]=row
        end


        local scale=self:ModifierPortraitScale(frame,UIParent)
        if row:GetScale()~=scale then row:SetScale(scale) end
        row.isPreviewRow=true
        if not drPreview then




            local strata=(kind=="target" or kind=="focus") and "HIGH" or frame:GetFrameStrata()
            local level=frame:GetFrameLevel()+205
            if row:GetFrameStrata()~=strata then row:SetFrameStrata(strata) end
            if row:GetFrameLevel()~=level then row:SetFrameLevel(level) end
        end
        local layoutKind=drPreview and F.drLayoutKinds[kind] or kind
        row.previewKind=layoutKind
        if canDrag then hookPreviewFrameClick(frame,layoutKind) end
        row:Show()
        if row.modifierHandles then
            for _,handle in pairs(row.modifierHandles) do handle:Hide() end
        end
        local context=(kind=="target" or kind=="focus") and kind or scope
        local displayed={}
        local modifierCandidates={}
        local allocated=0
        local queueTotal,queueArtwork=0,nil
        local function icon(key,itemID,itemIndex,creation,spellID,weaponSlot,candidate,queuePreview)
            allocated=allocated+1
            local index=allocated
            local square=row.squares[index]
            if not square then
                square=CreateFrame("Frame",nil,row);square:EnableMouse(false)
                square:SetScript("OnEnter",showIconLayoutTooltip)
                square:SetScript("OnLeave",hideIconLayoutTooltip)
                square:SetScript("OnHide",hideIconLayoutTooltip)
                square:SetScript("OnMouseDown",function(icon,button)
                    local options=F.options.iconOptions
                    if button=="LeftButton" and options and options:IsShown() then
                        hideIconLayoutTooltip(icon)
                        options:StartIconDrag(row)
                    end
                end)
                square.texture=square:CreateTexture(nil,"BACKGROUND");square.texture:SetAllPoints()
                square.previewTint=square:CreateTexture(nil,"ARTWORK");square.previewTint:SetAllPoints()
                square.visual=square;F:CreateIconOverlay(square);F:CreateItemSlash(square);F:CreateCombatCooldown(square);row.squares[index]=square
            end
            square:EnableMouse(not not canDrag)
            local entry=F.spells[key]or F.abilityFamilies[key]
            local _,id
            if entry then _,id=F:LearnedSpell(entry.ids)end
            square.isQueueButton=queuePreview==true
            square.isBagCollapseButton=false
            square.queuedPreview=false
            square.buffKey,square.customItem,square.itemIndex=key,itemID,itemIndex
            square.buffUnit=unit;square.buffSpellID=spellID or id or(entry and entry.ids[1])
            square.poison=entry and entry.kind=="poison"and weaponSlot~=nil
            square.weaponSlot=weaponSlot;F:UpdatePoisonHandLabel(square)
            square.isCreation=creation==true;square.missingSlash:Hide()
            square.combatOnly=candidate~=nil
            square.outOfCombat=candidate and candidate.outOfCombat==true or false
            square.combatPosition=candidate and candidate.combatPosition
            square.combatModifier=candidate and candidate.combatModifier
            square.rankBadge=candidate and candidate.rankBadge
            square.pet=candidate and candidate.pet;square.petSlot=candidate and candidate.petSlot;square.petBank=candidate and candidate.petBank
            square.castFeedbackSource={spellID=spellID,itemID=itemID};square.castFeedbackIDs=nil;square.cooldownGeneration=nil
            F:PaintIcon(square,square.buffSpellID,itemID,creation)
            square.text:SetText(queuePreview and ""
                or (square.rankBadge and ("R"..square.rankBadge)) or "")
            local combatPreview=F.testMode=="combat" or square.outOfCombat
            square.previewLayoutTitle=not drPreview and (combatPreview and "Combat mode icon layout" or "Buff mode icon layout")
            F:TintPreviewIcon(square.previewTint,combatPreview,drPreview)
            square:Show();displayed[#displayed+1]=square
        end
        local function buffIcon(key,itemID,itemIndex,creation,spellID,weaponSlot,queued)
            if queued then
                queueTotal=queueTotal+1
                if not queueArtwork then
                    queueArtwork={key=key,itemID=itemID,itemIndex=itemIndex,creation=creation,
                        spellID=spellID,weaponSlot=weaponSlot}
                end
            end
            icon(key,itemID,itemIndex,creation,spellID,weaponSlot)
            displayed[#displayed].queuedPreview=not not queued
        end
        local choice=F.options.combatProfiles and F.options.combatProfiles[kind]or 'friendly'
        local hasProfiles=kind=="target" or kind=="focus"
        local profile=hasProfiles and (choice=="friendly" and kind.."Friendly" or kind) or nil
        local function drawCombatProfile(selectedProfile)
            local candidates=F:BuildCombatCandidates(unit,kind,true,selectedProfile,combatRows)
            if F.testMode=="buffs" then
                candidates=F:FrameOutOfCombatCandidates(unit,kind,candidates,nil,selectedProfile)
            end
            for _,candidate in ipairs(candidates) do
                if candidate.combatModifier and not modifierCandidates[candidate.combatModifier] then
                    modifierCandidates[candidate.combatModifier]=candidate
                end
                if not candidate.combatModifier and (not candidate.allowDead or candidate.combatRes) then
                    icon(candidate.key,candidate.itemID,candidate.itemIndex,candidate.creation,candidate.spellID,candidate.weaponSlot,candidate)
                end
            end
            return #candidates
        end
        if drPreview then
            local spells=F.drPreviewSpells[F.class] or {}
            for index=1,3 do icon(nil,nil,nil,false,spells[index]) end
        elseif F.testMode=="combat" or F.db.combatClicks then
            local configured=drawCombatProfile(profile)
            if hasProfiles and configured==0 then
                drawCombatProfile(profile==kind and kind.."Friendly" or kind)
            end
        end
        local collapsePreviewQueue=false
        if F.testMode=="buffs" then
            for _,key in ipairs(F.db.priority)do
                local entry=F.spells[key]
                local keep=context~="target"and context~="focus"and isSelf and F:KeepsEntry(entry)
                if F:BuffRowEnabled(key)and(F:PreviewBuffEnabled(entry,scope)or keep)then
                    if entry.kind=="items"then
                        local itemProfile=(scope=="target" or scope=="focus") and scope.."Friendly" or scope
                        for index,item in ipairs(F.db.items)do
                            local category=item.enabled and item.buffVisible and item[scope] and F:ItemCategory(item)
                            if category and F:ItemTargetAllowed(category,unit,itemProfile)
                                and not (category.fishing and F:CustomItemData(item.id,unit,category).hidden) then
                                buffIcon(key,item.id,index,nil,nil,nil,category.fishing~='line' and
                                    (item.queue or (F.db.bypassEnabled and item.prioritySelected)))
                            end
                        end
                    elseif F:BuffAvailable(entry)then
                        if keep and not F:PreviewBuffEnabled(entry,scope)then
                            if entry.buffStockOnly then
                                local candidate=F:CandidateForEntry(entry,unit,context)
                                if candidate then
                                    local queued=(candidate.queue and F.db.standardQueue[key]~=false)
                                        or (F.db.bypassEnabled and F.db.priorityBuffs[key] and not entry.manual)
                                    buffIcon(key,nil,nil,true,candidate.spellID,nil,queued)
                                end
                            else
                                local candidate=F:CreatedItemCandidate(entry,true,true)
                                if candidate then
                                    local queued=(candidate.queue and F.db.standardQueue[key]~=false)
                                        or (F.db.bypassEnabled and F.db.priorityBuffs[key] and not entry.manual)
                                    buffIcon(key,nil,nil,true,candidate.spellID,nil,queued)
                                end
                            end
                        else
                            local candidate=F:BuffCandidate(entry,unit,true)
                            if candidate then
                                local queued=(candidate.queue and F.db.standardQueue[key]~=false)
                                    or (F.db.bypassEnabled and F.db.priorityBuffs[key] and not entry.manual)
                                buffIcon(key,candidate.itemID,nil,candidate.creation,candidate.spellID,candidate.weaponSlot,queued)
                            elseif entry.kind~="poison"and entry.kind~="soul"then icon(key)end
                        end
                    end
                end
            end
            local wrap=F:FrameLayout(frame,layoutKind,F.testMode).wrap
            local iconLimit=F:BuffIconLimit(layoutKind,wrap)
            if F.db.collapseBagItems or (iconLimit and #displayed>iconLimit) then
                local first,count
                for index,square in ipairs(displayed) do
                    if square.buffKey=="items" then
                        first=first or index
                        count=(count or 0)+1
                    end
                end
                if count and count>1 then
                    for index=#displayed,1,-1 do
                        if displayed[index].buffKey=="items" then table.remove(displayed,index) end
                    end
                    icon("items",nil,nil,nil,nil,nil,nil,true)
                    local collapsed=table.remove(displayed)
                    collapsed.isBagCollapseButton=true
                    collapsed.texture:SetTexture(F.itemsIcon)
                    collapsed.text:SetText(tostring(count))
                    table.insert(displayed,first,collapsed)
                end
            end
            local hiddenQueue=0
            if F.db.collapseBuffQueue and wrap and wrap>0 and queueTotal>0 and queueArtwork then
                local kept,hidden
                kept,hidden,hiddenQueue=F:CollapseQueueIcons(displayed,F:BuffIconLimit(layoutKind,wrap),"queuedPreview")
                displayed=kept
            end
            collapsePreviewQueue=hiddenQueue>0
            if collapsePreviewQueue then
                icon(queueArtwork.key,queueArtwork.itemID,queueArtwork.itemIndex,queueArtwork.creation,
                    queueArtwork.spellID,queueArtwork.weaponSlot,nil,true)
                displayed[#displayed].text:SetText(tostring(hiddenQueue))
            end
        end
        row.sampleOnly=#displayed==0
        if row.sampleOnly then
            for index=1,3 do icon(nil) end
        end
        if not drPreview and not collapsePreviewQueue and window and window.wrapPreviewKind==layoutKind then
            local previewCount=F.testMode=="buffs" and F:BuffIconLimit(layoutKind,
                F:FrameLayout(frame,layoutKind,F.testMode).wrap) or 12
            for index=#displayed+1,math.min(previewCount or 12,12) do icon(nil) end
        end
        row.previewMode=F.testMode
        local visible={}
        for _,square in ipairs(displayed) do visible[square]=true end
        for _,square in ipairs(row.squares) do if not visible[square] then square:Hide() end end
        F:LayoutIndicators(row,frame,isSelf,displayed,layoutKind,F.testMode)
        if not drPreview and (kind=="target" or kind=="focus") then



            for _,square in ipairs(displayed) do
                square:SetFrameStrata("HIGH")
                square:SetFrameLevel(row:GetFrameLevel()+1)
            end
        end

        if canDrag and not drPreview and selected==layoutKind then
            local stack=self:ShowModifierPlacementPreview(row,frame,layoutKind,F.testMode,modifierCandidates)
            if stack then
                local stacks=modifierStacks[#stack] or {}
                stacks[#stacks+1]=stack
                modifierStacks[#stack]=stacks
            end
        end
        for _,square in ipairs(displayed)do
            if square.customItem then F:UpdateCustomItemVisual(square)end
            local alpha=not row.sampleOnly and F.testMode=="combat" and F.db.combatOpacity/100 or 1
            local range
            if not drPreview and not isSample and not row.sampleOnly then
                if square.pet then
                    if C_SpellBook and C_SpellBook.IsSpellBookItemInRange and F:PetSpellSlotMatches(square)then
                        local ok,value=pcall(C_SpellBook.IsSpellBookItemInRange,square.petSlot,square.petBank,unit)
                        if ok and not(issecretvalue and issecretvalue(value))then range=value end
                    end
                else range=F:RangeStatus(unit,square.buffSpellID,square.customItem)end
            end
            square:SetAlpha(range==false and alpha*.5 or alpha)
            if drPreview then square.cooldown:Clear() else F:UpdateCombatCooldown(square,true) end
        end

    end
    local drawn,kinds = {},{}
    if window and window:IsShown() then window:SyncModes() end
    local previewNameplate=drPreview and selected and self.db.drNameplates
    watchNameplatePreview(previewNameplate)
    self.nameplatePreviewFrame,self.nameplatePreviewUnit=nil,nil
    if previewNameplate then
        if self.sampleDRNameplate then self.sampleDRNameplate:Hide() end
        self.nameplatePreviewFrame,self.nameplatePreviewUnit=visibleNameplatePreview(excludedNameplate)
        if self.nameplatePreviewFrame then
            draw(self.nameplatePreviewFrame,"nameplate",self.nameplatePreviewUnit,true)
            kinds.drNameplate=true
        end
    end
    local selectedGroup=selected=="party" or selected=="raidParty" or selected=="raid"
    local function visit(frame,kind)
        if drPreview and (not F.drLayoutKinds[kind]
            or (kind=="target" and not self.db.drTargetFrame)
            or (kind=="focus" and not self.db.drFocusFrame)) then return end
        if not frame or frame:IsForbidden() or not frame:IsVisible() or drawn[frame] then return end
        local unit = (kind=="target" or kind=="focus") and kind
            or (kind=="self" and "player") or frame.unit or frame:GetAttribute("unit")
        if unit and issecretvalue and issecretvalue(unit) then return end
        local sample = self:IsGroupPreviewFrame(kind,unit)
        if sample and selected and kind~=selected then return end
        if not sample and (not unit or not UnitExists(unit)) then return end
        drawn[frame] = true
        kinds[kind] = true
        if drPreview then kinds[F.drLayoutKinds[kind]]=true end
        unit = sample and (kind=="raid" and "raid1" or "party1") or unit
        draw(frame,kind,unit,sample)
    end
    local party = PartyFrame
    for index=1,4 do
        local member = party and party.GetPartyMemberFrame and party:GetPartyMemberFrame(index)
        visit(member or (party and party["MemberFrame"..index]) or _G["PartyMemberFrame"..index],"party")
    end
    if CompactPartyFrame then
        for _,member in ipairs(CompactPartyFrame.memberUnitFrames or {}) do visit(member,"raidParty") end
    end
    if CompactRaidFrameContainer and CompactRaidFrameContainer.ApplyToFrames then
        local container=CompactRaidFrameContainer
        container:ApplyToFrames("normal",function(frame)
            local parent=frame:GetParent()
            while parent and parent~=container do parent=parent:GetParent() end
            if parent==container then visit(frame,"raid") end
        end)
    end
    for frame,overlay in pairs(self.overlays) do visit(frame,overlay.frameKind) end
    local sampleKind=selectedGroup and not kinds[selected] and selected or nil
    local count=sampleKind=="raid" and window.raidPreviewSize or (sampleKind=="party" and 4 or 5)
    local samples=self:ShowGroupIconPreview(sampleKind,count)
    if samples and #samples>0 then
        kinds[sampleKind]=true
        for _,sample in ipairs(samples) do
            draw(sample,sampleKind,sampleKind=="raid" and "raid1" or "party1",true)
        end
    end
    for _,stacks in pairs(modifierStacks) do cycleModifierStacks(stacks) end
    self.frameIconPreviewKinds=kinds
    if self.options.iconOptions then self.options.iconOptions:UpdatePreviewStatus(kinds) end
    if retainedHandle and retainedHandle:IsVisible() and retainedHandle.previewMode==self.testMode then
        self:ShowModifierLayoutPopover(retainedHandle)
    else self:HideModifierLayoutPopover() end
end
