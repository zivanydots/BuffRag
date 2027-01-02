local _,F=...
local keyUnits={target='target',targetFriendly='target',focus='focus',focusFriendly='focus'}
local slots={'type','spell','item','macrotext'}
local contexts={'combat-friendly','combat-friendly-dead','combat-enemy','safe-friendly','safe-friendly-dead','safe-enemy'}
local targetCombat=table.concat({
    '[combat,@target,harm,nodead] combat-enemy',
    '[combat,@target,help,noharm,dead] combat-friendly-dead',
    '[combat,@target,help,noharm,nodead] combat-friendly',
},'; ')..'; '
local targetDriver=targetCombat..table.concat({
    '[combat] none',
    '[@target,harm,nodead] safe-enemy',
    '[@target,help,noharm,dead] safe-friendly-dead',
    '[@target,help,noharm,nodead] safe-friendly',
    'none',
},'; ')
local drivers={target=targetDriver,focus=targetDriver:gsub('@target','@focus')}
local targetDuel=targetCombat:gsub('%[combat,','[')..'none'
local duelDrivers={target=targetDuel,focus=targetDuel:gsub('@target','@focus')}

function F:CombatKeyUnit(scope)
    return keyUnits[scope]
end

function F:CanBindCombatRow(group,scope)
    local config=group and self.db.combatRows[group.key]
    local frame=config and config.frames and config.frames[scope]
    return keyUnits[scope] and self:CombatGroupVisible(group,scope) and group.learned and not group.itemPlaceholder and group.allowed[scope]
        and frame and frame.enabled and config.bindings[scope]=='icon'
end

function F:IsCombatKeyReserved(key,ignoreItems)
    if not ignoreItems and self:IsItemKeyReserved(key) then return true end
    for _,row in pairs(self.db.combatRows) do
        for scope in pairs(keyUnits) do
            local frame=row.frames and row.frames[scope]
            if frame and frame.keybind==key then return true end
        end
    end
    return false
end



function F:KeyBindingStatus(key)
    if not GetBindingAction then return end
    local action=GetBindingAction(key)
    local override=GetBindingAction(key,true)
    local external=override and override~='' and override~=action
        and not (self.combatKeyActionNames and self.combatKeyActionNames[override])
        and not (self.itemKeyActionNames and self.itemKeyActionNames[override])
    return action and action~='' and action or nil,external
end



function F:RememberKeyOverride(key,action)
    if not action then return end
    self.keyOverrideSets=self.keyOverrideSets or {}
    self.keyOverrideSets[key]=GetCurrentBindingSet()
end

function F:KeyOverrideMatches(key,expected,action)
    return expected==action and self.keyOverrideSets and self.keyOverrideSets[key]==GetCurrentBindingSet()
end

function F:CollectKeyOverride(confirmed,key,expected)
    local actual,external=self:KeyBindingStatus(key)
    if external then return false,'Another addon is using '..key..'. Choose another key before saving.' end
    if actual then
        if not self:KeyOverrideMatches(key,expected,actual) then
            return false,'WoW changed the binding for '..key..'. Set that key again before saving.'
        end
        confirmed[key]=actual
    end
    return true
end

function F:ValidateCombatKeybind(key,scope,chord,confirmedAction)
    if InCombatLockdown() or not self.db.combatClicks or not self:CanBindCombatRow(self.combatCatalogue[key],scope) then
        return false,'Choose an additional button on the Target or Focus tab.'
    end
    if not chord then return true end
    for _,staged in ipairs(self.bindingDraft and self.bindingDraft.keys or {}) do
        if staged==chord then return false,'That key is reserved for the Buff Rag queue.' end
    end
    if self:IsItemKeyReserved(chord) then return false,'That key is already assigned to a bag item.' end
    for other,config in pairs(self.db.combatRows) do
        local frame=config.frames and config.frames[scope]
        if other~=key and frame and frame.keybind==chord then return false,'That key is already assigned on this profile.' end
        for otherScope,unit in pairs(keyUnits) do
            local otherFrame=config.frames and config.frames[otherScope]
            if unit~=keyUnits[scope] and otherFrame and otherFrame.keybind==chord then
                return false,'That key is already assigned to the '..(unit=='target' and 'Target' or 'Focus')..' Frame.'
            end
        end
    end
    local action,external=self:KeyBindingStatus(chord)
    if external then return false,'Another addon is using this shortcut. Choose another key.' end
    if action=='CLICK BuffRagActivateButton:LeftButton' then return false,'That key is reserved for the Buff Rag queue.' end
    if action and action~=confirmedAction then
        local label=GetBindingName and GetBindingName(action) or action
        local display=GetBindingText and GetBindingText(chord) or chord
        return false,display..' is already bound to '..label..'. Press it again to confirm. Saving removes that WoW binding.',action
    end
    return true,nil,action
end

function F:SetCombatKeybind(key,scope,chord,confirmedAction)
    local valid,reason,action=self:ValidateCombatKeybind(key,scope,chord,confirmedAction)
    if not valid then return false,reason,action end
    local frame=self:CombatFrameSettings(key,scope)
    frame.keybind,frame.keybindOverride=chord,action
    self:RememberKeyOverride(chord,action)
    self:Refresh()
    return true
end

