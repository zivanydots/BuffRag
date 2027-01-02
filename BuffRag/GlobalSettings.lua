local _,F=...

function F:SetCombatModeEnabled(enabled)
    if InCombatLockdown() then return end
    self.db.combatClicks=enabled==true
    self:Refresh()
    self:CheckSavedSelfCastConflict(self.db.combatClicks)
end

function F:CreateGlobalSettings(panel)
    local window=self:CreateFloatingOptions("BuffRagGlobalSettings",464,324)
    self:AddOptionsHeadingText(window,"Global Settings",12,-11)
    local close=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    close:SetPoint("TOPRIGHT",-8,-7);close:SetSize(22,22);close:SetText("X")
    close:SetScript("OnClick",function() window:Hide() end)
    local defaults=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    defaults:SetPoint("BOTTOMLEFT",12,9);defaults:SetSize(140,22);defaults:SetText("Restore defaults")
    self:SetOptionsTooltip(defaults,"Restore global defaults",
        "Reset all four Global Settings tabs and clear the self-buff keybind. Your spell assignments, Bag Items and frame layouts stay the same.")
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
        local tab=self:CreateOptionsTab(window,label,107,22)
        tab:SetPoint("TOPLEFT",12+(index-1)*111,-34)
        tab:SetScript("OnClick",function() selectPage(index) end)
        tabs[index]=tab
        local page=CreateFrame("Frame",nil,window)

        page:SetPoint("TOPLEFT",12,-68)
        page:SetSize(440,216)
        pages[index]=page
    end
    self:AddOptionsDivider(window,12,-56,440)
    self:AddOptionsDivider(window,12,-284,440)
    local buffs,combat,dr,general=pages[1],pages[2],pages[3],pages[4]
    local syncers={}
    local function text(page,value,x,y,width)
        return F:AddOptionsText(page,value,x,y,width or 440)
    end
    local function check(page,name,key,label,y,available,x)
        x=x or 0
        local button=CreateFrame("CheckButton",name,page,"UICheckButtonTemplate")
        button:SetPoint("TOPLEFT",x,y);button.text:SetText(label)
        syncers[#syncers+1]=function()
            local enabled=not available or available()
            button:SetChecked(F.db[key]);button:SetEnabled(enabled)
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
    local function slider(page,title,key,min,max,y,available)
        local name="BuffRagSlider_"..key
        local control=CreateFrame("Slider",name,page,"OptionsSliderTemplate")
        control:SetPoint("TOPLEFT",10,y);control:SetWidth(420)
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

    local collapse=check(buffs,"BuffRagCollapseBuffQueue","collapseBuffQueue","Collapse queued icons",0)
    text(buffs,"Group icons when space runs out.",210,-10)
    self:SetOptionsTooltip(collapse,"Collapse queued icons",
        "Set the limit in Configure Frame Icons. Bag Items group first, then queued entries share a numbered icon. Manual spell buttons stay visible.")
    local glow=check(buffs,"BuffRagQueueGlow","queueGlow","Highlight next in queue",-30)
    text(buffs,"Mark the next ready action in gold.",210,-40)
    self:SetOptionsTooltip(glow,"Highlight next in queue",
        "Middle-click a friendly frame to use the highlighted buff or item on that unit.")
    local downrank=check(buffs,"BuffRagAutoDownrank","autoDownrank","Match buff rank to level",-60)
    text(buffs,"Use the highest rank an ally can get.",210,-70)
    self:SetOptionsTooltip(downrank,"Automatic buff downranking",
        "If a buff is too powerful for an ally, choose a lower learned rank. Skip the buff if no rank fits.")
    local queueTop=-98
    self:CreateBindingControls(panel,buffs,queueTop)
    local actionLabel=text(buffs,"In combat, cast on Self",210,queueTop-27,220)
    local action=CreateFrame("DropdownButton",nil,buffs,"WowStyle1DropdownTemplate")
    action:SetPoint("TOPLEFT",210,queueTop-44);action:SetSize(230,24)
    panel.combatQueueDropdown,panel.combatQueueLabel=action,actionLabel
    self:SetOptionsTooltip(action,"Queue key in combat",
        "The queue pauses in combat. Pick one spell to cast on yourself with the same key. Buff Rag uses the rank on your first matching Self button or adds a button at the highest learned rank. Choose None to leave the key inactive in combat.")

    local choices={}
    action:SetupMenu(function(_,root)
        local function add(label,key)
            root:CreateRadio(label,function() return F.db.combatQueueBuff==key end,function()
                if InCombatLockdown() then return end
                panel:CancelBindingCapture()
                F.db.combatQueueBuff=key
                F:Refresh()
            end)
        end
        add("None",nil)
        for _,choice in ipairs(choices) do add(choice.text,choice.value) end
    end)
    syncers[#syncers+1]=function()
        if InCombatLockdown() then action:SetEnabled(false);return end
        choices=F:CombatQueueChoices()
        local key=F.db.combatQueueBuff
        local selected=key and "Unavailable spell" or "None"
        panel.hasQueueChoices=#choices>0
        panel.queueChoiceName=nil
        for _,choice in ipairs(choices) do
            if choice.value==key then
                selected=choice.text
                panel.queueChoiceName=selected
                break
            end
        end
        action:OverrideText(selected)
        action:SetEnabled(#choices>0 or key~=nil)
    end

    local function combatEnabled() return F.db.combatClicks end
    check(combat,"BuffRagCombatClicks","combatClicks","Enable Combat Mode",0)
    text(combat,"Show your spell and item buttons on unit frames during combat.",30,-28)
    local result=check(combat,"BuffRagCombatFeedback","combatFeedback","Show cast result",-56,combatEnabled)
    self:SetOptionsTooltip(result,"Show cast result",
        "A green check marks a completed cast. A red X marks a failed or interrupted cast.")
    local clock=check(combat,"BuffRagCombatCastTimeFeedback","combatCastTimeFeedback","Show cast countdown",-94,combatEnabled)
    self:SetOptionsTooltip(clock,"Show cast countdown","Count down the remaining cast time, including delays from spell pushback.")
    local results,countdown=self:CreateCombatFeedbackExamples(combat,result,clock)
    syncers[#syncers+1]=function()
        results:SetAlpha(combatEnabled() and F.db.combatFeedback and 1 or .45)
        countdown:SetAlpha(combatEnabled() and F.db.combatCastTimeFeedback and 1 or .45)
    end
    self:AddOptionsDivider(combat,0,-137,440)
    slider(combat,"Combat icon opacity","combatOpacity",0,100,-166,combatEnabled)
    text(combat,"Active buffs, idle dispels and out-of-range actions use half opacity.",0,-195)

    local function drEnabled() return F.db.drEnabled end
    local tracking=check(dr,"BuffRagEnableDR","drEnabled","Track diminishing returns (DR)",0)
    text(dr,"Show when crowd control returns to full duration on enemy players.",30,-28)
    self:SetOptionsTooltip(tracking,"Diminishing returns",
        "Choose Target, Focus or enemy nameplates under Configure Frame Icons. Green icons show the layout preview.")
    if self:DREstimateSpell() then
        check(dr,"BuffRagDREstimates","drEstimates","Estimate from unconfirmed casts",-55,drEnabled)
        text(dr,"A ~ marks an estimated reset when WoW cannot confirm a hit.",30,-83)
    end
    self:AddOptionsDivider(dr,0,-112,440)
    slider(dr,"DR icon opacity","drOpacity",0,100,-143,drEnabled)
    text(dr,"Choose Target, Focus or enemy nameplates in Configure Frame Icons → DR.",0,-185)

    slider(general,"Window zoom","windowZoom",65,100,-14)
    text(general,"Zoom changes settings windows only. Frame icons keep their size.",0,-42)
    text(general,"Self buffs while grouped",0,-67,220)
    local groupedSelfIcons=CreateFrame("DropdownButton",nil,general,"WowStyle1DropdownTemplate")
    groupedSelfIcons:SetPoint("TOPLEFT",0,-84);groupedSelfIcons:SetSize(210,24)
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
    self:SetOptionsTooltip(groupedSelfIcons,"Self buffs while grouped",
        "Your group frame is your own party or raid frame. If it's hidden, icons stay on Self. Combat actions stay as configured.")
    panel.minimapCheckbox=check(general,"BuffRagMinimapEnabled","minimapEnabled","Show minimap icon",-80,nil,235)
    self:SetOptionsTooltip(panel.minimapCheckbox,"Minimap icon","Left-click to open Buff Rag. Right-click to switch profiles.")
    self:AddOptionsDivider(general,0,-121,440)
    local reset=CreateFrame("Button","BuffRagGlobalResetDefaults",general,"UIPanelButtonTemplate")
    reset:SetPoint("TOPLEFT",0,-181);reset:SetSize(142,24);reset:SetText("Reset all settings")
    self:SetOptionsTooltip(reset,"Reset all settings",
        "Restore every tab and frame layout, clear Bag Items and assignments, and remove the self-buff keybind. Click Save to keep the reset.")
    reset:SetScript("OnClick",function() F:ResetDisplayedDefaults(true) end)
    text(general,"Clears assignments, items and layouts on Save.",152,-187,276)
    panel.globalReset=reset
    for index,entry in ipairs({
        {"Manage profiles",function()F:OpenProfileManager()end},
        {"Export settings",function()F:OpenProfileTransfer(false)end},
        {"Import settings",function()F:OpenProfileTransfer(true)end},
    }) do
        local button=CreateFrame("Button",nil,general,"UIPanelButtonTemplate")
        button:SetPoint("TOPLEFT",(index-1)*149,-132);button:SetSize(142,24);button:SetText(entry[1])
        button:SetScript("OnClick",entry[2])
    end
    text(general,"Share settings with other players of the same class.",0,-160)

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
