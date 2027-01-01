local _, F = ...


local lureItems={
    [6529]=true, [6530]=true, [6532]=true, [6533]=true,
    [6811]=true, [7307]=true, [268880]=true,
}
local lureSpells={[8087]=true,[8088]=true,[8089]=true,[8090]=true,[8532]=true,[9092]=true}
function F:FishingItemKind(id,spell)
    if id==19971 or spell==24302 then return "line" end
    if lureItems[id] or lureSpells[spell] then return "lure" end
end
function F:NormalizeItems(items)
    local result,seen={},{}
    for _,entry in ipairs(type(items)=="table" and items or {}) do
        local raw=type(entry)=="table" and entry.id
        local id=(type(raw)=="number" or type(raw)=="string") and tonumber(raw)
        if id and id>0 and id<=2147483647 and id==math.floor(id) and not seen[id] then
            local mode=(entry.buffMode=="spell" or entry.buffMode=="off") and entry.buffMode or "auto"
            local buffID=tonumber(type(entry.buffSpellID)=="number" and entry.buffSpellID or "")
            if buffID and (buffID<=0 or buffID>2147483647 or buffID~=math.floor(buffID)) then buffID=nil end
            result[#result+1]={id=id,enabled=entry.enabled~=false,queue=entry.queue~=false,party=entry.party==true,buffMode=mode,buffSpellID=buffID,
                buffVisible=entry.buffVisible==nil and entry.combat~=true or entry.buffVisible==true,
                buffName=type(entry.buffName)=="string" and entry.buffName or nil}; seen[id]=true
        end
    end
    return result
end
function F:IsCustomItemEquipment(id)
    if C_Item.IsEquippableItem then
        local equipment=C_Item.IsEquippableItem(id)
        if issecretvalue and issecretvalue(equipment) then return true end
        if equipment==true or equipment==1 then return true end
    end
    if C_Item.GetItemInfoInstant then
        local _,_,_,location=C_Item.GetItemInfoInstant(id)
        return type(location)=="string" and location~="INVTYPE_NON_EQUIP_IGNORE" and location:match("^INVTYPE_")~=nil
    end
    return false
end
function F:HasCustomItems()
    for _,entry in ipairs(self.db.items) do if entry.enabled then return true end end
    return false
end
function F:CustomItemCount(id)
    local count=C_Item.GetItemCount(id)
    if issecretvalue and issecretvalue(count) then return 0 end
    if count and count>0 then return count end
    return 0
end
function F:BagItemReady(id)
    local start,duration=C_Item.GetItemCooldown(id)
    if issecretvalue and (issecretvalue(start) or issecretvalue(duration)) then return false end
    if start==nil and duration==nil then return true end
    if type(start)~="number" or type(duration)~="number" then return false end


    return duration==0 or start==0 or start+duration<=GetTime()
end
function F:FishingPoleEquipped()
    local weapon=GetInventoryItemID and GetInventoryItemID("player",16)
    if (issecretvalue and issecretvalue(weapon)) or not weapon or not C_Item.GetItemInfoInstant then return false end
    local _,_,_,_,_,class,subclass=C_Item.GetItemInfoInstant(weapon)
    if issecretvalue and (issecretvalue(class) or issecretvalue(subclass)) then return false end
    return class==(Enum and Enum.ItemClass and Enum.ItemClass.Weapon or 2)
        and subclass==(Enum and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole or 20)
end


function F:WarnFishingPole(action)
    if not action or not (action.weaponBuff or action.mainHandItem) or self.testUI then return end
    local now=GetTime()
    if self.lastPoleWarning and now-self.lastPoleWarning<5 then return end
    if not self:FishingPoleEquipped() then return end
    if action.mainHandItem and self:DefaultCustomItemUseOn(action.mainHandItem)~="mainhand" then return end
    self.lastPoleWarning=now

    local setup="Buffing your fishing pole?"
    local punchline="What are you trying to catch, Ragnaros?"
    self:Print(setup.." "..punchline)
    local message=setup.."\n"..punchline
    local color=ChatTypeInfo and ChatTypeInfo.RAID_WARNING or {r=1,g=.28,b=0}
    if RaidWarningFrame and RaidWarningFrame.AddMessage then
        RaidWarningFrame:AddMessage(message,color,5)
    elseif RaidWarningFrame and RaidNotice_AddMessage then
        RaidNotice_AddMessage(RaidWarningFrame,message,color,5)
    elseif UIErrorsFrame then
        UIErrorsFrame:AddMessage(message,color.r,color.g,color.b)
    end
