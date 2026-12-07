local _,F=...
local PREFIX="BuffRagVersion"
local REMEMBER_FOR=3*24*60*60
local CHANNELS={GUILD=true,PARTY=true,RAID=true}
local lastSent,pending={},{}
local newest,noticeReady,notified,groupChannelAtLastCheck

local function public(value)
    return not (issecretvalue and issecretvalue(value))
end

local function parse(value,allowTestBuild)
    if not public(value) or type(value)~="string" or #value>24 then return end
    local a,b,c,d=value:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
    if not a then a,b,c=value:match("^(%d+)%.(%d+)%.(%d+)$") end
    if not a or (d and not allowTestBuild) then return end
    local parts={tonumber(a),tonumber(b),tonumber(c),tonumber(d) or 0}
    for _,part in ipairs(parts) do if part>9999 then return end end
    return parts
end

local function newer(a,b)
    for i=1,4 do
        if a[i]~=b[i] then return a[i]>b[i] end
    end
    return false
end

local function plausible(theirs,mine)
    if theirs[1]==mine[1] then
        return theirs[2]<=mine[2]+50 and theirs[3]<=999
    end
    return theirs[1]==mine[1]+1 and theirs[2]<=50 and theirs[3]<=999
end

local function now()
    if type(time)~="function" then return end
    local ok,value=pcall(time)
    if ok and public(value) and type(value)=="number" then return value end
end

local function remember(version,parts)
    if not newest or newer(parts,parse(newest,false)) then newest=version end
    local stamp=now()
    if not stamp then return end
    BuffRagVersionDB=type(BuffRagVersionDB)=="table" and BuffRagVersionDB or {}
    local known=parse(BuffRagVersionDB.version,false)
    if not known or newer(parts,known) then
        BuffRagVersionDB.version,BuffRagVersionDB.heardAt=version,stamp
    elseif not newer(known,parts) then
        BuffRagVersionDB.heardAt=stamp
    end
end

local function showNotice()
    if notified then return end
    local mine=parse(F.version,true)
    if not mine then return end
    local db=BuffRagVersionDB
    if type(db)=="table" then
        local known=parse(db.version,false)
        local stamp,current=tonumber(db.heardAt),now()
        if known and plausible(known,mine) and stamp and current and current>=stamp and current-stamp<=REMEMBER_FOR and newer(known,mine) then
            if not newest or newer(known,parse(newest,false)) then newest=db.version end
        else
            db.version,db.heardAt=nil,nil
        end
    end
    local latest=parse(newest,false)
    if latest and newer(latest,mine) then
        notified=true
        F:Print("Version "..newest.." is available (you have "..F.version.."). Update on CurseForge.")
    end
end

local function availableToSend()
    if not parse(F.version,false) then return false end
    local chat=C_ChatInfo
    if not (chat and type(chat.SendAddonMessage)=="function") then return false end
    for _,name in ipairs({"InChatMessagingLockdown","AreOutgoingAddonChatMessagesRestricted"}) do
        local fn=chat[name]
        if type(fn)=="function" then
            local ok,value=pcall(fn)
            if not ok or not public(value) or value==true then return false end
        end
    end
    return true
end

local function send(channel)
    if not CHANNELS[channel] or not availableToSend() then return false end
    local sentAt=GetTime()
    if lastSent[channel] and sentAt-lastSent[channel]<8 then return false end
    local ok,result=pcall(C_ChatInfo.SendAddonMessage,PREFIX,F.version,channel)
    if not ok or not public(result) then return false end
    local success=Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success or 0
    if result~=nil and result~=true and result~=success then return false end
    lastSent[channel]=sentAt
    return true
end

local function homeGroupChannel()
    if not LE_PARTY_CATEGORY_HOME then return end
    local function joined(fn)
        if type(fn)~="function" then return false end
        local ok,value=pcall(fn,LE_PARTY_CATEGORY_HOME)
        return ok and public(value) and value==true
    end
    if joined(IsInRaid) then return "RAID" end
    if joined(IsInGroup) then return "PARTY" end
end

local function broadcast()
    if type(IsInGuild)=="function" then
        local ok,joined=pcall(IsInGuild)
        if ok and public(joined) and joined then send("GUILD") end
    end
    local channel=homeGroupChannel()
    groupChannelAtLastCheck=channel
    if channel then send(channel) end
end

local function onMessage(prefix,message,channel)
    if not public(prefix) or prefix~=PREFIX or not public(channel) or not CHANNELS[channel] then return end
    local theirs,mine=parse(message,false),parse(F.version,true)
    if not theirs or not mine or not plausible(theirs,mine) then return end
    if newer(theirs,mine) then
        if pending[channel] then pending[channel].wanted=false end
        remember(message,theirs)
        if noticeReady then showNotice() end
    elseif newer(mine,theirs) and parse(F.version,false) then
        local request=pending[channel]
        if request then
            request.wanted=true
        else
            request={wanted=true}
            pending[channel]=request
            local elapsed=GetTime()-(lastSent[channel] or -100)
            local delay=math.max(0,8-elapsed)+1+math.random()*3
            C_Timer.After(delay,function()
                if pending[channel]~=request then return end
                pending[channel]=nil
                if request.wanted then send(channel) end
            end)
        end
    else
        if pending[channel] then pending[channel].wanted=false end
    end
end

function F:StartVersionCheck()
    if self.versionCheckStarted then return end
    if not (C_ChatInfo and type(C_ChatInfo.RegisterAddonMessagePrefix)=="function") then return end
    local ok,result=pcall(C_ChatInfo.RegisterAddonMessagePrefix,PREFIX)
    if not ok or not public(result) or result==false then return end
    local success=Enum and Enum.RegisterAddonMessagePrefixResult and Enum.RegisterAddonMessagePrefixResult.Success or 0
    local duplicate=Enum and Enum.RegisterAddonMessagePrefixResult and Enum.RegisterAddonMessagePrefixResult.DuplicatePrefix or 1
    if result~=nil and result~=true and result~=success and result~=duplicate then return end
    self.versionCheckStarted=true
    local events=CreateFrame("Frame")
    for _,event in ipairs({"PLAYER_LOGIN","GROUP_ROSTER_UPDATE","CHAT_MSG_ADDON"}) do events:RegisterEvent(event) end
    events:SetScript("OnEvent",function(_,event,a,b,c)
        if event=="CHAT_MSG_ADDON" then
            onMessage(a,b,c)
        elseif event=="PLAYER_LOGIN" then
            C_Timer.After(8,function()
                broadcast()
                C_Timer.After(6,function() noticeReady=true;showNotice() end)
            end)
        elseif event=="GROUP_ROSTER_UPDATE" then
            local channel=homeGroupChannel()
            if channel~=groupChannelAtLastCheck then
                groupChannelAtLastCheck=channel
                if channel then C_Timer.After(2,function() if homeGroupChannel()==channel then send(channel) end end) end
            end
        end
    end)
    self.versionEvents=events
end
