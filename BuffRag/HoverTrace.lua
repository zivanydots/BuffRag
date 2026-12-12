local _, F = ...

local function readable(value)
    if issecretvalue and issecretvalue(value) then return "restricted" end
    return tostring(value)
end

local function call(object,method,...)
    if not object or not object[method] then return nil end
    local ok,a,b=pcall(object[method],object,...)
    if ok then return a,b end
end

local function keys()
    return (IsShiftKeyDown() and "S" or "-")
        ..(IsControlKeyDown() and "C" or "-")
        ..(IsAltKeyDown() and "A" or "-")
end

local function snapshot(overlay)
    local button=overlay.modifierClick
    local frame=button:GetParent()
    local hold=overlay.castHold
    return string.format("keys=%s mod=%s vis=%s show=%s flag=%s tracker=%s/%s gate=%s pointer=%s active=%s host=%s mask=%s hold=%s layer=%s:%s/%s:%s anchor=%s",
        keys(),readable(call(button,"GetAttribute","state-modpreview")),
        readable(call(button,"GetAttribute","state-visibility")),readable(call(button,"IsShown")),
        readable(call(button,"GetAttribute","preview-showing")),
        readable(call(overlay.hoverTracker,"IsShown")),
        readable(call(button,"GetAttribute","hover-tracked")),
        readable(call(button,"GetAttribute","debug-gate")),
        readable(call(button,"GetAttribute","debug-pointer")),
        readable(call(button,"GetAttribute","active-preview")),
        readable(call(overlay.previewHost,"IsShown")),
        readable(call(overlay.iconMask,"IsShown")),
        readable(call(hold,"IsShown")),
        readable(call(frame,"GetFrameStrata")),readable(call(frame,"GetFrameLevel")),
        readable(call(hold,"GetFrameStrata")),readable(call(hold,"GetFrameLevel")),
        readable(hold.anchorMode))
end

local function actionSnapshot(overlay,button,mouse,down)
    local shift,ctrl,alt=IsShiftKeyDown(),IsControlKeyDown(),IsAltKeyDown()
    local modifier=shift and not ctrl and not alt and "shift-"
        or ctrl and not shift and not alt and "ctrl-"
        or alt and not shift and not ctrl and "alt-" or ""
    local macro=call(button,"GetAttribute",modifier.."macrotext1")
    if not (issecretvalue and issecretvalue(macro)) and type(macro)=="string" then
        macro=macro:gsub("[\r\n]+"," ")
    end
    local selfcast=GetModifiedClick and GetModifiedClick("SELFCAST") or nil
    return string.format("button=%s mouse=%s down=%s frameUnit=%s boundUnit=%s action=%s macro=%s selfcast=%s",
        button==overlay.modifierClick and "modifier" or "base",readable(mouse),readable(down),
        readable(F:FrameUnit(button:GetParent(),overlay.frameKind)),
        readable(call(button,"GetAttribute","unit")),
        readable(call(button,"GetAttribute",modifier.."type1")),
        readable(macro),readable(selfcast))
end

