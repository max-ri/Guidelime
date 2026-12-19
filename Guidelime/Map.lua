local addonName, addon = ...
local L = addon.L

local HBD = LibStub("HereBeDragons-2.0")
local HBDPins = LibStub("HereBeDragons-Pins-2.0")

addon.D = addon.D or {}; local D = addon.D     -- Data/Data
addon.FM = addon.FM or {}; local FM = addon.FM -- Data/FlightmasterDB
addon.PT = addon.PT or {}; local PT = addon.PT -- Data/PositionTools
addon.DM = addon.DM or {}; local DM = addon.DM -- Data/MapDB
addon.CG = addon.CG or {}; local CG = addon.CG -- CurrentGuide
addon.E = addon.E or {}; local E = addon.E     -- Editor
addon.F = addon.F or {}; local F = addon.F     -- Frames
addon.MW = addon.MW or {}; local MW = addon.MW -- MainWindow
addon.EV = addon.EV or {}; local EV = addon.EV -- Events

addon.M = addon.M or {}; local M = addon.M     -- Map

M.MAX_MAP_INDEX = 58
M.SPECIAL_MAP_INDEX = {monster = 60, item = 61, object = 62, npc = 63, LOC = 63, ACCEPT = 59, TURNIN = 59}
M.mapIcons = {}

local function createIconFrame(t, index)
    local f = CreateFrame("Button")
	
	local frameLevel, layer = 7 - index, "OVERLAY"
	if frameLevel < -8 then frameLevel = frameLevel + 16; layer = "ARTWORK" end
	if frameLevel < -8 then frameLevel = frameLevel + 16; layer = "BORDER" end
	if frameLevel < -8 then frameLevel = frameLevel + 16; layer = "BACKGROUND" end
	if frameLevel < -8 then frameLevel = -8 end
    f.texture = f:CreateTexture(nil, layer, nil, frameLevel)
	M.setMapIconTexture(f, t)
	if t ~= "GOTO" then
		index = M.SPECIAL_MAP_INDEX[t]
	elseif index > M.MAX_MAP_INDEX then
		index = M.SPECIAL_MAP_INDEX.LOC
	end
	f.texture:SetTexCoord((index % 8) / 8, (index % 8 + 1) / 8, math.floor(index / 8) / 8, (math.floor(index / 8) + 1) / 8)
	-- dont mess with my icon
	f.texture.SetTexCoord = function() end
	f.texture.SetBackdrop = function() end
	f.texture.SetBackdropColor = function() end
	f.texture.SetBackdropBorderColor = function() end
	f.SetTexCoord = function() end
	f.SetBackdrop = function() end
	f.SetBackdropColor = function() end
	f.SetBackdropBorderColor = function() end
	f.isSkinned = true
	
    f.texture:SetAllPoints(f)

    f:SetPoint("CENTER", 0, 0)
    f:EnableMouse(false)
	f:SetScript("OnEnter", function(self) 
		if self.tooltip ~= nil and self.tooltip ~= "" then 
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT",0,-32)
			GameTooltip:SetText(self.tooltip); GameTooltip:Show()
			F.showingTooltip = true 
		end 
	end)
	f:SetScript("OnLeave", function(self) 
		if self.tooltip ~= nil and self.tooltip ~= "" and F.showingTooltip then 
			GameTooltip:Hide()
			F.showingTooltip = false 
		end 
	end)

    function f:Unload()
        HBDPins:RemoveMinimapIcon(M, self);
        HBDPins:RemoveWorldMapIcon(M, self);
        if(self.texture) then
            self.texture:SetVertexColor(1, 1, 1, 1);
        end
        self.miniMapIcon = nil;
		self:SetScript("OnUpdate", nil)
        self:Hide();
    end
    f:Hide()
    return f
end

function M.setMapIconTexture(f, t)
	if t ~= "GOTO" then t = "LOC" end
    f.texture:SetTexture(addon.icons["MAP_MARKER_" .. GuidelimeData["mapMarkerStyle" .. t]])
	f.texture:SetAlpha(GuidelimeData["mapMarkerAlpha" .. t])
    f.texture:SetWidth(GuidelimeData["mapMarkerSize" .. t])
    f.texture:SetHeight(GuidelimeData["mapMarkerSize" .. t])
    f:SetWidth(GuidelimeData["mapMarkerSize" .. t])
    f:SetHeight(GuidelimeData["mapMarkerSize" .. t])