end
function F:WeaponCoatingSlotAvailable(slot)
    local weapon=GetInventoryItemID and GetInventoryItemID("player",slot)
    if not weapon or (issecretvalue and issecretvalue(weapon)) then return false end
    if C_Item.GetItemInfoInstant then
        local _,_,_,location=C_Item.GetItemInfoInstant(weapon)
        if location=="INVTYPE_SHIELD" or location=="INVTYPE_HOLDABLE" then return false end
    end
    return true
end
function F:WeaponCoatingActive(slot,fishing)
    local types=Enum and Enum.ItemEnchantType
    local slots=Enum and Enum.WeaponSlot
    if C_Item.GetWeaponEnchantInfo and types and types.Temporary~=nil and slots then
        local weaponSlot=slot==17 and slots.OffHand or slots.MainHand
        if weaponSlot==nil then return true end
        local list=C_Item.GetWeaponEnchantInfo(weaponSlot)
        if (issecretvalue and issecretvalue(list)) or type(list)~="table" then return true end
        for _,enchant in ipairs(list) do
            if issecretvalue and (issecretvalue(enchant) or issecretvalue(enchant.hasEnchant)
                or issecretvalue(enchant.enchantType)) then return true end
            if enchant.hasEnchant then
                if fishing=="line" then
                    if enchant.enchantType==types.Permanent and
                        ((issecretvalue and issecretvalue(enchant.enchantID)) or enchant.enchantID==2603) then return true end
                elseif enchant.enchantType==types.Temporary then
                    if fishing then self:ScheduleLureExpiry(enchant.timeLeft) end
                    return true
                end
            end
        end
        return false
    end
    if GetWeaponEnchantInfo and fishing~="line" then
        local main,timeLeft,_,_,off=GetWeaponEnchantInfo()
        local active=main
        if slot==17 then active=off end
        if fishing and not (issecretvalue and issecretvalue(active)) and active then self:ScheduleLureExpiry(timeLeft) end
        return (issecretvalue and issecretvalue(active)) or not not active
    end
    return false
end
function F:ScheduleLureExpiry(timeLeft)
    if (issecretvalue and issecretvalue(timeLeft)) or type(timeLeft)~="number" or timeLeft<=0 then return end

    local due=math.ceil(GetTime()+timeLeft/1000)
    if not self.earlyBuffNextAt or due<self.earlyBuffNextAt then self.earlyBuffNextAt=due end
end
function F:CustomItemData(id,unit,category)
    local name=C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    self.itemRequests=self.itemRequests or {}
    if not name and not self.itemRequests[id] and C_Item.RequestLoadItemDataByID then
        self.itemRequests[id]="pending"; C_Item.RequestLoadItemDataByID(id)
    end
    local entry=self:FindCustomItem(id)
    category=category or (entry and self:ItemCategory(entry))
    local fishing=category and category.fishing
    local slot=entry and (entry.useOn=="mainhand" and 16 or entry.useOn=="offhand" and 17)
    local weaponReady=not slot or self:WeaponCoatingSlotAvailable(slot)
    if fishing then weaponReady=self:FishingPoleEquipped() end
    local usable=not self:IsCustomItemEquipment(id) and weaponReady
    local count=self:CustomItemCount(id)
    local buffActive=usable and self:IsCustomItemBuffActive(id,name,unit or "player",fishing) or false
    local ready=usable and not buffActive and count>0 and self:BagItemReady(id)
    local status=buffActive and (slot and "Weapon coated" or "Buff active") or (not weaponReady and "No weapon" or (not usable and "Equipment unsupported" or (not name and (self.itemRequests[id]=="failed" and "Unknown item" or "Loading...")
        or (count==0 and "Not carried" or (ready and "Ready" or "Cooldown")))))
    if fishing and not weaponReady then status="No pole"
    elseif fishing and buffActive then status=fishing=="line" and "Line fitted" or "Lure active" end
    return {name=name or ("Item #"..id),count=count,ready=ready,usable=usable,status=status,buffActive=buffActive,
        hidden=fishing and (not usable or buffActive or count==0)}