function F:RecordModifierTrace(overlay,event)
    local trace=self.modifierTrace
    if not trace or not trace.active or not trace.frames[overlay] then return end
    local elapsed=GetTime()-trace.started
    if elapsed>90 then trace.active=false;trace.events:UnregisterEvent("MODIFIER_STATE_CHANGED");return end
    local unit=self:FrameUnit(overlay.modifierClick:GetParent(),overlay.frameKind)
    local label=(overlay.frameKind or "party")..":"..readable(unit)
    local line=string.format("+%.2fs %s %s / %s",elapsed,label,event,snapshot(overlay))
    if #trace.lines>=300 then table.remove(trace.lines,1);trace.dropped=trace.dropped+1 end
    trace.lines[#trace.lines+1]=line
end

function F:HookModifierTrace(overlay)
    if overlay.modifierTraceHooked then return end
    overlay.modifierTraceHooked=true
    local button=overlay.modifierClick
    for _,script in ipairs({"OnShow","OnHide","OnEnter","OnLeave"}) do
        button:HookScript(script,function() F:RecordModifierTrace(overlay,script) end)
    end
    button:HookScript("OnAttributeChanged",function(_,name)
        if type(name)=="string" and (name:match("^state%-") or name=="active-preview"
            or name=="preview-showing" or name=="debug-gate" or name=="debug-pointer") then
            F:RecordModifierTrace(overlay,name)
        end
    end)
    overlay.castHold:HookScript("OnShow",function() F:RecordModifierTrace(overlay,"cast-hold-show") end)
    overlay.castHold:HookScript("OnHide",function() F:RecordModifierTrace(overlay,"cast-hold-hide") end)
    for _,actionButton in ipairs({overlay.click,button}) do
        actionButton:HookScript("PostClick",function(clicked,mouse,down)
            F:RecordModifierTrace(overlay,"post-click "..actionSnapshot(overlay,clicked,mouse,down))
        end)
    end
    for _,script in ipairs({"OnShow","OnHide","OnEnter","OnLeave"}) do
        overlay.hoverTracker:HookScript(script,function() F:RecordModifierTrace(overlay,"tracker-"..script) end)
    end
end

function F:TrackModifierOverlay(overlay)
    local trace=self.modifierTrace
    if not trace or not trace.active or InCombatLockdown() then return end
    local kind=overlay.frameKind
    if trace.scope~="all" and kind~=trace.scope
        and not (trace.scope=="party" and kind=="raidParty") then return end
    if trace.frames[overlay] then return end
    trace.frames[overlay]=true
    self:HookModifierTrace(overlay)
    overlay.modifierClick:SetAttribute("debug-hover",true)
    self:RecordModifierTrace(overlay,"start")
end

function F:StartModifierTrace(scope)
    if InCombatLockdown() then
        self:Print("Start the modifier hover trace before combat.")
        return
    end
    scope=scope or "self"
    if scope~="self" and scope~="party" and scope~="raid" and scope~="target"
        and scope~="focus" and scope~="all" then
        self:Print("Use /brag debug hover start [self|party|raid|target|focus|all].")
        return
    end
    if self.modifierTrace and self.modifierTrace.active then
        self.modifierTrace.events:UnregisterEvent("MODIFIER_STATE_CHANGED")
    end
    local _,build=GetBuildInfo()
    local trace={started=GetTime(),version=self.version,build=build,lines={},dropped=0,frames={},active=true,scope=scope}
    local events=CreateFrame("Frame")
    trace.events=events
    self.modifierTrace=trace
    self.lastModifierTrace=nil
    if self.Discover then self:Discover() end
    for _,overlay in pairs(self.overlays) do
        self:TrackModifierOverlay(overlay)
    end
    events:RegisterEvent("MODIFIER_STATE_CHANGED")
    events:SetScript("OnEvent",function(_,_,key,state)
        if not trace.active then return end
        for overlay in pairs(trace.frames) do F:RecordModifierTrace(overlay,"key "..readable(key).."="..readable(state)) end
        C_Timer.After(0,function()
            if not trace.active then return end
            for overlay in pairs(trace.frames) do F:RecordModifierTrace(overlay,"settled") end
        end)
    end)
    self:Print("Modifier hover trace started for "..scope.." frames for up to 90 seconds. Reproduce the issue, then run /brag debug hover print.")
end

function F:PrintModifierTrace()
    local trace=self.modifierTrace
    if trace then
        trace.active=false
        trace.events:UnregisterEvent("MODIFIER_STATE_CHANGED")
        if not InCombatLockdown() then
            for overlay in pairs(trace.frames) do overlay.modifierClick:SetAttribute("debug-hover",nil) end
        end
        local report={string.format("Buff Rag v%s / Client build %s / modifier hover trace / %.1fs",
            trace.version,tostring(trace.build or "?"),GetTime()-trace.started)}
        if trace.dropped>0 then report[#report+1]=trace.dropped.." earlier events omitted." end
        for _,line in ipairs(trace.lines) do report[#report+1]=line end
        self.lastModifierTrace=report
        self.modifierTrace=nil
    end
    if not self.lastModifierTrace then
        self:Print("Run /brag debug hover start before testing.")
    elseif InCombatLockdown() then
        self:Print("Modifier hover trace saved. Run /brag debug hover print again outside combat to copy it.")
    else
        self:ShowPerformanceReport(self.lastModifierTrace,"Modifier Hover Trace")
    end
end
