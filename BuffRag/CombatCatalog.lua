local _,F=...
local modifiers={"shift","ctrl","alt"}
F.combatModifiers=modifiers
local mouseCapacity={left=1,right=2,middle=3,button4=4,button5=5,button6=6}
F.combatMouseByIndex={"left","right","middle","button4","button5","button6"}
function F:CombatMouseButtonCount()
    local count=self.db and tonumber(self.db.combatMouseButtons) or 3
    if type(count)~="number" or count~=count then count=3 end
    return math.max(2,math.min(6,math.floor(count)))
end
function F:CombatMouseEnabled(mouse)
    return mouseCapacity[mouse]~=nil and mouseCapacity[mouse]<=self:CombatMouseButtonCount()
end
function F:CombatMouseIndex(button)
    if button=="LeftButton" then return 1 end
    if button=="RightButton" then return 2 end
    if button=="MiddleButton" then return 3 end
    local index=type(button)=="string" and tonumber(button:match("^Button([456])$"))
    return index
end
function F:CombatBindingKey(modifier,mouseIndex)
    local mouse=self.combatMouseByIndex[mouseIndex]
    return mouse and (modifier..(mouse=="left" and "" or "-"..mouse)) or nil
end
function F:SetCombatMouseButtonCount(count)
    if InCombatLockdown() or not self.db or not self.db.combatClicks then return end
    if type(count)~="number" or count~=math.floor(count) or count<2 or count>6 then return end
    self.db.combatMouseButtons=count
    self:Refresh()
    if self.options and self.options.UpdateCombatRows then self.options:UpdateCombatRows() end
end
local function public(v)return not (issecretvalue and issecretvalue(v))end
local function read(fn,...)
    if not fn then return end
    local ok,v=pcall(fn,...)
    if ok and public(v) then return v end
end
local function known(id)
    return read(IsPlayerSpell,id) or read(IsSpellKnown,id)
        or (C_SpellBook and read(C_SpellBook.IsSpellKnown,id,Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0))
end
local mortalStrikeRanks={[12294]=true,[21551]=true,[21552]=true,[21553]=true}
local function mortalStrikeTalentLearned()
    local getTalent=C_SpecializationInfo and C_SpecializationInfo.GetTalentInfo
    if not getTalent then return end
    local query={specializationIndex=1}
    for index=1,64 do
        query.talentIndex=index
        local talent=read(getTalent,query)
        if not talent then return end
        if talent.talentID==135 or talent.spellID==12294 then
            if public(talent.rank) and type(talent.rank)=="number" then return talent.rank>0 end
            return
        end
    end
end
local resurrection={2006,7328,2008,20484,50769}
local battleResurrection={[20484]=true,[20739]=true,[20742]=true,[20747]=true,[20748]=true}
function F:IsBattleResurrection(id)
    return battleResurrection[id]==true
end
local noSelf={19752,2006,7328,2008,20484,50769}

local nonCastable={}
for _,id in ipairs({
    12705,12964,
    67,1310897,
    3674,14296,13481,13535,13797,14298,14299,14300,14301,13812,14314,14315,19185,24406,24529,1310725,
    13977,
    2943,19249,19251,19252,19253,19254,7001,27873,27874,23455,23458,23459,27803,27804,27805,
    27813,27828,28377,28378,28379,28380,28381,28382,
    16177,16246,21169,26363,26364,26365,26366,26367,26369,26370,30165,
    11103,12355,1239832,12484,12494,12536,21098,22959,28534,28547,29074,29077,29441,29442,
    18093,23759,23760,23761,23762,
    16870,22845,
}) do nonCastable[id]=true end
local combatTargetOverrides={SHAMAN={[16166]='self'},
    PALADIN={[1310994]='enemy'},
    DRUID={[24858]='self',[29166]='friendly'}}

local basicCure={[1152]=true,[528]=true,[8946]=true}
local racialCure={[20594]=true,[1299026]=true}


local warlockRules={}
local function warlockRule(ids,rule)for _,id in ipairs(ids)do warlockRules[id]=rule end end
warlockRule({126,18788,7812,19438,19440,19441,19442,19443},"self")
warlockRule({755,3698,3699,3700,11693,11694,11695,11698},"omit")
warlockRule({23759,23760,23761,23762,23784,23785,23830,23831,23832},"omit")
warlockRule({6307,7804,7805,11766,11767,19577,24394},"omit")
warlockRule({4511,7870,17767,17850,17851,17852,17853,17854},"omit")
warlockRule({19505,19731,19734,19736,1302511},"both")
local hunterRules={}
for _,id in ipairs({883,2641,1002,19574,19577})do hunterRules[id]='self'end
for _,id in ipairs({136,3111,3661,3662,13542,13543,13544,982,6991,24406})do hunterRules[id]='omit'end
local petTriggers={[19577]=true,[24394]=true,[1278934]=true}
local function sameFamily(ids,name)
    for _,id in ipairs(ids)do local info=read(C_Spell.GetSpellInfo,id);if info and info.name==name then return true end end