end

function M.setMapIconTextures()
	for t, icons in pairs(M.mapIcons) do
		for i = 0, #icons do
			if icons[i] ~= nil then
				M.setMapIconTexture(icons[i].map, t)
				M.setMapIconTexture(icons[i].minimap, t)
			end
		end
	end
end

local function createMapIcon(t, i)
	if i == nil then
		i = #M.mapIcons[t] + 1
	end
	M.mapIcons[t][i] = {}
	M.mapIcons[t][i].map = createIconFrame(t, i)
	M.mapIcons[t][i].minimap = createIconFrame(t, i)
	M.mapIcons[t][i].index = i
	M.mapIcons[t][i].inUse = false
	return M.mapIcons[t][i]
end

local function getMapIcon(t, element, highlight)
	if M.mapIcons[t] == nil then M.mapIcons[t] = {} end
	if highlight then 
		if M.mapIcons[t][0] == nil then createMapIcon(t, 0) end
		return M.mapIcons[t][0] 
	end
	if M.mapIcons[t] ~= nil then
		for i = 0, #M.mapIcons[t] do
			local mapIcon = M.mapIcons[t][i]
			if mapIcon ~= nil then
				if mapIcon.inUse then 
					if mapIcon.mapID == element.mapID and mapIcon.x == element.x and mapIcon.y == element.y then
						return mapIcon
					end
				else
					return mapIcon
				end
			end
		end
	end
	return createMapIcon(t)		
end

function M.getMapTooltip(element)
	if not GuidelimeData.showTooltips then return end
	local tooltip
	if element and element.attached and element.attached.questId then 
		tooltip = CG.getQuestIcon(element.attached.questId, element.attached.t, element.attached.objective, element.attached.finished) .. 
			CG.getQuestText(element.attached.questId, element.attached.t, nil, element.step and element.step.active) 
		if element.attached.t ~= "ACCEPT" then
			local objectives
			if element.attached.t == "TURNIN" then
				objectives = true
			elseif element.attached.objective ~= nil then
				objectives = {element.attached.objective}
			elseif element.objectives ~= nil then
				objectives = element.objectives
			else
				objectives = true
			end
			local obj = CG.getQuestObjectiveText(element.attached.questId, objectives, "    ", element.npcId, element.objectId)
			if obj ~= "" then tooltip = tooltip .. "\n" .. obj end
		end
	end
	if tooltip == nil and element and element.step ~= nil then tooltip = CG.getStepText(element.step) end
	if element and element.estimate then if tooltip == nil then tooltip = L.ESTIMATE else tooltip = tooltip .. "\n" .. L.ESTIMATE end end
	return tooltip
end

function M.addMapIcon(element, highlight, active)
	if element.x == nil or element.y == nil or element.mapID == nil then return end	
	local mapIcon = getMapIcon(element.markerTyp or element.t, element, highlight)
	if mapIcon == nil then return end
	if not active then
		if GuidelimeData.maxNumOfMarkersGOTO > 0 then
			local maxIndex = M.lastActiveIndex and (GuidelimeData.maxNumOfMarkersGOTO + M.lastActiveIndex) or GuidelimeData.maxNumOfMarkersGOTO
			if element.t == "GOTO" and mapIcon.index >= maxIndex - 1 then return end
		end
		if not element.step.active and element.t ~= "GOTO" then return end
	else
		M.lastActiveIndex = mapIcon.index
	end
	local tooltip = M.getMapTooltip(element)
	if not mapIcon.inUse then
		mapIcon.map.tooltip = tooltip
		mapIcon.minimap.tooltip = tooltip
	elseif tooltip ~= nil then
		mapIcon.map.tooltip = (mapIcon.map.tooltip or "") .. "\n" .. tooltip
		mapIcon.minimap.tooltip = (mapIcon.minimap.tooltip or "") .. "\n" .. tooltip
	end
	if element.t == "GOTO" and element.step and element.step.gotoIndexes and element.step.gotoIndexes[mapIcon.index] then return end
	mapIcon.instance = element.instance
	mapIcon.wx = element.wx
	mapIcon.wy = element.wy	
	mapIcon.mapID = element.mapID
	mapIcon.x = element.x
	mapIcon.y = element.y
	mapIcon.inUse = true
	element.mapIndex = mapIcon.index
	if element.t == "GOTO" and element.step then 
		if element.step.gotoIndexes == nil then element.step.gotoIndexes = {} end
		element.step.gotoIndexes[element.mapIndex] = true
	end
	--if addon.debugging then print("LIME : addMapIcon", element.mapID, element.x / 100, element.y / 100, highlight) end
