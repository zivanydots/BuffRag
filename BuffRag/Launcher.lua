local _, F = ...

function F:ToggleOptions()
    if not self.db or not self.options then return end
    if InCombatLockdown() then self:Print("Settings are available out of combat."); return end
    if self.options:IsShown() then self:RequestOptionsClose()
    else self.options:Show() end
end

function F:OpenOptions()
    if not self.db or not self.options then return end
    if InCombatLockdown() then self:Print("Settings are available out of combat."); return end
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() and HideUIPanel then HideUIPanel(InterfaceOptionsFrame) end
    if self.options:IsShown() then self.options:Raise()
    else self.options:Show() end
end

function F:LauncherTooltip(tooltip)
    tooltip:SetText("Buff Rag")
    tooltip:AddLine("Left Click: Open Settings",1,1,1)
    tooltip:AddLine("Middle Click: Disable Minimap Icon",1,1,1)
    tooltip:AddLine("Right Click: Switch profile",1,1,1)
    local function line(modifier,queue)
        if modifier=="off" then return queue..": frame modifier disabled" end
        return modifier:upper().." + left-click frame: "..queue
    end
    tooltip:AddLine(line(self.db.frameModifier,"standard queue"),1,1,1)
    local bypass=self:BypassModifier()
    if bypass then tooltip:AddLine(line(bypass,"bypass queue"),1,1,1) end
    if self.db.combatClicks then tooltip:AddLine("Combat: each frame has its own SHIFT / CTRL / ALT actions",1,.82,0)end
end

function F:SyncMinimapVisibility()
    if not self.minimapButton then return end
    local icons=LibStub("LibDBIcon-1.0")
    local enabled=self.db.minimapEnabled~=false
    BuffRagMinimapDB.hide=not enabled
    if self.minimapButton:IsShown()~=enabled then
        if enabled then icons:Show("BuffRag") else icons:Hide("BuffRag") end
    end
end

function F:DisableMinimapIcon()
    self.db.minimapEnabled=false
    BuffRagDB.minimapEnabled=false
    self:SyncMinimapVisibility()
    LibStub("LibDBIcon-1.0").tooltip:Hide()
    if self.options.minimapCheckbox then self.options.minimapCheckbox:SetChecked(false) end
    self:UpdateSaveButton()
end

