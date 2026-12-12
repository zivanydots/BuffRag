local _, F = ...
function F:CreateBuffList(panel,page)
    self:AddPrimaryOptionsHeading(page,"Buff order and targets",0,0)
    self:FlexName(self:AddOptionsText(page,"Choose which buffs appear on each frame and set their casting order.",0,-30,950))
    local content=self:CreateTableBody(page,90,8)
    panel.buffContent=content
    local hasKeep=false
    for _,entry in ipairs(self.catalogue) do
        if not entry.stockOnly and (entry.stone or entry.keepKey) then hasKeep=true; break end
    end
    panel.hasKeepColumn=hasKeep
    local hasOptions=false
    for _,entry in ipairs(self.catalogue) do if entry.kind=="poison" then hasOptions=true; break end end
    local hasEarly=false
    for _,entry in ipairs(self.catalogue) do if self:SupportsEarlyReapply(entry) then hasEarly=true; break end end
    local reorderX,columnStep=1029,self.optionCheckboxSpacing
    local lastCheckboxX=reorderX-columnStep-(32-18)/2
    local priorityX=lastCheckboxX-(hasKeep and columnStep or 0)
    local scopeX=priorityX-4*columnStep
    local optionWidth=hasOptions and 216 or (hasEarly and 100 or 0)
    local nameWidth=scopeX-136-optionWidth
    local earlyX=scopeX-100
    local function column(label,x,y,bypassShift)
        local heading=self:AddOptionsText(page,label,x-6,y or -64,columnStep)
        self:StyleOptionsTableHeading(heading)
        heading:SetWidth(columnStep)
        heading:SetJustifyH("CENTER")
        F:FlexColumn(heading,bypassShift)
        return heading
    end
    self:StyleOptionsTableHeading(self:AddOptionsText(page,"Queue",19,-64,60)):SetJustifyH("CENTER")
    local bypassHeading=self:AddOptionsText(page,"Bypass Q",62,-64,66)
    self:StyleOptionsTableHeading(bypassHeading)
    bypassHeading:SetJustifyH("CENTER")
    local nameHeading=self:AddOptionsText(page,"Buff / Ability",90,-64,nameWidth+34-columnStep)
    self:StyleOptionsTableHeading(nameHeading)
    nameHeading:SetJustifyH("CENTER")
    self:FlexName(nameHeading,columnStep)
    self.flexNames[#self.flexNames].content=content
    if hasEarly then
        local heading=self:AddOptionsText(page,"Reapply early",earlyX,-64,90)
        self:StyleOptionsTableHeading(heading)
        heading:SetJustifyH("CENTER")
        self:FlexColumn(heading)
    end
    for index,label in ipairs({"Self","Party","Raid","Target","Focus"}) do column(label,scopeX+(index-1)*columnStep) end
    if hasKeep then panel.keepHeading=column("Keep\nin bag",lastCheckboxX,-54) end
    local rows={}
    local search=F:CreateListSearch(page,function() panel:UpdateBuffRows();content.scroll:SetVerticalScroll(0) end)
    panel.buffSearch=search
    local function move(source,to)
        local from
        for index,key in ipairs(F.db.priority) do if key==source then from=index end end
        if from and to and from~=to then
            table.remove(F.db.priority,from); table.insert(F.db.priority,to,source)
            F.db.selfPriority=F:CopySettings(F.db.priority)
        end
    end
    local function createRow(index)
        local row=CreateFrame("Frame",nil,content)
        row.listContent=content
        row:SetPoint("TOPLEFT",0,-(index-1)*38); row:SetSize(970,36)
        row:EnableMouse(true); row:RegisterForDrag("LeftButton")
        F:StyleOptionsTableRow(row,index)
        row.number=row:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); row.number:SetPoint("LEFT",6,0)
        row.number:SetText(index)
        if hasEarly then
            row.early=CreateFrame("DropdownButton",nil,row,"WowStyle1DropdownTemplate")
            row.early:SetPoint("LEFT",earlyX,0);row.early:SetSize(90,26)
            row.early:SetupMenu(function(_,root)
                for value=0,5 do
                    local minutes=value
                    local label=minutes==0 and "Off" or (minutes.." min")
                    root:CreateRadio(label,function() return F.db.reapplyEarly[row.key]==minutes end,
                        function() F:SetBuffReapplyEarly(row.key,minutes) end)
                end
            end)
            row.early:SetScript("OnEnter",function()
                GameTooltip:SetOwner(row.early,"ANCHOR_RIGHT");GameTooltip:SetText("Reapply before expiry")
                local stone=F.spells[row.key] and F.spells[row.key].kind=="stoneWeapon"
                GameTooltip:AddLine(stone
                    and "Choose how many minutes before the weapon effect expires its icon returns in Buff Mode. Use a carried stone or create one if needed. Off waits until the effect is missing."
                    or "Choose how many minutes before this buff expires its icon returns in Buff Mode. The icon can then be clicked or used by its queue. Off waits until the buff is missing.",.8,.8,.8,true)
                GameTooltip:Show()
            end)
            row.early:SetScript("OnLeave",function() GameTooltip:Hide() end)
        end
        row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetPoint("LEFT",90,0); row.icon:SetSize(26,26)
        row.label=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.label:SetPoint("LEFT",124,0)
        row.label:SetWidth(nameWidth-columnStep); row.label:SetJustifyH("LEFT")
        row.configured=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        row.configured:SetText("Configured in Bag Items tab")
        if hasOptions then


            row.extra=CreateFrame("DropdownButton",nil,row,"WowStyle1DropdownTemplate")
            row.extra:SetPoint("LEFT",scopeX-220,0); row.extra:SetSize(148,26)
            row.extra:SetDefaultText("Choose hand")
            row.extra:SetupMenu(function(_,root)
                for _,choice in ipairs(F.handChoices) do
                    local value=choice[2]
                    root:CreateRadio(choice[1],function() return (F.db.poisonHands[row.key] or "none")==value end,
                        function() F:SetPoisonHand(row.key,value) end)
                end
            end)
        end
        row.queue=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
        row.queue:SetPoint("LEFT",30,0)
        row.queue:SetScript("OnClick",function()
            if row.key=="items" then F:SetItemsEnabled(row.queue:GetChecked())
            else F:SetBuffQueue(row.key,row.queue:GetChecked()) end
        end)
        row.queue:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.queue,"ANCHOR_RIGHT")
            if row.key=="items" then
                GameTooltip:SetText("Enable Bag Items in Buff Mode")
                GameTooltip:AddLine("Turn all Bag Items actions in Buff Mode on or off together. Combat Mode has its own Bag Items switch.",.8,.8,.8,true)
            else
                GameTooltip:SetText("Standard queue")
                GameTooltip:AddLine(F:QueueHelp(),.8,.8,.8,true)
            end
            GameTooltip:Show()
        end)
        row.queue:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row.collapseItems=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
        row.collapseItems:SetPoint("LEFT",earlyX,0)
        row.collapseItems.text:SetText("One icon")
        row.collapseItems:SetScript("OnClick",function()
            F:SetCollapseBagItems(row.collapseItems:GetChecked())
        end)
        row.collapseItems:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.collapseItems,"ANCHOR_RIGHT")
            GameTooltip:SetText("Collapse Bag Items")
            GameTooltip:AddLine("Always show one bag icon for this frame's Bag Items. They also combine automatically when the icon limit is exceeded. Left-click uses the next queued item; right-click opens a list of enabled items to choose from.",.8,.8,.8,true)
            GameTooltip:Show()
        end)
        row.collapseItems:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row.scopes={}
        for column,scope in ipairs({"self","party","raid","target","focus"}) do
            local key=scope
            local check=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
            check:SetPoint("LEFT",scopeX+(column-1)*columnStep,0)
            check:SetScript("OnClick",function() F:SetBuffScope(row.key,key,check:GetChecked()) end)
            F:SetScopeTooltip(check,key)
            row.scopes[key]=check
        end
        row.priority=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
        row.priority:SetPoint("LEFT",74,0)
        row.priority:SetScript("OnClick",function() F:SetBuffPriority(row.key,row.priority:GetChecked()) end)
        row.priority:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.priority,"ANCHOR_RIGHT"); GameTooltip:SetText("Bypass queue")
            GameTooltip:AddLine(F:PriorityHelp(),.8,.8,.8,true); GameTooltip:Show()
        end)
        row.priority:SetScript("OnLeave",function() GameTooltip:Hide() end)
        if hasKeep then
            row.keep=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
            row.keep:SetPoint("LEFT",lastCheckboxX,0)
            row.keep:SetScript("OnClick",function() F:SetKeepInBag(row.key,row.keep:GetChecked()) end)
        end
        row.up=F:CreateReorderArrow(row,reorderX,-1,function() F:MoveBuff(index,-1) end)
        row.down=F:CreateReorderArrow(row,reorderX+26,1,function() F:MoveBuff(index,1) end)
        F:EnableRowReorder(row,content,rows,38,function() return row.key end,move,function() return row.available and not panel.buffSearching end)
        F:SetRowDetailTooltip(row,function(area)
            local entry=F.spells[row.key]
            if not entry then return end
            GameTooltip:SetOwner(area,"ANCHOR_RIGHT")
            if entry.kind=="items" then
                GameTooltip:SetText(entry.label)
                GameTooltip:AddLine("Items appear at this position. Configure each item on Bag Items.",.8,.8,.8,true)
            else
                local _,id=F:LearnedSpell(entry.ids)
                id=id or entry.ids[1]
                if id and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(id)
                else GameTooltip:SetText(entry.label) end
            end
            GameTooltip:Show()
        end)
        F:FlexName(row.label,columnStep);F:FlexRow(row)
        if row.early then F:FlexColumn(row.early)end
        for _,control in pairs(row.scopes)do F:FlexColumn(control)end
        if row.keep then F:FlexColumn(row.keep)end
        if row.extra then F:FlexColumn(row.extra)end
        rows[index]=row
    end
    function panel:UpdateBuffRows()
        bypassHeading:SetShown(F.db.bypassEnabled)
        local nameX=F.db.bypassEnabled and 168 or 124
        nameHeading:ClearAllPoints();nameHeading:SetPoint("TOPLEFT",page,"TOPLEFT",nameX-34,-64)
        local query=search.query or ""
        self.buffSearching=query~=""
        local visible={}
        for index,key in ipairs(F.db.priority) do
            local entry=F.spells[key]
            local _,id=F:LearnedSpell(entry.ids)
            local spellID=id or entry.ids[1]
            local info=self.buffSearching and spellID and C_Spell.GetSpellInfo(spellID)
            if query=="" or entry.label:lower():find(query,1,true) or (info and info.name:lower():find(query,1,true)) then
                visible[#visible+1]={key=key,index=index,id=id}
            end
        end
        for index=#rows+1,#visible do createRow(index) end
        for index,row in ipairs(rows) do
            local match=visible[index]
            local key=match and match.key
            row:SetShown(key~=nil)
            if key then
                row.key=key
                row.number:SetText(match.index)
                local entry=F.spells[key]
                local id=match.id
                local available=F:BuffAvailable(entry)
                local editable=available and not InCombatLockdown()
                local enabled=F:BuffRowEnabled(key)
                row.icon:ClearAllPoints();row.icon:SetPoint("LEFT",nameX-34,0)
                row.label:ClearAllPoints();row.label:SetPoint("LEFT",nameX,0)
                if row.early then
                    row.early:SetShown(F:SupportsEarlyReapply(entry))
                    row.early:SetEnabled(editable)
                    local minutes=F.db.reapplyEarly[key]
                    row.early:SetDefaultText(minutes>0 and (minutes.." min") or "Off")
                    if row.early.GenerateMenu then row.early:GenerateMenu() end
                end
                row.available=available
                row.label:SetText(entry.label)
                F:ResizeRowNameTooltip(row.label)
                if entry.kind=="items" then
                    F:CenterItemPlaceholder(row,nameX,row.up)
                    row.configured:SetPoint("RIGHT",row.collapseItems,"LEFT",-8,0)
                end
                local poisonItem=entry.kind=="poison" and F:PoisonItem(entry)
                row.icon:SetTexture(poisonItem and C_Item.GetItemIconByID(poisonItem) or (entry.kind=="items" and F.itemsIcon or C_Spell.GetSpellTexture(id or entry.ids[1])) or "Interface\\Icons\\INV_Misc_QuestionMark")
                row.icon:SetDesaturated(not available)
                row:SetAlpha(panel.dragBuffKey==key and .6 or (available and enabled and 1 or .5))
                row:EnableMouse(editable)
                row.configured:SetShown(entry.kind=="items")
                if row.extra then
                    row.extra:SetShown(entry.kind=="poison"); row.extra:SetEnabled(editable)
                    local label="Choose hand"
                    for _,choice in ipairs(F.handChoices) do if choice[2]==F.db.poisonHands[key] then label=choice[1] end end
                    row.extra:SetDefaultText(label)
                    if row.extra.GenerateMenu then row.extra:GenerateMenu() end
                end
                for scope,check in pairs(row.scopes) do
                    check:SetShown(entry.kind~="items" and not entry.buffStockOnly and (scope=="self" or not entry.selfOnly))
                    check:SetChecked(F.db.targetScopes[key][scope])
                    check:SetEnabled(editable)
                end
                if row.keep then
                    local repeatable=not entry.stockOnly and (entry.stone~=nil or entry.keepKey~=nil)
                    row.keep:SetShown(repeatable)
                    row.keep:SetChecked(F:KeepsEntry(entry))
                    row.keep:SetEnabled(editable and repeatable)
                end
                row.priority:SetShown(F.db.bypassEnabled and entry.kind~="items")
                row.queue:Show()
                row.collapseItems:SetShown(entry.kind=="items")
                row.collapseItems:SetChecked(F.db.collapseBagItems)
                row.collapseItems:SetEnabled(editable)
                row.queue:SetChecked(entry.kind=="items" and F.db.itemsEnabled or entry.kind~="items" and F.db.standardQueue[key]~=false)
                row.queue:SetEnabled(editable and (entry.kind=="items" or not entry.manual))
                row.priority:SetChecked(F.db.priorityBuffs[key])
                row.priority:SetEnabled(editable and not entry.manual)
                local movable=editable and not self.buffSearching
                row.up:SetEnabled(movable and index>1)
                row.down:SetEnabled(movable and index<#F.db.priority)
                row.up:SetAlpha(movable and index>1 and 1 or .4)
                row.down:SetAlpha(movable and index<#F.db.priority and 1 or .4)
            end
        end
        F:SizeOptionsContent(content,math.max(1,#visible*38))
    end
    panel.buffRows=rows
    panel.syncers[#panel.syncers+1]=function() panel:UpdateBuffRows() end
    panel:UpdateBuffRows()
end