end

function M.removeMapIcons()
	HBDPins:RemoveAllWorldMapIcons(M)
	HBDPins:RemoveAllMinimapIcons(M)
	for _, icons in pairs(M.mapIcons) do
		for i, mapIcon in pairs(icons) do
			mapIcon.inUse = false
		end
	end
	if CG.currentGuide ~= nil then
		for i, step in ipairs(CG.currentGuide.steps) do
			for j, element in ipairs(step.elements) do
				element.mapIndex = nil
			end
			step.gotoIndexes = nil
		end
	end
end

local function showMapIcon(mapIcon, t)
	if mapIcon ~= nil and mapIcon.inUse then
		if t ~= "GOTO" then t = "LOC" end
		-- Hack for Scarlet Enclave: world map icons are not shown in Scarlet Enclave therefore use map icon
		-- map icons are not useful for other zones on the other hand as then the icon will only appear in the map of the given zone and not in others
		-- same thing for Gilneas/Kezan/Wandering Isle
		if mapIcon.mapID == 124 or
		   mapIcon.mapID == 174 or mapIcon.mapID == 179 or mapIcon.mapID == 194 or mapIcon.mapID == 202 or 
		   mapIcon.mapID == 378 then
			if GuidelimeData["showMapMarkers" .. t] then HBDPins:AddWorldMapIconMap(M, mapIcon.map, mapIcon.mapID, mapIcon.x / 100, mapIcon.y / 100, 3) end
			if GuidelimeData["showMinimapMarkers" .. t] and not M.hideMinimapIconsAndArrowWhileBuffed then HBDPins:AddMinimapIconMap(M, mapIcon.minimap, mapIcon.mapID, mapIcon.x / 100, mapIcon.y / 100, true, mapIcon.index == 0) end
		elseif mapIcon.instance and mapIcon.wx and mapIcon.wy then
			if GuidelimeData["showMapMarkers" .. t] then HBDPins:AddWorldMapIconWorld(M, mapIcon.map, mapIcon.instance, mapIcon.wx, mapIcon.wy, 3) end
			if GuidelimeData["showMinimapMarkers" .. t] and not M.hideMinimapIconsAndArrowWhileBuffed then HBDPins:AddMinimapIconWorld(M, mapIcon.minimap, mapIcon.instance, mapIcon.wx, mapIcon.wy, true, mapIcon.index == 0) end
		end
	end
end