end
local function petSpellID(item,slot,bank)
    if not item then return end
    if public(item.spellID)and type(item.spellID)=="number"then return item.spellID end
    local book=C_SpellBook
    local link=book and read(book.GetSpellBookItemLink,slot,bank)
    if type(link)=="string"then local id=tonumber(link:match("spell:(%d+)"));if id then return id end end


    local name=item.name or(book and read(book.GetSpellBookItemName,slot,bank))
    local info=read(C_Spell.GetSpellInfo,item.actionID)
    if not info or type(name)~="string"or info.name~=name then return end
    for _,token in ipairs({"PET_ACTION_ATTACK","PET_ACTION_FOLLOW","PET_ACTION_STAY","PET_ACTION_MOVE_TO","PET_MODE_PASSIVE","PET_MODE_DEFENSIVE","PET_MODE_AGGRESSIVE","PET_MODE_ASSIST"})do
        if name==token or name==_G[token]then return end
    end
    return item.actionID
end
local function readPetSpellbook()
    local spells,parts={},{}
    local book=C_SpellBook
    local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet or 1
    local count=book and book.GetSpellBookItemInfo and read(book.HasPetSpells)
    for slot=1,type(count)=="number" and count or 0 do
        local item=read(book.GetSpellBookItemInfo,slot,bank)
        local id=petSpellID(item,slot,bank)
        if id and not read(book.IsSpellBookItemPassive,slot,bank) then
            local learned=public(item.isUnlearned) and item.isUnlearned~=true
            local helpful=read(book.IsSpellBookItemHelpful,slot,bank)
            local harmful=read(book.IsSpellBookItemHarmful,slot,bank)
            spells[#spells+1]={id=id,slot=slot,learned=learned,helpful=helpful,harmful=harmful}
            parts[#parts+1]=table.concat({slot,id,tostring(learned),tostring(helpful),tostring(harmful)},":")
        end
    end
    return spells,bank,table.concat(parts,";")
end
function F:DiscoverCombatSpells(perf)
    if InCombatLockdown() then return end
    local petSpells,petBank
    if self.petBookDirty or self.combatBookDirty~=false or not self.combatCatalogue then
        local signature
        petSpells,petBank,signature=readPetSpellbook()
        if self.petBookDirty and signature~=self.petBookSignature then
            self.combatBookDirty=true
            if perf then self:NotePerfCacheInvalidation("combatBook",self.petBookDirty.." (pet spellbook changed)") end
        elseif self.petBookDirty and perf then
            perf.cache.combatBook="reused, pet spellbook unchanged"
        end
        self.petBookDirty=nil
        self.petBookSignature=signature
    end
    if self.combatBookDirty==false and self.combatCatalogue then
        if self.combatNormalizedDB~=self.db then
            if perf then perf.cache.combatBook="reused, settings order refreshed" end
            self:NormalizeCombatOrder()
        end
        return
    end
    if self.perfRecording then self:NotePerfCacheRebuild("combatBook",perf,not self.combatCatalogue) end
    local groups,curePriority={},{}


    for _,id in ipairs(self.combatSpellIDs[self.class] or {}) do
        local effects=self.actionEffects[id]
        if effects and effects.cleanse then curePriority[id]=basicCure[id] and 2 or 1 end
    end
    local mortalStrikeTalent
    if self.class=="WARRIOR" then mortalStrikeTalent=mortalStrikeTalentLearned() end
    local function add(id,source,slot,bank,score,learned,pet,familyLabel,petSpell)
        if nonCastable[id] then return end
        local classTargets=combatTargetOverrides[self.class]
        local rule=(classTargets and classTargets[id])or(self.class=='WARLOCK'and warlockRules[id])or(self.class=='HUNTER'and hunterRules[id])
        local effect=self:ActionMetadata(id)
        if not pet and curePriority[id] then rule=effect.purge and 'both' or 'friendly' end
        if not pet and racialCure[id] then rule='self' end
        if not pet and not rule and effect.dualHeal then rule='both' end
        if not pet and not rule and F.offensiveCombatSpells[id] then rule="enemy" end
        if pet then rule=petTriggers[id]and 'omit'or rule or (self.petTargetRules or {})[id]end
        if rule=="omit"then return end
        local info=read(C_Spell.GetSpellInfo,id)
        if not info or read(C_Spell.IsSpellPassive,id) or (source and source.passive) then return end
        if not source and read(C_Spell.GetSpellTradeSkillLink,id) then return end
        local name=info.name
        if not public(name) or type(name)~="string" then return end
        local family=source
        if not family and not pet then
            for _,entry in ipairs(self.allClassCatalogues[self.class] or {})do
                for _,spell in ipairs(entry.ids)do
                    local other=read(C_Spell.GetSpellInfo,spell)
                    if spell==id or (not entry.created and other and other.name==name) then family=entry;break end
                end
                if family then break end
            end
        end
        if family and family.kind=="items" then return end
        if family and family.combatTarget then rule=family.combatTarget end
        local key=pet and ("pet:"..name)or(family and ("family:"..family.key) or ("spell:"..name))
        local saved=self.db.combatRows and self.db.combatRows[key]
        local available=pet and learned==true
        if pet then
            learned=available or (saved and saved.petLearnedIDs and saved.petLearnedIDs[tostring(id)]==true)or false
        end
        local group=groups[key]
        if not group then
            group={key=key,name=family and family.label or name,spellName=name,source=family,ranks={},rankSet={},
                buff=family and (family.stockRows~=nil or self.spells[family.key]~=nil) or false}
            groups[key]=group
        end
        if effect.cleanse then
            if pet and rule=='both' then group.curePriority=1
            elseif not pet then group.curePriority=curePriority[id] or (racialCure[id] and 3) or group.curePriority end
        end
        if self.class=='HUNTER'and not pet and hunterRules[id]=='self'then group.ownerCommand=true end
        if pet then
            group.pet=true;group.petFamilies=group.petFamilies or {}
            group.available=group.available or available
            if familyLabel then group.petFamilies[familyLabel]=true end
            if slot then group.petSlot,group.petBank=slot,bank end
        end
        local sub=read(C_Spell.GetSpellSubtext,id) or ""
        local helpful=read(C_Spell.IsSpellHelpful,id)
        local harmful=read(C_Spell.IsSpellHarmful,id)
        if slot and C_SpellBook then
            local bookHelp,bookHarm
            if petSpell then bookHelp,bookHarm=petSpell.helpful,petSpell.harmful
            else
                bookHelp=read(C_SpellBook.IsSpellBookItemHelpful,slot,bank)
                bookHarm=read(C_SpellBook.IsSpellBookItemHarmful,slot,bank)
            end
            if bookHelp~=nil then helpful=bookHelp end
            if bookHarm~=nil then harmful=bookHarm end
            if pet and not group.targetingFromPetBook then group.allowed=nil;group.targetingFromPetBook=true end
        end
        if pet and not rule and not(saved and saved.petAllowed and not slot)then
            rule=harmful and(helpful and 'both'or 'enemy')or 'self'
        end
        local selfOnly=family and family.selfOnly or info.maxRange==0
        if helpful==nil and family and not family.selfOnly then helpful=true end
        group.allowed=group.allowed or {self=false,party=false,raid=false,target=false,focus=false}
        if harmful and not helpful then
            group.allowed.target=true;group.allowed.focus=true
        elseif selfOnly or (not helpful and not harmful) then group.allowed.self=true
        else
            if helpful then group.allowed.self=true;group.allowed.party=true;group.allowed.raid=true;group.allowed.focus=true end
            if harmful then group.allowed.target=true;group.allowed.focus=true end
        end
        if rule=="self"then group.allowed={self=true,party=false,raid=false,target=false,focus=false}
        elseif rule=="both"then group.allowed={self=true,party=true,raid=true,target=true,focus=true}
        elseif rule=='enemy'then group.allowed={self=false,party=false,raid=false,target=true,focus=true}
        elseif rule=='friendly'then group.allowed={self=true,party=true,raid=true,target=false,focus=true}
        elseif pet and not slot and saved and saved.petAllowed then
            group.allowed=self:CopySettings(saved.petAllowed)
        end
        if not pet and rule=="enemy" then group.enemyOnly=true end
        group.deadTarget=group.deadTarget or sameFamily(resurrection,name)
        if sameFamily(noSelf,name)then group.allowed.self=false end
        if not pet then
            if mortalStrikeRanks[id] then
                local nativeKnown=C_SpellBook and read(C_SpellBook.IsSpellKnown,id)
                if mortalStrikeTalent==false then learned=false
                elseif nativeKnown~=nil then learned=nativeKnown
                else learned=known(id)==true end
            else
                learned=learned==true or known(id)==true
            end
        end
        if group.rankSet[id] then
            if learned then
                group.learned=true
                for _,rank in ipairs(group.ranks)do if rank.id==id then
                    rank.learned=true
                    if pet and available then rank.available=true;rank.petSlot,rank.petBank=slot,bank end
                end end
            end
            return
        end
        group.rankSet[id]=true
        learned=learned==true
        group.learned=group.learned or learned
        local level=read(C_Spell.GetSpellLevelLearned,id)
        group.ranks[#group.ranks+1]={id=id,learned=learned,label=sub~="" and sub or ("Level "..(level or "—")),score=tonumber(sub:match("%d+")) or level or score or 0}
        if pet then local rank=group.ranks[#group.ranks];rank.available=available;rank.petSlot,rank.petBank=slot,bank end
    end
    for _,entry in ipairs(self.allClassCatalogues[self.class] or {})do
        if entry.kind~="items" then
            for index,id in ipairs(entry.ids)do add(id,entry,nil,nil,#entry.ids-index)end
            local _,id=self:LearnedSpell(entry.ids,entry.created~=nil)
            if id then
                add(id,entry,nil,nil,#entry.ids,true)
                local group=groups["family:"..entry.key]
                if group then group.learned=true;for _,rank in ipairs(group.ranks)do if rank.id==id then rank.learned=true end end end
            end
            if entry.kind=="poison" and self:PoisonAvailable(entry)then
                add(entry.ids[1],entry,nil,nil,0,true)
                local group=groups["family:"..entry.key];if group then group.learned=true;group.ranks[1].learned=true end
            end
        end
    end
    for _,id in ipairs(self.combatSpellIDs[self.class] or {})do add(id)end
    for _,entry in ipairs(self.combatPetSpellIDs[self.class]or {})do add(entry.id,nil,nil,nil,0,false,true,entry.family)end


    for _,config in pairs(self.db.combatRows or {})do
        for id in pairs(config.petIDs or {})do add(tonumber(id),nil,nil,nil,0,false,true)end
    end
    local book=C_SpellBook
    if book and book.GetNumSpellBookSkillLines and book.GetSpellBookSkillLineInfo and book.GetSpellBookItemInfo then
        local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        local spellType=Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
        local futureType=Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.FutureSpell
        for line=1,book.GetNumSpellBookSkillLines()do
            local info=book.GetSpellBookSkillLineInfo(line)
            if info and not info.isGuild and not info.shouldHide and not info.offSpecID then
                for slot=info.itemIndexOffset+1,info.itemIndexOffset+info.numSpellBookItems do
                    local item=book.GetSpellBookItemInfo(slot,bank)
                    if item and (item.itemType==spellType or (futureType and item.itemType==futureType)) and (item.spellID or item.actionID) and not item.isOffSpec
                        and not read(book.IsSpellBookItemPassive,slot,bank) then add(item.spellID or item.actionID,nil,slot,bank,slot,not item.isUnlearned and item.itemType==spellType)end
                end
            end
        end
    end
    for _,spell in ipairs(petSpells) do
        add(spell.id,nil,spell.slot,petBank,spell.slot,spell.learned,true,nil,spell)
    end
    local selfCures={}
    for _,group in pairs(groups)do
        if group.enemyOnly then group.allowed={self=false,party=false,raid=false,target=true,focus=true} end
        group.allowed.targetFriendly=group.allowed.party==true
        group.allowed.focusFriendly=group.allowed.party==true
        group.allowed.focus=group.allowed.target==true
        group.effects={}
        for _,rank in ipairs(group.ranks)do
            for key,value in pairs(self:ActionMetadata(rank.id))do group.effects[key]=value end
        end
        if group.effects.casterGroupHeal then
            group.allowed={self=true,party=true,raid=false,target=false,focus=false,targetFriendly=false,focusFriendly=false}
        end
        group.deadTarget=group.deadTarget or group.effects.resurrect
        if group.deadTarget then
            if group.effects.selfRes then group.allowed={self=true,party=false,raid=false,target=false,focus=false,targetFriendly=false,focusFriendly=false}
            else group.allowed={self=false,party=true,raid=true,target=false,focus=false,targetFriendly=true,focusFriendly=true}end
        end
        table.sort(group.ranks,function(a,b)return a.score>b.score or (a.score==b.score and a.id>b.id)end)


        group.hasRanks=#group.ranks>1
        if group.curePriority and group.allowed.self and group.learned and not group.deadTarget
            and not group.buff and (not group.pet or group.available) then
            selfCures[#selfCures+1]=group
        end
    end

    table.sort(selfCures,function(a,b)
        if a.curePriority~=b.curePriority then return a.curePriority<b.curePriority end
        return a.ranks[1].id<b.ranks[1].id
    end)
    self.selfCureGroups=selfCures
    for key in pairs(self.db.combatRows or {}) do
        local baseKey,rankID=key:match("^(.-)#rank:(%d+)$")
        local base=baseKey and groups[baseKey]
        if base then
            for _,rank in ipairs(base.ranks) do
                if rank.id==tonumber(rankID) then
                    local extra={}
                    for field,value in pairs(base) do extra[field]=value end
                    extra.key=key;extra.baseKey=baseKey;extra.name=base.name.." ("..rank.label..")"
                    extra.ranks={rank};extra.learned=rank.learned
                    groups[key]=extra
                    break
                end
            end
        end
    end
    groups['combat:items']={key='combat:items',name='Bag Items',itemPlaceholder=true,learned=true,ranks={},allowed={self=true,party=true,raid=true,target=true,focus=true,targetFriendly=true,focusFriendly=true}}
    self.combatCatalogue,self.combatBookDirty=groups,false
    self:NormalizeCombatOrder()
end
function F:PetSpellSlotMatches(button)
    if not button.petSlot or not C_SpellBook or not C_SpellBook.GetSpellBookItemInfo then return false end
    local info=read(C_SpellBook.GetSpellBookItemInfo,button.petSlot,button.petBank)
    return petSpellID(info,button.petSlot,button.petBank)==button.buffSpellID
end
local scopes={"self","party","raid","target","focus","targetFriendly","focusFriendly"}
local enemyScopes={target=true,focus=true}
function F:CombatGroupVisible(group,scope)
    return group and (not group.buff or not enemyScopes[scope])
end

function F:CopyCombatProfile(source,destination)
    if InCombatLockdown() or not self.db.combatClicks or source==destination
        or enemyScopes[source]~=enemyScopes[destination] then return end
    local sourceOrder=self.db.combatOrders[source]
    local destinationOrder=self.db.combatOrders[destination]
    if not sourceOrder or not destinationOrder then return end
    local copied,order,modifiers={},{},{}
    for _,key in ipairs(sourceOrder) do
        local group=self.combatCatalogue[key]
        local config=self.db.combatRows[key]
        if group and group.allowed[source] and group.allowed[destination] and config and config.frames[source] then
            local binding=config.bindings[source]
            local oldFrame=config.frames[destination]
            local frame=self:CopySettings(config.frames[source])
            frame.keybind=binding=="icon" and oldFrame and oldFrame.keybind or nil
            frame.keybindOverride=frame.keybind and oldFrame.keybindOverride or nil
            config.frames[destination],config.bindings[destination]=frame,binding
            if binding and binding~="icon" then modifiers[binding]=true end
            copied[key]=true
            order[#order+1]=key
        end
    end
    local index=1
    for position,key in ipairs(destinationOrder) do
        if copied[key] then
            destinationOrder[position]=order[index]
            index=index+1
        else
            local config=self.db.combatRows[key]
            if config and config.bindings and modifiers[config.bindings[destination]] then
                config.bindings[destination]="icon"
            end
        end
    end
    self.db.combatClickSlots=self.db.combatClickSlots or {}
    self.db.combatClickSlots[destination]=self:CopySettings(self.db.combatClickSlots[source] or {})
    self:Refresh()
    if destination~="self" and not enemyScopes[destination] then self:CheckSavedSelfCastConflict(true) end
    return true
end
function F:CombatScope(scope)
    return scope or(self.options and self.options.combatScope)or "self"
end
function F:NormalizeCombatOrder()
    local db=self.db
    self.combatNormalizedDB=db
    db.combatRows=type(db.combatRows)=="table"and db.combatRows or {}
    db.combatOrder=type(db.combatOrder)=="table"and db.combatOrder or {}
    db.combatOrders=type(db.combatOrders)=="table"and db.combatOrders or {}
    db.combatClickSlots=type(db.combatClickSlots)=="table"and db.combatClickSlots or {}
    for scope,slots in pairs(db.combatClickSlots) do
        if type(slots)~="table" then db.combatClickSlots[scope]=nil
        else
            for binding,slot in pairs(slots) do
                local modifier,mouse
                if type(binding)=="string" then modifier,mouse=binding:match("^([a-z]+)%-([a-z0-9]+)$") end
                if (modifier~="shift" and modifier~="ctrl" and modifier~="alt")
                    or not mouseCapacity[mouse] or type(slot)~="table"
                    or (slot.action~="target" and slot.action~="menu" and
                        (slot.action~="spell" or type(slot.key)~="string")) then
                    slots[binding]=nil
                elseif slot.action=="spell" and slot.rankID~=nil and
                    (type(slot.rankID)~="number" or slot.rankID<=0) then
                    slot.rankID=nil
                end
                if type(slot)=="table" and slot.showRankBadge~=false then slot.showRankBadge=nil end
            end
        end
    end


    local familyKey="family:demonicSacrifice"
    if self.class=="WARLOCK" and self.combatCatalogue and self.combatCatalogue[familyKey] then
        local legacyKeys={["spell:Demonic Sacrifice"]=true}
        local info=read(C_Spell.GetSpellInfo,18788)
        if info and public(info.name) and type(info.name)=="string" then legacyKeys["spell:"..info.name]=true end
        for oldKey in pairs(legacyKeys) do
            local previous=db.combatRows[oldKey]
            if previous then
                if not db.combatRows[familyKey] then
                    db.combatRows[familyKey]=previous
                    local selfFrame=previous.frames and previous.frames.self
                    if selfFrame and selfFrame.outOfCombat then
                        db.targetScopes=db.targetScopes or {}
                        db.targetScopes.demonicSacrifice=db.targetScopes.demonicSacrifice or {}
                        db.targetScopes.demonicSacrifice.self=true
                        selfFrame.outOfCombat=nil
                    end
                end
                db.combatRows[oldKey]=nil
                for _,order in pairs(db.combatOrders) do
                    if type(order)=="table" then
                        for index,key in ipairs(order) do if key==oldKey then order[index]=familyKey end end
                    end
                end
                for index,key in ipairs(db.combatOrder) do if key==oldKey then db.combatOrder[index]=familyKey end end
            end
        end
    end
    local oldOrder=db.combatOrder
    local additions={}
    for key in pairs(self.combatCatalogue or {})do additions[#additions+1]=key end
    table.sort(additions,function(a,b)
        if a=='combat:items'then return false elseif b=='combat:items'then return true end
        return self.combatCatalogue[a].name<self.combatCatalogue[b].name
    end)
    local function normalize(source)
        local result,seen={},{}
        for _,key in ipairs(source)do
            if type(key)=="string"and key:sub(1,2)~="__"and not seen[key]then result[#result+1]=key;seen[key]=true end
        end
        for _,key in ipairs(additions)do if not seen[key]then result[#result+1]=key;seen[key]=true end end
        return result
    end
    for key,group in pairs(self.combatCatalogue or {})do
        local config=db.combatRows[key]
        if not config then config={enabled=false};db.combatRows[key]=config end
        if group.pet then
            config.petIDs=config.petIDs or {}
            config.petLearnedIDs=config.petLearnedIDs or {}
            for _,rank in ipairs(group.ranks)do
                config.petIDs[tostring(rank.id)]=true
                if rank.learned then config.petLearnedIDs[tostring(rank.id)]=true end
            end
            if group.available then config.petAllowed=self:CopySettings(group.allowed)end
        end
        if not config.bindings then
            local targets=config.targets or {}
            local any=targets.self or targets.party or targets.raid or targets.target or targets.focus
            local mod
            for index=1,3 do if oldOrder[index]==key then mod=modifiers[index]end end
            config.bindings={}
            for _,scope in ipairs(scopes)do
                local on=targets[scope]or(not any and(scope=="self"and group.allowed.self or scope=="target"and not group.allowed.self))
                config.bindings[scope]=group.allowed[scope]and on and(mod or "icon")or "off"
            end
        end
        config.frames=type(config.frames)=="table"and config.frames or {}
        for _,scope in ipairs({"targetFriendly","focusFriendly"})do
            local base=scope:gsub('Friendly$','')
            if not config.frames[scope]and config.frames[base]then
                config.frames[scope]=self:CopySettings(config.frames[base]);config.bindings[scope]=config.bindings[base]
            end
        end
        for _,scope in ipairs(scopes)do
            local binding=config.bindings[scope]
            if not config.frames[scope]then
                config.frames[scope]={enabled=group.itemPlaceholder==true or
                    (config.enabled==true and binding~=nil and binding~="off"and group.allowed[scope]==true),rankID=config.rankID}
            end
            local frame=config.frames[scope]
            if group.itemPlaceholder then binding="icon"end
            if binding~="shift"and binding~="ctrl"and binding~="alt"then binding="icon"end
            config.bindings[scope]=binding
            if group.itemPlaceholder or group.deadTarget then frame.outOfCombat=nil end
            if group.itemPlaceholder or binding~='icon'
                or not self:CombatKeyUnit(scope) or type(frame.keybind)~='string' or frame.keybind=='' then frame.keybind=nil end
            if not frame.keybind or type(frame.keybindOverride)~='string' or frame.keybindOverride=='' then frame.keybindOverride=nil end
            if type(frame.rankID)~="number" or frame.rankID<=0 then frame.rankID=nil end
        end
        config.enabled,config.rankID,config.targets=nil,nil,nil
    end
    db.combatOrder=normalize(oldOrder)
    for _,scope in ipairs(scopes)do
        db.combatOrders[scope]=normalize(db.combatOrders[scope]or db.combatOrders[scope:gsub('Friendly$','')]or db.combatOrder)
        if db.rankOrderVersion~=1 then
            local order=db.combatOrders[scope]
            for index=#order,1,-1 do
                local group=self.combatCatalogue[order[index]]
                if group and group.baseKey then
                    local rankKey=table.remove(order,index)
                    for parentIndex,parentKey in ipairs(order) do
                        if parentKey==group.baseKey then
                            table.insert(order,parentIndex+1,rankKey)
                            break
                        end
                    end
                end
            end
        end
        local used={}
        for _,key in ipairs(db.combatOrders[scope])do
            local group=self.combatCatalogue[key]
            local config=group and group.allowed[scope] and db.combatRows[key]
            local binding=config and config.bindings and config.bindings[scope]
            if binding and binding~="icon"then
                if used[binding]then config.bindings[scope]="icon"else used[binding]=true end
            end
        end
    end



    if not db.combatClickGridMigrated then
        for _,scope in ipairs(scopes) do
            local slots=db.combatClickSlots[scope] or {}
            db.combatClickSlots[scope]=slots
            for _,key in ipairs(db.combatOrders[scope]) do
                local group=self.combatCatalogue[key]
                local config=group and group.allowed[scope] and db.combatRows[key]
                local modifier=config and config.bindings[scope]
                local frame=config and config.frames[scope]
                if frame and (modifier=="shift" or modifier=="ctrl" or modifier=="alt") then
                    local slot=modifier.."-left"
                    if frame.enabled and not slots[slot] then
                        slots[slot]={action="spell",key=key,rankID=frame.rankID}
                    end
                    config.bindings[scope]="icon"
                    frame.enabled=false
                    frame.outOfCombat=nil
                end
            end
        end
        db.combatClickGridMigrated=true
    end
    db.rankOrderVersion=1
end
function F:CombatFrameSettings(key,scope)
    local config=self.db.combatRows[key]
    return config and config.frames and config.frames[self:CombatScope(scope)]
end
function F:AddCombatRankRow(key,scope,rankID)
    if InCombatLockdown() then return end
    local group=self.combatCatalogue[key]
    if not group or group.baseKey or group.itemPlaceholder or not group.allowed[scope] then return end
    local rank
    for _,choice in ipairs(group.ranks) do
        if choice.id==rankID and choice.learned then rank=choice;break end
    end
    if not rank then return end
    local extraKey=key.."#rank:"..rankID
    local existing=self.db.combatRows[extraKey]
    if existing then
        self:SetCombatEnabled(extraKey,scope,true)
        return
    end
    local extra={}
    for field,value in pairs(group) do extra[field]=value end
    extra.key=extraKey;extra.baseKey=key;extra.name=group.name.." ("..rank.label..")"
    extra.ranks={rank};extra.learned=rank.learned
    self.combatCatalogue[extraKey]=extra
    local frames={}
    for _,name in ipairs(scopes) do frames[name]={enabled=false,rankID=rankID} end
    local bindings={}
    for _,name in ipairs(scopes) do bindings[name]="icon" end
    self.db.combatRows[extraKey]={frames=frames,bindings=bindings}
    for _,name in ipairs(scopes) do
        local order=self.db.combatOrders[name]
        if order then
            local position=#order
            for index,orderedKey in ipairs(order) do
                if orderedKey==key then position=index;break end
            end
            table.insert(order,position+1,extraKey)
        end
    end
    self:SetCombatEnabled(extraKey,scope,true)
end
function F:RemoveCombatRankRow(key)
    if InCombatLockdown() then return end
    local group=self.combatCatalogue[key]
    if not group or not group.baseKey then return end
    self.db.combatRows[key]=nil
    self.combatCatalogue[key]=nil
    for _,order in pairs(self.db.combatOrders) do
        for index=#order,1,-1 do if order[index]==key then table.remove(order,index) end end
    end
    self:Refresh()
end
function F:CombatDisplayRows(scope,filtered,enabledField)
    scope=self:CombatScope(scope)
    local assigned,tail,disabled={},{},nil
    local slots={shift=1,ctrl=2,alt=3}
    local learnedOnly=filtered and self.options and self.options.combatLearnedOnly~=false
    local dispelsOnly=filtered and self.options and self.options.combatDispelsOnly
    local query=filtered and self.options and self.options.combatSearch and self.options.combatSearch.query or ""
    for index,key in ipairs(self.db.combatOrders[scope]or {})do
        local group=self.combatCatalogue and self.combatCatalogue[key]
        local config=self.db.combatRows[key]
        local frame=config and config.frames and config.frames[scope]
        local slot=slots[config and config.bindings and config.bindings[scope]]
        if self:CombatGroupVisible(group,scope)and group.allowed[scope]and frame
            and (not learnedOnly or group.learned)
            and (slot or not dispelsOnly or (group.effects and (group.effects.cleanse or group.effects.purge)))
            and (slot or query=="" or group.name:lower():find(query,1,true) or (group.pet and ("pet"):find(query,1,true)))
            and (not enabledField or (frame.enabled and frame[enabledField] and group.learned))then
            local row={key=key,index=index,group=group,config=config,frame=frame,scope=scope}


            if slot then row.modifier=config.bindings[scope];assigned[slot]=row
            elseif frame.enabled then tail[#tail+1]=row
            else
                disabled=disabled or {}
                disabled[#disabled+1]=row
            end
        end
    end
    local rows={}
    for slot=1,3 do
        rows[slot]=assigned[slot]or {key="__"..modifiers[slot],scope=scope,modifier=modifiers[slot]}
        rows[slot].position=slot
    end
    for _,row in ipairs(tail)do row.position=#rows+1;rows[#rows+1]=row end
    if disabled then
        for _,row in ipairs(disabled) do row.position=#rows+1;rows[#rows+1]=row end
    end
    return rows
end
function F:LastEnabledCombatIndex(rows)
    local last=3
    while rows[last+1] and rows[last+1].frame.enabled do last=last+1 end
    return last
end
function F:CombatRowsForScope(scope)
    local rows,last={},3
    for _,row in ipairs(self:CombatDisplayRows(scope,nil,'enabled'))do
        if row.group then
            if not row.modifier then last=last+1 end
            row.combatPosition=row.modifier and row.position or last
            rows[#rows+1]=row
        end
    end
    return rows,last
end
function F:CombatSupportsOutOfCombat(group)
    return group~=nil and not (group.buff or group.itemPlaceholder or group.deadTarget)
end
function F:CombatModifierInBuffMode(group,binding)
    return group~=nil and not (group.itemPlaceholder or group.deadTarget)
        and (binding=="shift" or binding=="ctrl" or binding=="alt")
end
function F:SetCombatOutOfCombat(key,scope,enabled)
    if InCombatLockdown() then return end
    local group=self.combatCatalogue[key];local frame=self:CombatFrameSettings(key,scope)
    if not self:CombatSupportsOutOfCombat(group) or not group.learned or not group.allowed[scope] or not frame or not frame.enabled then return end
    local config=self.db.combatRows[key]
    if config and self:CombatModifierInBuffMode(group,config.bindings[scope]) then return end
    frame.outOfCombat=enabled==true or nil
    self:Refresh()
end
local function moveEnabledButton(self,scope,key,toVisible,filtered)
    local rows=self:CombatDisplayRows(scope,filtered)
    local last=self:LastEnabledCombatIndex(rows)
    local target=rows[math.max(4,math.min(last,toVisible or last))]
    for index=4,last do
        local source=rows[index]
        if source.key==key and source~=target then
            local order=self.db.combatOrders[scope]
            table.insert(order,target.index,table.remove(order,source.index))
            return true
        end
    end
end
function F:SetCombatEnabled(key,scope,enabled)
    if InCombatLockdown()then return end
    local group=self.combatCatalogue[key];local frame=self:CombatFrameSettings(key,scope)
    if not group or not group.learned or not group.allowed[scope]or not frame then return end
    local binding=self.db.combatRows[key].bindings[scope]
    local added=enabled==true and not frame.enabled and binding=="icon"
    frame.enabled=enabled==true

    if added then moveEnabledButton(self,scope,key) end
    self:Refresh()
    if added and self.options then self.options:RevealCombatRow(key,scope) end
    if frame.enabled then self:WarnSelfCastAssignment(scope,binding) end
end
function F:SetCombatBinding(key,scope,value)
    if InCombatLockdown()then return end
    local group=self.combatCatalogue[key];local config=self.db.combatRows[key]
    if not group or group.itemPlaceholder or not group.learned or not group.allowed[scope]or not config then return end
    if value=="off"then self:SetCombatEnabled(key,scope,false);return end
    if value~="icon"and value~="shift"and value~="ctrl"and value~="alt"then return end
    local previous=config.bindings[scope]
    if value~="icon"then
        local slots=self.db.combatClickSlots and self.db.combatClickSlots[scope]
        if slots then slots[value.."-left"]=nil end
        local occupant
        for otherKey,other in pairs(self.db.combatRows)do
            if otherKey~=key and self.combatCatalogue[otherKey] and other.bindings and other.bindings[scope]==value then
                other.bindings[scope]=previous;occupant=otherKey
            end
        end
        config.frames[scope].keybind=nil
        config.frames[scope].keybindOverride=nil
        if occupant then
            local order=self.db.combatOrders[scope];local from,to
            for index,otherKey in ipairs(order)do if otherKey==key then from=index elseif otherKey==occupant then to=index end end
            if from and to then order[from],order[to]=order[to],order[from]end
        end
    end
    config.bindings[scope]=value;self:Refresh()
    self:WarnSelfCastAssignment(scope,value)
    if value~="icon"and self.options and self.options.combatScope==scope and self.options.combatContent then self.options.combatContent.scroll:SetVerticalScroll(0)end
end



function F:CombatClickAssignment(scope,modifier,mouse)
    if mouse=="left" then
        local special=self.db.combatClickSlots and self.db.combatClickSlots[scope]
        special=special and special[modifier.."-left"]
        if special then return special end
        for key,config in pairs(self.db.combatRows or {}) do
            local frame=config.frames and config.frames[scope]
            if config.bindings and config.bindings[scope]==modifier and frame then
                return {action="spell",key=key,rankID=frame.rankID}
            end
        end
        return nil
    end
    local slots=self.db.combatClickSlots and self.db.combatClickSlots[scope]
    return slots and slots[modifier.."-"..mouse] or nil
end
function F:SetCombatClickAssignment(scope,modifier,mouse,action,key,rankID)
    if InCombatLockdown() or not self.db.combatClicks then return end
    if modifier~="shift" and modifier~="ctrl" and modifier~="alt" then return end
    if not mouseCapacity[mouse] then return end
    if action and action~="spell" and action~="target" and action~="menu" then return end
    local group=key and self.combatCatalogue[key]
    if action=="spell" and (not group or group.itemPlaceholder or not group.learned
        or not group.allowed[scope] or not self:CombatGroupVisible(group,scope)) then return end
    if rankID then
        local found=false
        for _,rank in ipairs(group.ranks) do if rank.id==rankID and rank.learned then found=true;break end end
        if not found then return end
    end
    self.db.combatClickSlots=self.db.combatClickSlots or {}
    local slots=self.db.combatClickSlots[scope] or {}
    self.db.combatClickSlots[scope]=slots
    local slot=modifier.."-"..mouse
    if mouse=="left" then
        for _,other in pairs(self.db.combatRows) do
            if other.bindings and other.bindings[scope]==modifier then other.bindings[scope]="icon" end
        end
    end
    slots[slot]=action and {action=action,key=key,rankID=rankID} or nil
    self:Refresh()
    if action=="spell" then self:WarnSelfCastAssignment(scope,modifier) end
end
function F:SetCombatClickRankBadge(scope,modifier,mouse,enabled)
    if InCombatLockdown() then return end
    local slots=self.db.combatClickSlots and self.db.combatClickSlots[scope]
    local slot=slots and slots[modifier.."-"..mouse]
    if not slot or slot.action~="spell" or not slot.rankID then return end
    if enabled then slot.showRankBadge=nil else slot.showRankBadge=false end
    self:Refresh()
end
function F:ReorderCombatRow(key,toVisible,scope)
    if InCombatLockdown()then return end
    scope=self:CombatScope(scope)
    if moveEnabledButton(self,scope,key,toVisible,true) then self:Refresh() end
end
function F:MoveCombatRow(index,direction,scope)
    local rows=self:CombatDisplayRows(scope,true)
    for i,row in ipairs(rows)do if row.index==index and not row.modifier and i+direction>=4 and rows[i+direction]then self:ReorderCombatRow(row.key,i+direction,scope);return end end
end
function F:MoveCombatToEdge(key,bottom,scope)
    if InCombatLockdown()then return end
    scope=self:CombatScope(scope)
    self:ReorderCombatRow(key,not bottom and 4 or nil,scope)
    if self.options then self.options:RevealCombatRow(key,scope) end
end
function F:CombatChosenRank(group,scope,requireAvailable)
    local frame=self:CombatFrameSettings(group.key,scope)
    local selected=frame and frame.rankID
    local function usable(rank)return rank.learned and(not requireAvailable or not group.pet or rank.available)end
    for _,rank in ipairs(group.ranks)do if usable(rank)and(not selected or rank.id==selected)then return rank.id end end
    for _,rank in ipairs(group.ranks)do if usable(rank)then return rank.id end end
end
function F:CombatStockEntry(group,scope,selectedRank)
    local source=group and group.source
    if not source or source.stockOnly then return end
    if source.stockRows then
        return source.stockRows[selectedRank or self:CombatChosenRank(group,scope)]
    end
    if source.stone or source.keepKey then return source end
end
function F:CombatSpellAction(group,unit,id,scope)
    local info=C_Spell.GetSpellInfo(id)
    local sub=C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)or ""
    local spell=info.name..(sub~=''and '('..sub..')'or '')
    local guard=group.pet and "/stopmacro [@pet,noexists][@pet,dead]\n"or ""


    if group.ownerCommand or group.effects.casterGroupHeal or(group.pet and group.allowed.self and not group.allowed.party and not group.allowed.target)then
        return {type='macro',macrotext=guard..'/cast '..spell}
    end
    local qualifier="help"
    if unit=="target"or unit=="focus"then
        if scope then qualifier=scope:find('Friendly',1,true)and 'help'or 'harm'
        else qualifier=group.allowed.party and(group.allowed.target and nil or 'help')or 'harm'end
    end
    local condition="[@"..unit..",exists,"..(qualifier and qualifier.."," or "")..(group.deadTarget and "dead" or "nodead").."] "
    if group.deadTarget and not self:IsBattleResurrection(id) then guard=guard.."/stopmacro [combat]\n" end
    return {type="macro",macrotext=guard.."/cast "..condition..spell,
        weaponBuff=group.source and group.source.kind=="weapon" or nil}
end
