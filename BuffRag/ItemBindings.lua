local _,F=...
local scopes={'self','party','raid','target','focus'}
local queueAction='CLICK BuffRagActivateButton:LeftButton'

function F:ItemKeyScopeAvailable(entry,scope,category)
    if not entry or not entry.enabled or not entry[scope]
        or not ((entry.buffVisible and self.db.itemsEnabled) or (entry.combat and self.db.combatClicks)) then return false end
    category=category or self:ItemCategory(entry)
    if category.selfOnly then return scope=='self' end
    if category.useOn=='enemy' then return scope=='target' or scope=='focus' end
    return true
end

function F:IsItemKeyReserved(key)
    for _,entry in ipairs(self.db.items or {}) do
        for _,binding in pairs(entry.keybinds or {}) do
            if binding.key==key then return true end
        end
    end
    return false
end

function F:ValidateItemKeybind(id,scope,key,confirmedAction)
    local entry=self:FindCustomItem(id)
    if InCombatLockdown() or not self:ItemKeyScopeAvailable(entry,scope) then return false,'Enable this target and an item mode first.' end
    if not key then return true end
    if type(key)~='string' or #key>48 or key:find('[%c|]') then return false,'Choose another key.' end
    for _,draft in ipairs(self.bindingDraft and self.bindingDraft.keys or {}) do
        if draft==key then return false,'That key is reserved for the Buff Rag queue.' end
    end
    if GetBindingAction and GetBindingAction(key)==queueAction then return false,'That key is reserved for the Buff Rag queue.' end
    if self:IsCombatKeyReserved(key,true) then return false,'That key is assigned to a Combat ability.' end
    for _,other in ipairs(self.db.items) do
        for otherScope,binding in pairs(other.keybinds or {}) do
            if binding.key==key and (other.id~=id or otherScope~=scope) then
                return false,'That key is already assigned to another bag item target.'
            end
        end
    end
    local action=GetBindingAction and GetBindingAction(key) or nil
    local override=GetBindingAction and GetBindingAction(key,true) or nil
    if override and override~='' and override~=action
        and not (self.combatKeyActionNames and self.combatKeyActionNames[override])
        and not (self.itemKeyActionNames and self.itemKeyActionNames[override]) then
        return false,'Another addon is using this shortcut. Choose another key.'
    end
    if action and action~='' and action~=confirmedAction then
        local label=GetBindingName and GetBindingName(action) or action
        local display=GetBindingText and GetBindingText(key) or key
        return false,display..' is already bound to '..label..'. Press it again to confirm. Saving removes that WoW binding.',action
    end
    return true,nil,action
end

function F:SetItemKeybind(id,scope,key,confirmedAction)
    local valid,reason,action=self:ValidateItemKeybind(id,scope,key,confirmedAction)
    if not valid then return false,reason,action end
    local entry=self:FindCustomItem(id)
    entry.keybinds=entry.keybinds or {}
    entry.keybinds[scope]=key and {key=key,keybindOverride=action} or nil
    self:Refresh()
    return true
end