function M.showMapIcons()
	for t, icons in pairs(M.mapIcons) do
		for i = #icons, 0, -1 do
			showMapIcon(icons[i], t)
		end
	end
	if M.updateFrame == nil then
		M.updateFrame = CreateFrame("frame")
		M.updateFrame:SetScript("OnUpdate", M.updateArrow)
	end
	if M.arrowFrame == nil then
		M.arrowFrame = CreateFrame("FRAME", nil, UIParent)
		_G["GuidelimeArrow"] = M.arrowFrame
		M.arrowFrame:SetPoint(GuidelimeDataChar.arrowRelative, UIParent, GuidelimeDataChar.arrowRelative, GuidelimeDataChar.arrowX, GuidelimeDataChar.arrowY)
	    M.arrowFrame.texture = M.arrowFrame:CreateTexture(nil, "OVERLAY")
	    M.setArrowTexture(true)
	    M.arrowFrame.texture:SetAllPoints()
		M.arrowFrame:SetAlpha(GuidelimeDataChar.arrowAlpha)
		M.arrowFrame:SetWidth(GuidelimeDataChar.arrowSize)
		M.arrowFrame:SetHeight(GuidelimeDataChar.arrowSize)
		M.arrowFrame:SetMovable(true)
		M.arrowFrame:EnableMouse(true)
		M.arrowFrame:SetScript("OnMouseDown", function(this) 
			if not GuidelimeDataChar.arrowLocked then M.arrowFrame:StartMoving() end
		end)
		M.arrowFrame:SetScript("OnMouseUp", function(this) 
			M.arrowFrame:StopMovingOrSizing() 
			local _
			_, _, GuidelimeDataChar.arrowRelative, GuidelimeDataChar.arrowX, GuidelimeDataChar.arrowY = M.arrowFrame:GetPoint()
		end)
		M.arrowFrame.text = M.arrowFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		M.arrowFrame.text:SetPoint("TOP", M.arrowFrame, "BOTTOM", 0, -5)
		M.arrowFrame.text:SetFont(MW.getFontPath(), GuidelimeDataChar.arrowFontSize, "")
		M.arrowFrame.eta = M.arrowFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		M.arrowFrame.eta:SetPoint("TOP", M.arrowFrame.text, "BOTTOM", 0, -2)
		M.arrowFrame.eta:SetFont(MW.getFontPath(), GuidelimeDataChar.arrowFontSize, "")
		M.arrowFrame:SetScript("OnEnter", function(self) 
			if D.isAlive() then
				self.tooltip = M.getMapTooltip(self.element)
			else
				self.tooltip = L.ARROW_TOOLTIP_CORPSE
			end
			if self.tooltip ~= nil and self.tooltip ~= "" then 
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT",0,-32)
				GameTooltip:SetText(self.tooltip, nil, 1, true)
				-- The Classic client can still size SetText to the full string width.
				-- Constrain long arrow targets while letting short ones stay compact.
				if GameTooltipTextLeft1 then
					local textWidth = GameTooltipTextLeft1:GetStringWidth()
					GameTooltipTextLeft1:SetWidth(math.min(400, textWidth))
				end
				GameTooltip:Show()
				F.showingTooltip = true 
			end 
		end)
		M.arrowFrame:SetScript("OnLeave", function(self) 
			if self.tooltip ~= nil and self.tooltip ~= "" and F.showingTooltip then 
				GameTooltip:Hide()
				if GameTooltipTextLeft1 then GameTooltipTextLeft1:SetWidth(0) end
				F.showingTooltip = false 
			end 
		end)
	end
end

function M.getMapMarkerText(element)
	local index = element.mapIndex
	if element.t ~= "GOTO" then
		index = M.SPECIAL_MAP_INDEX[element.markerTyp or element.t]
	elseif index > M.MAX_MAP_INDEX then
		index = M.SPECIAL_MAP_INDEX.LOC
	end
	local t = element.t
	if t ~= "GOTO" then t = "LOC" end
	return "|T" .. addon.icons["MAP_MARKER_" .. GuidelimeData["mapMarkerStyle" .. t]] .. ":15:15:0:1:512:512:" .. 
		index % 8 * 64 .. ":" .. (index % 8 + 1) * 64 .. ":" .. 
		math.floor(index / 8) * 64 .. ":" .. (math.floor(index / 8) + 1) * 64 .. ":::|t"
end

function M.setArrowTexture(active)
	if GuidelimeData.arrowStyle == 1 then
		M.arrowFrame.texture:SetTexture(active and addon.icons.MAP_LIME_ARROW or addon.icons.MAP_LIME_ARROW_INACTIVE)
		M.arrowFrame.texture:SetVertexColor(1, 1, 1, active and 1 or 0.25)
		if not active then M.arrowFrame.texture:SetTexCoord(0, 1, 0, 1) end
	elseif GuidelimeData.arrowStyle == 2 then
		M.arrowFrame.texture:SetTexture(addon.icons.MAP_ARROW)
		M.arrowFrame.texture:SetVertexColor(0.5, 1, 0.2, active and 1 or 0.25)
	end
	M.arrowFrame:SetWidth(GuidelimeDataChar.arrowSize)
	M.arrowFrame:SetHeight(GuidelimeDataChar.arrowSize)
