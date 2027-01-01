local _,F=...
function F:CreateCombatPage(panel,page)
    local title=self:AddPrimaryOptionsHeading(page,"Frame clicks",0,0)
    local summary=self:AddOptionsText(page,"Choose a frame, then assign Shift, Ctrl or Alt clicks. Plain clicks stay unchanged.",0,-30,950)
    self:FlexName(summary)
    local overview=self:CreateTableBody(page,30,8,true)
    local overviewScroll=overview.scroll
    overviewScroll.scrollBarHideable=true
    overview:SetHeight(542)
    local intro=self:AddOptionsText(overview,"Combat Mode lets you configure combat abilities and show their icons next to unit frames during combat. Buff Mode uses queues to apply missing buffs. In Combat Mode, the icons stay in place so you can choose when to cast.",0,0,1090)
    local getStarted=self:AddOptionsText(overview,"Use Enable Combat Mode below to start configuring your combat actions.",0,-31,1090)
    local examples={
        {title="Frame clicks", icons={{"Spell_Holy_FlashHeal","SHIFT"},{"Spell_Holy_DispelMagic","CTRL"}},
            description="Assign Shift, Ctrl, or Alt with mouse buttons 1–6. Each slot can use a different spell rank."},
        {title="Icons, keybinds and bag items", icons={{"INV_Misc_Bandage_08","BANDAGE"},{135826,"IRON GRENADE"}},
            description="Cast spells by icon or use Target and Focus keybinds. Drag a bandage for healing or an Iron Grenade for PvP into Bag Items. Tick Combat and choose frames. Move the Bag Items row in Combat Mode to place their icons."},
        {title="Openers and recovery", icons={{"Spell_Nature_Polymorph","OUT OF COMBAT"},{"Spell_Holy_Resurrection","POST-COMBAT"}},
            description="Enable openers like Polymorph or Fear in Buff Mode. Post-combat shows eligible dispels and enabled resurrection spells on dead allies."},
    }
    local cards={}
    for index,example in ipairs(examples) do
        local card=CreateFrame("Frame",nil,overview)
        card:SetSize(290,135)
        local background=card:CreateTexture(nil,"BACKGROUND")
        background:SetAllPoints();background:SetColorTexture(.22,.21,.18,.55)
        for slot,icon in ipairs(example.icons) do
            local anchor=slot==1 and "TOPLEFT" or "TOP"
            local texture=card:CreateTexture(nil,"ARTWORK")
            texture:SetPoint("TOPLEFT",card,anchor,10,-11);texture:SetSize(30,30)
            texture:SetTexture(type(icon[1])=="number" and icon[1] or "Interface\\Icons\\"..icon[1])
            local label=self:AddOptionsText(card,icon[2],0,0,96)
            label:ClearAllPoints();label:SetPoint("LEFT",texture,"RIGHT",8,0)
        end
        self:AddOptionsHeadingText(card,example.title,10,-49)
        card.description=self:AddOptionsText(card,example.description,10,-67,268)
        cards[index]=card
    end
    local _,dispelRule=self:AddOptionsHeading(overview,"Dispel overlays",0,-210,620)
    local dispelHelp=self:AddOptionsText(overview,"In combat, dispel icons dim when there is nothing to remove or the target is out of range. The symbol shows what you can remove.",0,-237,620)
    local hunter=CreateFrame("Frame",nil,overview)
    hunter:SetPoint("TOPLEFT",0,-352);hunter:SetSize(550,39)
    self:AddOptionsHeadingText(hunter,"Enrage (Hunter only)",42,0)
    local hunterHelp=self:AddOptionsText(hunter,"Tranquilizing Shot shows the Enrage overlay when an enemy is enraged.",42,-18,490)
    self:CreateDispelExamples(overview,264,hunter)
    local previews=CreateFrame("Frame",nil,overview)
    previews:SetPoint("TOPRIGHT",0,-210);previews:SetSize(410,137)
    local _,previewRule=self:AddOptionsHeading(previews,"Customisable combat icons",0,0,410)
    local previewHelp=self:AddOptionsText(previews,"Use Configure Frame Icons to adjust size, position and growth. In the Buff Mode preview, orange Out of combat icons appear before blue buffs. In the Combat Mode preview, combat icons are orange.",0,-27,392)
    for index,label in ipairs({"Buff Mode","Combat Mode"}) do
        local anchor=index==1 and "TOPLEFT" or "TOP"
        local icons=index==1 and {"Spell_Nature_Polymorph","Spell_Holy_WordFortitude"} or {"Spell_Shadow_Possession"}
        local lastIcon
        for slot,artwork in ipairs(icons) do
            local icon=previews:CreateTexture(nil,"ARTWORK")
            icon:SetSize(32,32);icon:SetPoint("TOPLEFT",previews,anchor,(slot-1)*36,-86)
            icon:SetTexture("Interface\\Icons\\"..artwork)
            local tint=previews:CreateTexture(nil,"OVERLAY")
            tint:SetAllPoints(icon);self:TintPreviewIcon(tint,slot==1)
            lastIcon=icon
        end
        local caption=self:AddOptionsText(previews,label,0,0,108)
        caption:ClearAllPoints();caption:SetPoint("LEFT",lastIcon,"RIGHT",8,0)
    end
    local _,drRule=self:AddOptionsHeading(overview,"PvP diminishing returns (DR)",0,-403,1090)
    local drExample=overview:CreateTexture(nil,"ARTWORK")
    drExample:SetSize(34,34);drExample:SetPoint("TOPLEFT",0,-430)
    local drSpell=self:DREstimateSpell()
    drExample:SetTexture(drSpell and drSpell.icon or "Interface\\Icons\\Spell_Shadow_Possession")
    local estimate=overview:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall")
    estimate:SetPoint("TOPLEFT",drExample,"TOPLEFT",1,-1);estimate:SetText("~")
    local countdown=overview:CreateFontString(nil,"OVERLAY","GameFontNormal")
    countdown:SetPoint("CENTER",drExample,"CENTER");countdown:SetText("12")
    local drHelp={
        self:AddOptionsText(overview,"Crowd control in the same DR group can shorten later effects on the same player. Sap shares DR with Polymorph, and Fear shares DR with Psychic Scream.",46,-430,1044),
        self:AddOptionsText(overview,"Timers count down to the DR reset. A ~ marks an estimate. Supported abilities can estimate from your casts or from readable effects applied by you or your pet.",46,-451,1044),
        self:AddOptionsText(overview,"Enable tracking in Global Settings → DR, even with Combat Mode off. In Configure Frame Icons → DR, choose Target and Focus frames, enemy nameplates, or both.",46,-472,1044),
    }
    local enable=CreateFrame("Button",nil,overview,"UIPanelButtonTemplate")
    enable:SetSize(182,24);enable:SetPoint("BOTTOM",0,6);enable:SetText("Enable Combat Mode")
    enable:SetScript("OnClick",function() F:SetCombatModeEnabled(true) end)
    local chrome=CreateFrame("Frame",nil,page);chrome:SetAllPoints(page)
    local tableChrome=CreateFrame("Frame",nil,chrome)
    tableChrome:SetPoint("TOPLEFT",0,0);tableChrome:SetPoint("BOTTOMRIGHT",0,0)
    local function header(label,x,width,y)
        local text=F:StyleOptionsTableHeading(F:AddOptionsText(tableChrome,label,x,y or -263,width))
        text:SetJustifyH("CENTER");return text
    end
    local nameX=162
    local enabledHeading=header("Enabled",20,60)
    local buffHeading=header("Buff\nMode",58,64,-257)
    local spellHeading=header("Spell / Ability",nameX,335)
    local dispelHeading=header("Dispel\nreminders",0,84)
    local rankBadgeHeading=header("Show rank",0,84)
    local rankHeading=header("Rank",0,120)
    local keyHeading=header("Keybind",0,82)
    local frameTabs={}
    panel.combatScope=panel.combatScope or "self"
    panel.combatFrameScope=panel.combatFrameScope or 'self'
    panel.combatProfiles=panel.combatProfiles or {target='friendly',focus='friendly'}
    for index,choice in ipairs({{"Self Frame","self"},{"Party Frames","party"},{"Raid Frames","raid"},{"Target Frame","target"},{"Focus Frame","focus"}})do
        local scope=choice[2]
        local tab=F:CreateOptionsTab(chrome,choice[1],140,22);tab:SetPoint("TOPLEFT",(index-1)*145,-62)
        tab.scope=scope
        tab:SetScript("OnClick",function()panel:SelectCombatScope(scope)end)
        frameTabs[index]=tab
    end
    local profileTabs={}
    for index,choice in ipairs({{'Friendly','friendly'},{'Enemy','enemy'}})do
        local tab=F:CreateOptionsTab(chrome,choice[1],70,21)
        tab.profile=choice[2];tab:SetScript('OnClick',function()panel:SelectCombatProfile(choice[2])end)
        profileTabs[index]=tab
    end
    local copyProfile=CreateFrame("DropdownButton",nil,chrome,"WowStyle1DropdownTemplate")
    copyProfile:SetDefaultText("Copy from...")
    copyProfile.Text:SetJustifyH("LEFT")
    local labelWidth=math.ceil(copyProfile.Text:GetUnboundedStringWidth())
    copyProfile:SetSize(labelWidth+copyProfile.Arrow:GetWidth()+14,24)
    local friendlySources={{"Self Frame","self"},{"Party Frames","party"},{"Raid Frames","raid"},{"Target Frame (Friendly)","targetFriendly"},{"Focus Frame (Friendly)","focusFriendly"}}
    local enemySources={{"Target Frame (Enemy)","target"},{"Focus Frame (Enemy)","focus"}}
    copyProfile:SetupMenu(function(_,root)
        local destination=panel.combatScope
        local sources=(destination=="target" or destination=="focus") and enemySources or friendlySources
        root:CreateTitle("Copy settings from:")
        for _,choice in ipairs(sources) do
            local source=choice[2]
            if source~=destination then
                root:CreateButton(choice[1],function()
                    panel:CancelCombatKeyCapture()
                    F:CopyCombatProfile(source,destination)
                end)
            end
        end
    end)
    panel.combatCopyProfile=copyProfile
    local dispels=CreateFrame('CheckButton',nil,chrome,'UICheckButtonTemplate')
    dispels:SetPoint("RIGHT",copyProfile,"LEFT",-80,0)
    dispels.text:SetText('Dispels only')
    dispels:SetScript('OnClick',function()panel.combatDispelsOnly=dispels:GetChecked();panel:UpdateCombatRows()end)
    local learned=CreateFrame('CheckButton',nil,chrome,'UICheckButtonTemplate')
    learned:SetPoint("RIGHT",dispels,"LEFT",-88,0)
    learned.text:SetText('Learned only')
    learned:SetChecked(panel.combatLearnedOnly~=false)
    learned:SetScript('OnClick',function()
        panel.combatLearnedOnly=not not learned:GetChecked()
        panel:UpdateCombatRows()
    end)
    panel.combatLearnedFilter=learned
    local frameRule=F:AddOptionsDivider(tableChrome,0,-92,1090)
    local keepHeading=header("Keep in bag",0,76)
    local gridTop,mouseHeaderHeight,mouseRowStep=-113,29,34
    local function clickGridHeight(count) return mouseHeaderHeight+mouseRowStep*count+2 end
    local initialHeight=clickGridHeight(F:CombatMouseButtonCount())
    local initialRuleY=gridTop-initialHeight-4
    local pinned=CreateFrame('Frame',nil,tableChrome);pinned:SetPoint('TOPLEFT',0,gridTop);pinned:SetSize(1090,initialHeight)
    local pinnedRule=tableChrome:CreateTexture(nil,"OVERLAY")
    pinnedRule:SetPoint("TOPLEFT",0,initialRuleY)
    pinnedRule:SetSize(1090,3)
    pinnedRule:SetColorTexture(1,.82,0,.72)
    panel.combatPinnedRule=pinnedRule
    local additionalTitle=F:AddOptionsHeadingText(tableChrome,"Additional buttons",0,initialRuleY-12)
    local additionalHelp=F:AddOptionsText(tableChrome,"Enabled buttons move to the top. Drag to reorder.",0,0,510)
    additionalHelp:ClearAllPoints()
    additionalHelp:SetPoint("LEFT",additionalTitle,"RIGHT",16,0)
    panel.combatTableChrome=tableChrome
    local content=self:CreateTableBody(page,53-initialRuleY,8,true)
    local scroll=content.scroll
    scroll.tableBacking:ClearAllPoints()
    scroll.tableBacking:SetPoint("TOPLEFT",pinned,"TOPLEFT",-4,4)
    scroll.tableBacking:SetPoint("BOTTOMRIGHT",scroll,"BOTTOMRIGHT",4,-4)
    scroll.scrollBarHideable=true
    panel.combatSearch=self:CreateListSearch(chrome,function()
        panel:UpdateCombatRows()
        scroll:SetVerticalScroll(0)
    end)
    local rows,lastEnabled={},3
    local rowStep=38
    function panel:RevealCombatRow(key,scope)
        if self.combatScope~=scope or not self:IsShown() then return end
        for index=4,lastEnabled do
            if rows[index].data.key==key then

                local bottom=(index-3)*rowStep
                scroll:SetVerticalScroll(math.max(0,bottom-scroll:GetHeight()))
                return
            end
        end
    end
    local keyInput=CreateFrame("EditBox",nil,UIParent)
    keyInput:SetSize(1,1);keyInput:SetAlpha(0);keyInput:SetAutoFocus(false);keyInput:EnableMouse(false)
    keyInput:SetFontObject(GameFontHighlightSmall)
    keyInput:SetPropagateKeyboardInput(false)
    keyInput:Hide()
    local function syncKeybindLabel(row)
        local capture=panel.combatKeyCapture
        local frame=row.data and row.data.frame
        local key=frame and frame.keybind
        local capturing=capture~=nil and capture.row==row
        row.keybind.prompt:SetShown(capturing)
        row.keybind:SetText(capturing and "" or (key and (GetBindingText and GetBindingText(key) or key) or "Set key"))
    end
    function panel:CancelCombatKeyCapture()
        local capture=self.combatKeyCapture
        if not capture then return end
        self.combatKeyCapture=nil
        keyInput:ClearFocus();keyInput:Hide()
        if GameTooltip:GetOwner()==capture.row.keybind then GameTooltip:Hide() end
        syncKeybindLabel(capture.row)
    end
    keyInput:SetScript("OnEditFocusLost",function() panel:CancelCombatKeyCapture() end)
    keyInput:SetScript("OnEscapePressed",function() panel:CancelCombatKeyCapture() end)
    keyInput:SetScript("OnKeyDown",function(_,pressed)
        local capture=panel.combatKeyCapture
        if not capture then return end
        if pressed=="ESCAPE" or InCombatLockdown() then panel:CancelCombatKeyCapture();return end
        local key=GetConvertedKeyOrButton and GetConvertedKeyOrButton(pressed) or pressed
        if IsKeyPressIgnoredForBinding(key) then return end
        local chord=CreateKeyChordStringUsingMetaKeyState(key)
        if not chord or chord=="" then return end
        if capture.overrideChord==chord and not capture.overrideReleased then return end
        local confirmed=capture.overrideChord==chord and capture.overrideAction or nil
        local applied,reason,action=F:SetCombatKeybind(capture.key,capture.scope,chord,confirmed)
        if applied then panel:CancelCombatKeyCapture();return end
        capture.overrideChord,capture.overrideAction=action and chord or nil,action
        capture.overrideKey,capture.overrideReleased=action and key or nil,false
        F:Print(reason)
        GameTooltip:SetOwner(capture.row.keybind,"ANCHOR_RIGHT")
        GameTooltip:SetText(reason,1,1,1,true);GameTooltip:Show()
    end)
    keyInput:SetScript("OnKeyUp",function(_,pressed)
        local capture=panel.combatKeyCapture
        local key=GetConvertedKeyOrButton and GetConvertedKeyOrButton(pressed) or pressed
        if capture and capture.overrideKey==key then capture.overrideReleased=true end
    end)
    panel.combatKeyInput=keyInput
    local function dropdown(row,width)
        local control=CreateFrame("DropdownButton",nil,row,"WowStyle1DropdownTemplate")
        control:SetSize(width,26);return control
    end


    local function mouseDiagram(parent,index)
        local glyph=CreateFrame("Frame",nil,parent)
        glyph:SetSize(27,28);glyph:SetPoint("LEFT",4,0)
        local outline=glyph:CreateTexture(nil,"BACKGROUND")
        outline:SetPoint("CENTER");outline:SetSize(21,27)
        outline:SetColorTexture(.58,.48,.30,1)
        local body=glyph:CreateTexture(nil,"ARTWORK")
        body:SetPoint("CENTER");body:SetSize(19,25)
        body:SetColorTexture(.08,.08,.08,1)
        local pieces={}
        for button=1,6 do
            local piece=glyph:CreateTexture(nil,"OVERLAY")
            if button==1 then piece:SetPoint("TOPLEFT",glyph,"TOPLEFT",4,-3);piece:SetSize(8,8)
            elseif button==2 then piece:SetPoint("TOPRIGHT",glyph,"TOPRIGHT",-4,-3);piece:SetSize(8,8)
            elseif button==3 then piece:SetPoint("TOP",glyph,"TOP",0,-3);piece:SetSize(2,7)
            else piece:SetPoint("LEFT",glyph,"LEFT",2,7-(button-4)*5);piece:SetSize(3,3) end
            piece:SetColorTexture(button==index and 1 or .40,button==index and .82 or .39,button==index and 0 or .35,1)
            pieces[button]=piece
        end
        return glyph
    end
    local clickGrid={}
    local mouseRows={}
    local gridHeads={}
    local gridModifiers={"shift","ctrl","alt"}
    local gridMice={{"Left","left"},{"Right","right"},{"Middle","middle"},
        {"Mouse 4","button4"},{"Mouse 5","button5"},{"Mouse 6","button6"}}
    local countPicker=CreateFrame("DropdownButton",nil,pinned,"WowStyle1DropdownTemplate")
    countPicker:SetPoint("TOPLEFT",0,-1);countPicker:SetSize(112,24)
    countPicker:SetupMenu(function(_,root)
        for count=2,6 do
            local selected=count
            root:CreateRadio(tostring(count),function()return F:CombatMouseButtonCount()==selected end,
                function()F:SetCombatMouseButtonCount(selected)end)
        end
    end)
    panel.combatMouseButtonPicker=countPicker
    for column,modifier in ipairs(gridModifiers) do
        local title=F:StyleOptionsTableHeading(pinned:CreateFontString(nil,"OVERLAY"))
        title:SetText(modifier:upper())
        title:SetJustifyH("CENTER")
        gridHeads[column]=title
    end
    for rowIndex,mouseChoice in ipairs(gridMice) do
        local mouseRow=CreateFrame("Frame",nil,pinned)
        mouseRow:SetPoint("TOPLEFT",0,-mouseHeaderHeight-(rowIndex-1)*mouseRowStep)
        mouseRow:SetSize(1090,31)
        mouseDiagram(mouseRow,rowIndex)
        local rowLabel=F:StyleOptionsTableHeading(F:AddOptionsText(mouseRow,mouseChoice[1],38,-6,77))
        rowLabel:SetJustifyH("LEFT")
        mouseRows[rowIndex]=mouseRow
        for column,modifier in ipairs(gridModifiers) do
            local mouse=mouseChoice[2]
            local icon=mouseRow:CreateTexture(nil,"ARTWORK")
            icon:SetSize(23,23)
            local iconBadge=mouseRow:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            iconBadge:SetPoint("BOTTOMRIGHT",icon,"BOTTOMRIGHT",-1,1)
            iconBadge:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",9,"THICKOUTLINE")
            iconBadge:SetTextColor(1,1,1)
            local cell=CreateFrame("DropdownButton",nil,mouseRow,"WowStyle1DropdownTemplate")
            cell:SetSize(198,27)
            cell.Text:SetJustifyH("LEFT")
            local function assign(action,key,rankID)
                F:SetCombatClickAssignment(panel.combatScope,modifier,mouse,action,key,rankID)
                panel:UpdateCombatRows()
            end
            cell:SetupMenu(function(_,root)


                local catalogue=F.combatCatalogue or {}
                local scope=panel.combatScope
                local current=F:CombatClickAssignment(scope,modifier,mouse)
                root:CreateTitle(modifier:upper().." + "..mouseChoice[1].." click")
                root:CreateRadio("Unassigned",function()return current==nil end,
                    function()assign(nil)end)
                root:CreateRadio("Target unit",function()return current and current.action=="target" end,
                    function()assign("target")end)
                root:CreateRadio("Open unit menu",function()return current and current.action=="menu" end,
                    function()assign("menu")end)
                local assigned=current and current.action=="spell" and catalogue[current.key]
                if assigned and assigned.hasRanks and current.rankID then
                    local shown=current.showRankBadge~=false
                    root:CreateButton("Display chosen rank on icon: "..(shown and "On" or "Off"),function()
                        F:SetCombatClickRankBadge(scope,modifier,mouse,not shown)
                        panel:UpdateCombatRows()
                    end)
                end
                local choices={}
                for key,group in pairs(catalogue) do
                    if not group.baseKey and not group.itemPlaceholder and group.learned
                        and group.allowed[scope] and F:CombatGroupVisible(group,scope)
                        and not (group.source and (group.source.created or group.source.kind=="poison")) then
                        choices[#choices+1]={key=key,group=group}
                    end
                end
                table.sort(choices,function(a,b)return a.group.name<b.group.name end)
                for _,choice in ipairs(choices) do
                    local group,key=choice.group,choice.key
                    if not group.hasRanks then
                        root:CreateRadio(group.name,function()return assigned==group end,function()assign("spell",key)end)
                    else
                        local submenu=root:CreateButton(group.name)
                        submenu:CreateRadio("Highest",function()
                            return assigned==group and not current.rankID
                        end,function()assign("spell",key)end)
                        for _,rank in ipairs(group.ranks) do
                            if rank.learned then
                                local id=rank.id
                                submenu:CreateRadio(rank.label,function()
                                    return assigned==group and current.rankID==id
                                end,function()assign("spell",key,id)end)
                            end
                        end
                    end
                end
            end)
            clickGrid[#clickGrid+1]={cell=cell,icon=icon,iconBadge=iconBadge,row=mouseRow,column=column,modifier=modifier,mouse=mouse}
        end
    end
    local function showOutOfCombatTooltip(control,data)
        local group=data and data.group
        if not F:CombatSupportsOutOfCombat(group) then return end
        GameTooltip:SetOwner(control,"ANCHOR_RIGHT")
        GameTooltip:SetText("Enable in Buff Mode")
        GameTooltip:AddLine("Show this button on the selected frame outside combat.",.8,.8,.8,true)
        GameTooltip:Show()
    end
    local function createRow(index)
        local row=CreateFrame("Frame",nil,index<=3 and pinned or content);row:SetPoint("TOPLEFT",0,-(index<=3 and index-1 or index-4)*rowStep);row:SetSize(1090,36)
        F:StyleOptionsTableRow(row,index-3)
        row.number=row:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");row.number:SetPoint("LEFT",6,0)
        row.enabled=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate");row.enabled:SetPoint("LEFT",30,0)
        row.outOfCombat=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate");row.outOfCombat:SetPoint("LEFT",30+F.optionCheckboxSpacing,0)
        row.alwaysOutOfCombat=row:CreateTexture(nil,"OVERLAY")
        row.alwaysOutOfCombat:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        row.alwaysOutOfCombat:SetSize(22,22)
        row.alwaysOutOfCombat:SetPoint("CENTER",row.outOfCombat,"CENTER")
        if row.outOfCombat.SetMotionScriptsWhileDisabled then row.outOfCombat:SetMotionScriptsWhileDisabled(true) end
        row.outOfCombat:SetScript("OnClick",function()
            if row.data then F:SetCombatOutOfCombat(row.data.key,row.data.scope,row.outOfCombat:GetChecked()) end
        end)
        row.outOfCombat:SetScript("OnEnter",function()
            showOutOfCombatTooltip(row.outOfCombat,row.data)
        end)
        row.outOfCombat:SetScript("OnLeave",function()GameTooltip:Hide()end)
        local deadOnly=CreateFrame("Frame",nil,row)
        deadOnly:SetPoint("CENTER",row.outOfCombat,"CENTER")
        deadOnly:SetSize(50,24)
        deadOnly:EnableMouse(true)
        local status=deadOnly:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        status:SetPoint("CENTER")
        status:SetText("Dead only")
        deadOnly:SetScript("OnEnter",function()
            local data=row.data
            local id=F:CombatChosenRank(data.group,data.scope) or data.group.ranks[1].id
            GameTooltip:SetOwner(deadOnly,"ANCHOR_RIGHT")
            GameTooltip:SetText("Resurrection")
            local timing=F:IsBattleResurrection(id) and "in and out of combat" or "out of combat"
            GameTooltip:AddLine("Enable this row to show the spell "..timing.." when the unit on this frame is dead.",1,1,1,true)
            GameTooltip:Show()
        end)
        deadOnly:SetScript("OnLeave",function()GameTooltip:Hide()end)
        row.deadOnly=deadOnly
        row.icon=row:CreateTexture(nil,"ARTWORK");row.icon:SetPoint("LEFT",130,0);row.icon:SetSize(26,26)
        row.label=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");row.label:SetPoint("LEFT",nameX,0);row.label:SetJustifyH("LEFT")
        row.rank=dropdown(row,rankHeading:GetWidth())
        row.rankBadge=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
        row.rankBadge:SetScript("OnClick",function()
            if row.data and row.data.group and not row.data.group.itemPlaceholder and not InCombatLockdown() then
                row.data.frame.showRankBadge=row.rankBadge:GetChecked()==true or nil
                F:Refresh()
            end
        end)
        row.rankBadge:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.rankBadge,"ANCHOR_RIGHT")
            GameTooltip:SetText("Show rank on icon")
            GameTooltip:Show()
        end)
        row.rankBadge:SetScript("OnLeave",function()GameTooltip:Hide()end)
        row.dispelReminders=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
        F:SetOptionsTooltip(row.dispelReminders,"Dispel reminders",
            "Dim the icon when there is nothing to remove. Show a symbol for matching effects and offer friendly cures after combat.")
        row.dispelReminders:SetScript("OnClick",function(button)
            if not row.data or InCombatLockdown() then return end
            row.data.frame.dispelReminders=button:GetChecked()==true
            F:Refresh()
        end)
        row.configured=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        row.configured:SetText("Configured in Bag Items tab")
        row.rank:SetupMenu(function(_,root)
            local data=row.data;if not data or not data.group or not data.group.hasRanks then return end
            if not data.group.baseKey then
                root:CreateRadio("Highest",function()return not data.frame.rankID end,function()data.frame.rankID=nil;F:Refresh()end)
            end
            for _,rank in ipairs(data.group.ranks)do
                local id=rank.id
                local item=root:CreateRadio(rank.label,function()return data.frame.rankID==id end,function()if rank.learned then data.frame.rankID=id;F:Refresh()end end)
                if item and item.SetEnabled then item:SetEnabled(rank.learned==true)end
            end
            if not data.group.baseKey and #data.group.ranks>1 then
                local addable={}
                local selected=F:CombatChosenRank(data.group,data.scope)
                for _,rank in ipairs(data.group.ranks) do
                    local existing=F:CombatFrameSettings(data.key.."#rank:"..rank.id,data.scope)
                    if rank.learned and rank.id~=selected and not (existing and existing.enabled) then
                        addable[#addable+1]=rank
                    end
                end
                if #addable>0 then
                    local additional=root:CreateButton("Add another rank as an additional row")
                    for _,rank in ipairs(addable) do
                        local id=rank.id
                        additional:CreateButton(rank.label,function()F:AddCombatRankRow(data.key,data.scope,id)end)
                    end
                end
            elseif data.group.baseKey then
                root:CreateButton("Remove additional rank",function()F:RemoveCombatRankRow(data.key)end)
            end
        end)
        row.keybind=CreateFrame("Button",nil,row,"UIPanelButtonTemplate")
        row.keybind:SetSize(keyHeading:GetWidth(),23)
        row.keybind:RegisterForClicks("LeftButtonUp","RightButtonUp")
        row.keybind.prompt=row.keybind:CreateFontString(nil,"OVERLAY","GameFontNormal")
        row.keybind.prompt:SetPoint("LEFT",8,0);row.keybind.prompt:SetText("_");row.keybind.prompt:Hide()
        row.keybind:SetScript("OnClick",function(button,mouse)
            local data=row.data
            if not data or not F:ValidateCombatKeybind(data.key,data.scope) then return end
            panel:CancelCombatKeyCapture()
            GameTooltip:Hide()
            if mouse=="RightButton" then
                F:SetCombatKeybind(data.key,data.scope,nil)
            else
                if panel.CancelBindingCapture then panel:CancelBindingCapture() end
                panel.combatKeyCapture={row=row,key=data.key,scope=data.scope}
                keyInput:ClearAllPoints();keyInput:SetPoint("CENTER",button,"CENTER")
                keyInput:SetText("");keyInput:Show();keyInput:SetFocus()
            end
            syncKeybindLabel(row)
        end)
        row.keybind:SetScript("OnEnter",function(button)
            local frame=row.data and row.data.frame
            GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
            GameTooltip:SetText(frame and frame.keybind and "Right click to clear keybinding" or "Click to set key binding")
            GameTooltip:Show()
        end)
        row.keybind:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row.keybind:SetScript("OnHide",function()
            if panel.combatKeyCapture and panel.combatKeyCapture.row==row then panel:CancelCombatKeyCapture() end
        end)
        row.keep=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
        row.keep:SetScript("OnClick",function()if row.keepEntry then F:SetKeepInBag(row.keepEntry.key,row.keep:GetChecked())end end)
        row.keep:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.keep,"ANCHOR_RIGHT")
            if row.keepEntry then GameTooltip:SetText("Keep "..row.keepEntry.label.." in bag") end
            GameTooltip:AddLine("Maintain replacement stock outside combat. Shared with Buff Mode.",.8,.8,.8,true)
            GameTooltip:Show()
        end)
        row.keep:SetScript("OnLeave",function()GameTooltip:Hide()end)
        row.enabled:SetScript("OnClick",function()if row.data and not InCombatLockdown()then F:SetCombatEnabled(row.data.key,row.data.scope,row.enabled:GetChecked())end end)
        local function arrow(direction,edge)
            return F:CreateReorderArrow(row,nil,direction,function()
                if row.data then
                    if edge then F:MoveCombatToEdge(row.data.key,direction==1,row.data.scope)else F:MoveCombatRow(row.data.index,direction,row.data.scope)end
                end
            end,edge)
        end
        row.top,row.up,row.down,row.bottom=arrow(-1,true),arrow(-1),arrow(1),arrow(1,true)
        F:SetRowDetailTooltip(row,function(area)
            local data=row.data;if not data or not data.group then return end
            GameTooltip:SetOwner(area,"ANCHOR_RIGHT")
            if data.group.itemPlaceholder then GameTooltip:SetText('Bag Items');GameTooltip:AddLine('Insert this frame\'s combat items here, in Bag Items order. Configure targeting and Post-combat in each item\'s options.',.8,.8,.8,true);GameTooltip:Show();return end
            local id=F:CombatChosenRank(data.group,data.scope)or data.group.ranks[1].id
            if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(id)else GameTooltip:SetText(data.group.name)end
            if data.group.pet then
                local families={};for family in pairs(data.group.petFamilies or {})do families[#families+1]=family end;table.sort(families)
                GameTooltip:AddLine(data.group.learned and (data.group.available and "Cast by your summoned pet."or "Learned ability: configure now; summon the required pet to cast.")or("Requires a pet with this ability"..(#families>0 and ": "..table.concat(families,", ")or ".")),1,.82,0,true)
            end
            GameTooltip:Show()
        end)
        F:EnableRowReorder(row,content,rows,rowStep,function()return row.data and row.data.key end,
            function(key,to)F:ReorderCombatRow(key,to,panel.combatScope)end,
            function()return not panel.combatDispelsOnly and (panel.combatSearch.query or "")=="" and row.data
                and row.data.group and row.data.group.learned and row.data.frame.enabled and not row.data.modifier end,
            3,function()return lastEnabled end)
        rows[index]=row
    end
    local hasKeyColumn,hasKeepColumn,hasDispelColumn,arrowCount=false,false,false,0
    local gridHeaderY=initialRuleY-38
    local layoutWidth,layoutRows,layoutKey,layoutKeep,layoutDispel,layoutArrowCount,layoutScroll,layoutOverviewScroll,layoutMouseCount
    function panel:LayoutCombatColumns()
        local width=self:GetWidth()
        local mouseCount=F:CombatMouseButtonCount()
        local needsScroll=content:GetHeight()-scroll:GetHeight()>=1
        local overviewNeedsScroll=overview:GetHeight()-overviewScroll:GetHeight()>=1
        if layoutWidth==width and layoutRows==#rows and layoutKey==hasKeyColumn and layoutKeep==hasKeepColumn
            and layoutDispel==hasDispelColumn and layoutArrowCount==arrowCount and layoutScroll==needsScroll and layoutOverviewScroll==overviewNeedsScroll
            and layoutMouseCount==mouseCount then return end
        layoutWidth,layoutRows,layoutKey,layoutKeep,layoutDispel=width,#rows,hasKeyColumn,hasKeepColumn,hasDispelColumn
        layoutArrowCount,layoutScroll,layoutOverviewScroll,layoutMouseCount=arrowCount,needsScroll,overviewNeedsScroll,mouseCount
        local gutter=needsScroll and 28 or 0
        scroll:SetPoint("BOTTOMRIGHT",page,"BOTTOMRIGHT",-gutter,8)
        scroll.ScrollBar:SetShown(needsScroll)
        local rowRight=width-42-gutter
        local overviewGutter=overviewNeedsScroll and 28 or 0
        overviewScroll:SetPoint("BOTTOMRIGHT",page,"BOTTOMRIGHT",-overviewGutter,8)
        overviewScroll.ScrollBar:SetShown(overviewNeedsScroll)
        local overviewWidth=width-42-overviewGutter
        overview:SetWidth(overviewWidth)
        intro:SetWidth(overviewWidth);getStarted:SetWidth(overviewWidth)
        drRule:SetWidth(overviewWidth)
        for _,label in ipairs(drHelp) do label:SetWidth(overviewWidth-58) end
        local cardWidth=(overviewWidth-28)/#cards
        for index,card in ipairs(cards) do
            card:SetPoint("TOPLEFT",(index-1)*(cardWidth+14),-58)
            card:SetWidth(cardWidth);card.description:SetWidth(cardWidth-20)
        end
        local dispelWidth=math.floor(overviewWidth*.58)
        dispelRule:SetWidth(dispelWidth);dispelHelp:SetWidth(dispelWidth)
        hunter:SetWidth(dispelWidth);hunterHelp:SetWidth(dispelWidth-48)
        local previewWidth=overviewWidth-dispelWidth-24
        previews:SetWidth(previewWidth);previewRule:SetWidth(previewWidth);previewHelp:SetWidth(previewWidth)
        content:SetWidth(rowRight)
        pinned:SetWidth(rowRight)
        local columnWidth=(rowRight-116)/3
        for column,heading in ipairs(gridHeads) do
            heading:ClearAllPoints()
            heading:SetPoint("LEFT",countPicker,"LEFT",116+(column-1)*columnWidth+27,0)
            heading:SetWidth(columnWidth-31)
        end
        for _,mouseRow in ipairs(mouseRows) do mouseRow:SetWidth(rowRight) end
        for _,entry in ipairs(clickGrid) do
            local columnX=116+(entry.column-1)*columnWidth
            entry.icon:ClearAllPoints()
            entry.icon:SetPoint("LEFT",entry.row,"LEFT",columnX,0)
            entry.cell:ClearAllPoints()
            entry.cell:SetPoint("LEFT",entry.icon,"RIGHT",4,0)
            entry.cell:SetWidth(columnWidth-31)
        end
        copyProfile:SetPoint("TOPRIGHT",chrome,"TOPLEFT",rowRight,-61)
        local filterWidth=learned:GetWidth()+dispels:GetWidth()+88+80
        local tabWidth=math.min(140,math.floor((rowRight-copyProfile:GetWidth()-filterWidth-32)/#frameTabs))
        for index,tab in ipairs(frameTabs) do
            tab:SetWidth(tabWidth)
            tab:SetPoint("TOPLEFT",(index-1)*(tabWidth+5),-62)
        end
        frameRule:SetWidth(rowRight)
        pinnedRule:SetWidth(rowRight)
        local firstArrowX=rowRight-arrowCount*20+2
        local upX=rowRight-(arrowCount==4 and 58 or 38)
        local edge=arrowCount==0 and rowRight or firstArrowX-6
        local function place(heading,visible,offset)
            local x=edge-heading:GetWidth()
            heading:SetPoint("TOPLEFT",x,gridHeaderY+(offset or 0))
            if visible then edge=x-8 end
            return x
        end
        enabledHeading:SetPoint("TOPLEFT",20,gridHeaderY)
        buffHeading:SetPoint("TOPLEFT",58,gridHeaderY+6)
        spellHeading:SetPoint("TOPLEFT",nameX,gridHeaderY)
        local keepX=place(keepHeading,hasKeepColumn)
        local keyX=place(keyHeading,hasKeyColumn)
        local rankX=place(rankHeading,true)
        local rankBadgeX=place(rankBadgeHeading,true)
        local dispelX=place(dispelHeading,hasDispelColumn,6)
        local nameWidth=(hasDispelColumn and dispelX or rankBadgeX)-nameX-12
        spellHeading:SetWidth(nameWidth)
        for _,row in ipairs(rows) do
            row:SetWidth(rowRight)
            row.label:SetWidth(nameWidth)
            F:ResizeRowNameTooltip(row.label)
            row.rankBadge:SetPoint("LEFT",row,"LEFT",rankBadgeX+(rankBadgeHeading:GetWidth()-row.rankBadge:GetWidth())/2,0)
            row.dispelReminders:SetPoint("LEFT",row,"LEFT",dispelX+(dispelHeading:GetWidth()-row.dispelReminders:GetWidth())/2,0)
            row.rank:SetPoint("LEFT",row,"LEFT",rankX,0)
            row.keybind:SetPoint("LEFT",row,"LEFT",keyX,0)
            row.keep:SetPoint("LEFT",row,"LEFT",keepX+(keepHeading:GetWidth()-row.keep:GetWidth())/2,0)
            row.top:SetPoint("LEFT",row,"LEFT",rowRight-78,0)
            row.up:SetPoint("LEFT",row,"LEFT",upX,0)
            row.down:SetPoint("LEFT",row,"LEFT",upX+20,0)
            row.bottom:SetPoint("LEFT",row,"LEFT",rowRight-18,0)
        end
    end
    scroll:HookScript("OnSizeChanged",function() panel:LayoutCombatColumns() end)
    overviewScroll:HookScript("OnSizeChanged",function() panel:LayoutCombatColumns() end)
    function panel:SelectCombatScope(scope)
        if InCombatLockdown()then return end
        local valid=false;for _,tab in ipairs(frameTabs)do if tab.scope==scope then valid=true end end
        if not valid then return end
        self:CancelCombatKeyCapture()
        self.combatScrolls=self.combatScrolls or {}
        self.combatScrolls[self.combatScope]=content.scroll:GetVerticalScroll()
        self.combatFrameScope=scope
        self.combatProfile=self.combatProfiles[scope]or 'friendly'
        self.combatScope=(scope=='target'or scope=='focus')and(scope..(self.combatProfile=='friendly'and 'Friendly'or ''))or scope
        self:UpdateCombatRows()
        content.scroll:SetVerticalScroll(math.min(self.combatScrolls[self.combatScope]or 0,math.max(0,content:GetHeight()-content.scroll:GetHeight())))
    end
    function panel:SelectCombatProfile(profile)
        local scope=self.combatFrameScope
        if InCombatLockdown()or(scope~='target'and scope~='focus')or(profile~='friendly'and profile~='enemy')then return end
        self.combatProfiles[scope]=profile;self:SelectCombatScope(scope)
        if F.testUI then F:RefreshTestUI() end
    end
    function panel:UpdateCombatRows()
        local enabled=F.db.combatClicks
        title:SetText(enabled and "Frame clicks" or "Combat Mode")
        summary:SetShown(enabled)
        overview:SetShown(not enabled)
        overviewScroll:SetShown(not enabled)
        overviewScroll.tableBacking:SetShown(not enabled)
        local profiles=self.combatFrameScope=='target'or self.combatFrameScope=='focus'
        local showKeys=F:CombatKeyUnit(self.combatScope)~=nil
        keyHeading:SetShown(showKeys)
        local extra=profiles and 26 or 0
        local mouseCount=F:CombatMouseButtonCount()
        local pinnedHeight=clickGridHeight(mouseCount)
        local ruleY=gridTop-pinnedHeight-4
        gridHeaderY=ruleY-38
        pinned:SetHeight(pinnedHeight)
        pinnedRule:SetPoint("TOPLEFT",0,ruleY)
        additionalTitle:SetPoint("TOPLEFT",tableChrome,"TOPLEFT",0,ruleY-12)
        countPicker:OverrideText(mouseCount.." buttons")
        countPicker:SetEnabled(not InCombatLockdown())
        for index,mouseRow in ipairs(mouseRows) do mouseRow:SetShown(index<=mouseCount) end
        tableChrome:SetPoint('TOPLEFT',chrome,'TOPLEFT',0,-extra)
        content.scroll:SetPoint('TOPLEFT',page,'TOPLEFT',0,ruleY-53-extra)
        chrome:SetShown(enabled);content.scroll:SetShown(enabled)
        scroll.tableBacking:SetShown(enabled)
        for _,tab in ipairs(frameTabs)do
            local selected=tab.scope==self.combatFrameScope
            tab:SetShown(enabled);F:SelectOptionsTab(tab,selected)
        end
        for index,tab in ipairs(profileTabs)do
            tab:SetShown(enabled and profiles)
            local parentTab=self.combatFrameScope=='focus' and frameTabs[5] or frameTabs[4]
            tab:ClearAllPoints();tab:SetPoint('TOPLEFT',parentTab,'BOTTOMLEFT',(index-1)*73,-4)
            F:SelectOptionsTab(tab,tab.profile==self.combatProfile)
        end
        local data=F:CombatDisplayRows(self.combatScope,true)
        lastEnabled=F:LastEnabledCombatIndex(data)
        local canReorder=not self.combatDispelsOnly and (self.combatSearch.query or "")=="" and #data>3
        local showEdgeArrows=canReorder and #data>10
        for index=#rows+1,#data do createRow(index)end
        local hasKeep,hasDispel=false,false
        for index,row in ipairs(rows)do
            local value=data[index];row.data=value;row:SetShown(value~=nil and index>3)
            local capture=self.combatKeyCapture
            if capture and capture.row==row and (not value or capture.key~=value.key or capture.scope~=value.scope
                or not F:ValidateCombatKeybind(value.key,value.scope)) then self:CancelCombatKeyCapture() end
            if value then
                local group,config,frame=value.group,value.config,value.frame
                local canEnable=group and group.learned and not InCombatLockdown()
                local editable=canEnable and frame.enabled
                row.configured:SetShown(group~=nil and group.itemPlaceholder==true)
                row.number:SetText(index>3 and index-3 or "")
                row.label:SetText(group and(group.name..(group.pet and " (pet)"or ""))or(value.modifier:upper().." - assign an ability below"))
                local effects=group and group.effects
                local dispel=index>3 and effects and (effects.cleanse or effects.purge)
                hasDispel=hasDispel or not not dispel

                local autoCure=value.scope=="self" and group and group.curePriority and not group.baseKey and not group.buff
                row.dispelReminders:SetShown(not not dispel)
                row.dispelReminders:SetChecked(dispel and frame.dispelReminders~=false)
                row.dispelReminders:SetEnabled(canEnable==true and dispel and (editable or autoCure) or false)
                row.label:SetWidth(spellHeading:GetWidth())
                F:ResizeRowNameTooltip(row.label)
                if group and group.itemPlaceholder then F:CenterItemPlaceholder(row,nameX,showEdgeArrows and row.top or row.up) end
                local selectedRank=group and not group.itemPlaceholder and F:CombatChosenRank(group,value.scope)
                row.icon:SetTexture(group and(group.itemPlaceholder and F.itemsIcon or C_Spell.GetSpellTexture(selectedRank or group.ranks[1].id))or "Interface\\Icons\\INV_Misc_QuestionMark")
                row.icon:SetDesaturated(not(group and group.learned))
                row:SetAlpha(group and group.learned and frame.enabled and 1 or .5)
                row:EnableMouse(group~=nil)
                row.enabled:SetShown(group~=nil);row.enabled:SetChecked(frame and frame.enabled);row.enabled:SetEnabled(canEnable==true)
                row.deadOnly:SetShown(group~=nil and group.deadTarget==true)
                local binding=group and config.bindings[value.scope]or value.modifier
                local alwaysOutOfCombat=F:CombatModifierInBuffMode(group,binding)
                local supportsOutOfCombat=F:CombatSupportsOutOfCombat(group)
                row.alwaysOutOfCombat:SetShown(alwaysOutOfCombat)
                row.outOfCombat:SetShown(supportsOutOfCombat and not alwaysOutOfCombat)
                row.outOfCombat:SetChecked(supportsOutOfCombat and frame.outOfCombat==true)
                row.outOfCombat:SetEnabled(editable==true and supportsOutOfCombat)
                local ranked=group~=nil and group.hasRanks==true
                row.rank:SetShown(ranked);row.rank:SetEnabled(editable==true and ranked)
                row.rankBadge:SetShown(ranked and index>3)
                row.rankBadge:SetChecked(frame and frame.showRankBadge==true)
                row.rankBadge:SetEnabled(editable==true and ranked)
                if ranked then
                    local rankLabel="Highest"
                    if frame.rankID then for _,rank in ipairs(group.ranks)do if rank.id==frame.rankID then rankLabel=rank.label end end end
                    row.rank:SetDefaultText(rankLabel)
                    if row.rank.GenerateMenu then row.rank:GenerateMenu()end
                end
                local canBind=showKeys and editable and F:CanBindCombatRow(group,value.scope)
                row.keybind:SetShown(showKeys and group~=nil and not group.itemPlaceholder)
                row.keybind:SetEnabled(canBind==true);row.keybind:SetAlpha(canBind and 1 or .35)
                syncKeybindLabel(row)
                local keep=F:CombatStockEntry(group,value.scope,selectedRank)
                row.keepEntry=keep
                hasKeep=hasKeep or keep~=nil;row.keep:SetShown(keep~=nil);row.keep:SetEnabled(editable==true and keep~=nil);row.keep:SetChecked(keep and F:KeepsEntry(keep))
                local movable=group~=nil and index>3 and canReorder
                row.up:SetShown(movable);row.down:SetShown(movable)
                row.top:SetShown(movable and showEdgeArrows);row.bottom:SetShown(movable and showEdgeArrows)
                row.up:SetEnabled(editable==true and index>4);row.top:SetEnabled(editable==true and index>4)
                row.down:SetEnabled(editable==true and index<lastEnabled);row.bottom:SetEnabled(editable==true and index<lastEnabled)
                for _,button in ipairs({row.top,row.up})do button:SetAlpha(editable and index>4 and 1 or .4)end
                for _,button in ipairs({row.down,row.bottom})do button:SetAlpha(editable and index<lastEnabled and 1 or .4)end
            end
        end
        local catalogue=F.combatCatalogue or {}
        for _,entry in ipairs(clickGrid) do
            local assignment=F:CombatClickAssignment(self.combatScope,entry.modifier,entry.mouse)
            local group=assignment and assignment.action=="spell" and catalogue[assignment.key]
            local label="Unassigned"
            if assignment then
                if assignment.action=="target" then label="Target unit"
                elseif assignment.action=="menu" then label="Open unit menu"
                elseif assignment.action=="spell" then
                    label=group and group.name or "Unavailable spell"
                    if group and group.hasRanks then
                        if assignment.rankID then
                            for _,rank in ipairs(group.ranks) do
                                if rank.id==assignment.rankID then label=label.." - "..rank.label;break end
                            end
                        else label=label.." - Highest" end
                    end
                end
            end
            entry.cell:OverrideText(label)
            entry.cell:SetEnabled(not InCombatLockdown())
            local spellID=assignment and assignment.rankID
            if group and not spellID then
                for _,rank in ipairs(group.ranks) do if rank.learned then spellID=rank.id;break end end
            end
            entry.icon:SetShown(group~=nil and spellID~=nil)
            if group and spellID then entry.icon:SetTexture(C_Spell.GetSpellTexture(spellID)) end
            local badge
            if group and group.hasRanks and assignment.rankID and assignment.showRankBadge~=false then
                for _,rank in ipairs(group.ranks) do
                    if rank.id==assignment.rankID then
                        badge=rank.label:match("[Rr]ank%s*(%d+)")
                        break
                    end
                end
            end
            entry.iconBadge:SetText(badge and ("R"..badge) or "")
            entry.iconBadge:SetShown(badge~=nil)
        end
        keepHeading:SetShown(hasKeep);F:SizeOptionsContent(content,math.max(1,#data-3)*rowStep)
        dispelHeading:SetShown(hasDispel)
        hasKeyColumn,hasKeepColumn,hasDispelColumn=showKeys,hasKeep,hasDispel
        arrowCount=showEdgeArrows and 4 or (canReorder and 2 or 0)
        scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(),math.max(0,content:GetHeight()-scroll:GetHeight())))
        self:LayoutCombatColumns()
    end
    panel.combatFrameTabs=frameTabs
    panel.combatOverview=overview
    panel.enableCombatMode=enable
    panel.combatProfileTabs=profileTabs
    panel.combatPinned=pinned
    panel.combatClickGrid=clickGrid
    panel.combatMouseRows=mouseRows
    panel.combatRows,panel.combatContent=rows,content
    panel.syncers[#panel.syncers+1]=function()panel:UpdateCombatRows()end
end