function F:CreateLauncher()
    if self.minimapButton or self.addonOptionsPage then return end
                                                                              
                                               
    if type(BuffRagMinimapDB)~="table" then BuffRagMinimapDB={minimapPos=tonumber(self.db.minimapAngle) or 225} end
    local broker=LibStub("LibDataBroker-1.1"):NewDataObject("BuffRag",{
        type="launcher",label="Buff Rag",
        icon="Interface\\AddOns\\BuffRag\\Media\\Icon.tga",
        OnClick=function(owner,button)
            if button=="LeftButton" then F:OpenOptions()
            elseif button=="RightButton" then F:OpenProfileMenu(owner)
            elseif button=="MiddleButton" then F:DisableMinimapIcon() end
        end,
        OnTooltipShow=function(tooltip) F:LauncherTooltip(tooltip) end,
    })
    local icons=LibStub("LibDBIcon-1.0")
    icons:Register("BuffRag",broker,BuffRagMinimapDB)
    self.minimapButton=icons:GetMinimapButton("BuffRag")
    self.launcherBroker=broker
    self:SyncMinimapVisibility()

                                                                         
    local page=CreateFrame("Frame","BuffRagAddonOptions",UIParent)
    page.name="Buff Rag"; page:Hide()
    local gradient=page:CreateTexture(nil,"BACKGROUND")
    gradient:SetAllPoints(page); gradient:SetColorTexture(1,1,1,1)
    gradient:SetGradient("VERTICAL",CreateColor(.55,.30,0,.4),CreateColor(.55,.30,0,0))
    self.addonOptionsGradient=gradient
    local function label(value,size,point,relativePoint,x,y)
        local font=page:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        font:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size)
        font:SetTextColor(1,.82,0); font:SetText(value)
        font:SetPoint(point,page,relativePoint,x,y)
        return font
    end
    label("Buff Rag",64,"TOP","TOP",0,-70)
    label("Forever",30,"TOP","TOP",0,-145)
    local open=CreateFrame("Button","BuffRagOpenOptions",page,"UIPanelButtonTemplate")
    open:SetSize(170,30); open:SetPoint("CENTER",page,"CENTER",0,0); open:SetText("Open Options")
    open:SetScript("OnClick",function() F:OpenOptions() end)
    self.addonOptionsOpenButton=open
    label("/brag",52,"CENTER","CENTER",0,-125)
    label("curseforge.com/wow/addons/buffrag",22,"BOTTOM","BOTTOM",0,65)
    local bindingsPage=CreateFrame('Frame','BuffRagAddonKeybindings',UIParent)
    bindingsPage.name='Keybindings';bindingsPage.parent=page.name;bindingsPage:Hide()
    local heading=bindingsPage:CreateFontString(nil,'OVERLAY','GameFontNormalLarge')
    heading:SetPoint('TOPLEFT',24,-28);heading:SetText('Buff Rag Keybindings')
    local hint=bindingsPage:CreateFontString(nil,'OVERLAY','GameFontHighlight')
    hint:SetPoint('TOPLEFT',24,-60);hint:SetPoint('TOPRIGHT',bindingsPage,'TOPRIGHT',-40,-60)
    hint:SetJustifyH('LEFT')
    hint:SetText('Configure queue, Combat, and item shortcuts in Buff Rag. The self queue shortcut is also in WoW Keybindings.')
    local scroll=CreateFrame('ScrollFrame',nil,bindingsPage,'UIPanelScrollFrameTemplate')
    scroll:SetPoint('TOPLEFT',24,-100);scroll:SetPoint('BOTTOMRIGHT',-36,18)
    local content=CreateFrame('Frame',nil,scroll);content:SetSize(720,1);scroll:SetScrollChild(content)
    local listing={}
    function self:UpdateAddonKeybindingsPage()
        local lines={}
        local function add(value,heading) lines[#lines+1]={text=value,heading=heading} end
        local function display(key) return GetBindingText and GetBindingText(key) or key end
        local queue=self.bindingDraft and self.bindingDraft.keys or {GetBindingKey and GetBindingKey('CLICK BuffRagActivateButton:LeftButton')}
        local labels={}
        for _,key in ipairs(queue) do labels[#labels+1]=display(key) end
        add('Queues',true)
        add('Self-buff queue: '..(#labels>0 and table.concat(labels,' / ') or 'Not bound'))
        add('Standard frame queue: '..(self.db.frameModifier=='off' and 'Disabled' or self.db.frameModifier:upper()..' + click'))
        add('Bypass queue: '..(self.db.bypassEnabled and self.db.priorityModifier:upper()..' + click' or 'Disabled'))
        add('Combat frame clicks',true)
        local frameClicks={}
        local frameLabels={self='Self',party='Party',raid='Raid',targetFriendly='Target (friendly)',target='Target (enemy)',
            focusFriendly='Focus (friendly)',focus='Focus (enemy)'}
        for key,row in pairs(self.db.combatRows or {}) do
            local group=self.combatCatalogue and self.combatCatalogue[key]
            for scope,label in pairs(frameLabels) do
                local modifier=row.bindings and row.bindings[scope]
                local frame=row.frames and row.frames[scope]
                if frame and frame.enabled and (modifier=='shift' or modifier=='ctrl' or modifier=='alt') then
                    frameClicks[#frameClicks+1]=label..': '..modifier:upper()..' + click — '..(group and group.name or key)
                end
            end
        end
        table.sort(frameClicks)
        if #frameClicks==0 then add('None configured') else for _,line in ipairs(frameClicks) do add(line) end end
        add('Combat Target and Focus keys',true)
        local combat={}
        for key,row in pairs(self.db.combatRows or {}) do
            local group=self.combatCatalogue and self.combatCatalogue[key]
            for _,scope in ipairs({'targetFriendly','target','focusFriendly','focus'}) do
                local frame=row.frames and row.frames[scope]
                if frame and frame.keybind then
                    local name=group and group.name or key
                    local label=({targetFriendly='Target (friendly)',target='Target (enemy)',focusFriendly='Focus (friendly)',focus='Focus (enemy)'})[scope]
                    combat[#combat+1]=name..' — '..label..': '..display(frame.keybind)..(frame.enabled and '' or ' (disabled)')
                end
            end
        end
        table.sort(combat)
        if #combat==0 then add('None configured') else for _,line in ipairs(combat) do add(line) end end
        add('Bag item keys',true)
        local items={}
        for _,item in ipairs(self.db.items or {}) do
            for _,scope in ipairs({'self','party','raid','target','focus'}) do
                local binding=item.keybinds and item.keybinds[scope]
                if binding then
                    local name=C_Item.GetItemNameByID and C_Item.GetItemNameByID(item.id) or ('Item #'..item.id)
                    local label=({self='Self',party='Party (mouseover)',raid='Raid (mouseover)',target='Target',focus='Focus'})[scope]
                    items[#items+1]=name..' — '..label..': '..display(binding.key)
                        ..(self:ItemKeyScopeAvailable(item,scope) and '' or ' (inactive)')
                end
            end
        end
        table.sort(items)
        if #items==0 then add('None configured') else for _,line in ipairs(items) do add(line) end end
        local width=math.max(350,scroll:GetWidth()-30)
        local y=0
        for index,line in ipairs(lines) do
            if line.heading and index>1 then y=y+12 end
            local label=listing[index]
            if not label then
                label=content:CreateFontString(nil,'OVERLAY',line.heading and 'GameFontNormal' or 'GameFontHighlight')
                listing[index]=label
            end
            label:SetFontObject(line.heading and GameFontNormal or GameFontHighlight)
            label:ClearAllPoints();label:SetPoint('TOPLEFT',content,'TOPLEFT',0,-y)
            label:SetWidth(width);label:SetJustifyH('LEFT');label:SetText(line.text);label:Show()
            y=y+(line.heading and 30 or 23)
        end
        for index=#lines+1,#listing do listing[index]:Hide() end
        content:SetWidth(width);content:SetHeight(math.max(scroll:GetHeight(),y+12))
    end
    bindingsPage:SetScript('OnShow',function() F:UpdateAddonKeybindingsPage() end)
    self.addonKeybindingsPage=bindingsPage
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category=Settings.RegisterCanvasLayoutCategory(page,page.name)
        if Settings.RegisterCanvasLayoutSubcategory then
            self.addonKeybindingsCategory=Settings.RegisterCanvasLayoutSubcategory(category,bindingsPage,'Keybindings')
        end
        Settings.RegisterAddOnCategory(category)
        self.addonOptionsCategory=category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(page)
        InterfaceOptions_AddCategory(bindingsPage)
    end
    self.addonOptionsPage=page
end