end

function M.getArrowIconText()
	local col, row = 0, 0
	if M.arrowFrame ~= nil and M.arrowFrame.col ~= nil then col = M.arrowFrame.col end
	if M.arrowFrame ~= nil and M.arrowFrame.row ~= nil then row = M.arrowFrame.row end
	if GuidelimeData.arrowStyle == 1 then
		return "|T" .. addon.icons.MAP_LIME_ARROW .. ":15:15:0:1:512:512:" .. 
			col * 64 .. ":" .. (col + 1) * 64 .. ":" .. 
			row * 64 .. ":" .. (row + 1) * 64 .. ":::|t"
	else --if GuidelimeData.arrowStyle == 2 then
		return "|T" .. addon.icons.MAP_ARROW .. ":15:15:0:1:512:512:" .. 
			col * 56 .. ":" .. (col + 1) * 56 .. ":" .. 
			row * 42 .. ":" .. (row + 1) * 42 .. ":127:255:51|t"
	end
end

-- Estimates the time until the player reaches the active arrow target, the same way TomTom's
-- crazy arrow does: measure how much the distance shrinks per second and average it over a
-- couple of samples to smooth out jitter, then divide the remaining distance by that speed.
local ETA_SAMPLE_INTERVAL = 1.0 -- seconds between speed samples
function M.updateArrowETA(active, dist2, elapsed)
	if not active or dist2 == nil then
		M.arrowLastETADistance = nil
		M.arrowSpeed = nil
		M.arrowSpeedSampleCount = 0
		M.arrowETAThrottle = 0
		M.arrowETAText = nil
		return
	end

	local dist = math.sqrt(dist2)
	M.arrowETAThrottle = (M.arrowETAThrottle or 0) + (elapsed or 0)
	if M.arrowETAThrottle >= ETA_SAMPLE_INTERVAL then
		local currentSpeed = 0
		if M.arrowLastETADistance and M.arrowLastETADistance > 0 then
			currentSpeed = (M.arrowLastETADistance - dist) / M.arrowETAThrottle
		end
		if (M.arrowSpeedSampleCount or 0) < 2 then
			M.arrowSpeed = ((M.arrowSpeed or 0) + currentSpeed) / 2
			M.arrowSpeedSampleCount = (M.arrowSpeedSampleCount or 0) + 1
		else
			M.arrowSpeedSampleCount = 0
			M.arrowSpeed = currentSpeed
		end
		M.arrowLastETADistance = dist
		M.arrowETAThrottle = 0
	end

	if M.arrowSpeed and M.arrowSpeed > 0 then
		local eta = dist / M.arrowSpeed
		M.arrowETAText = string.format("%d:%02d", math.floor(eta / 60), math.floor(eta % 60))
	else
		M.arrowETAText = nil
	end
end

-- Returns true when TomTom is installed, enabled and exposes the API Guidelime needs
-- in order to feed it waypoints and let it drive the crazy arrow instead.
function M.hasTomTomArrow()
	return TomTom ~= nil and TomTom.AddWaypoint ~= nil and TomTom.SetCrazyArrow ~= nil
end

-- Removes the waypoint Guidelime last handed to TomTom, if any.
function M.clearTomTomWaypoint()
	if M.tomtomUID and M.hasTomTomArrow() then
		TomTom:RemoveWaypoint(M.tomtomUID)
	end
	M.tomtomUID = nil
	M.tomtomTargetKey = nil
end

