local _, F = ...

local layouts = F.frameIconLayouts
local function sizeKey(kind,mode)
    return mode=="combat" and F.combatFrameSizeKeys[kind] or layouts[kind][4]
end

local function sizeIsLinked(kind)
    return kind~="drTarget" and kind~="drFocus" and kind~="drNameplate"
        and F.db.linkIconSizes and (kind~="raid" or F.db.linkRaidIconSize)
end

local function setLinkedSizes(size)
    for kind,keys in pairs(layouts) do
        if sizeIsLinked(kind) then
            F.db[keys[4]]=size
            if F.combatFrameSizeKeys[kind] then F.db[F.combatFrameSizeKeys[kind]]=size end
        end
    end
end

function F:CreateFrameIconOptions(panel)
    local window=self:CreateFloatingOptions("BuffRagFrameIconOptions",492,385)
    window.scope,window.kind,window.partyStyle,window.mode="self","self","party","buffs"
    window.drScope="target"
    local title=CreateFrame("Frame",nil,window)
    title:SetPoint("TOPLEFT",1,-1)
    title:SetPoint("TOPRIGHT",-1,-1)
    title:SetWidth(490)
    title:SetHeight(32)
    title:EnableMouse(false)
    self:AddOptionsHeadingText(title,"Configure Frame Icons",10,-9)
    local close=CreateFrame("Button",nil,title,"UIPanelButtonTemplate,SecureActionButtonTemplate")
    close:SetSize(22,22)
    close:SetPoint("RIGHT",-5,0)
    close:SetText("X")
    close:RegisterForClicks("LeftButtonUp")
    close:SetAttribute("useOnKeyDown",false)
    close:SetAttribute("*type1","macro")
    close:SetAttribute("*macrotext1","/cleartarget\n/clearfocus")
    close:SetScript("PostClick",function() window:Hide() end)
    local modeTabs={}
    for index,choice in ipairs({{"Buff Mode","buffs"},{"Combat Mode","combat"},{"DR","dr"}}) do
        local tab=self:CreateOptionsTab(title,choice[1],choice[2]=="dr" and 40 or 86,21)
        tab:SetPoint("RIGHT",-32-(index<3 and 42+(2-index)*86 or 0),0)
        tab:SetScript("OnClick",function()
            if choice[2]=="combat" and not F.db.combatClicks then return end
            window.wrapPreviewKind=nil
            window.mode=choice[2]
            window:Sync()
            F:SetTestMode(window.mode)
        end)
        modeTabs[choice[2]]=tab
    end

    local tabs,partyTabs={},{}
    local frameTabs={{"Self","self"},{"Party","party"},{"Raid","raid"},{"Target","target"},{"Focus","focus"},{"Nameplates","nameplate"}}
    for index,choice in ipairs(frameTabs) do
        local tab=self:CreateOptionsTab(window,choice[1],90,22)
        tab:SetPoint("TOPLEFT",12+(index-1)*94,-40)
        tab:SetScript("OnClick",function()
            window.wrapPreviewKind=nil
            if window.mode=="dr" then window.drScope=choice[2]
            else window.scope=choice[2] end
            window:Sync()
            F:RefreshTestUI()
        end)
        tabs[choice[2]]=tab
    end
    local rule=window:CreateTexture(nil,"OVERLAY")
    rule:SetPoint("TOPLEFT",12,-62)
    rule:SetSize(466,1)
    rule:SetColorTexture(1,.82,0,.35)
    local function drDisplayOption(name,key,label,x)
        local checkbox=CreateFrame("CheckButton",name,window,"UICheckButtonTemplate")
        checkbox:SetSize(22,22)
        checkbox:SetPoint("TOPLEFT",x,-70)
        checkbox.text:SetText(label)
        checkbox:SetScript("OnClick",function()
            if InCombatLockdown() then return end
            F.db[key]=not not checkbox:GetChecked()
            window:Sync()
            F:Refresh()
        end)
        return checkbox
    end
    local targetTimer=drDisplayOption("BuffRagDRTargetFrame","drTargetFrame","Show DR on Target frame",12)
    local focusTimer=drDisplayOption("BuffRagDRFocusFrame","drFocusFrame","Show DR on Focus frame",12)
    local nameplates=drDisplayOption("BuffRagDRNameplates","drNameplates","Show DR above enemy nameplates",12)
    for index,choice in ipairs({{"Standard","party"},{"Raid Style","raidParty"}}) do
        local tab=self:CreateOptionsTab(window,choice[1],88,20)
        tab:SetPoint("TOPLEFT",106+(index-1)*90,-69)
        tab:SetScript("OnClick",function()
            window.wrapPreviewKind=nil
            window.partyStyle=choice[2]
            window:Sync()
            F:RefreshTestUI()
        end)
        partyTabs[choice[2]]=tab
    end

    local controls=CreateFrame("Frame",nil,window)
    controls:SetSize(466,340)
    controls:EnableMouse(false)
    local function change(index,value)
        if window.syncing or InCombatLockdown() then return end
        if index==8 or index==9 or index==10 then window.wrapPreviewKind=window.kind end
        local keys=layouts[window.kind]
        if index==4 then
            window.manualSizeModes=window.manualSizeModes or {}
            window.manualSizeModes[window.kind..":"..window.mode]=true
            if sizeIsLinked(window.kind) then setLinkedSizes(value)
            else F.db[sizeKey(window.kind,window.mode)]=value end
        else
            F.db[keys[index]]=value
        end
        F:NormalizeFrameIconOffsets(F.db,window.kind)
        window:Sync()
        F:Refresh()
    end
    local function dropdown(label,index,x,choices,y)
        y=y or 0
        local heading
        if label~="" then heading=F:AddOptionsText(controls,label,x,y,210) end
        local control=CreateFrame("DropdownButton",nil,controls,"WowStyle1DropdownTemplate")
        control:SetPoint("TOPLEFT",x,y-15)
        control:SetSize(211,24)
        control:SetupMenu(function(_,root)
            for _,choice in ipairs(choices) do
                local value=choice[2]
                root:CreateRadio(choice[1],function() return F.db[layouts[window.kind][index]]==value end,
                    function() change(index,value) end)
            end
        end)
        return function()
            for _,choice in ipairs(choices) do
                if F.db[layouts[window.kind][index]]==choice[2] then control:SetDefaultText(choice[1]); break end
            end
            if control.SignalUpdate then control:SignalUpdate() end
        end,control,heading
    end
    local syncAnchor,anchorMenu=dropdown("Anchor",1,0,{{"Left","left"},{"Right","right"},{"Top","top"},{"Bottom","bottom"},{"Center","center"}})
    local syncGrow,growMenu=dropdown("Grow direction",7,244,{{"Left","left"},{"Right","right"}})
    local syncWrapDirection,wrapDirectionMenu,wrapDirectionLabel=dropdown("Second row position",9,244,{{"Above","above"},{"Below","below"},{"Centered","center"}},-171)
    self:SetOptionsTooltip(wrapDirectionMenu,"Second row position",
        "Above and Below keep the first row in place. Centered shifts both rows around the anchor.")
    window.raidPreviewSize=10
    local raidSizeTabs={}
    for index,size in ipairs({10,25,40}) do
        local tab=self:CreateOptionsTab(window,tostring(size),54,20)
        tab:SetPoint("TOPLEFT",200+(index-1)*57,-69)
        tab:SetScript("OnClick",function()
            window.wrapPreviewKind=nil
            window.raidPreviewSize=size
            window:Sync()
            F:RefreshTestUI()
        end)
        raidSizeTabs[size]=tab
    end
    local function closeMenu(control)
        if control.IsMenuOpen and control:IsMenuOpen() then control:CloseMenu() end
    end
    local function closeMenus()
        closeMenu(anchorMenu)
        closeMenu(growMenu)
        closeMenu(wrapDirectionMenu)
    end
    local sliders={}
    local function slider(id,label,index,min,max,x,y,width)
        local name="BuffRagFrameIcon"..id
        local control=CreateFrame("Slider",name,controls,"OptionsSliderTemplate")
        control:SetPoint("TOPLEFT",x,y)
        control:SetWidth(width)
        control:SetMinMaxValues(min,max)
        control:SetValueStep(1)
        control:SetObeyStepOnDrag(true)
        _G[name.."Low"]:SetText(min)
        _G[name.."High"]:SetText(max)
        control:SetScript("OnValueChanged",function(_,value)
            change(index,math.floor(value+.5))
        end)
        sliders[index]=function()
            local keys=layouts[window.kind]
            local value=F.db[index==4 and sizeKey(window.kind,window.mode) or keys[index]]
            control:SetValue(value)
            _G[name.."Text"]:SetText(label..": "..(index==8 and value==0 and "No wrap" or value))
        end
        return control
    end
    local sizeSlider=slider("Size","Icon size",4,10,40,4,-74,207)
    local dragHint=self:AddOptionsText(controls,"",4,-115,450)
    local wrapHeading=self:AddOptionsHeadingText(controls,"Icon wrapping",4,-143)
    local wrap=slider("Wrap","Icons per row",8,0,15,4,-186,207)
    _G.BuffRagFrameIconWrapLow:SetText("Off")
    self:SetOptionsTooltip(wrap,"Icons per row","Choose how many icons fit in a row. Off keeps all icons on one row.")
    local collapseSecondRow=CreateFrame("CheckButton",nil,controls,"UICheckButtonTemplate")
    collapseSecondRow:SetSize(22,22)
    collapseSecondRow:SetPoint("TOPLEFT",4,-225)
    collapseSecondRow.text:SetText("Allow two rows")
    local grouping=self:AddOptionsText(controls,"",244,-231,210)
    collapseSecondRow:SetScript("OnClick",function()
        change(10,collapseSecondRow:GetChecked()==true)
    end)
    self:SetOptionsTooltip(collapseSecondRow,"Allow two rows",
        "Double the number of icons before grouping. Bag Items group first. If Collapse queued icons is on, queued buffs group next. Manual spell buttons stay visible.")
    local linked=CreateFrame("CheckButton",nil,controls,"UICheckButtonTemplate")
    linked:SetSize(22,22)
    linked:SetPoint("LEFT",sizeSlider,"RIGHT",33,0)
    linked.text:SetText("Link icon sizes")
    self:SetOptionsTooltip(linked,"Link icon sizes",
        "Use one size for Buff Mode and Combat Mode across linked frames. Link Raid separately on the Raid tab.")
    linked:SetScript("OnClick",function()
        if InCombatLockdown() then return end
        local checked=not not linked:GetChecked()
        if window.kind=="raid" then
            F.db.linkRaidIconSize=checked
            if checked then F.db.linkIconSizes=true end
        else
            F.db.linkIconSizes=checked
            if not checked then F.db.linkRaidIconSize=false end
        end
        if checked then setLinkedSizes(F.db[sizeKey(window.kind,window.mode)]) end
        window:Sync()
        F:Refresh()
    end)

    local status=self:AddOptionsText(controls,"",4,-225,450)
    local legend=self:AddOptionsText(window,"",12,-326,466)
    legend:ClearAllPoints()
    legend:SetPoint("BOTTOMLEFT",16,41)
    local defaults=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    defaults:SetSize(140,22)
    defaults:SetPoint("BOTTOMLEFT",12,9)
    defaults:SetText("Restore defaults")
    self:SetOptionsTooltip(defaults,"Restore default layouts",
        "Reset icon sizes and positions for every frame and mode. Your spells, items and keybinds stay the same.")
    defaults:SetScript("OnClick",function()
        window.raidPreviewSize=10
        window.manualSizeModes={}
        F:ResetFrameIconDefaults()
        window:Sync()
    end)
    local reset=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    reset:SetSize(140,22)
    reset:SetPoint("BOTTOM",0,9)
    reset:SetText("Revert changes")
    self:SetOptionsTooltip(reset,"Revert changes","Restore all icon layouts to how they looked when you opened this window.")
    reset:SetScript("OnClick",function()
        if InCombatLockdown() or not window.sessionOptions then return end
        window:SetScript("OnUpdate",nil)
        F:CopyFrameIconOptions(window.sessionOptions,F.db)
        window.raidPreviewSize=window.sessionRaidPreviewSize
        window.manualSizeModes={}
        window:Sync()
        F:Refresh()
    end)
    local save=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    save:SetSize(92,22)
    save:SetPoint("BOTTOMRIGHT",-12,9)
    save:SetText("Save")
    save:SetScript("OnClick",function() F:SaveFrameIconOptions() end)
    window.save=save

    function window:SelectPreviewFrame(kind)
        if InCombatLockdown() or not F.testUI or not self:IsShown() then return end
        if self.mode=="dr" then
            local scope=(kind=="drNameplate" or kind=="nameplate") and "nameplate"
                or (kind=="drFocus" or kind=="focus") and "focus"
                or (kind=="drTarget" or kind=="target") and "target"
            if not scope or self.drScope==scope then return end
            self.drScope=scope
        else
            local scope=(kind=="party" or kind=="raidParty") and "party" or kind
            if scope~="self" and scope~="party" and scope~="raid"
                and scope~="target" and scope~="focus" then return end
            if self.scope==scope and (scope~="party" or self.partyStyle==kind) then return end
            self.scope=scope
            if scope=="party" then self.partyStyle=kind end
        end
        self.wrapPreviewKind=nil
        self:Sync()
        F:RefreshTestUI()
    end

    function window:StartIconDrag(row)
        if InCombatLockdown() or not F.testUI then return end
        local kind=row.previewKind
        self:SelectPreviewFrame(kind)
        local keys=layouts[kind]
        local frame
        for owner,preview in pairs(F.previews) do
            if preview==row then frame=owner;break end
        end
        if not frame then return end
        local x,y=GetCursorPosition()
        local centerX,centerY=row:GetCenter()
        if not centerX or not centerY then return end
        local scale=row:GetEffectiveScale()
        centerX,centerY=centerX*scale,centerY*scale
        local changed=false
        self:SetScript("OnUpdate",function()
            if InCombatLockdown() or self.kind~=kind or not IsMouseButtonDown("LeftButton") then
                self:SetScript("OnUpdate",nil)
                if changed and not InCombatLockdown() then F:Refresh() end
                return
            end
            local cursorX,cursorY=GetCursorPosition()
            if math.abs(cursorX-x)+math.abs(cursorY-y)<3 then return end
            local oldAnchor,oldAlign,oldGrow=F.db[keys[1]],F.db[keys[2]],F.db[keys[7]]
            local oldX,oldY=F.db[keys[5]],F.db[keys[6]]
            local oldWrap=keys[9] and F.db[keys[9]]
            local canAutoSize=not sizeIsLinked(kind) and not (self.manualSizeModes and self.manualSizeModes[kind..":"..self.mode])
            F:PlaceDraggedIconRow(row,frame,kind,self.mode,centerX+cursorX-x,centerY+cursorY-y,canAutoSize)
            if F.db[keys[5]]==oldX and F.db[keys[6]]==oldY and F.db[keys[1]]==oldAnchor
                and F.db[keys[2]]==oldAlign and F.db[keys[7]]==oldGrow
                and (not keys[9] or F.db[keys[9]]==oldWrap) then return end
            changed=true
            for owner,preview in pairs(F.previews) do
                if preview~=row and preview.previewKind==kind and preview:IsShown() then
                    F:LayoutIndicators(preview,owner,false,preview.displayOrder or {},kind,self.mode)
                end
            end
            self:Sync()
        end)
    end

    function window:StartModifierDrag(handle)
        if InCombatLockdown() or not F.testUI or handle.previewKind~=self.kind
            or handle.previewMode~=self.mode or F:FixedPortraitModifier(handle.previewKind) then return end
        local frame=handle.ownerFrame
        local cursorX,cursorY=GetCursorPosition()
        local iconX,iconY=handle:GetCenter()
        local frameX,frameY=frame:GetCenter()
        if not iconX or not frameX then return end
        local iconScale,frameScale=handle:GetEffectiveScale(),frame:GetEffectiveScale()
        local kind,mode,modifier=handle.previewKind,handle.previewMode,handle.modifier
        local layout=F:ModifierPreviewLayout(kind)
        local grouped=layout~="separate"
        local origins={}
        if grouped then
            local size=handle:GetWidth()
            local centerX,centerY=F:DefaultModifierPreviewCenter(frame,kind,size)
            local step=layout=="row" and size+2 or 0
            for index,key in ipairs({"shift","ctrl","alt"}) do
                local x,y=F:ModifierIconPosition(kind,mode,key)
                origins[key]={x or centerX+(index-2)*step,y or centerY}
            end
        end
        local function moveModifier(key,x,y)
            F:SetModifierIconPosition(kind,mode,key,x,y)
            local savedX,savedY=F:ModifierIconPosition(kind,mode,key)
            for owner,preview in pairs(F.previews) do
                local icon=preview.previewKind==kind and preview.modifierHandles and preview.modifierHandles[key]
                if icon and preview:IsShown() and icon:IsShown() then
                    icon:ClearAllPoints()
                    icon:SetPoint("CENTER",owner,"CENTER",savedX,savedY)
                end
            end
        end
        local lastX,lastY
        local changed=false
        self:SetScript("OnUpdate",function()
            if InCombatLockdown() or self.kind~=kind or self.mode~=mode
                or not IsMouseButtonDown("LeftButton") then
                self:SetScript("OnUpdate",nil)
                if changed and not InCombatLockdown() then
                    F:UpdateSaveButton()
                    F:Refresh()
                end
                return
            end
            local x,y=GetCursorPosition()
            if math.abs(x-cursorX)+math.abs(y-cursorY)<3 and not changed then return end
            if x==lastX and y==lastY then return end
            lastX,lastY=x,y
            if grouped then
                local dx,dy=(x-cursorX)/frameScale,(y-cursorY)/frameScale
                for key,position in pairs(origins) do
                    moveModifier(key,position[1]+dx,position[2]+dy)
                end
            else
                local desiredX=iconX*iconScale+x-cursorX
                local desiredY=iconY*iconScale+y-cursorY
                local offsetX=(desiredX-frameX*frameScale)/frameScale
                local offsetY=(desiredY-frameY*frameScale)/frameScale
                moveModifier(modifier,offsetX,offsetY)
            end
            changed=true
        end)
    end

    function window:SyncModes()
        local enabled=F.db.combatClicks
        if not enabled and self.mode=="combat" then
            self.mode="buffs"
            if self:IsShown() and F.testMode=="combat" then F.testMode="buffs" end
        end
        if self.syncedMode~=self.mode then
            closeMenus()
            self.syncedMode=self.mode
        end
        for mode,tab in pairs(modeTabs) do
            tab:SetShown(enabled or mode~="combat")
            F:SelectOptionsTab(tab,self.mode==mode)
        end
        modeTabs.buffs:ClearAllPoints()
        modeTabs.buffs:SetPoint("RIGHT",-32-42-(enabled and 86 or 0),0)
    end

    function window:Sync()
        self.syncing=true
        self:SyncModes()
        local dr=self.mode=="dr"
        local kind=dr and F.drLayoutKinds[self.drScope] or (self.scope=="party" and self.partyStyle or self.scope)
        if kind~=self.kind then closeMenus() end
        self.kind=kind
        dragHint:SetText(dr and "Drag the DR icons to position them."
            or F:FixedPortraitModifier(kind)
                and "Drag rows to move them. Modifier icons stay on the portrait."
            or "Drag icons to move them. Hover a modifier icon to change its layout.")
        local showParty=not dr and self.scope=="party"
        local showRaid=not dr and self.scope=="raid"
        local showNameplates=kind=="drNameplate"
        local hasSubtabs=showParty or showRaid or dr
        controls:SetPoint("TOPLEFT",12,hasSubtabs and -103 or -78)
        controls:SetShown(not dr or (showNameplates and F.db.drNameplates)
            or (kind=="drTarget" and F.db.drTargetFrame)
            or (kind=="drFocus" and F.db.drFocusFrame))
        targetTimer:SetShown(kind=="drTarget" and dr)
        targetTimer:SetChecked(F.db.drTargetFrame)
        focusTimer:SetShown(kind=="drFocus" and dr)
        focusTimer:SetChecked(F.db.drFocusFrame)
        nameplates:SetShown(showNameplates and dr)
        nameplates:SetChecked(F.db.drNameplates)
        local buffs=self.mode=="buffs"
        self:SetHeight(dr and 340 or (hasSubtabs and (buffs and 465 or 410) or (buffs and 440 or 385)))
        controls:SetHeight(dr and 200 or (buffs and 300 or 245))
        status:ClearAllPoints();status:SetPoint("TOPLEFT",controls,"TOPLEFT",4,dr and -154 or (buffs and -266 or -220))
        for index,choice in ipairs(frameTabs) do
            local scope=choice[2]
            local tab=tabs[scope]
            local show=(not dr and scope~="nameplate") or (dr and F.drLayoutKinds[scope]~=nil)
            tab:SetShown(show)
            if show then
                tab:ClearAllPoints()
                tab:SetPoint("TOPLEFT",12+(index-(dr and 4 or 1))*94,-40)
                F:SelectOptionsTab(tab,(dr and self.drScope or self.scope)==scope)
            end
        end
        for kind,tab in pairs(partyTabs) do
            tab:SetShown(showParty)
            F:SelectOptionsTab(tab,self.partyStyle==kind)
        end
        linked:SetShown(not dr)
        wrapHeading:SetShown(not dr)
        wrap:SetShown(not dr)
        local wrapCount=not dr and F.db[layouts[self.kind][8]] or 0
        local twoRows=buffs and F.db[layouts[self.kind][10]]~=false
        collapseSecondRow:SetShown(buffs and wrapCount>0)
        collapseSecondRow:SetChecked(twoRows)
        local showDirection=wrapCount>0 and (not buffs or twoRows)
        wrapDirectionMenu:SetShown(showDirection)
        wrapDirectionLabel:SetShown(showDirection)
        grouping:SetShown(buffs)
        if buffs then
            local limit=F:BuffIconLimit(kind,wrapCount)
            local count=limit and (limit..(limit==1 and " icon" or " icons"))
            if not limit then grouping:SetText("One row with no icon limit")
            elseif F.db.collapseBuffQueue then grouping:SetText("Up to "..count.." before grouping")
            elseif F.db.collapseBagItems then grouping:SetText("Bag Items always grouped")
            else grouping:SetText("Bag Items group after "..count) end
        end
        legend:SetText("Preview      "..(dr and "|cff53e970Diminishing returns|r"
            or "|cff66b3ffBuff Mode|r" .. (F.db.combatClicks and "      |cffff9944Combat Mode|r" or "")))
        syncAnchor()
        syncGrow()
        if not dr then syncWrapDirection() end
        for size,tab in pairs(raidSizeTabs) do
            tab:SetShown(showRaid)
            F:SelectOptionsTab(tab,self.raidPreviewSize==size)
        end
        for index,sync in pairs(sliders) do if not dr or index~=8 then sync() end end
        _G.BuffRagFrameIconWrapLow:SetText("Off")
        linked:SetChecked(sizeIsLinked(self.kind))
        self.syncing=false
        self:UpdatePreviewStatus(F.frameIconPreviewKinds or {})
    end

    function window:UpdatePreviewStatus(kinds)
        local message=""
        if self.kind=="drNameplate" and F.nameplatePreviewFrame and F.nameplatePreviewFrame==F.sampleDRNameplate then
            message="Previewing on a sample nameplate."
        elseif not kinds[self.kind] then
            local scope=self.mode=="dr" and self.drScope or self.scope
            if scope=="party" or scope=="raid" then
                message="The Blizzard frame preview could not open. Use /brag debug preview for details."
            elseif scope=="target" then message="Select a target to preview its icons."
            elseif scope=="focus" then message="Set a focus to preview its icons."
            end
        end
        status:SetText(message)
    end
    window:HookScript("OnHide",function()
        closeMenus()
        F:HideModifierLayoutPopover()
        window.wrapPreviewKind=nil
        window:SetScript("OnUpdate",nil)
        if panel:IsShown() then F:SetOptionsCollapsed(false) end
        if F.testUI then F:SetTestMode(nil) end
    end)
    panel.iconOptions=window
    window.modeTabs,window.frameTabs,window.partyTabs=modeTabs,tabs,partyTabs
    window.raidSizeTabs=raidSizeTabs
    window.linked=linked
    window.nameplates=nameplates
    window.targetTimer=targetTimer
    window.focusTimer=focusTimer
    window.anchor=anchorMenu
    window.grow=growMenu
    window.wrap=wrap
    window.grouping=grouping
    window.collapseSecondRow=collapseSecondRow
    window.wrapHeading=wrapHeading
    window.wrapDirection=wrapDirectionMenu
    window.wrapDirectionLabel=wrapDirectionLabel
    window.close=close
    return window
end

function F:OpenFrameIconOptions()
    if InCombatLockdown() then return end
    local window=self.options.iconOptions or self:CreateFrameIconOptions(self.options)
    if not window:IsShown() then
        window.sessionOptions={}
        window.sessionRaidPreviewSize=window.raidPreviewSize
        self:CopyFrameIconOptions(self.db,window.sessionOptions)
    end
    self:PositionFloatingOptions(window,self.options,"RIGHT",14,0)
    window:Show()
    window:Sync()
    self:SetTestMode(window.mode)
end
