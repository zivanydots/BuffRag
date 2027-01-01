local _, F = ...
local function public(value) return not (issecretvalue and issecretvalue(value)) end
local function castID(value)
    if not public(value) then return false end
    return (type(value)=="string" and value~="")
        or (type(value)=="number" and value>0 and value<math.huge and value==math.floor(value))
end



function F:CreateCastFeedbackVisual(button)
    local layer=CreateFrame("Frame",nil,button)
    layer:SetAllPoints(button); layer:SetFrameLevel(button:GetFrameLevel()+3)
    local mark=layer:CreateTexture(nil,"OVERLAY"); mark:SetAllPoints(layer); mark:SetAlpha(0)
    button.castFeedbackMark=mark
    layer:SetScript("OnUpdate",function() F:UpdateCastFeedbackFade(button) end)
end

function F:UpdateCastFeedbackFade(button)
    if not button.feedbackFadeStart then return end
    local alpha=math.max(0,1-(GetTime()-button.feedbackFadeStart)/button.feedbackFadeDuration)
    button.castFeedbackMark:SetAlpha(alpha)
    local preview=button.modifierPreviewVisual
    if preview and preview.feedbackMark and not preview.selfCastBadge then preview.feedbackMark:SetAlpha(alpha) end
    if alpha==0 then button.feedbackFadeStart=nil end
end

function F:SetIconFeedback(button,state)
    button.castFeedbackState=state
    local mark=button.castFeedbackMark
    if not mark then return end
    local preview=button.modifierPreviewVisual
    local previewMark=preview and not preview.selfCastBadge and preview.feedbackMark
    button.feedbackFadeStart=nil
    if state=="success" or state=="failed" or state=="unknown" then
        button.activeCastGUID,button.activeChannel=nil,nil
        button.cooldownGeneration=nil
        self:UpdateCombatCooldown(button)
        self:FinishModifierCastHold(button,state)
    end
    if (state~="success" and state~="failed")
        or (not button.feedbackExample and (not self.db or not self.db.combatFeedback)) then
        mark:SetAlpha(0)
        if previewMark then previewMark:SetAlpha(0) end
        return
    end
    local texture=state=="success" and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady"
    mark:SetTexture(texture)
    mark:SetAlpha(1)
    if previewMark then previewMark:SetTexture(texture);previewMark:SetAlpha(1) end
    if not button.feedbackExample then
        button.feedbackFadeStart=GetTime()
        button.feedbackFadeDuration=self:GCDSeconds()
    end
end

function F:FinishModifierCastHold(button,state)
    local hold=button.castHoldVisual
    if not hold then return end
    local showMark=self.db and self.db.combatFeedback and (state=="success" or state=="failed")
    local texture=state=="success" and "Interface\\RaidFrame\\ReadyCheck-Ready"
        or "Interface\\RaidFrame\\ReadyCheck-NotReady"
    if showMark then
        hold.feedbackMark:SetTexture(texture)
    end
    local badge=hold.selfCastBadge
    hold.feedbackMark:SetAlpha(not badge and showMark and 1 or 0)
    if badge then
        if showMark then badge.mark:SetTexture(texture) end
        badge.mark:SetAlpha(showMark and 1 or 0)
        hold.badgeResult=showMark
    end
    hold.fadeStart=GetTime()
    hold.fadeDuration=self:GCDSeconds()
    button.activeCastGUID,button.activeChannel=nil,nil
    hold.activeCastGUID,hold.activeChannel=nil,nil
    hold.castTimerPending=false
    hold.cooldownGeneration=nil
    self:UpdateCombatCooldown(hold)
    self:RefreshSelfModifierCastBadge(hold)
end

function F:ClearIconFeedback(button)
    local hold=button.castHoldVisual
    if hold and hold.sourceSquare==button then
        hold:Hide();hold.sourceSquare=nil;hold.fadeStart=nil
        button.castHoldVisual=nil
    end
    local attempt=button.castFeedbackAttempt
    if attempt then
        if not attempt.finished and attempt.outcome=="pending" then
            attempt.outcome="unknown"
            attempt.matchReason=attempt.matchReason or "Click cleared before matching cast confirmation."
        end
        attempt.finished=true
        if self.feedbackClickWindow==attempt then self.feedbackClickWindow=nil end
        if attempt.guid and self.feedbackByCast then self.feedbackByCast[attempt.guid]=nil end
    end
    button.castFeedbackAttempt=nil
    button.activeCastGUID=nil;button.activeChannel=nil
    if self.feedbackAttempts then self.feedbackAttempts[button]=nil end
    self:SetIconFeedback(button,nil)
end