-- Feeds the currently active arrow target (quest step location or corpse) to TomTom,
-- so its own Crazy Arrow (with its own rendering, distance and ETA) tracks it instead
-- of Guidelime's built-in arrow. Guidelime's own arrow frame is kept hidden meanwhile.
function M.updateTomTomArrow()
	if M.arrowFrame:IsShown() then M.arrowFrame:Hide() end

	local element = M.arrowFrame.element
	local mapID, x, y, radius, title

	if not D.isAlive() then
		local zone = HBD:GetPlayerZone()
		local corpse = zone and C_DeathInfo.GetCorpseMapPosition(zone)
		if corpse ~= nil then
			mapID, x, y = zone, corpse.x, corpse.y
			title = L.ARROW_TOOLTIP_CORPSE
		end
	elseif not M.hideMinimapIconsAndArrowWhileBuffed and element ~= nil and
		element.mapID ~= nil and element.x ~= nil and element.y ~= nil and
		not element.completed then
		mapID, x, y = element.mapID, element.x / 100, element.y / 100
		radius = element.radius
		title = (element.attached and element.attached.title) or element.title or L.ARROW_CURRENT_STEP
	end

	if mapID == nil then
		M.clearTomTomWaypoint()
		return
	end

	local key = mapID .. ":" .. x .. ":" .. y
	if key ~= M.tomtomTargetKey then
		M.clearTomTomWaypoint()
		M.tomtomUID = TomTom:AddWaypoint(mapID, x, y, {
			title = title,
			from = addonName,
			persistent = false,
			silent = true,
			minimap = false,
			world = false,
			crazy = true,
			arrivaldistance = radius or 0,
		})
		M.tomtomTargetKey = key
	end
end

