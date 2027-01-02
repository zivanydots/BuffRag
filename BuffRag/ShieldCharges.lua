local _,F=...
local function public(value) return not (issecretvalue and issecretvalue(value)) end


local shieldByID={}
for _,entry in ipairs(F.classCatalogues.SHAMAN) do
    if entry.exclusive=="elementalShield" then
        for _,id in ipairs(entry.ids) do shieldByID[id]=entry.key end
    end
end

local function charges(aura)
    local count=aura.applications
    if public(count) and type(count)=="number" and count>0 then return count end

    local id=aura.auraInstanceID
    if C_UnitAuras.GetAuraApplicationDisplayCount and public(id) and id then
        local ok,text=pcall(C_UnitAuras.GetAuraApplicationDisplayCount,"player",id,1)
        if ok and public(text) and type(text)=="string" then
            local number=tonumber(text)
            if number and number>0 then return number end
        end
    end
end

local function readShield(self)
    local snapshot=self:ReadHelpfulAuras("player")
    local complete=snapshot.complete
    for _,aura in ipairs(snapshot.auras) do
        local id=aura.spellId
        if not public(id) or type(id)~="number" then
            complete=false
        elseif shieldByID[id] then
            return {key=shieldByID[id],count=charges(aura)}
        end
    end

    return {missing=complete}
end

function F:InvalidateShieldCharges()
    self.shieldSnapshot=nil
end

local function createBadge(button)

    local layer=CreateFrame("Frame",nil,button)
    layer:SetAllPoints(button)
    layer:SetFrameLevel(button:GetFrameLevel()+4)
    layer:EnableMouse(false)
    local text=layer:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    text:SetPoint("BOTTOMRIGHT",layer,"BOTTOMRIGHT",0,0)
    local glow=button.visual:CreateTexture(nil,"OVERLAY")
    glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    glow:SetPoint("CENTER",button.visual,"CENTER")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(1,.72,.18)
    local pulse=glow:CreateAnimationGroup()
    local alpha=pulse:CreateAnimation("Alpha")
    alpha:SetFromAlpha(.24)
    alpha:SetToAlpha(.88)
    alpha:SetDuration(1.1)
    alpha:SetSmoothing("IN_OUT")
    pulse:SetLooping("BOUNCE")
    button.shieldCount,button.shieldGlow,button.shieldPulse=text,glow,pulse
end

function F:PrepareShieldCharges(button,entry)
    if not entry or entry.exclusive~="elementalShield" then entry=nil end
    if not entry and not button.shieldEntry then return end


    if (not entry) ~= (not button.shieldEntry) then
        button.text:ClearAllPoints()
        button.text:SetPoint(entry and "TOPLEFT" or "CENTER")
    end
    button.shieldEntry=entry
    if entry then
        if not button.shieldCount then createBadge(button) end
        local size=self:FrameLayout(PlayerFrame,"self","combat").size
        button.shieldCount:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",math.max(8,math.floor(size*.46)),"THICKOUTLINE")
        button.shieldCount:SetAlpha(self.db.combatOpacity/100)
        button.shieldGlow:SetSize(size*1.55,size*1.55)
        self:InvalidateShieldCharges()
    end
    if button.shieldCount then
        button.shieldCount:SetText("")
        button.shieldPulse:Stop()
        button.shieldGlow:Hide()
        button.shieldValue=nil
    end
end

function F:UpdateShieldCharges(button)
    local entry=button.shieldEntry
    if not entry then return false end
    if not self.shieldSnapshot then

        local ok,state=pcall(readShield,self)
        self.shieldSnapshot=ok and state or {}
    end
    local state=self.shieldSnapshot
    local count=state.key==entry.key and state.count or nil
    if count~=button.shieldValue then
        button.shieldValue=count
        button.shieldCount:SetText(count and tostring(count) or "")
        if count==1 then button.shieldCount:SetTextColor(1,.65,0)
        else button.shieldCount:SetTextColor(1,1,1) end
    end

    local preferred=self.combatQueueIcon
    local remind=state.missing and (not preferred or not preferred.shieldEntry or preferred==button)
    if remind then
        if not button.shieldGlow:IsShown() then button.shieldGlow:Show() end
        if not button.shieldPulse:IsPlaying() then button.shieldPulse:Play() end
    elseif button.shieldGlow:IsShown() then
        button.shieldPulse:Stop()
        button.shieldGlow:Hide()
    end
    return count~=nil and count>1
end