function F:CollectCombatKeyOverrides(queueKey)
    local confirmed,frames={},{}
    if not self.editingOptions then return confirmed,frames end
    for key,row in pairs(self.db.combatRows) do
        for scope in pairs(keyUnits) do
            local frame=row.frames and row.frames[scope]
            if frame and frame.keybind and frame.keybind~=queueKey and frame.keybindOverride then
                if self.db.combatClicks and self:CanBindCombatRow(self.combatCatalogue and self.combatCatalogue[key],scope) then
                    local ok,reason=self:CollectKeyOverride(confirmed,frame.keybind,frame.keybindOverride)
                    if not ok then return nil,reason end
                end
                frames[#frames+1]=frame
            end
        end
    end
    return confirmed,frames
end

function F:CollectCombatKeybind(bindings,candidate,square,unit)
    local safe=candidate.outOfCombat or candidate.cleanupOnly
    if not safe and candidate.allowDead and not candidate.combatRes then return end
    local context=(safe and 'safe-' or 'combat-')..(candidate.targetRule or 'friendly')..(candidate.allowDead and '-dead' or '')
    local routes=bindings[candidate.keybind] or {unit=unit}
    if routes.unit~=unit then return end
    routes[context]={action=candidate.action,icon=square,override=candidate.keybindOverride}
    bindings[candidate.keybind]=routes
end

local function createKeyButton(self,owner)
    local name='BuffRagCombatKey'..(#self.combatKeyPool+1)
    local button=CreateFrame('Button',name,owner,'SecureActionButtonTemplate,SecureHandlerStateTemplate')
    button:RegisterForClicks('AnyDown')
    button:SetAttribute('useOnKeyDown',true)
    button:SetAttribute('checkselfcast',false)
    button:SetAttribute('checkfocuscast',false)
    button:SetAttribute('_onstate-keycontext',[[
        self:SetAttribute('*type1',self:GetAttribute(newstate..'-type'))
        self:SetAttribute('*spell1',self:GetAttribute(newstate..'-spell'))
        self:SetAttribute('*item1',self:GetAttribute(newstate..'-item'))
        self:SetAttribute('*macrotext1',self:GetAttribute(newstate..'-macrotext'))
    ]])
    button:SetScript('PreClick',function(_,mouse)
        local route=button.routes and button.routes[button:GetAttribute('state-keycontext') or 'none']
        button.feedbackIcon=route and route.icon
        if button.feedbackIcon then F:BeginIconCast(button.feedbackIcon,mouse,false) end
    end)
    button:SetScript('PostClick',function(_,mouse)
        if button.feedbackIcon then F:EndIconCast(button.feedbackIcon,mouse,false) end
        button.feedbackIcon=nil
    end)
    self.combatKeyActionNames['CLICK '..name..':LeftButton']=true
    return button
end

function F:SyncCombatKeybinds(bindings)
    if InCombatLockdown() or not SetOverrideBindingClick or not ClearOverrideBindings then return end
    if not self.combatKeyOwner then
        if not next(bindings) then return end
        self.combatKeyOwner=CreateFrame('Frame',nil,UIParent)
        self.combatKeyPool,self.combatKeyActionNames,self.combatKeyAssignments={},{},{}
    end
    local keys={}
    for key,routes in pairs(bindings) do
        local action,external=self:KeyBindingStatus(key)
        if not external then
            for _,context in ipairs(contexts) do
                local route=routes[context]
                if route and action and not self:KeyOverrideMatches(key,route.override,action) then routes[context]=nil end
            end
            for _,context in ipairs(contexts) do
                if routes[context] then keys[#keys+1]=key;break end
            end
        end
    end
    table.sort(keys)
    local changed=#keys~=#self.combatKeyAssignments
    for index,key in ipairs(keys) do
        local button=self.combatKeyPool[index]
        if not button then button=createKeyButton(self,self.combatKeyOwner);self.combatKeyPool[index]=button end
        changed=changed or self.combatKeyAssignments[index]~=key
        local routes=bindings[key]
        for _,context in ipairs(contexts) do
            local action=routes[context] and routes[context].action
            for _,slot in ipairs(slots) do
                local attribute=context..'-'..slot
                local value=action and action[slot]
                if button:GetAttribute(attribute)~=value then button:SetAttribute(attribute,value) end
            end
        end
        button.routes=routes
        local driver=(self:IsDuelCombat() and duelDrivers or drivers)[routes.unit]
        local changedUnit=button.keyDriver~=driver
        if changedUnit then
            RegisterStateDriver(button,'keycontext',driver)
            button.keyDriver=driver
        end
        local state=(not changedUnit and button:GetAttribute('state-keycontext'))
            or (SecureCmdOptionParse and SecureCmdOptionParse(driver)) or 'none'
        for _,slot in ipairs(slots) do
            local attribute='*'..slot..'1'
            local value=button:GetAttribute(state..'-'..slot)
            if button:GetAttribute(attribute)~=value then button:SetAttribute(attribute,value) end
        end
    end
    if changed then
        ClearOverrideBindings(self.combatKeyOwner)
        for index,key in ipairs(keys) do SetOverrideBindingClick(self.combatKeyOwner,false,key,self.combatKeyPool[index]:GetName(),'LeftButton') end
        self.combatKeyAssignments=keys
    end
end