local ARROW_TEXT_INTERVAL = 0.5 -- seconds
M.updateArrowCount = 0
function M.updateArrow(frame, elapsed)
	D.wx, D.wy, D.instance = HBD:GetPlayerWorldPosition()
	D.face = GetPlayerFacing()
	if D.wx == nil or D.wy == nil or D.face == nil then 
		if M.arrowFrame ~= nil and M.arrowFrame:IsShown() then M.arrowFrame:Hide() end
		M.clearTomTomWaypoint()
		return 
	end
	if GuidelimeDataChar and GuidelimeDataChar.recording then 
		local zone = HBD:GetPlayerZone()
		if lastZone and zone ~= lastZone then EV.recordMarker("Player entering " .. (DM.zoneNames[zone] or zone)) end
		lastZone = zone
	end
	if M.arrowFrame == nil or addon.isLoading() then return end
	if not MW.mainFrame or not MW.mainFrame:IsShown() or not GuidelimeDataChar.showArrow then 
		if M.arrowFrame:IsShown() then M.arrowFrame:Hide() end
		M.clearTomTomWaypoint()
		return 
	end

	if GuidelimeData.useTomTomArrow and M.hasTomTomArrow() then
		M.updateTomTomArrow()
		return
	elseif M.tomtomUID then
		M.clearTomTomWaypoint()
	end
	
	M.arrowX, M.arrowY = nil, nil
	if not D.isAlive() then
		local corpse = HBD:GetPlayerZone() and C_DeathInfo.GetCorpseMapPosition(HBD:GetPlayerZone())
		if corpse ~= nil then
			M.arrowX, M.arrowY = HBD:GetWorldCoordinatesFromZone(corpse.x, corpse.y, HBD:GetPlayerZone())
			M.arrowInstance = D.instance
		end
	elseif not M.hideMinimapIconsAndArrowWhileBuffed and M.arrowFrame.element ~= nil and 
		M.arrowFrame.element.wx ~= nil and M.arrowFrame.element.wy ~= nil and 
		not M.arrowFrame.element.completed then
		M.arrowX, M.arrowY, M.arrowInstance = M.arrowFrame.element.wx, M.arrowFrame.element.wy, M.arrowFrame.element.instance
	end
	
	if M.arrowX == nil or M.arrowY == nil then 
		if M.lastArrowX and M.lastArrowY and M.arrowRadius2 then
			local dist2 = (D.wx - M.lastArrowX) * (D.wx - M.lastArrowX) + (D.wy - M.lastArrowY) * (D.wy - M.lastArrowY)
			if M.lastArrowInstance ~= D.instance or (dist2 >= M.arrowRadius2 * CG.GOTO_HYSTERESIS_FACTOR and M.lastDistance2 and M.lastDistance2 <= M.arrowRadius2 * CG.GOTO_HYSTERESIS_FACTOR) then
				if addon.debugging then print("LIME: position left") end
				CG.updateSteps()
				M.lastArrowX, M.lastArrowY, M.lastArrowInstance = nil, nil, nil
			end
			M.lastDistance2 = dist2
		end
	else
		M.lastArrowX, M.lastArrowY, M.lastArrowInstance = M.arrowX, M.arrowY, M.arrowInstance
	end
	
	local active = M.arrowX ~= nil and M.arrowY ~= nil and M.arrowInstance == D.instance
	local alpha = active and 1 or 0.25
	local angle, dist2, alpha
	if not active then
		angle = math.pi
	else
		angle = D.face - math.atan2(M.arrowX - D.wx, M.arrowY - D.wy)
		dist2 = (D.wx - M.arrowX) * (D.wx - M.arrowX) + (D.wy - M.arrowY) * (D.wy - M.arrowY)
		if M.arrowFrame.element and M.arrowFrame.element.radius then
			M.arrowRadius2 = M.arrowFrame.element.radius * M.arrowFrame.element.radius
			if dist2 < M.arrowRadius2 and (not M.lastDistance2 or M.lastDistance2 >= M.arrowRadius2) then
				if addon.debugging then print("LIME: position reached") end
				CG.updateSteps()
			end
		else
			M.arrowRadius2 = nil
		end
		M.lastDistance2 = dist2
	end
	M.updateArrowETA(active, dist2, elapsed)
	if GuidelimeData.arrowStyle == 1 then
		if active ~= M.arrowFrame.wasActive then M.setArrowTexture(active) end
		if active then
			local index = angle * 32 / math.pi
			if index >= 64 then index = index - 64 elseif index < 0 then index = index + 64 end
			M.arrowFrame.col = math.floor(index % 8)
			M.arrowFrame.row = math.floor(index / 8)
			M.arrowFrame.texture:SetTexCoord(M.arrowFrame.col / 8, (M.arrowFrame.col + 1) / 8, M.arrowFrame.row / 8, (M.arrowFrame.row + 1) / 8)
		end
	elseif GuidelimeData.arrowStyle == 2 then
		local index = -angle * 54 / math.pi
		if index < 0 then index = index + 108 end
		if index < 0 then index = index + 108 end
		M.arrowFrame.col = math.floor(index % 9)
		M.arrowFrame.row = math.floor(index / 9)
		M.arrowFrame.texture:SetTexCoord(M.arrowFrame.col * 56 / 512, (M.arrowFrame.col + 1) * 56 / 512, M.arrowFrame.row * 42 / 512, (M.arrowFrame.row + 1) * 42 / 512)
		M.arrowFrame.texture:SetVertexColor(0.5,1,0.2,alpha)
	end
	M.arrowFrame.wasActive = active
	if M.arrowFrame.element and M.arrowFrame.element.completed then
		M.arrowFrame.text:SetText(L.ARROW_POSITION_REACHED)
		M.arrowFrame.text:Show()
		M.arrowFrame.eta:Hide()
	elseif M.arrowX == nil or M.arrowY == nil then
		M.arrowFrame.text:SetText(L.ARROW_CURRENT_STEP)
		M.arrowFrame.text:Show()
		M.arrowFrame.eta:Hide()
	elseif M.arrowInstance ~= D.instance then
		M.arrowFrame.text:SetText(string.format(L.ARROW_GO_TO_INSTANCE, GetRealZoneText(M.arrowInstance)))
		M.arrowFrame.text:Show()
		M.arrowFrame.eta:Hide()
	else
		if GuidelimeData.arrowDistance then
			local dist = math.floor(math.sqrt(dist2))
			M.arrowFrame.text:SetText(dist .. " " .. L.YARDS)
			M.arrowFrame.text:Show()
		else
			M.arrowFrame.text:Hide()
		end
		if GuidelimeData.arrowETA and M.arrowETAText ~= nil then
			M.arrowFrame.eta:SetText(M.arrowETAText)
			M.arrowFrame.eta:Show()
		else
			M.arrowFrame.eta:Hide()
		end
	end
	if M.arrowFrame.element and M.arrowFrame.element.step then 
		-- update the arrow icon within the text of the current step
		local iconText = M.getArrowIconText()
		M.arrowTextElapsed = (M.arrowTextElapsed or 0) + (elapsed or 0)
		if iconText ~= M.arrowIconText or M.arrowFrame.element ~= M.arrowTextElement or M.arrowTextElapsed > ARROW_TEXT_INTERVAL then
			M.arrowIconText = iconText
			M.arrowTextElement = M.arrowFrame.element
			M.arrowTextElapsed = 0
			CG.updateStepText(M.arrowFrame.element.step.index)
		end
	end
	if not M.arrowFrame:IsShown() then M.arrowFrame:Show() end
	M.updateArrowCount = M.updateArrowCount + 1
	if M.updateArrowCount > 500 then
		M.updateArrowCount = 0
		if M.arrowFrame.element and (M.arrowFrame.element.specialLocation == "NEAREST_FLIGHT_POINT" or M.arrowFrame.element.estimate) then
			M.updateStepsMapIcons()
		end
	end