function F:ResolveCastFeedbackIDs(candidate)
    local ids={}
    local function add(id)
        if public(id) and type(id)=="number" and id>0 and id<math.huge and id==math.floor(id) then ids[id]=true; return true end
    end
    local function spell(id)
        if not add(id) then return end


        for _,resolver in ipairs({C_Spell.GetBaseSpell or false,C_Spell.GetOverrideSpell or false}) do
            if resolver then local ok,alias=pcall(resolver,id); if ok then add(alias) end end
        end
        if C_Spell.GetSpellInfo then
            local ok,info=pcall(C_Spell.GetSpellInfo,id)
            if ok and public(info) and type(info)=="table" then add(info.spellID) end
        end
    end
    if candidate.spellID then spell(candidate.spellID)
    elseif candidate.itemID and C_Item.GetItemSpell then
        local ok,effect,id=pcall(C_Item.GetItemSpell,candidate.itemID)
        if ok then
            spell(id)
            if public(effect) and type(effect)=="table" then spell(effect.spellID); spell(effect.spellId)
            elseif public(effect) and type(effect)=="number" then spell(effect) end
        end
    end
    local entry=self.spells[candidate.key]
    if not next(ids) and candidate.itemID then
        if not InCombatLockdown() and C_Item.RequestLoadItemDataByID then
            self.feedbackItemRequests=self.feedbackItemRequests or {}
            if not self.feedbackItemRequests[candidate.itemID] then
                self.feedbackItemRequests[candidate.itemID]=true
                pcall(C_Item.RequestLoadItemDataByID,candidate.itemID)
            end
        end
        if entry and entry.stone=="soul" and not candidate.creation then
            for _,id in ipairs(entry.auraIDs or {}) do spell(id) end
        end
    end
    return ids
end

function F:PrepareCastFeedback(button,candidate,allowed)
    local previous=button.castFeedbackSource
    local hold=button.castHoldVisual
    local keepHold=hold and hold:IsShown() and previous
        and previous.key==candidate.key and previous.spellID==candidate.spellID
        and previous.itemID==candidate.itemID and previous.unit==candidate.unit
    if not keepHold then self:ClearIconFeedback(button) end
    button.castFeedbackAllowed=allowed
    button.castHoldEligible=false
    button.cooldownGeneration=nil
    button.castFeedbackSource={key=candidate.key,spellID=candidate.spellID,itemID=candidate.itemID,
        unit=candidate.unit,creation=candidate.creation,pet=candidate.pet}
    local ids=self:ResolveCastFeedbackIDs(button.castFeedbackSource)
    button.castFeedbackIDs=ids
end

