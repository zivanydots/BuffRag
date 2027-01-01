local _,F=...

function F:SetCombatModeEnabled(enabled)
    if InCombatLockdown() then return end
    self.db.combatClicks=enabled==true
    self:Refresh()
    self:CheckSavedSelfCastConflict(self.db.combatClicks)
end

function F:CreateGlobalSettings(panel)
    local window=self:CreateFloatingOptions("BuffRagGlobalSettings",492,464)
    self:AddOptionsHeadingText(window,"Global Settings",12,-11)
    local close=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    close:SetPoint("TOPRIGHT",-8,-7);close:SetSize(22,22);close:SetText("X")
    close:SetScript("OnClick",function() window:Hide() end)
    local defaults=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    defaults:SetPoint("BOTTOMLEFT",12,9);defaults:SetSize(92,22);defaults:SetText("Defaults")
    defaults:SetScript("OnClick",function()
        F:ResetDisplayedDefaults(false,true)
        window:SetScale(panel:GetScale())
    end)
    local footer=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    footer:SetPoint("BOTTOMRIGHT",-12,9);footer:SetSize(92,22);footer:SetText("Save")
    footer:SetScript("OnClick",function() F:SaveOptions() end)
    window.save,window.defaults=footer,defaults

    local tabs,pages={},{}
    local function selectPage(index)
        if panel.CancelBindingCapture then panel:CancelBindingCapture() end
        window.selectedPage=index
        for i,page in ipairs(pages) do
            page:SetShown(i==index)
            F:SelectOptionsTab(tabs[i],i==index)
        end
    end
    function window:SelectPage(index) selectPage(index) end
    for index,label in ipairs({"Buff Mode","Combat Mode","DR","General"}) do
        local tab=self:CreateOptionsTab(window,label,114,22)
        tab:SetPoint("TOPLEFT",12+(index-1)*118,-39)
        tab:SetScript("OnClick",function() selectPage(index) end)
        tabs[index]=tab
        local page=CreateFrame("Frame",nil,window)
        page:SetPoint("TOPLEFT",12,-75);page:SetSize(468,325)
        pages[index]=page
    end
    self:AddOptionsDivider(window,12,-61,464)
    local buffs,combat,dr,general=pages[1],pages[2],pages[3],pages[4]
    local syncers={}
    local function text(page,value,x,y,width)
        return F:AddOptionsText(page,value,x,y,width or 440)
    end
    local function check(page,name,key,label,description,y,available,x,descriptionWidth)
        x=x or 0
        local button=CreateFrame("CheckButton",name,page,"UICheckButtonTemplate")
        button:SetPoint("TOPLEFT",x,y);button.text:SetText(label)
        local labelText=text(page,description,x+30,y-24,descriptionWidth or 420)
        syncers[#syncers+1]=function()
            local enabled=not available or available()
            button:SetChecked(F.db[key]);button:SetEnabled(enabled);labelText:SetAlpha(enabled and 1 or .5)
        end
        button:SetScript("OnClick",function()
            if InCombatLockdown() or (available and not available()) then return end
            if key=="combatClicks" then F:SetCombatModeEnabled(not not button:GetChecked());return end
            F.db[key]=not not button:GetChecked()
            if key=="drEnabled" or key=="drEstimates" then
                window:Sync();F:RefreshDR();F:UpdateSaveButton()
            else
                F:Refresh()
            end
        end)
        return button
    end
    local function slider(page,title,key,min,max,x,y,available)
        local name="BuffRagSlider_"..key
        local control=CreateFrame("Slider",name,page,"OptionsSliderTemplate")
        control:SetPoint("TOPLEFT",x,y);control:SetWidth(420)
        control:SetMinMaxValues(min,max);control:SetValueStep(1);control:SetObeyStepOnDrag(true)
        _G[name.."Low"]:SetText(min);_G[name.."High"]:SetText(max)
        syncers[#syncers+1]=function()
            local enabled=not available or available()
            control:SetEnabled(enabled);control:SetAlpha(enabled and 1 or .5)
            control:SetValue(F.db[key]);_G[name.."Text"]:SetText(title.." ("..F.db[key].."%)")
        end
        control:SetScript("OnValueChanged",function(_,value)
            if window.syncing or InCombatLockdown() or (available and not available()) then return end
            value=math.floor(value+.5)
            if key=="windowZoom" then F:ApplyWindowZoom(value);window:SetScale(panel:GetScale())
            else F.db[key]=value end
            if key=="drOpacity" then
                _G[name.."Text"]:SetText(title.." ("..value.."%)")
                F:RefreshDR();F:UpdateSaveButton()
            else F:Refresh() end
        end)
    end

    text(buffs,"Middle-click a friendly unit frame to apply its next queued buff or item. With collapse enabled, a queue icon appears when icons exceed the frame's visible limit.",0,0,450)
    panel.bypassCheckbox=check(buffs,"BuffRagBypassEnabled","bypassEnabled","Enable Bypass Q",
        "Right-click the queue icon, when it appears after the visible limit is exceeded, to use only Bypass Q entries in list order.",-40)
    check(buffs,"BuffRagCollapseBuffQueue","collapseBuffQueue","Collapse queued icons",
        "Bag Items combine automatically when icons exceed the frame's visible limit. With this option on, any remaining queued icons then collapse into a numbered queue icon. Set the limit in Configure Frame Icons. Other manual icons stay visible.",-100)
    check(buffs,"BuffRagQueueGlow","queueGlow","Highlight next queued buff",
        "Show a gold glow around the next ready spell or item in the standard queue.",-160,nil,0,190)
    check(buffs,"BuffRagAutoDownrank","autoDownrank","Automatic buff downranking",
        "Use the highest rank each ally can receive. Skip the buff if no rank fits.",-160,nil,235,190)
    self:CreateBindingControls(panel,buffs,-225)

    local function combatEnabled() return F.db.combatClicks end
    check(combat,"BuffRagCombatClicks","combatClicks","Enable Combat Mode","Show your configured spell and item actions on unit frames during combat.",0)
    check(combat,"BuffRagCombatIncludeBuffs","combatIncludeBuffs","Include Buff Mode abilities","Make Buff Mode spells available when configuring friendly Combat Mode frames.",-59,combatEnabled)
    check(combat,"BuffRagCombatFeedback","combatFeedback","Show cast feedback","Show a green check for a completed cast or a red X for a failed or interrupted cast.",-118,combatEnabled)
    self:CreateCombatFeedbackExamples(combat,10,171)
    local castTimeExample=CreateFrame("Frame",nil,combat)
    castTimeExample:SetPoint("TOPLEFT",312,-171);castTimeExample:SetSize(26,26)
    local castTimeIcon=castTimeExample:CreateTexture(nil,"BACKGROUND")
    castTimeIcon:SetAllPoints();castTimeIcon:SetTexture("Interface\\Icons\\Spell_Nature_ResistNature")
    local castTimeShade=castTimeExample:CreateTexture(nil,"ARTWORK")
    castTimeShade:SetAllPoints();castTimeShade:SetColorTexture(0,0,0,.42)
    local castTimeNumber=castTimeExample:CreateFontString(nil,"OVERLAY","GameFontHighlightOutline")
    castTimeNumber:SetPoint("CENTER");castTimeNumber:SetText("2.4")
    text(combat,"Cast time",344,-177,110)
    local function castTimeAvailable() return combatEnabled() end
    check(combat,"BuffRagCombatCastTimeFeedback","combatCastTimeFeedback","Show cast time feedback",
        "Count down an active modifier cast and update its timer after pushback.",-207,castTimeAvailable)
    syncers[#syncers+1]=function()
        castTimeExample:SetAlpha(castTimeAvailable() and F.db.combatCastTimeFeedback and 1 or .45)
    end
    slider(combat,"Combat icon opacity","combatOpacity",0,100,5,-265,combatEnabled)
    text(combat,"Out-of-range icons and dispels with nothing to remove use half this opacity.",0,-288)

    local function drEnabled() return F.db.drEnabled end
    check(dr,"BuffRagEnableDR","drEnabled","Enable diminishing returns (DR) tracking",
        "Track DR on hostile players. Choose displays in Configure Frame Icons. A ~ marks an estimated reset time.",0)
    local opacityY=-88
    local drSpell=self:DREstimateSpell()
    if drSpell then
        check(dr,"BuffRagDREstimates","drEstimates","Estimate from unconfirmed casts",
            "Show a rough timer for supported casts when the game cannot confirm they landed.",-70,drEnabled)
        opacityY=-158
    end
    slider(dr,"DR icon opacity","drOpacity",0,100,5,opacityY,drEnabled)
    text(dr,"Adjust the opacity of live DR icons. Green shading identifies the layout preview.",0,opacityY-23)

    slider(general,"Window zoom","windowZoom",65,100,5,-16)
    text(general,"Resize the Buff Rag interface without changing the size of your unit-frame icons.",0,-39)
    text(general,"Grouped Self buff icons",0,-91,220)
    local groupedSelfIcons=CreateFrame("DropdownButton",nil,general,"WowStyle1DropdownTemplate")
    groupedSelfIcons:SetPoint("TOPLEFT",0,-111);groupedSelfIcons:SetSize(220,24)
    local groupedChoices={{"Self frame only","self"},{"My group frame only","group"},{"Both frames","both"}}
    groupedSelfIcons:SetupMenu(function(_,root)
        for _,choice in ipairs(groupedChoices) do
            local value=choice[2]
            root:CreateRadio(choice[1],function()return F.db.groupedSelfIcons==value end,function()
                if InCombatLockdown() then return end
                F.db.groupedSelfIcons=value
                F:Refresh()
            end)
        end
    end)
    syncers[#syncers+1]=function()
        for _,choice in ipairs(groupedChoices) do
            if F.db.groupedSelfIcons==choice[2] then groupedSelfIcons:SetDefaultText(choice[1]);break end
        end
        groupedSelfIcons:SetEnabled(not InCombatLockdown())
        if groupedSelfIcons.SignalUpdate then groupedSelfIcons:SignalUpdate() end
    end
    panel.groupedSelfIconsDropdown=groupedSelfIcons
    groupedSelfIcons:SetScript("OnEnter",function()
        GameTooltip:SetOwner(groupedSelfIcons,"ANCHOR_RIGHT")
        GameTooltip:SetText("Grouped Self buff icons")
        GameTooltip:AddLine("Your group frame is the party or raid frame representing you. If it isn't shown, icons stay on Self. Combat actions stay as configured.",1,1,1,true)
        GameTooltip:Show()
    end)
    groupedSelfIcons:SetScript("OnLeave",function() GameTooltip:Hide() end)
    text(general,"Choose where Buff Mode icons appear while grouped.",0,-146,220)
    panel.minimapCheckbox=check(general,"BuffRagMinimapEnabled","minimapEnabled","Show minimap icon",
        "Add a Buff Rag shortcut to the minimap.",-111,nil,244,180)
    local reset=CreateFrame("Button","BuffRagGlobalResetDefaults",general,"UIPanelButtonTemplate")
    reset:SetPoint("TOPLEFT",0,-216);reset:SetSize(165,24);reset:SetText("Global Reset Settings")
    reset:SetScript("OnClick",function() F:ResetDisplayedDefaults(true) end)
    text(general,"Restore defaults for all Buff Rag tabs, frame icons and the buff shortcut. Click Save to keep the reset.",0,-249)
    panel.globalReset=reset
    for index,entry in ipairs({
        {"Manage profiles",function()F:OpenProfileManager()end},
        {"Export settings",function()F:OpenProfileTransfer(false)end},
        {"Import settings",function()F:OpenProfileTransfer(true)end},
    }) do
        local button=CreateFrame("Button",nil,general,"UIPanelButtonTemplate")
        button:SetPoint("TOPLEFT",(index-1)*152,-282);button:SetSize(144,24);button:SetText(entry[1])
        button:SetScript("OnClick",entry[2])
    end
    text(general,"Right-click the minimap icon to switch profiles. Settings codes can be shared with the same class.",0,-311)

    function window:Sync()
        self.syncing=true
        for _,sync in ipairs(syncers) do sync() end
        self.syncing=false
        panel:UpdateBindingControl()
    end
    window:HookScript("OnHide",function() panel:CancelBindingCapture() end)
    window.tabs,window.pages=tabs,pages
    panel.globalSettings=window
    selectPage(1)
end

function F:ToggleGlobalSettings(pageIndex)
    if InCombatLockdown() then return end
    local panel=self.options
    local window=panel.globalSettings
    if window:IsShown() then
        if pageIndex and window.selectedPage~=pageIndex then window:SelectPage(pageIndex);window:Sync();return end
        window:Hide();return
    end
    if panel.CancelCombatKeyCapture then panel:CancelCombatKeyCapture() end
    self:PositionFloatingOptions(window,panel,"CENTER",0,0)
    if pageIndex then window:SelectPage(pageIndex) end
    window:Sync()
    window:Show()
end