end

function M.showArrow(element)
	if M.arrowFrame ~= nil then
		M.arrowFrame.element = element 
	end
end

function M.hideArrow()
	if M.arrowFrame ~= nil then 
		M.arrowFrame.element = nil
	end
	M.lastDistance2 = nil
	M.arrowLastETADistance = nil
	M.arrowSpeed = nil
	M.arrowSpeedSampleCount = 0
	M.arrowETAThrottle = 0
	M.arrowETAText = nil
end

function M.updateStepsMapIcons()
	if E.isEditorShowing() or CG.currentGuide == nil then return end
	if addon.postponeUpdate() then return end
	M.removeMapIcons()
	M.lastActiveIndex = nil
	local arrowElement
	local highlight = true
	local activeGoto
	for _, step in ipairs(CG.currentGuide.steps) do
		if not step.skip and not step.completed and step.available and
			(step.reputation == nil or D.isRequiredReputation(step.reputation, step.repMin, step.repMax)) then
			for _, element in ipairs(step.elements) do
				if element.t == "GOTO" and step.active then
					activeGoto = element
					if element.specialLocation == "NEAREST_FLIGHT_POINT" and D.wx ~= nil and D.wy ~= nil then
						local fp = FM.getNearestFlightPoint(D.wx, D.wy, D.instance, D.faction)
						for k,v in pairs(fp or {}) do element[k] = v end
						--if addon.debugging then print("LIME: nearest flight point", element.x, element.y, element.mapID, element.wx, element.wy, element.instance) end
					elseif element.attached and element.attached.questId and D.wx ~= nil and D.wy ~= nil then
						CG.updatePosElement(PT.getQuestPosition(element.attached.questId, element.attached.t, CG.getQuestActiveObjectives(element.attached.questId, element.attached.objective), D), element)
						--if addon.debugging and element.x then print("LIME: quest position", element.x, element.y, element.mapID, element.wx, element.wy, element.instance) end
					elseif element.attached and element.attached.t == "COLLECT_ITEM" and D.wx ~= nil and D.wy ~= nil then
						CG.updatePosElement(PT.getItemPosition(element.attached.itemId, D), element)
						--if addon.debugging and element.x then print("LIME: quest position", element.x, element.y, element.mapID, element.wx, element.wy, element.instance) end
					elseif element.attached and element.attached.t == "TARGET" and D.wx ~= nil and D.wy ~= nil then
						CG.updatePosElement(PT.getNPCPosition(element.attached.targetNpcId, D), element)
						--if addon.debugging and element.x then print("LIME: quest position", element.x, element.y, element.mapID, element.wx, element.wy, element.instance) end
					end
					if not element.completed and element.x ~= nil then
						M.addMapIcon(element, highlight, true)
						if highlight then
							if GuidelimeDataChar.showArrow then 
								arrowElement = element
							end
							highlight = false
						end
					end
				elseif (element.t == "LOC" or element.t == "GOTO") and 
					not element.completed and element.specialLocation == nil and 
						(element.attached == nil or not element.attached.completed) and
						(element.attached == nil or element.attached.t ~= "COMPLETE" or CG.isQuestObjectiveActive(element.attached.questId, element.objectives, element.attached.objective)) then 
					M.addMapIcon(element, false, false) 
				end
			end
		end
	end
	M.showMapIcons()
	M.showArrow(arrowElement or activeGoto)
end