end
function F:DefaultCustomItemUseOn(id)
    if self:FishingItemKind(id) or self:FishingItemKind(id,self:ItemUseSpellID(id)) then return "fishingpole" end
    if not C_Item.GetItemNameByID then return "auto" end
    local name=C_Item.GetItemNameByID(id)
    if (issecretvalue and issecretvalue(name)) or type(name)~="string" then return "auto" end
    name=name:lower()

    local stones={firestone=true,["greater firestone"]=true,["major firestone"]=true,
        spellstone=true,["greater spellstone"]=true,["major spellstone"]=true}
    if stones[name] then return "mainhand" end
    if name:match(" wizard oil$") or name:match(" mana oil$")
        or name:match(" sharpening stone$") or name:match(" weightstone$")
        or name:match("%f[%a]poison%s*[ivx]*$") then return "mainhand" end
    if (name:match(" oil$") or name:match(" weapon coating$") or name:match(" weapon polish$"))
        and C_Item.GetItemSpell then
        local ok,effect,spell=pcall(C_Item.GetItemSpell,id)
        if ok and not (issecretvalue and (issecretvalue(effect) or issecretvalue(spell)))
            and (effect or spell) then return "mainhand" end
    end
    return "auto"
end
function F:AddCustomItem(input)
    if InCombatLockdown() then return false,"Edit items outside combat." end
    local value=tostring(input or "")
    local id=tonumber(value:match("item:(%d+)") or value:match("^%s*(%d+)%s*$"))
    if not id or id<=0 or id>2147483647 or id~=math.floor(id) then return false,"Drop an item here, or paste its item link / ID." end
    if self:IsCustomItemEquipment(id) then return false,"Equipment is not supported. Add an item used from your bags." end
    for _,entry in ipairs(self.db.items) do if entry.id==id then return false,"That item is already in your list." end end
    local use=self:DefaultCustomItemUseOn(id)
    self.db.items[#self.db.items+1]={id=id,enabled=true,buffVisible=true,queue=use~="fishingpole",self=true,party=false,raid=false,target=false,focus=false,prioritySelected=false,buffMode="auto",useOn=use,cleanupRole='auto'}
    self.db.selfPriority=self:NormalizeSelfPriority(self.db.selfPriority)
    self:Refresh()
    return true
end
function F:MoveCustomItem(index,direction)
    if InCombatLockdown() or (direction~=-1 and direction~=1) then return end
    local entries=self.db.items; local other=index+direction
    if entries[index] and entries[other] then entries[index],entries[other]=entries[other],entries[index]; self:Refresh() end
end
function F:RemoveCustomItem(index)
    if InCombatLockdown() then return end
    if self.db.items[index] then table.remove(self.db.items,index); self:Refresh() end
end
function F:OpenMissingItemMenu(button)
    if InCombatLockdown() or self.testUI or button.buffKey~="items" or not button.customItem
        or not MenuUtil or not MenuUtil.CreateContextMenu then return end
    local id=button.customItem
    local function findMissingEntry()
        if InCombatLockdown() then return end
        local count=C_Item.GetItemCount(id)
        if (issecretvalue and issecretvalue(count)) or count~=0 then return end
        for index,entry in ipairs(self.db.items) do
            if entry.id==id and entry.enabled then return index,entry end
        end
    end
    if not findMissingEntry() then return end
    MenuUtil.CreateContextMenu(button,function(_,root)
        root:CreateTitle(button.buffName or "Bag Items")
        root:CreateButton("Disable item",function()
            local _,entry=findMissingEntry()
            if entry then entry.enabled=false;self:Refresh() end
        end)
        root:CreateButton("Remove from Bag Items",function()
            local index=findMissingEntry()
            if index then self:RemoveCustomItem(index) end
        end)
    end)
end
function F:CreateItemSlash(button)
    local slash=button.visual:CreateTexture(nil,"OVERLAY")
    slash:SetPoint("CENTER"); slash:SetColorTexture(1,.1,.1,1); slash:SetRotation(-math.pi/4)
    slash:Hide(); button.missingSlash=slash
end
function F:UpdateCustomItemVisual(button)
    local count=self:CustomItemCount(button.customItem)
    button.itemMissing=count==0
    button.texture:SetAlpha(count==0 and .4 or 1)
    button.text:SetText((button.poison or count>1 or count==0) and tostring(count) or "")
    button.missingSlash:SetSize(button:GetWidth()*1.2,2)
    button.missingSlash:SetShown(count==0)
end
function F:CreateItemsPage(panel,page)
    local function text(value,x,y,width)
        return F:AddOptionsText(page,value,x,y,width or 950)
    end
    F:AddPrimaryOptionsHeading(page,"Bag Items",0,0)
    local instructions="Choose modes and frames. Combat items skip the queue."
    local message=text(instructions,0,-30)
    F:FlexName(message)
    local messageTime
    local function showDropMessage(reason)
        message:SetText(reason and ("|cffff664d"..reason.."|r") or instructions)
        messageTime=reason and 4
    end



    local dropTarget=CreateFrame("Frame",nil,panel);dropTarget:SetAllPoints(panel)
    dropTarget:SetFrameLevel(panel:GetFrameLevel()+100);dropTarget:EnableMouse(false)
    panel.itemDropTarget=dropTarget
    local function drop()
        if InCombatLockdown() or panel.selectedTab~=2 then return end
        local kind,id=GetCursorInfo()
        if kind=="item" then
            local ok,reason=F:AddCustomItem(id)
            showDropMessage(reason)
            if ok then ClearCursor() end
            dropTarget:EnableMouse(false)
        end
    end
    dropTarget:SetScript("OnReceiveDrag",drop);dropTarget:SetScript("OnMouseDown",drop)
    dropTarget:SetScript("OnUpdate",function(_,elapsed)
        if messageTime then
            messageTime=messageTime-elapsed
            if messageTime<=0 then showDropMessage() end
        end
        dropTarget:EnableMouse(panel.selectedTab==2 and not InCombatLockdown() and GetCursorInfo()=="item")
    end)
    local tableTop=90
    local content=F:CreateTableBody(page,tableTop,8)
    panel.itemContent=content
    local cogX,columnStep=956,F.optionCheckboxSpacing
    local enabledX=30
    local combatX=enabledX+2*columnStep
    local iconX=combatX+60
    local priorityX=cogX-columnStep-(32-24)/2
    local queueX=priorityX-6*columnStep
    local statusX=queueX-76
    local nameWidth=statusX-iconX-34-10
    local function modeHeading(label,x,y)
        local heading=F:StyleOptionsTableHeading(text(label,x+(32-columnStep)/2,y,columnStep))
        heading:SetJustifyH("CENTER")
        return heading
    end
    modeHeading("Enabled",enabledX,-64)
    modeHeading("Buff\nMode",enabledX+columnStep,-54)
    local combatHeading=modeHeading("Combat\nMode",combatX,-54)
    local itemHeading=text("Item",iconX,-64,nameWidth+34)
    F:StyleOptionsTableHeading(itemHeading)
    itemHeading:SetJustifyH("CENTER")
    F:FlexName(itemHeading,columnStep,columnStep)
    F.flexNames[#F.flexNames].content=content
    F:FlexColumn(F:StyleOptionsTableHeading(text("Status",statusX,-64,65)),columnStep)
    F:AddCheckboxHeading(page,"Queue",queueX,-64,columnStep)
    F:AddFrameScopeHeadings(page,queueX+columnStep)
    local bypassHeading=F:AddCheckboxHeading(page,"Bypass Q",priorityX,-64)
    local hint=content.scroll:CreateFontString(nil,"OVERLAY","GameFontNormal")
    hint:SetText("Drop a bag item here.");hint:SetJustifyH("CENTER")
    hint:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",14,"")
    panel.itemDropHint=hint
    function panel:UpdateItemDropHint()
        local scroll=content.scroll
        local blankTop=math.max(0,(self.visibleBagItems or #F.db.items)*36-scroll:GetVerticalScroll())
        local height=scroll:GetHeight()-blankTop
        hint:SetShown(height>=30)
        if height>=30 then
            hint:ClearAllPoints();hint:SetPoint("TOP",page,"TOP",0,-tableTop-blankTop)
            hint:SetSize(page:GetWidth(),height)
        end
    end
    content.scroll:HookScript("OnVerticalScroll",function()panel:UpdateItemDropHint()end)
    content.scroll:HookScript("OnSizeChanged",function()panel:UpdateItemDropHint()end)
    local rows={}
    local search=F:CreateListSearch(page,function() panel:UpdateItemRows();content.scroll:SetVerticalScroll(0) end)
    panel.itemSearch=search
    local function createRow(index)
        local i=index
        local row=CreateFrame("Frame",nil,content); row:SetPoint("TOPLEFT",0,-(i-1)*36); row:SetSize(970,34)
        row.listContent=content
        F:StyleOptionsTableRow(row,i)
        row.number=row:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        row.number:SetPoint("LEFT",6,0); row.number:SetWidth(22); row.number:SetJustifyH("LEFT")
        for slot,column in ipairs({"enabled","buffVisible","combat"}) do
            row[column]=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
            row[column]:SetPoint("LEFT",enabledX+(slot-1)*columnStep,0)
        end
        row:EnableMouse(true)
        row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(26,26)
        row.name=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.name:SetWidth(nameWidth); row.name:SetJustifyH("LEFT")
        F:SetRowDetailTooltip(row,function(area)
            local entry=F.db.items[row.itemIndex]
            if not entry then return end
            GameTooltip:SetOwner(area,"ANCHOR_RIGHT")
            if GameTooltip.SetItemByID then GameTooltip:SetItemByID(entry.id) else GameTooltip:SetText(F:CustomItemData(entry.id).name) end
            GameTooltip:Show()
        end)
        row.status=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.status:SetPoint("LEFT",statusX,0); row.status:SetWidth(65); row.status:SetJustifyH("LEFT")
        for slot,column in ipairs({"queue","self","party","raid","target","focus","priority"}) do
            local checkbox=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
            checkbox:SetPoint("LEFT",queueX+(slot-1)*columnStep,0)
            F:FlexColumn(checkbox,column~="priority" and columnStep or 0)
            row[column]=checkbox
        end
        for _,scope in ipairs({"self","party","raid","target","focus"}) do
            local key=scope
            local check=row[key]
            F:SetScopeTooltip(check,key)
            check:SetScript("OnClick",function()
                local entry=F.db.items[row.itemIndex]
                if InCombatLockdown() or not entry or (key~="self" and row.selfOnly) then return end
                entry[key]=check:GetChecked()
                F:Refresh()
            end)
        end
        row.priority:SetScript("OnClick",function()
            local entry=F.db.items[row.itemIndex]
            if not InCombatLockdown() and F.db.bypassEnabled and entry and not entry.combat and not row.manualOnly then entry.prioritySelected=row.priority:GetChecked(); F:Refresh() end
        end)
        local function queueTooltip(check,title,help)
            local entry=F.db.items[row.itemIndex]
            if row.manualOnly then help="Apply permanent fishing line manually."
            elseif entry and entry.combat then help="Combat items are for manual use. Untick Combat Mode to queue this item." end
            GameTooltip:SetOwner(check,"ANCHOR_RIGHT"); GameTooltip:SetText(title)
            GameTooltip:AddLine(help,.8,.8,.8,true); GameTooltip:Show()
        end
        row.priority:SetScript("OnEnter",function() queueTooltip(row.priority,"Bypass queue",F:PriorityHelp()) end)
        row.priority:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row.combat:SetScript("OnClick",function()
            local entry=F.db.items[row.itemIndex]
            if InCombatLockdown() or not entry then return end
            entry.combat=row.combat:GetChecked()==true
            if entry.combat then entry.queue=false; entry.prioritySelected=false end
            F:Refresh()
        end)
        F:SetCombatTooltip(row.combat)
        row.buffVisible:SetScript("OnClick",function()
            local entry=F.db.items[row.itemIndex]
            if InCombatLockdown() or not entry then return end
            entry.buffVisible=row.buffVisible:GetChecked()==true
            F:Refresh()
        end)
        row.buffVisible:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.buffVisible,"ANCHOR_RIGHT");GameTooltip:SetText("Enable in Buff Mode")
            GameTooltip:AddLine("Show this item on selected frames outside combat. You can also show it in Combat Mode.",.8,.8,.8,true)
            GameTooltip:Show()
        end)
        row.buffVisible:SetScript("OnLeave",function()GameTooltip:Hide()end)
        row.buff=CreateFrame("Button",nil,row,"UIPanelButtonTemplate"); row.buff:SetPoint("LEFT",cogX,0); row.buff:SetSize(24,24)
        local settingsIcon=row.buff:CreateTexture(nil,"OVERLAY")
        settingsIcon:SetAtlas("OptionsIcon-Brown")
        settingsIcon:SetSize(16,16); settingsIcon:SetPoint("CENTER")
        row.buff:SetScript("OnClick",function()
            local entry=F.db.items[row.itemIndex]
            if entry then F:OpenItemBuffEditor(entry.id) end
        end)
        row.buff:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.buff,"ANCHOR_RIGHT"); GameTooltip:SetText("Configure item modes, targets and effect detection"); GameTooltip:Show()
        end)
        row.buff:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row.queue:SetScript("OnEnter",function() queueTooltip(row.queue,"Standard queue",F:QueueHelp()) end)
        row.queue:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row.enabled:SetScript("OnClick",function()
            if not InCombatLockdown() and F.db.items[row.itemIndex] then F.db.items[row.itemIndex].enabled=row.enabled:GetChecked(); F:Refresh() end
        end)
        row.queue:SetScript("OnClick",function()
            local entry=F.db.items[row.itemIndex]
            if not InCombatLockdown() and entry and not entry.combat and not row.manualOnly then entry.queue=row.queue:GetChecked(); F:Refresh() end
        end)
        row.up=F:CreateReorderArrow(row,998,-1,function() F:MoveCustomItem(row.itemIndex,-1) end)
        row.down=F:CreateReorderArrow(row,1024,1,function() F:MoveCustomItem(row.itemIndex,1) end)
        row.remove=CreateFrame("Button",nil,row,"UIPanelButtonTemplate"); row.remove:SetSize(24,24); row.remove:SetPoint("LEFT",1054,0); row.remove:SetText("X")
        row.remove:SetScript("OnClick",function() F:RemoveCustomItem(row.itemIndex) end)
        row.remove:SetScript("OnEnter",function() GameTooltip:SetOwner(row.remove,"ANCHOR_RIGHT"); GameTooltip:SetText("Remove item"); GameTooltip:Show() end)
        row.remove:SetScript("OnLeave",function() GameTooltip:Hide() end)

        F:EnableRowReorder(row,content,rows,36,function() return F.db.items[row.itemIndex] and F.db.items[row.itemIndex].id end,function(id,to)
            local from
            for position,item in ipairs(F.db.items) do if item.id==id then from=position; break end end
            to=math.min(#F.db.items,to)
            if from and from~=to then table.insert(F.db.items,to,table.remove(F.db.items,from)) end
        end,function() return row.itemIndex~=nil and not panel.itemSearching end)

        F:FlexRow(row);F:FlexName(row.name,columnStep,columnStep)
        F:FlexColumn(row.status,columnStep)
        for _,control in ipairs({row.buff,row.remove})do F:FlexColumn(control)end
        rows[i]=row
    end
    function panel:UpdateItemRows()
        bypassHeading:SetShown(F.db.bypassEnabled)
        combatHeading:SetShown(F.db.combatClicks)

        local nameStart=iconX-(F.db.combatClicks and 0 or columnStep)
        itemHeading:SetPoint("TOPLEFT",nameStart,-64)
        local query=search.query or ""
        self.itemSearching=query~=""
        local visible={}
        for index,entry in ipairs(F.db.items) do
            local category=F:ItemCategory(entry)
            local data=F:CustomItemData(entry.id,"player",category)
            if query=="" or data.name:lower():find(query,1,true) or tostring(entry.id):find(query,1,true) then
                visible[#visible+1]={entry=entry,index=index,data=data,category=category}
            end
        end
        self.visibleBagItems=#visible
        for index=#rows+1,#visible do createRow(index) end
        F:SizeOptionsContent(content,math.max(108,#visible*36))
        self:UpdateItemDropHint()
        for index,row in ipairs(rows) do
            local match=visible[index]
            local entry=match and match.entry
            row.itemIndex=match and match.index
            row:SetShown(entry~=nil)
            if entry then
                row.icon:SetPoint("LEFT",nameStart,0)
                row.name:SetPoint("LEFT",nameStart+34,0)
                row.number:SetText(match.index)
                local data=match.data
                row.manualOnly=match.category.fishing=="line"
                local queuesEnabled=not row.manualOnly and not entry.combat and not InCombatLockdown()
                local queueAlpha=queuesEnabled and 1 or .35
                row.selfOnly=match.category.selfOnly
                row.enabled:SetChecked(entry.enabled); row.queue:SetChecked(not row.manualOnly and not entry.combat and entry.queue)
                row.self:SetChecked(entry.self~=false)

                for _,scope in ipairs({"party","raid","target","focus"}) do
                    local check=row[scope]
                    check:SetChecked(not row.selfOnly and entry[scope]==true)
                    check:SetEnabled(not row.selfOnly and not InCombatLockdown())
                    check:SetAlpha(row.selfOnly and .35 or 1)
                end
                row.queue:SetEnabled(queuesEnabled)
                row.queue:SetAlpha(queueAlpha); row.priority:SetAlpha(queueAlpha)
                row.priority:SetChecked(not row.manualOnly and not entry.combat and entry.prioritySelected==true); row.priority:SetEnabled(queuesEnabled)
                row.priority:SetShown(F.db.bypassEnabled)
                row.buffVisible:SetChecked(entry.buffVisible==true);row.buffVisible:SetEnabled(not InCombatLockdown())
                row.combat:SetShown(F.db.combatClicks); row.combat:SetChecked(entry.combat==true); row.combat:SetEnabled(not InCombatLockdown())
                row.name:SetText(data.name); row.status:SetText(data.status..(data.count>0 and (" ("..data.count..")") or ""))
                F:ResizeRowNameTooltip(row.name)
                row.icon:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(entry.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
                row.up:SetEnabled(not self.itemSearching and index>1); row.down:SetEnabled(not self.itemSearching and index<#F.db.items)
                row.up:SetAlpha(index>1 and 1 or .4); row.down:SetAlpha(index<#F.db.items and 1 or .4)
                row:SetAlpha(entry.enabled and 1 or .5)
            end
        end
    end
    panel.itemRows=rows
    self:CreateItemBuffEditor(panel)
    panel.syncers[#panel.syncers+1]=function() panel:UpdateItemRows(); showDropMessage() end
    panel:UpdateItemRows()
end
