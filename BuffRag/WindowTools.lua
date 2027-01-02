local _, F = ...
local bindingAction="CLICK BuffRagActivateButton:LeftButton"
function F:CaptureOptionsWheel(window)

    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel",function() end)
end
function F:SetOptionsTooltip(control,title,description)
    control:SetScript("OnEnter",function()
        GameTooltip:SetOwner(control,"ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(description,1,1,1,true)
        GameTooltip:Show()
    end)
    control:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
function F:CreateFloatingOptions(name,width,height)
    local window=CreateFrame("Frame",name,UIParent,"BackdropTemplate,SecureHandlerStateTemplate")
    window:SetAttribute("_onstate-combat",[[if newstate=="combat" then self:Hide() end]])
    RegisterStateDriver(window,"combat","[combat] combat; safe")
    window:SetSize(width,height)
    window:SetClampedToScreen(true)
    window:SetFrameStrata("DIALOG")
    window:SetToplevel(true)
    window:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    window:SetBackdropColor(.07,.07,.07,1)
    window:SetBackdropBorderColor(.44,.37,.23,1)
    window:SetMovable(true)
    function window:SavePosition()
        if type(BuffRagDB)~="table" then return end
        local point,_,relativePoint,x,y=self:GetPoint()
        if type(point)~="string" or type(relativePoint)~="string"
            or type(x)~="number" or type(y)~="number" then return end
        local position={point=point,relativePoint=relativePoint,x=x,y=y}
        BuffRagDB.floatingWindowPositions=BuffRagDB.floatingWindowPositions or {}
        BuffRagDB.floatingWindowPositions[name]=position
        if F.db~=BuffRagDB then
            F.db.floatingWindowPositions=F.db.floatingWindowPositions or {}
            F.db.floatingWindowPositions[name]=F:CopySettings(position)
        end
    end
    function window:MakeDraggable(region)
        region:EnableMouse(true)
        region:RegisterForDrag("LeftButton")
        region:SetScript("OnDragStart",function() self:StartMoving() end)
        region:SetScript("OnDragStop",function() self:StopMovingOrSizing();self:SavePosition() end)
    end
    window:MakeDraggable(window)
    self:CaptureOptionsWheel(window)
    window:SetScript("OnHide",function() window:StopMovingOrSizing() end)
    self.floatingOptions=self.floatingOptions or {}
    self.floatingOptions[#self.floatingOptions+1]=window
    window:HookScript("OnShow",function()
        if not InCombatLockdown() then window.wasOpenOutsideCombat=true end
    end)
    window:HookScript("OnHide",function()
        if not F.suspendingOptionsForCombat and not InCombatLockdown() then
            window.wasOpenOutsideCombat=false
        end
    end)
    window:Hide()
    return window
end
function F:HideOptionsForCombat()
    local panel=self.options
    self.resumeOptionsAfterCombat=(panel and panel:IsShown()) or self.editingOptions or self.resumeOptionsAfterCombat
    self.combatOptionsWasCollapsed=panel and panel.collapsed==true or false
    self.combatSavePromptOpen=self.awaitingOptionsDecision and self.savePrompt and self.savePrompt:IsShown() or false
    local hidden={}
    self.suspendingOptionsForCombat=true
    for _,window in ipairs(self.floatingOptions or {}) do
        if window:IsShown() or window.wasOpenOutsideCombat then
            hidden[#hidden+1]=window
            if window:IsShown() then window:Hide() end
        end
    end
    self.suspendingOptionsForCombat=nil
    self.combatHiddenWindows=#hidden>0 and hidden or nil
end
function F:RestoreOptionsAfterCombat()
    if InCombatLockdown() then return end
    local panel=self.options
    local reopen=self.resumeOptionsAfterCombat
    local collapsed=self.combatOptionsWasCollapsed
    local prompt=self.combatSavePromptOpen
    local windows=self.combatHiddenWindows or {}
    self.resumeOptionsAfterCombat=nil
    self.combatOptionsWasCollapsed=nil
    self.combatSavePromptOpen=nil
    self.combatHiddenWindows=nil
    if reopen and panel and not panel:IsShown() then panel:Show() end
    if reopen and panel and panel.collapsed~=collapsed then self:SetOptionsCollapsed(collapsed) end
    for _,window in ipairs(windows) do
        window:Show()
        if window.Sync then window:Sync() end
        if panel and window==panel.iconOptions then self:SetTestMode(window.mode) end
    end
    if prompt and reopen and panel and panel:IsShown() then self:RequestOptionsClose() end
end
function F:CreateDetailOptions(name,width,height)
    local window=self:CreateFloatingOptions(name,width,height)
    local icon=window:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",12,-9);icon:SetSize(26,26)
    local title=self:AddOptionsHeadingText(window,"",47,-15)
    title:SetWidth(width-95);title:SetJustifyH("LEFT")
    local line=window:CreateTexture(nil,"OVERLAY")
    line:SetPoint("TOPLEFT",12,-43);line:SetSize(width-24,1);line:SetColorTexture(1,.82,0,.35)
    local close=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    close:SetPoint("TOPRIGHT",-8,-9);close:SetSize(22,22);close:SetText("X")
    close:SetScript("OnClick",function() window:Hide() end)
    local ok=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    ok:SetPoint("BOTTOMRIGHT",-12,9);ok:SetSize(92,22);ok:SetText("OK")
    ok:SetScript("OnClick",function() window:Hide() end)
    window.detailIcon,window.detailTitle=icon,title
    return window,ok
end
function F:PositionFloatingOptions(window,panel,point,x,y)
    if window:IsShown() then window:Raise();return end
    window:SetScale(panel:GetScale())
    local saved=BuffRagDB and BuffRagDB.floatingWindowPositions and BuffRagDB.floatingWindowPositions[window:GetName()]
    if type(saved)=="table" and type(saved.point)=="string" and type(saved.relativePoint)=="string"
        and type(saved.x)=="number" and type(saved.y)=="number" then
        window:ClearAllPoints()
        window:SetPoint(saved.point,UIParent,saved.relativePoint,saved.x,saved.y)
        return
    end
    local centerX,centerY=panel:GetCenter()
    window:ClearAllPoints()
    if not centerX or not centerY then window:SetPoint("CENTER",UIParent,"CENTER");window:SavePosition();return end
    local ratio=panel:GetEffectiveScale()/window:GetEffectiveScale()
    if point=="TOP" then
        centerY=centerY-panel:GetHeight()/2
    elseif point=="RIGHT" then
        local left,top=panel:GetLeft(),panel:GetTop()
        if left and top then
            window:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",(left+panel:GetWidth()+x)*ratio,(top+y)*ratio)
            window:SavePosition()
            return
        end
    end
    window:SetPoint(point,UIParent,"BOTTOMLEFT",(centerX+x)*ratio,(centerY+y)*ratio)
    window:SavePosition()
end
local function currentKeys()
    return GetBindingKey and {GetBindingKey(bindingAction)} or {}
end
local function sameKeys(a,b)
    if #a~=#b then return false end
    for index,key in ipairs(a) do if key~=b[index] then return false end end
    return true
end
function F:BindingDirty()
    local draft=self.bindingDraft
    return draft~=nil and (draft.confirmed~=nil or not sameKeys(currentKeys(),draft.keys))
end

local function assignmentWarning(display,names)
    local prefix=display.." is assigned to "
    local labels=table.concat(names,", ")
    if #prefix+#labels<=64 then return prefix..labels.."." end
    local suffix=#names>1 and (" and "..(#names-1).." more") or ""
    local name=names[1]
    local room=math.max(4,64-#prefix-#suffix)
    if #name>room then


        name=name:sub(1,room-2):gsub("[^\128-\191][\128-\191]*$","").."..."
        if suffix=="" then return prefix..name end
    end
    return prefix..name..suffix.."."
end



local function queueKeyConflict(self,key)
    if not key then return end
    local action,external=self:KeyBindingStatus(key)
    local display=GetBindingText and GetBindingText(key,true) or key
    if external then return nil,display.." is controlled by another addon. Choose another key." end
    local ids,names,owners={},{},{}
    if action and action~=bindingAction then
        ids[1]="wow:"..action
        names[1]=GetBindingName and GetBindingName(action) or _G["BINDING_NAME_"..action] or action
    end
    for id,row in pairs(self.db.combatRows or {}) do
        for scope,frame in pairs(row.frames or {}) do
            if frame.keybind==key and self:CombatKeyUnit(scope) then
                local group=self.combatCatalogue and self.combatCatalogue[id]
                ids[#ids+1]="spell:"..id..":"..scope
                names[#names+1]=group and group.name or id
                owners[#owners+1]={frame=frame}
            end
        end
    end
    for _,item in ipairs(self.db.items or {}) do
        for scope,binding in pairs(item.keybinds or {}) do
            if binding.key==key then
                ids[#ids+1]="item:"..item.id..":"..scope
                names[#names+1]=C_Item.GetItemNameByID and C_Item.GetItemNameByID(item.id) or ("Item #"..item.id)
                owners[#owners+1]={bindings=item.keybinds,scope=scope}
            end
        end
    end
    if #ids==0 then return end

    table.sort(ids)
    local token=key.."\n"..GetCurrentBindingSet().."\n"..table.concat(ids,"\n")
    return token,assignmentWarning(display,names),owners
end
function F:StageBuffRagBinding(key,confirmation)
    if InCombatLockdown() or not self.editingOptions then return false,"Edit bindings outside combat." end
    local token,reason=queueKeyConflict(self,key)
    if reason and (not token or token~=confirmation) then return false,reason,token end
    local original,set=currentKeys(),GetCurrentBindingSet()
    local draft=self.bindingDraft
    local old=draft and draft.set==set and sameKeys(original,draft.original) and draft.keys or original
    local keys={}
    if key then
        keys[1]=key
        for index=2,#old do if old[index]~=key then keys[#keys+1]=old[index] end end
    end
    self.bindingDraft={keys=keys,set=set,original=original,confirmed=token}
    self:UpdateSaveButton()
    if self.options.UpdateBindingControl then self.options:UpdateBindingControl() end
    return true
end
local function writeBindings(unbind,queue)
    local set=GetCurrentBindingSet()
    local previous={}
    for key in pairs(unbind) do previous[key]=GetBindingAction(key) or "" end
    if queue then
        for _,key in ipairs(queue.keys) do previous[key]=GetBindingAction(key) or "" end
    end
    local function apply()
        for key in pairs(unbind) do
            if not SetBinding(key) then return false end
        end


        if queue then
            for _,key in ipairs(queue.keys) do
                if not SetBindingClick(key,"BuffRagActivateButton","LeftButton") then return false end
            end
        end
        return SaveBindings(set)~=false
    end
    local ok,saved=pcall(apply)
    if ok and saved then return true end



    local restored=true
    local function restore(key,action)
        local called,changed=pcall(SetBinding,key,action)
        if not called or not changed then restored=false end
    end
    for key,action in pairs(previous) do
        if action~=bindingAction and (GetBindingAction(key) or "")~=action then
            restore(key,action~="" and action or nil)
        end
    end
    if queue and not sameKeys(currentKeys(),queue.original) then
        for _,key in ipairs(queue.original) do
            if GetBindingAction(key)==bindingAction then restore(key) end
        end
        for _,key in ipairs(queue.original) do restore(key,bindingAction) end
    end
    if not restored then return false,"WoW couldn't restore all keybinds. Check your keybindings before retrying." end
    return false,"WoW couldn't save the keybind changes. Check your keybinds and try again."
end
function F:SaveOptionBindings()
    local draft=self:BindingDirty() and self.bindingDraft
    local queueKey=draft and draft.keys[1]
    local owners
    if draft then
        if GetCurrentBindingSet()~=draft.set or not sameKeys(currentKeys(),draft.original) then
            return false,"WoW changed the queue bindings. Set the shortcut again."
        end
        local token,reason,matches=queueKeyConflict(self,queueKey)
        if reason and not token then return false,reason end
        if token~=draft.confirmed then return false,"The key assignment changed. Set the shortcut again." end
        owners=matches
    end
    local confirmed,frames=self:CollectCombatKeyOverrides(queueKey)
    if not confirmed then return false,frames end
    local itemConfirmed,itemBindings=self:CollectItemKeyOverrides(queueKey)
    if not itemConfirmed then return false,itemBindings end
    for key,action in pairs(itemConfirmed) do
        if confirmed[key] and confirmed[key]~=action then return false,'A Combat and item shortcut share the same key.' end
        confirmed[key]=action
    end
    for _,binding in ipairs(itemBindings) do frames[#frames+1]=binding end
    local unbind={}
    for key in pairs(confirmed) do unbind[key]=true end
    local queue=draft and not sameKeys(draft.original,draft.keys) and draft
    if queue then
        for _,key in ipairs(queue.original) do unbind[key]=true end
        for _,key in ipairs(draft.keys) do
            local action=GetBindingAction(key)
            if confirmed[key] or (key~=queueKey and action~=bindingAction) then
                return false,"The buff shortcut changed. Set it again before saving."
            end
        end
    end
    if next(unbind) or queue then
        local ok,reason=writeBindings(unbind,queue)
        if not ok then return false,reason end
    end
    for _,frame in ipairs(frames) do frame.keybindOverride=nil end
    self.keyOverrideSets=nil
    self.bindingDraft=nil

    if owners and #owners>0 then
        for _,owner in ipairs(owners) do
            if owner.frame then owner.frame.keybind,owner.frame.keybindOverride=nil,nil
            else owner.bindings[owner.scope]=nil end
        end
        self:Refresh()
    end
    return true
end
function F:CreateBindingControls(panel,page,top)
    panel.keyboardHeading=F:AddOptionsHeading(page,"Self-buff queue keybind",0,top,440)
    local label=F:AddOptionsText(page,"",0,top-27,198)
    local description=F:AddOptionsText(page,"",0,top-77,428)
    local status=F:AddOptionsText(page,"",0,top-77,428)
    local capture=CreateFrame("Button","BuffRagSetBinding",page,"UIPanelButtonTemplate")
    capture:SetPoint("TOPLEFT",0,top-44);capture:SetSize(114,24)
    capture:EnableKeyboard(false)
    local idleLabel="Set key"
    local clear=CreateFrame("Button","BuffRagClearBinding",page,"UIPanelButtonTemplate")
    clear:SetPoint("TOPLEFT",120,top-44);clear:SetSize(76,24);clear:SetText("Clear")
    self:SetOptionsTooltip(clear,"Clear queue keys","Remove all shortcuts for the self-buff queue when you save.")
    local function setStatus(value,warning)
        status:SetText(value or "")
        status:SetTextColor(1,warning and .53 or .82,warning and .18 or 0)
        description:SetShown(not value)
    end
    function panel:UpdateBindingControl()
        local keys=F.bindingDraft and F.bindingDraft.keys or currentKeys()
        local labels={}
        for _,key in ipairs(keys) do labels[#labels+1]=GetBindingText and GetBindingText(key) or key end
        local bindingText=table.concat(labels," / ")
        local dirty=F:BindingDirty()
        label:SetText("Key: "..(keys[1] and bindingText or "Not bound")..(dirty and " (unsaved)" or ""))
        if keys[1] and label:GetUnboundedStringWidth()>label:GetWidth() then
            label:SetText("Key: "..(GetBindingText and GetBindingText(keys[1],true) or keys[1])..(#keys>1 and " +"..(#keys-1) or ""))
        end
        label:SetTextColor(1,dirty and .82 or 1,dirty and 0 or 1)
        idleLabel=keys[1] and "Change key" or "Set key"
        if not capture.capturing then capture:SetText(idleLabel) end
        local hint="In combat, the key is inactive. Choose a spell above to use it."
        if not F.db.combatClicks then
            hint="Enable Combat Mode to use this key in combat."
        elseif self.hasQueueChoices==false then
            hint="You haven't learned a self-buff you can use in combat yet."
        elseif F.db.combatQueueBuff and not self.queueChoiceName then
            hint="The selected combat spell is unavailable. Choose another spell."
        elseif self.queueChoiceName then
            hint="In combat, "..(keys[1] and "the same key casts " or "a bound key will cast ")..self.queueChoiceName.." on you."
        end
        description:SetText("Outside combat, the key applies your next queued buff or item.\n"..hint)
        if self.UpdateCombatQueueLink then self:UpdateCombatQueueLink(keys[1]~=nil) end
        local link=self.buffQueueKeybind
        if link then
            self.queueBindingHint="Key: "..(keys[1] and bindingText or "Not bound")..(dirty and " (unsaved)" or "")
            link:SetText(#labels>0 and "Keybind: "..bindingText or "Set keybind")
            if keys[1] and link.label:GetUnboundedStringWidth()>link.columnWidth then

                link:SetText(GetBindingText and GetBindingText(keys[1],true) or keys[1])
                if link.label:GetUnboundedStringWidth()>link.columnWidth then link:SetText("Keybind...") end
            end
            self.itemQueueKeybind:SetText(link:GetText())
        end
        capture:SetEnabled(not InCombatLockdown()); clear:SetEnabled(not InCombatLockdown() and #keys>0)
    end
    function panel:CancelBindingCapture()
        capture.capturing=false
        capture.confirmation,capture.confirmChord,capture.heldKey=nil,nil,nil
        capture:EnableKeyboard(false)
        setStatus(nil)
        capture:SetText(idleLabel)
    end
    capture:SetScript("OnClick",function()
        if InCombatLockdown() then return end
        if capture.capturing then panel:CancelBindingCapture();return end
        if panel.CancelCombatKeyCapture then panel:CancelCombatKeyCapture() end
        if panel.CancelItemKeyCapture then panel:CancelItemKeyCapture() end
        if panel.buffSearch then panel.buffSearch:ClearFocus() end
        if panel.combatSearch then panel.combatSearch:ClearFocus() end
        if panel.itemSearch then panel.itemSearch:ClearFocus() end
        capture.capturing=true; capture:EnableKeyboard(true); capture:SetPropagateKeyboardInput(false)
        capture:SetText("Cancel")
        setStatus("Press a key, optionally with Shift, Ctrl or Alt. Esc cancels.")
    end)
    capture:SetScript("OnKeyDown",function(_,pressed)
        if not capture.capturing then return end
        if InCombatLockdown() or pressed=="ESCAPE" then panel:CancelBindingCapture(); return end
        local key=GetConvertedKeyOrButton and GetConvertedKeyOrButton(pressed) or pressed
        if IsKeyPressIgnoredForBinding(key) or capture.heldKey==key then return end
        local chord=CreateKeyChordStringUsingMetaKeyState(key)
        if not chord or chord=="" then return end
        local token=capture.confirmChord==chord and capture.confirmation or nil
        local ok,reason,confirmation=F:StageBuffRagBinding(chord,token)
        if ok then panel:CancelBindingCapture();return end

        capture.heldKey=key
        capture.confirmChord,capture.confirmation=chord,confirmation
        if confirmation then reason=reason.."\nPress the same key again to reassign it on Save. Esc cancels." end
        setStatus(reason,true)
    end)
    capture:SetScript("OnKeyUp",function(_,pressed)
        local key=GetConvertedKeyOrButton and GetConvertedKeyOrButton(pressed) or pressed
        if capture.heldKey==key then capture.heldKey=nil end
    end)
    clear:SetScript("OnClick",function() panel:CancelBindingCapture(); F:StageBuffRagBinding(nil) end)
    capture:RegisterEvent("UPDATE_BINDINGS"); capture:RegisterEvent("PLAYER_REGEN_DISABLED")
    capture:SetScript("OnEvent",function(_,event)
        if capture.capturing then panel:CancelBindingCapture() end
        panel:UpdateBindingControl(); F:UpdateSaveButton()
    end)
    panel.bindingLabel,panel.bindingStatus,panel.bindingCapture=label,status,capture
    panel.bindingDescription=description
    panel.syncers[#panel.syncers+1]=function() panel:UpdateBindingControl() end
    panel:UpdateBindingControl()
end
function F:ApplyWindowScale()
    self:ApplyWindowSize(self.db.windowWidth,self.db.windowHeight)
end
function F:CreateResizeGrip(panel)
    local grip=CreateFrame("Button","BuffRagResizeGrip",panel.body)
    grip:SetSize(18,18); grip:SetPoint("BOTTOMRIGHT",-1,1)
    local artwork=grip:CreateTexture(nil,"OVERLAY")
    artwork:SetAllPoints(); artwork:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:EnableMouse(true)
    grip:SetScript("OnEnter",function()
        GameTooltip:SetOwner(grip,"ANCHOR_LEFT")
        GameTooltip:AddLine("Drag to resize the Buff Rag window.",1,1,1)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave",function() GameTooltip:Hide() end)
    function panel:StopResizing()
        self.resizeStart=nil; grip:SetScript("OnUpdate",nil)
    end
    grip:SetScript("OnMouseDown",function(_,button)
        if button~="LeftButton" or InCombatLockdown() then return end
        local x,y=GetCursorPosition()
        local scale=panel:GetEffectiveScale()
        panel.resizeStart={x=x,y=y,width=panel:GetWidth(),height=panel:GetHeight(),scale=scale,
            left=panel:GetLeft()*scale,top=panel:GetTop()*scale}
        grip:SetScript("OnUpdate",function()
            if InCombatLockdown() or not panel:IsShown()
                or (IsMouseButtonDown and not IsMouseButtonDown("LeftButton")) then panel:StopResizing(); return end
            local start=panel.resizeStart
            local cursorX,cursorY=GetCursorPosition()
            local dx=(cursorX-start.x)/start.scale
            local dy=(start.y-cursorY)/start.scale
            F:ApplyWindowSize(start.width+dx,start.height+dy,start)
        end)
    end)
    grip:SetScript("OnMouseUp",function() panel:StopResizing() end)
    panel.resizeGrip=grip
end