function F:BeginIconCast(button,mouseButton,down)
    if not public(mouseButton) or not public(down) or down then return end
    if mouseButton=="LeftButton" or button.combatModifier then self:WarnFishingPole(button.castAction) end
    if mouseButton~="LeftButton" then return end
    if (not InCombatLockdown()and not self:IsDuelCombat() and not button.cleanupOnly and not button.outOfCombat)or self.testUI or not self.db or not self.db.combatClicks or (not button.castFeedbackAllowed and not button.castHoldEligible) then return end
    self:ClearIconFeedback(button)
    self.cooldownGeneration=(self.cooldownGeneration or 0)+1


    if button.castFeedbackSource then button.castFeedbackIDs=self:ResolveCastFeedbackIDs(button.castFeedbackSource) end
    local attempt={actor=button.pet and "pet"or "player",button=button,clicked=GetTime(),name=button.buffName or "spell/item",outcome="pending",events={},ids=button.castFeedbackIDs or {}}
    local expected={}
    for id in pairs(button.castFeedbackIDs or {}) do expected[#expected+1]=tostring(id) end
    table.sort(expected); attempt.expected=table.concat(expected,", ")
    local source=button.castFeedbackSource or {}
    attempt.source=source.itemID and ("Use item #"..source.itemID) or ((source.creation and "Create spell #" or "Cast spell #")..tostring(source.spellID or "unavailable"))
    self.feedbackClickWindow=attempt
    self.feedbackLastAttempt=attempt
    button.castFeedbackAttempt=attempt
    self.feedbackAttempts=self.feedbackAttempts or {}; self.feedbackAttempts[button]=attempt
    self:SetIconFeedback(button,"pending")

    C_Timer.After(20,function()
        if not attempt.finished and button.castFeedbackAttempt==attempt then
            attempt.finished=true
            attempt.outcome="unknown"
            if F.feedbackClickWindow==attempt then F.feedbackClickWindow=nil end
            if attempt.guid and F.feedbackByCast then F.feedbackByCast[attempt.guid]=nil end
            F.feedbackAttempts[button]=nil; F:SetIconFeedback(button,"unknown")
        end
    end)
end

function F:EndIconCast(button,mouseButton,down)
    if not public(mouseButton) or mouseButton~="LeftButton" or not public(down) or down then return end
    if self.feedbackClickWindow and self.feedbackClickWindow.button==button then self.feedbackClickWindow=nil end
end

local function availability(value)
    if not public(value) then return "restricted" end
    if value==nil or value=="" then return "missing" end
    return "available"
end

function F:ReportCastFeedback()
    local attempt=self.feedbackLastAttempt
    if not attempt then self:Print("No combat icon click has been recorded this session."); return end
    self:Print("v"..self.version.." last combat icon: "..attempt.name.."; result: "..attempt.outcome..".")
    self:Print("Expected spell IDs: "..(attempt.expected~="" and attempt.expected or "item effect unavailable")..".")
    self:Print("Action: "..attempt.source..".")
    if attempt.matchReason then self:Print("Matching: "..attempt.matchReason) end
    for _,message in ipairs(attempt.events) do self:Print(message) end
    if #attempt.events==0 then self:Print("No cast events were observed for this click.") end
end

function F:CastFeedbackEvent(event,unit,arg2,arg3,arg4)
    if event=="PLAYER_REGEN_ENABLED" then
        for _,overlay in pairs(self.overlays) do
            for _,button in ipairs(overlay.indicators.squares) do self:ClearIconFeedback(button) end
        end
        self.feedbackAttempts,self.feedbackByCast={},{}
        return
    end
    local last=self.feedbackLastAttempt
    if last and not last.finished and #last.events<10 and (not public(unit) or unit==(last.actor or "player")) then
        local sent=event=="UNIT_SPELLCAST_SENT"
        local guid,id
        if sent then guid,id=arg3,arg4 else guid,id=arg2,arg3 end
        local spell=public(id) and type(id)=="number" and tostring(id) or availability(id)
        local unitInfo=public(unit) and type(unit)=="string" and unit or availability(unit)
        local guidInfo=availability(guid)..(public(guid) and (" ("..type(guid)..")") or "")
        last.events[#last.events+1]=string.format("+%.3fs ",GetTime()-last.clicked)..event..": unit="..unitInfo..", cast ID="..guidInfo..", spell="..spell..(sent and (", recipient="..availability(arg2)) or "")
    end
    if not public(unit)or(unit~="player"and unit~="pet")or(not InCombatLockdown()and not self:IsDuelCombat()
        and not(last and (last.button.cleanupOnly or last.button.outOfCombat)))then return end
    local start=event=="UNIT_SPELLCAST_START"or event=="UNIT_SPELLCAST_CHANNEL_START"
    local update=event=="UNIT_SPELLCAST_DELAYED"or event=="UNIT_SPELLCAST_CHANNEL_UPDATE"
    local stop=event=="UNIT_SPELLCAST_STOP"or event=="UNIT_SPELLCAST_CHANNEL_STOP"
    if start or update or stop then
        local attempt=castID(arg2)and self.feedbackByCast and self.feedbackByCast[arg2]
        if not attempt and last and last.guid==arg2 then attempt=last end


        if not attempt and start and castID(arg2)and public(arg3)and type(arg3)=="number" then
            local ambiguous=false
            for _,pending in pairs(self.feedbackAttempts or {}) do
                if not pending.finished and not pending.guid and (pending.actor or "player")==unit
                    and pending.ids[arg3] and GetTime()-pending.clicked<=1 then
                    if attempt then ambiguous=true;break end
                    attempt=pending
                end
            end
            if not ambiguous and attempt then
                attempt.guid,attempt.spellID=arg2,arg3
                self.feedbackByCast=self.feedbackByCast or {}
                self.feedbackByCast[arg2]=attempt
            else attempt=nil end
        end
        if attempt and (attempt.actor or "player")==unit and castID(arg2)
            and attempt.guid==arg2 and public(arg3)and type(arg3)=="number"and attempt.ids[arg3] then
            attempt.button.activeCastGUID=(start or update)and arg2 or nil
            attempt.button.activeChannel=(event=="UNIT_SPELLCAST_CHANNEL_START"or event=="UNIT_SPELLCAST_CHANNEL_UPDATE")
            self.cooldownGeneration=(self.cooldownGeneration or 0)+1
            self:UpdateCombatCooldown(attempt.button)
            local hold=attempt.button.castHoldVisual
            if hold then
                hold.activeCastGUID,hold.activeChannel=attempt.button.activeCastGUID,attempt.button.activeChannel
                hold.cooldownGeneration=nil
                self:UpdateCombatCooldown(hold)
                self:RefreshSelfModifierCastBadge(hold)
            end
            if stop and not attempt.finished then self:FinishModifierCastHold(attempt.button,"unknown") end
        end
        return
    end
    if event=="UNIT_SPELLCAST_SENT" then
        local target,guid,id=arg2,arg3,arg4
        if not castID(guid) or not public(id) or type(id)~="number" then
            if last and not last.finished then last.matchReason="SENT has no usable public cast/spell identity." end
            return
        end
        local current=self.feedbackClickWindow
        if current and GetTime()-current.clicked>.1 then current=nil end
        if current and (current.actor or "player")==unit and current.ids[id] then current.sentObserved=true end
        local prior=self.feedbackByCast and self.feedbackByCast[guid]
        if prior and prior.guid==guid and prior.spellID==id then
            prior.sentObserved=true
            return
        end



        local match
        for button,attempt in pairs(self.feedbackAttempts or {}) do
            if (attempt.actor or "player")==unit and not attempt.finished and not attempt.guid and GetTime()-attempt.clicked<=1
                and attempt.ids[id] then
                if match then
                    match.matchReason="More than one pending click matches this spell; result is ambiguous."
                    attempt.matchReason=match.matchReason
                    return
                end
                match=attempt
            end
        end
        if match then
            match.guid,match.spellID=guid,id
            match.matchReason="Player SENT matched the expected spell; awaiting its cast ID result."
            self.feedbackByCast=self.feedbackByCast or {}; self.feedbackByCast[guid]=match
        elseif last and not last.finished then
            last.matchReason="SENT did not match a pending expected spell within the click window."
        end
        return
    end
    if event~="UNIT_SPELLCAST_SUCCEEDED" and event~="UNIT_SPELLCAST_FAILED" and event~="UNIT_SPELLCAST_FAILED_QUIET" and event~="UNIT_SPELLCAST_INTERRUPTED" then return end
    local guid,id=arg2,arg3
    if not public(id) or type(id)~="number" then
        if last and not last.finished then last.matchReason="Result spell identity is unavailable or restricted." end
        return
    end
    local readableGUID=castID(guid)
    local attempt=readableGUID and self.feedbackByCast and self.feedbackByCast[guid]



    if not attempt then
        local current=self.feedbackClickWindow
        if current and (current.actor or "player")==unit and GetTime()-current.clicked<=.1 and not current.finished
            and (not current.sentObserved or current.guid~=nil) and current.ids[id] then
            attempt=current; attempt.spellID=id
        end
    end
    if not attempt or (attempt.actor or "player")~=unit or attempt.finished or attempt.spellID~=id or attempt.button.castFeedbackAttempt~=attempt then
        if last and not last.finished then last.matchReason="Result has no matching pending cast ID and spell." end
        return
    end
    local state=event=="UNIT_SPELLCAST_SUCCEEDED" and "success" or "failed"
    attempt.finished=true; attempt.outcome=state
    attempt.matchReason="Confirmed matching player spellcast: "..state.."."
    if self.feedbackByCast then
        if readableGUID then self.feedbackByCast[guid]=nil end
        if attempt.guid then self.feedbackByCast[attempt.guid]=nil end
    end
    self.feedbackAttempts[attempt.button]=nil
    self:SetIconFeedback(attempt.button,state)
end

local events=CreateFrame("Frame")
for _,event in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_FAILED_QUIET","UNIT_SPELLCAST_INTERRUPTED","PLAYER_REGEN_ENABLED",
    "UNIT_SPELLCAST_START","UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE","UNIT_SPELLCAST_CHANNEL_STOP"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent",function(_,event,...) F:CastFeedbackEvent(event,...) end)

function F:CreateCombatFeedbackExamples(parent,result,clock)
    local function examples(control)
        local row=CreateFrame("Frame",nil,parent)
        row:SetPoint("LEFT",control,"LEFT",244,0)
        row:SetSize(220,26)
        return row
    end
    local function example(row,x,texture,label)
        local sample=CreateFrame("Frame",nil,row)
        sample:SetPoint("TOPLEFT",x,0);sample:SetSize(26,26)
        local icon=sample:CreateTexture(nil,"BACKGROUND")
        icon:SetAllPoints(sample);icon:SetTexture(texture)
        self:AddOptionsText(row,label,x+32,-7,104)
        return sample
    end
    local results=examples(result)
    for i,state in ipairs({"success","failed"}) do
        local sample=example(results,(i-1)*106,"Interface\\Icons\\Spell_Shadow_SoulGem",i==1 and "Success" or "Failed")
        sample.feedbackExample=true
        self:CreateCastFeedbackVisual(sample);self:SetIconFeedback(sample,state)
    end
    local countdown=examples(clock)
    local timer=example(countdown,0,"Interface\\Icons\\Spell_Nature_ResistNature","Seconds left")
    local shade=timer:CreateTexture(nil,"ARTWORK")
    shade:SetAllPoints();shade:SetColorTexture(0,0,0,.42)
    local number=timer:CreateFontString(nil,"OVERLAY","GameFontHighlightOutline")
    number:SetPoint("CENTER");number:SetText("2.4")
    return results,countdown
end