function F:CollectItemKeyOverrides()
    local confirmed,bindings={},{}
    if not self.editingOptions then return confirmed,bindings end
    for _,entry in ipairs(self.db.items) do
        for _,binding in pairs(entry.keybinds or {}) do
            if binding.keybindOverride then
                local actual=GetBindingAction(binding.key)
                if actual==binding.keybindOverride then confirmed[binding.key]=actual
                elseif actual and actual~='' then return nil,'WoW changed a confirmed item shortcut. Set that key again before saving.' end
                bindings[#bindings+1]=binding
            end
        end
    end
    return confirmed,bindings
end

function F:ItemKeyMacro(entry,scope,category)
    local combat=entry.combat and self.db.combatClicks
    local buff=entry.buffVisible and self.db.itemsEnabled
    local mode=buff and (combat and '' or 'nocombat,') or 'combat,'
    local use=(category or self:ItemCategory(entry)).useOn
    if use=='mainhand' or use=='offhand' or use=='fishingpole' then
        local condition='['..mode..'@player,help,nodead]'
        return '/use '..condition..' item:'..entry.id..'\n/use '..condition..' '..(use=='offhand' and 17 or 16)
    end
    local target
    if scope=='self' then target='@player,help'
    elseif scope=='party' then target='@mouseover,party,help'
    elseif scope=='raid' then target='@mouseover,raid,help'
    else
        target='@'..scope..','..(use=='enemy' and 'harm' or use=='friendly' and 'help' or 'exists')
    end
    return '/use ['..mode..target..',nodead] item:'..entry.id
end

function F:SyncItemKeybinds()
    if InCombatLockdown() or not SetOverrideBindingClick or not ClearOverrideBindings then return end
    if not self.itemKeyOwner then
        local configured=false
        for _,entry in ipairs(self.db.items or {}) do
            if entry.keybinds and next(entry.keybinds) then configured=true;break end
        end
        if not configured then return end
    end
    local active={}
    for _,entry in ipairs(self.db.items or {}) do
        local category=entry.keybinds and next(entry.keybinds) and self:ItemCategory(entry)
        local hidden=category and category.fishing and self:CustomItemData(entry.id,'player',category).hidden
        for _,scope in ipairs(scopes) do
            local binding=entry.keybinds and entry.keybinds[scope]
            if binding and not hidden and self:ItemKeyScopeAvailable(entry,scope,category)
                and not self:IsCombatKeyReserved(binding.key,true) then
                local key=binding.key
                local action=GetBindingAction and GetBindingAction(key) or nil
                local override=GetBindingAction and GetBindingAction(key,true) or nil
                local external=override and override~='' and override~=action
                    and not (self.combatKeyActionNames and self.combatKeyActionNames[override])
                    and not (self.itemKeyActionNames and self.itemKeyActionNames[override])
                if not external and (not action or action=='' or binding.keybindOverride==action) then
                    active[#active+1]={key=key,macro=self:ItemKeyMacro(entry,scope,category),
                        mainHandItem=category.useOn=='mainhand' and entry.id or nil,
                        combat=entry.combat and self.db.combatClicks,buff=entry.buffVisible and self.db.itemsEnabled}
                end
            end
        end
    end
    table.sort(active,function(a,b)return a.key<b.key end)
    if not self.itemKeyOwner then
        if #active==0 then return end
        self.itemKeyOwner=CreateFrame('Frame',nil,UIParent)
        self.itemKeyPool,self.itemKeyActionNames,self.itemKeyAssignments={},{},{}
    end
    local changed=#active~=#self.itemKeyAssignments
    for index,route in ipairs(active) do
        local button=self.itemKeyPool[index]
        if not button then
            button=CreateFrame('Button','BuffRagItemKey'..index,self.itemKeyOwner,'SecureActionButtonTemplate')
            button:RegisterForClicks('AnyDown')
            button:SetAttribute('useOnKeyDown',true)
            button:SetAttribute('checkselfcast',false)
            button:SetAttribute('checkfocuscast',false)
            button:SetAttribute('*type1','macro')
            button:SetScript('PreClick',function(control)
                local route=control.route
                local combat=InCombatLockdown()
                if (combat and route.combat) or (not combat and route.buff) then F:WarnFishingPole(route) end
            end)
            self.itemKeyPool[index]=button
            self.itemKeyActionNames['CLICK '..button:GetName()..':LeftButton']=true
        end
        button.route=route
        button:SetAttribute('*macrotext1',route.macro)
        changed=changed or self.itemKeyAssignments[index]~=route.key
    end
    if changed then
        ClearOverrideBindings(self.itemKeyOwner)
        for index,route in ipairs(active) do
            SetOverrideBindingClick(self.itemKeyOwner,false,route.key,self.itemKeyPool[index]:GetName(),'LeftButton')
            self.itemKeyAssignments[index]=route.key
        end
        for index=#active+1,#self.itemKeyAssignments do self.itemKeyAssignments[index]=nil end
    end
end
