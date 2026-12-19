local addonName, addon = ...
local L = addon.L

local HBD = LibStub("HereBeDragons-2.0")

addon.D = addon.D or {}; local D = addon.D     -- Data/Data
addon.QT = addon.QT or {}; local QT = addon.QT -- Data/QuestTools
addon.AB = addon.AB or {}; local AB = addon.AB -- ActionButtons
addon.CG = addon.CG or {}; local CG = addon.CG -- CurrentGuide
addon.E = addon.E or {}; local E = addon.E     -- Editor
addon.EV = addon.EV or {}; local EV = addon.EV -- Events
addon.F = addon.F or {}; local F = addon.F     -- Frames
addon.G = addon.G or {}; local G = addon.G     -- Guides
addon.M = addon.M or {}; local M = addon.M     -- Map
addon.O = addon.O or {}; local O = addon.O     -- Options
addon.QL = addon.QL or {}; local QL = addon.QL -- QuestLog
addon.QUESTIE = addon.QUESTIE or {}; local QUESTIE = addon.QUESTIE -- Data/Questie

addon.MW = addon.MW or {}; local MW = addon.MW -- MainWindow

MW.COLOR_QUEST_DEFAULT = "|cFF59C4F1"
MW.COLOR_LEVEL_RED = "|cFFFF1400"
MW.COLOR_LEVEL_ORANGE = "|cFFFFA500"
MW.COLOR_LEVEL_YELLOW = "|cFFFFFF00"
MW.COLOR_LEVEL_GREEN = "|cFF008000"
MW.COLOR_LEVEL_GRAY = "|cFF808080"
MW.COLOR_WHITE = "|cFFFFFFFF"
MW.COLOR_LIGHT_BLUE = "|cFF99CCFF"
MW.COLOR_INACTIVE = "|cFF666666"
MW.COLOR_Hostile = "|cFFFF0000"
MW.COLOR_Friendly = "|cFF00FF00"
MW.COLOR_Neutral = "|cFFFFFF00"
MW.COLOR_SPELL_RANK = "|cFFD1B38A"

MW.GAP = 2

MW.MIN_WIDTH = 120
MW.MIN_HEIGHT = 30

function MW.getFontPath()
	return GuidelimeDataChar.mainFrameFont and ("Fonts\\" .. GuidelimeDataChar.mainFrameFont .. ".TTF") or GameFontNormal:GetFont()
end

function MW.getLevelColor(level)
	if level == nil then
		return MW.COLOR_LEVEL_GRAY
	elseif level > D.level + 4 then
		return MW.COLOR_LEVEL_RED
	elseif level > D.level + 2 then
		return MW.COLOR_LEVEL_ORANGE
	elseif level >= D.level - 2 then
		return MW.COLOR_LEVEL_YELLOW
	elseif level >= D.level - 4 - math.min(4, math.floor(D.level / 10)) then
		return MW.COLOR_LEVEL_GREEN
	else
		return MW.COLOR_LEVEL_GRAY
	end
end

function MW.getRequiredLevelColor(level)
	if level == nil or level <= D.level then
		return MW.COLOR_LIGHT_BLUE
	else
		return MW.COLOR_LEVEL_RED
	end
end

local function getWowheadQuestUrl(questId)
	return L["WOWHEAD_URL_" .. D.flavor] .. "/quest=" .. questId
end

function MW.getStepNoteText(step)
	return GuidelimeDataChar.showNotes and step and step.guide and GuidelimeData.notes and 
		GuidelimeData.notes[step.guide.name] and GuidelimeData.notes[step.guide.name][step.line] and 
		GuidelimeData.notes[step.guide.name][step.line].text
end

local function saveStepNote(text, step)
	if step == nil then return end
	if addon.debugging then print("saveStepNote", text, step) end
	if GuidelimeData.notes == nil then GuidelimeData.notes = {} end
	if GuidelimeData.notes[step.guide.name] == nil then GuidelimeData.notes[step.guide.name] = {} end
	if text == nil or text == "" then
		GuidelimeData.notes[step.guide.name][step.line] = nil
		if next(GuidelimeData.notes[step.guide.name]) == nil then GuidelimeData.notes[step.guide.name] = nil end
		if next(GuidelimeData.notes) == nil then GuidelimeData.notes = nil end
	else
		GuidelimeData.notes[step.guide.name][step.line] = {text = text, stepText = step.text, stepDisplay = CG.getStepText(step)}
	end
	CG.updateStepsText()
	if O.optionsFrame and O.optionsFrame.resetGuideNotes then O.optionsFrame.resetGuideNotes:SetEnabled(GuidelimeData.notes and CG.currentGuide and GuidelimeData.notes[CG.currentGuide.name]) end
	if O.optionsFrame and O.optionsFrame.resetAllNotes then O.optionsFrame.resetAllNotes:SetEnabled(GuidelimeData.notes) end
end

local function showStepNotePopup(stepIndex)
	local step = CG.currentGuide and CG.currentGuide.steps and CG.currentGuide.steps[stepIndex]
	if step == nil or step.guide == nil then return end

	local popup = F.createPopupFrame(nil, 
		function(self) saveStepNote(self.textbox:GetText(), self.step) end, true, 190, 
		function(self) saveStepNote(nil, self.step) end)
	popup.step = step
	
    local scrollFrame = CreateFrame("ScrollFrame", nil, popup, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", popup, "TOPLEFT", 0, -14)
    scrollFrame:SetPoint("RIGHT", popup, "RIGHT", -34, 0)
    scrollFrame:SetPoint("BOTTOM", popup, "BOTTOM", 0, 34)

    local content = CreateFrame("Frame", nil, scrollFrame) 
    content:SetSize(1, 1) 
    scrollFrame:SetScrollChild(content)
	
	popup.title = F.addMultilineText(content, "Note for: " .. CG.getStepText(step))
	popup.title:SetPoint("TOP", content, "TOP", 0, -10)
	popup.title:SetPoint("LEFT", scrollFrame, "LEFT", 20, 0)
	popup.title:SetPoint("RIGHT", scrollFrame, "RIGHT", 0, 0)
	popup.textbox = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
	popup.textbox:SetPoint("TOP", popup.title, "BOTTOM", 0, -10)
	popup.textbox:SetPoint("LEFT", scrollFrame, "LEFT", 20, 0)
	popup.textbox:SetPoint("RIGHT", scrollFrame, "RIGHT", 0, 0)
	popup.textbox:SetHeight(24)
	popup.textbox:SetAutoFocus(false)
	popup.textbox:SetFontObject("GameFontNormal")
	popup.textbox:SetText(MW.getStepNoteText(step) or "")
	popup.textbox:SetCursorPosition(0)
	popup.textbox:SetScript("OnEnterPressed", function(self)
		saveStepNote(popup.textbox:GetText(), step)
		self:GetParent():GetParent():GetParent():Hide()
	end)
	popup.textbox:SetScript("OnEscapePressed", function(self) self:GetParent():Hide() end)
	popup.okBtn:SetText(SAVE or "Save")
	popup.extraBtn:SetText(DELETE or "Delete")
	popup:Show()
	popup.textbox:SetFocus()
	popup.textbox:HighlightText()
	return popup
end

function MW.showContextMenu(questId, anchor, index)
	local menuFrame = CreateFrame("Frame", "GuidelimeContextMenu", nil, "UIDropDownMenuTemplate")
	UIDropDownMenu_Initialize(menuFrame, function(self, level, menuList)
  		local info = UIDropDownMenu_CreateInfo()
		if index and GuidelimeDataChar.showNotes then
			local note = MW.getStepNoteText(CG.currentGuide.steps[index])
			info.text, info.notCheckable, info.icon, info.func = (note and note ~= "" and L.EDIT_NOTE or L.ADD_NOTE) .. "...", true, addon.icons.NOTE, function() 
				showStepNotePopup(index) 
			end
    		UIDropDownMenu_AddButton(info)
		end
		info.text, info.icon, info.func = L.HIDE_MAINFRAME, nil, MW.hideMainFrame
    	UIDropDownMenu_AddButton(info)
		info.text, info.func = L.AVAILABLE_GUIDES .. "...", G.showGuides
    	UIDropDownMenu_AddButton(info)
		info.text, info.func = GAMEOPTIONS_MENU .. "...", O.showOptions
    	UIDropDownMenu_AddButton(info)
		info.text, info.func = L.EDITOR .. "...", E.showEditor
    	UIDropDownMenu_AddButton(info)
		info.text, info.notCheckable, info.isNotRadio, info.checked, info.func = L.SHOW_GUIDE_TITLE, false, true, GuidelimeDataChar.showTitle, function()
			GuidelimeDataChar.showTitle = not GuidelimeDataChar.showTitle
			if O.optionsFrame ~= nil then
				O.optionsFrame.showTitle:SetChecked(GuidelimeDataChar.showTitle)
			end
			MW.updateMainFrame()
		end
    	UIDropDownMenu_AddButton(info)
		info.text, info.checked, info.icon, info.func = L.PIN_ONGOING_STEPS, GuidelimeDataChar.pinOngoingSteps ~= "DISABLED", addon.icons.PIN, function()
			if GuidelimeDataChar.pinOngoingSteps == "DISABLED" then
				GuidelimeDataChar.pinOngoingSteps = MW.lastPinOngoingSteps or "ABOVE"
			else
				MW.lastPinOngoingSteps = GuidelimeDataChar.pinOngoingSteps
				GuidelimeDataChar.pinOngoingSteps = "DISABLED"
			end
			if O.optionsFrame ~= nil then
				UIDropDownMenu_SetText(O.optionsFrame.pinOngoingStepsDropdown, L["SHOW_ONGOING_STEPS_" .. GuidelimeDataChar.pinOngoingSteps])
			end
			MW.updateMainFrame()
		end
    	UIDropDownMenu_AddButton(info)
		info.text, info.checked, info.icon, info.func = L.SHOW_COMPLETED_STEPS, GuidelimeDataChar.showCompletedSteps, addon.icons.COMPLETED, function()
			GuidelimeDataChar.showCompletedSteps = not GuidelimeDataChar.showCompletedSteps
			if O.optionsFrame ~= nil then
				O.optionsFrame.showCompletedSteps:SetChecked(GuidelimeDataChar.showCompletedSteps)
			end
			MW.updateMainFrame()
		end
    	UIDropDownMenu_AddButton(info)
		info.text, info.checked, info.icon, info.func = L.SHOW_UNAVAILABLE_STEPS, GuidelimeDataChar.showUnavailableSteps, addon.icons.UNAVAILABLE, function()
			GuidelimeDataChar.showUnavailableSteps = not GuidelimeDataChar.showUnavailableSteps
			if O.optionsFrame ~= nil then
				O.optionsFrame.showUnavailableSteps:SetChecked(GuidelimeDataChar.showUnavailableSteps)
			end
			MW.updateMainFrame()
		end
    	UIDropDownMenu_AddButton(info)
		info.text, info.checked, info.icon, info.func = L.SHOW_UPCOMING_STEPS, GuidelimeDataChar.showUpcomingSteps, addon.icons.ACCEPT, function()
			GuidelimeDataChar.showUpcomingSteps = not GuidelimeDataChar.showUpcomingSteps
			if O.optionsFrame ~= nil then
				O.optionsFrame.showUpcomingSteps:SetChecked(GuidelimeDataChar.showUpcomingSteps)
			end
			MW.updateMainFrame()
		end
    	UIDropDownMenu_AddButton(info)
		info.text, info.checked, info.icon, info.func = L.SHOW_MARKERS_ON .. " " .. L.MAP, GuidelimeData.showMapMarkersGOTO or GuidelimeData.showMapMarkersLOC, addon.icons.GOTO, Guidelime.toggleMapMarkers
    	UIDropDownMenu_AddButton(info)
		info.text, info.checked, info.icon, info.func = L.SHOW_MARKERS_ON .. " " .. L.MINIMAP, GuidelimeData.showMinimapMarkersGOTO or GuidelimeData.showMinimapMarkersLOC, addon.icons.GOTO, Guidelime.toggleMinimapMarkers
    	UIDropDownMenu_AddButton(info)
		if questId then
			info.text, info.notCheckable, info.icon, info.func = L.WOWHEAD_OPEN_QUEST, true, addon.icons.WOWHEAD, function()
				F.showUrlPopup(getWowheadQuestUrl(questId), anchor)
			end
    		UIDropDownMenu_AddButton(info)
		end
		info.text, info.notCheckable, info.icon, info.func = _G.CLOSE, true, nil, function(self) self:Hide() end
    	UIDropDownMenu_AddButton(info)
   	end)
	ToggleDropDownMenu(1, nil, menuFrame, "cursor", 3, -3)
end

function Guidelime.toggleMapMarkers()
	O.toggleOptions(GuidelimeData, "showMapMarkersGOTO", "showMapMarkersLOC")
	MW.updateMainFrame()
end

function Guidelime.toggleMinimapMarkers()
	O.toggleOptions(GuidelimeData, "showMinimapMarkersGOTO", "showMinimapMarkersLOC")
	MW.updateMainFrame()
end

local function saveFramePosition(parentFrame)
	local _, _, rel, x, y = parentFrame:GetPoint()
	x = math.floor(tonumber(x)); y = math.floor(tonumber(y))
	if parentFrame == MW.mainFrame then
		if rel ~= GuidelimeDataChar.mainFrameRelative or x ~= GuidelimeDataChar.mainFrameX or GuidelimeDataChar.mainFrameY ~= y then
			if rel ~= GuidelimeDataChar.mainFrameRelative then
				local toBorder = rel:match("LEFT$") or rel:match("RIGHT$")
				if toBorder then
					local toCenter = toBorder == "LEFT" and "RIGHT" or "LEFT"
					for _, buttons in ipairs({"showTargetButtons", "showUseItemButtons"}) do
						if GuidelimeDataChar[buttons] then
							GuidelimeDataChar[buttons] = toCenter
							if O.optionsFrame then
								O.optionsFrame[buttons .. toCenter]:SetChecked(true)
								O.optionsFrame[buttons .. toBorder]:SetChecked(false)
							end
						end
					end
					MW.updateMainFrame()
				end
				GuidelimeDataChar.mainFrameRelative = rel
			end
			GuidelimeDataChar.mainFrameX = x
			GuidelimeDataChar.mainFrameY = y
			return true
		end
	elseif parentFrame == MW.ongoingFrame then
		if GuidelimeDataChar.pinOngoingSteps == "MOVABLE" then
			GuidelimeDataChar.ongoingFrameX = x; GuidelimeDataChar.ongoingFrameY = y; GuidelimeDataChar.ongoingFrameRelative = rel
		end
	end
end

local function onMouseDown(self, button, dontMove)
	if button == "LeftButton" then
		local parentFrame = (self == MW.ongoingFrame or self:GetParent() == MW.ongoingFrame or (self:GetParent() and self:GetParent():GetParent() == MW.ongoingFrame)) and "ongoingFrame" or "mainFrame"
		if not GuidelimeDataChar[parentFrame .. "Locked"] and not dontMove then 
			MW[parentFrame]:StartMoving()
			if parentFrame == "ongoingFrame" then
				GuidelimeDataChar.pinOngoingSteps = "MOVABLE"
				MW.ongoingFrame.sizeGrabber:Show()
				if O.optionsFrame ~= nil then
					UIDropDownMenu_SetText(O.optionsFrame.pinOngoingStepsDropdown, L["SHOW_ONGOING_STEPS_MOVABLE"])
				end
			end
		end
		MW[parentFrame].lockBtn:SetAlpha(1)
	end
end

local function onMouseUp(self, button, isInside, i)
	local j = i and self.GetCursorPosition and CG.getElementByTextPos(self:GetCursorPosition(), i)
	local element = i and j and CG.currentGuide.steps[i].elements[j]
	local questId = element and element.questId
	if button == "LeftButton" then
		local url = element and element.url
		local linkGuide = element and element.linkGuide
		local parentFrame = (self == MW.ongoingFrame or self:GetParent() == MW.ongoingFrame or (self:GetParent() and self:GetParent():GetParent() == MW.ongoingFrame)) and MW.ongoingFrame or MW.mainFrame
		parentFrame:StopMovingOrSizing()
		parentFrame.lockBtn:SetAlpha(0)
		saveFramePosition(parentFrame)
		if questId then
			QL.showQuestLogFrame(questId)
		elseif url then
			F.showUrlPopup(url) 
		elseif linkGuide and CG.currentGuide.group then
			local guideName = CG.currentGuide.group .. " " .. linkGuide
			if addon.guides[guideName] ~= nil then G.loadGuide(guideName) end
		elseif i and not element then
			local note = MW.getStepNoteText(CG.currentGuide.steps[i]) 
			if note and note ~= "" then showStepNotePopup(i) end
		end
	elseif button == "RightButton" then
		MW.showContextMenu(questId, self, i)
	end
end

local function cleanSearchText(text)
	return (text or ""):lower()
		:gsub("|c%x%x%x%x%x%x%x%x", "")
		:gsub("|r", "")
		:gsub("|T.-|t", "")
		:gsub("^%s+", "")
		:gsub("%s+$", "")
end

local function setStepSearchHighlight(stepFrame, highlighted)
	if stepFrame == nil or stepFrame.textBox == nil then return end
	stepFrame.searchHighlight = highlighted
	local color = highlighted and "highlighted" or stepFrame.optionalStep and "optional" or "none"
	if stepFrame.color == color then return end
	stepFrame.color = color
	if highlighted then
		stepFrame.textBox:SetBackdropColor(0.2, 0.6, 0.2, 1)
	elseif stepFrame.optionalStep then
		stepFrame.textBox:SetBackdropColor(0.1, 0.35, 0.75, 1)
	else
		stepFrame.textBox:SetBackdropColor(0, 0, 0, 0)
	end
end

local function layoutSearchButton()
	if MW.mainFrame == nil or MW.mainFrame.searchBtn == nil then return end
	MW.mainFrame.searchBtn:ClearAllPoints()
	if GuidelimeDataChar.showTitle and MW.mainFrame.titleBox ~= nil and MW.mainFrame.titleBox:IsShown() then
		MW.mainFrame.searchBtn:SetPoint("TOPRIGHT", MW.mainFrame.titleBox, "BOTTOMRIGHT", 0, -12)
	else
		MW.mainFrame.searchBtn:SetPoint("TOPRIGHT", MW.mainFrame, "TOPRIGHT", -20, -11)
	end
end

local function clearLayout()
	if MW.mainFrame == nil then return end
	if MW.mainFrame.scrollFrame then MW.mainFrame.scrollFrame:ClearAllPoints() end
	if MW.mainFrame.pinnedStepsFrame then MW.mainFrame.pinnedStepsFrame:ClearAllPoints() end
	if MW.mainFrame.searchBox then MW.mainFrame.searchBox:ClearAllPoints() end
end

local function layoutSearchBox()
	if MW.mainFrame == nil or MW.mainFrame.scrollFrame == nil then return end
	MW.mainFrame.scrollFrame:ClearAllPoints()
	local pinned = GuidelimeDataChar.pinOngoingSteps == "PINNED" and MW.mainFrame.pinnedStepsFrame
	if pinned and pinned:IsShown() then
		pinned:ClearAllPoints()
		if MW.mainFrame.searchBox ~= nil and MW.mainFrame.searchBox:IsShown() then
			pinned:SetPoint("TOPLEFT", MW.mainFrame.searchBox, "BOTTOMLEFT", -6, -5)
		elseif GuidelimeDataChar.showTitle and MW.mainFrame.titleLine:IsShown() then
			pinned:SetPoint("TOPLEFT", MW.mainFrame.titleLine)
		else
			pinned:SetPoint("TOPLEFT", MW.mainFrame, "TOPLEFT", 4, -5)
		end
		pinned:SetPoint("RIGHT", MW.mainFrame, "RIGHT", -5, 0)
	end
	if MW.mainFrame.searchBox ~= nil and MW.mainFrame.searchBox:IsShown() then
		MW.mainFrame.searchBox:ClearAllPoints()
		MW.mainFrame.searchBox:SetWidth(math.max(70, MW.mainFrame:GetWidth() - 50))
		if GuidelimeDataChar.showTitle and MW.mainFrame.titleBox:IsShown() then
			MW.mainFrame.searchBox:SetPoint("TOPLEFT", MW.mainFrame.titleBox, "BOTTOMLEFT", -10, -10)
		else
			MW.mainFrame.searchBox:SetPoint("TOPLEFT", MW.mainFrame, "TOPLEFT", 10, -8)
		end
		if pinned and pinned:IsShown() and MW.pinnedBottomStep ~= nil then
			MW.mainFrame.scrollFrame:SetPoint("TOPLEFT", MW.pinnedBottomStep.textBox, "BOTTOMLEFT", -35, 0)
		else
			MW.mainFrame.scrollFrame:SetPoint("TOPLEFT", MW.mainFrame.searchBox, "BOTTOMLEFT", -6, -5)
		end
	elseif pinned and pinned:IsShown() and MW.pinnedBottomStep ~= nil then
		MW.mainFrame.scrollFrame:SetPoint("TOPLEFT", MW.pinnedBottomStep.textBox, "BOTTOMLEFT", -35, 0)
	elseif GuidelimeDataChar.showTitle and MW.mainFrame.titleLine:IsShown() then
		MW.mainFrame.scrollFrame:SetPoint("TOPLEFT", MW.mainFrame.titleLine)
	else
		MW.mainFrame.scrollFrame:SetPoint("TOPLEFT", MW.mainFrame, "TOPLEFT", 4, -5)
	end
	MW.mainFrame.scrollFrame:SetPoint("BOTTOMRIGHT", MW.mainFrame, "BOTTOMRIGHT", -5, 5)
end

local function scrollToStep(stepFrame)
	if MW.mainFrame == nil or MW.mainFrame.scrollFrame == nil or stepFrame == nil then return end
	local frameTop, frameBottom = stepFrame:GetTop(), stepFrame:GetBottom()
	local scrollTop, scrollBottom = MW.mainFrame.scrollFrame:GetTop(), MW.mainFrame.scrollFrame:GetBottom()
	if frameTop == nil or frameBottom == nil or scrollTop == nil or scrollBottom == nil then return end

	local scroll = MW.mainFrame.scrollFrame:GetVerticalScroll() or 0
	local range = MW.mainFrame.scrollFrame:GetVerticalScrollRange() or 0
	if frameTop > scrollTop then
		scroll = scroll - (frameTop - scrollTop) - MW.GAP
	elseif frameBottom < scrollBottom then
		scroll = scroll + (scrollBottom - frameBottom) + MW.GAP
	else
		return
	end
	MW.mainFrame.scrollFrame:SetVerticalScroll(math.max(0, math.min(scroll, range)))
end

local function showStepSearchMatch(matchIndex)
	if MW.mainFrame == nil or MW.mainFrame.searchMatches == nil then return end
	local stepIndex = MW.mainFrame.searchMatches[matchIndex]
	local stepFrame = stepIndex ~= nil and MW.mainFrame.steps and MW.mainFrame.steps[stepIndex]
	if stepFrame == nil then return end

	MW.mainFrame.searchMatchIndex = matchIndex
	MW.mainFrame.searchMatch = stepIndex
	setStepSearchHighlight(stepFrame, true)
	scrollToStep(stepFrame)
end

local function updateStepSearch(resetMatch)
	if MW.mainFrame == nil then return end
	if MW.mainFrame.steps ~= nil then
		for _, stepFrame in pairs(MW.mainFrame.steps) do
			setStepSearchHighlight(stepFrame, false)
		end
	end
	MW.mainFrame.searchMatch = nil
	MW.mainFrame.searchMatches = {}

	local searchText = cleanSearchText(MW.mainFrame.searchBox and MW.mainFrame.searchBox:GetText())
	if searchText == "" or MW.mainFrame.steps == nil or CG.currentGuide == nil then
		MW.mainFrame.searchText = searchText
		MW.mainFrame.searchMatchIndex = nil
		return
	end

	for i in ipairs(CG.currentGuide.steps) do
		local stepFrame = MW.mainFrame.steps[i]
		if stepFrame ~= nil and stepFrame.visible and stepFrame.textBox ~= nil and
			cleanSearchText(stepFrame.textBox:GetText()):find(searchText, 1, true) ~= nil then
			table.insert(MW.mainFrame.searchMatches, i)
		end
	end

	if #MW.mainFrame.searchMatches == 0 then
		MW.mainFrame.searchText = searchText
		MW.mainFrame.searchMatchIndex = nil
		return
	end

	if resetMatch or MW.mainFrame.searchText ~= searchText or MW.mainFrame.searchMatchIndex == nil or MW.mainFrame.searchMatchIndex > #MW.mainFrame.searchMatches then
		MW.mainFrame.searchMatchIndex = 1
	end
	MW.mainFrame.searchText = searchText
	showStepSearchMatch(MW.mainFrame.searchMatchIndex)
end

local function nextStepSearchMatch()
	if MW.mainFrame == nil then return end
	local searchText = cleanSearchText(MW.mainFrame.searchBox and MW.mainFrame.searchBox:GetText())
	if searchText == "" then return end
	if MW.mainFrame.searchText ~= searchText or MW.mainFrame.searchMatches == nil or #MW.mainFrame.searchMatches == 0 then
		updateStepSearch(true)
		return
	end

	if MW.mainFrame.steps ~= nil and MW.mainFrame.searchMatch ~= nil then
		setStepSearchHighlight(MW.mainFrame.steps[MW.mainFrame.searchMatch], false)
	end
	local nextIndex = (MW.mainFrame.searchMatchIndex or 0) + 1
	if nextIndex > #MW.mainFrame.searchMatches then nextIndex = 1 end
	showStepSearchMatch(nextIndex)
end

local function stepSearchIsOpen()
	return MW.mainFrame ~= nil and MW.mainFrame.searchBox ~= nil and MW.mainFrame.searchBox:IsShown()
end

local function setSearchButtonVisible(visible)
	if MW.mainFrame == nil or MW.mainFrame.searchBtn == nil then return end
	layoutSearchButton()
	if visible or stepSearchIsOpen() then
		MW.mainFrame.searchBtn:Show()
		MW.mainFrame.searchBtn:SetAlpha(stepSearchIsOpen() and 1 or 0.85)
	else
		MW.mainFrame.searchBtn:Hide()
	end
end

local function updateSearchButtonVisibility()
	if MW.mainFrame == nil then return end
	setSearchButtonVisible(MW.mainFrame:IsMouseOver())
end

local function updateSearchButtonVisibilitySoon()
	C_Timer.After(0.15, updateSearchButtonVisibility)
end

local function hideStepSearch()
	if MW.mainFrame == nil or MW.mainFrame.searchBox == nil then return end
	MW.mainFrame.searchBox:SetText("")
	MW.mainFrame.searchBox:ClearFocus()
	MW.mainFrame.searchBox:Hide()
	updateStepSearch(true)
	layoutSearchBox()
	updateSearchButtonVisibility()
end

local function showStepSearch()
	if MW.mainFrame == nil or MW.mainFrame.searchBox == nil then return end
	setSearchButtonVisible(true)
	MW.mainFrame.searchBox:Show()
	layoutSearchBox()
	MW.mainFrame.searchBox:SetFocus()
	MW.mainFrame.searchBox:HighlightText()
	updateStepSearch(true)
end

local function updateOngoingFrameHeight()
	if not MW.ongoingFrame or not MW.pinnedBottomStep or not MW.pinnedBottomStep.textBox then return end
	if MW.ongoingFrame:GetTop() and MW.pinnedBottomStep.textBox:GetBottom() then
		MW.ongoingFrame:SetHeight(MW.ongoingFrame:GetTop() - MW.pinnedBottomStep.textBox:GetBottom() + 10)
	end
	-- repeat this in case textBox wasn't setup the last time
	C_Timer.After(0.2, function()
		if not MW.ongoingFrame or not MW.pinnedBottomStep or not MW.pinnedBottomStep.textBox then return end
		if not MW.ongoingFrame:GetTop() or not MW.pinnedBottomStep.textBox:GetBottom() or 
			math.abs(MW.ongoingFrame:GetTop() - MW.pinnedBottomStep.textBox:GetBottom() + 10 - MW.ongoingFrame:GetHeight()) > 1 then
			if addon.debugging then print("LIME: updateOngoingFrameHeight needs repeating", MW.ongoingFrame:GetHeight(), "~=", MW.ongoingFrame:GetTop() and MW.pinnedBottomStep.textBox:GetBottom() and MW.ongoingFrame:GetTop() - MW.pinnedBottomStep.textBox:GetBottom() + 10) end
			updateOngoingFrameHeight()
		end
	end)
end

function MW.updateStepCheckbox(stepFrame, step)
	local checked = step.completed or step.skip or false
	local enabled = not step.completed or step.skip or false
	if stepFrame.checked ~= checked then
		stepFrame.checked = checked
		stepFrame:SetChecked(checked)
	end
	if stepFrame.enabled ~= enabled then
		stepFrame.enabled = enabled
		stepFrame:SetEnabled(enabled)
	end
end

-- With long guides there are hundreds of steps and most of them usually stay where they are. Therefore only change what is different from the last time.
local function setStepFramePosition(stepFrame, parent, anchor, anchorPoint, x, width)
	if stepFrame.parent ~= parent then
		stepFrame.parent = parent
		if stepFrame:GetParent() ~= parent then stepFrame:SetParent(parent) end
	end
	if stepFrame.anchor ~= anchor or stepFrame.anchorPoint ~= anchorPoint or stepFrame.anchorX ~= x then
		stepFrame.anchor, stepFrame.anchorPoint, stepFrame.anchorX = anchor, anchorPoint, x
		stepFrame:ClearAllPoints()
		stepFrame:SetPoint("TOPLEFT", anchor, anchorPoint, x, -MW.GAP)
	end
	if stepFrame.textWidth ~= width then
		stepFrame.textWidth = width
		stepFrame.textBox:SetWidth(width)
	end
end

local function hideUnusedStepFrames()
	for _, stepFrame in pairs(MW.mainFrame.steps) do
		if stepFrame.shown and not stepFrame.visible then
			stepFrame.shown = false
			stepFrame:Hide()
		end
	end
end

-- get a text box for a message at the end of the guide; frames cannot be deleted therefore they are used again
local function getMessageFrame(i, text, onClick)
	if MW.mainFrame.messageFrames == nil then MW.mainFrame.messageFrames = {} end
	local message = MW.mainFrame.messageFrames[i]
	if message == nil then
		message = F.addMultilineText(MW.mainFrame.scrollChild, nil, nil, nil, function(self, button)
			if (button == "RightButton") then
				MW.showContextMenu()
			else
				self.onClick()
			end
		end)
		MW.mainFrame.messageFrames[i] = message
	end
	message.onClick = onClick
	message:SetText(text)
	message:SetWidth(MW.mainFrame.scrollChild:GetWidth() - 20)
	message:SetFont(MW.getFontPath(), GuidelimeDataChar.mainFrameFontSize, "")
	message:Hide()
	return message
end

function MW.updateMainFrame(reset)
	if MW.mainFrame == nil or not GuidelimeDataChar.mainFrameShowing or not QT.isDataSourceReady() then return end
	if addon.postponeUpdate() then return end
	if addon.debugging then print("LIME: updating main frame") end

	if F.showingTooltip then GameTooltip:Hide(); F.showingTooltip = false end
	if MW.mainFrame.steps == nil then
		MW.mainFrame.steps = {}
	else
		for _, stepFrame in pairs(MW.mainFrame.steps) do
			stepFrame.visible = false
		end
		if reset then
			hideUnusedStepFrames()
			MW.mainFrame.steps = {}
		end
	end
	if MW.mainFrame.message ~= nil then
		for _, message in ipairs(MW.mainFrame.message) do
			message:Hide()
		end
	end
	if MW.mainFrame.waitMessage ~= nil then MW.mainFrame.waitMessage:Hide() end
	MW.mainFrame.message = {}
	CG.stopFading()

	if CG.currentGuide == nil or CG.currentGuide.name == nil and addon.D.level == 1 and GuidelimeData.autoSelectStartGuide then
		if addon.debugging then print("LIME: Automatically loading starting guide") end
		GuidelimeDataChar.currentGuide = addon.G.selectStartGuide()
		addon.CG.loadCurrentGuide(false)
	end
	
	if CG.currentGuide == nil or CG.currentGuide.name == nil then
		if addon.debugging then print("LIME: No guide loaded") end
		hideUnusedStepFrames()
		MW.mainFrame.message[1] = getMessageFrame(1, L.NO_GUIDE_LOADED, function() G.showGuides() end)
		MW.mainFrame.message[1]:SetPoint("TOPLEFT", MW.mainFrame.scrollChild, "TOPLEFT", 10, -15)
		MW.mainFrame.message[1]:Show()
	else
		MW.mainFrame.message = {}
		local nextGuides = {}
		local demo = false
		if CG.currentGuide.next ~= nil then
			for i, next in ipairs(CG.currentGuide.next) do
				if addon.guides[CG.currentGuide.group .. " " .. next] == nil and CG.currentGuide.download ~= nil then 
					demo = true
				elseif D.applies(addon.guides[CG.currentGuide.group .. " " .. next]) then
					table.insert(nextGuides, next)
				end
			end
		end
		if #nextGuides > 0 then
			local i = 1
			for _, next in ipairs(nextGuides) do
				local g = addon.guides[CG.currentGuide.group .. " " .. next]
				if g ~= nil and 
					D.applies(g) and
					(g.reputation == nil or D.isRequiredReputation(g.reputation, g.repMin, g.repMax)) then
					local msg
					if i == 1 then
						msg = L.GUIDE_FINISHED .. " " .. L.GUIDE_NEXT:format(MW.COLOR_WHITE .. next .. "|r")
					else
						msg = L.GUIDE_NEXT_ALT:format(MW.COLOR_WHITE .. next .. "|r")
					end
					MW.mainFrame.message[i] = getMessageFrame(i, msg, function() G.loadGuide(CG.currentGuide.group .. " " .. next) end)
					i = i + 1
				end
			end
		end
		local guide = addon.guides[CG.currentGuide.name]
		if #MW.mainFrame.message == 0 then
			MW.mainFrame.message[1] = getMessageFrame(1, L.GUIDE_FINISHED .. " " .. L.GUIDE_LOAD_ANOTHER, function() G.showGuides() end)
			if demo then
				MW.mainFrame.message[2] = getMessageFrame(2,
					string.format(L.DOWNLOAD_FULL_GUIDE, guide.downloadMinLevel, guide.downloadMaxLevel, guide.download, "\n|cFFAAAAAA" .. guide.downloadUrl), 
					function() F.showUrlPopup(guide.downloadUrl) end)
			end
		end
		
		--if addon.debugging then print("LIME: Showing guide " .. CG.currentGuide.name) end
		CG.updateSteps()

		local time
		if addon.debugging then time = debugprofilestop() end

		if GuidelimeDataChar.showTitle then
			MW.mainFrame.titleBox:SetText(MW.COLOR_LIGHT_BLUE .. CG.currentGuide.group .. "|r\n" .. CG.getGuideTitle(guide))
			MW.mainFrame.titleBox:SetFont(MW.getFontPath(), GuidelimeDataChar.mainFrameFontSize, "")
			MW.mainFrame.titleBox:Show()
			MW.mainFrame.titleLine:Show()
		else
			MW.mainFrame.titleBox:Hide()
			MW.mainFrame.titleLine:Hide()
		end
		layoutSearchButton()
		clearLayout()
		local prev
		local pinnedPrev
		local textWidth = MW.mainFrame.scrollChild:GetWidth() - 40
		local pinnedTextWidth = MW.ongoingFrame:GetWidth() - 48
		MW.pinnedBottomStep = nil
		for i, step in ipairs(CG.currentGuide.steps) do
			addon.yield()
			if ((not step.completed and (not step.skip or not step.available)) or GuidelimeDataChar.showCompletedSteps) and
				(step.available or GuidelimeDataChar.showUnavailableSteps) and
				(step.active or step.completed or step.skip or GuidelimeDataChar.showUpcomingSteps) and
				D.hasRequirements(step) and
				(step.active or GuidelimeData.maxNumOfSteps == 0 or (CG.currentGuide.lastActiveIndex ~= nil and i - CG.currentGuide.lastActiveIndex < GuidelimeData.maxNumOfSteps)) then
				local stepFrame = MW.mainFrame.steps[i]
				if stepFrame == nil then
					stepFrame = F.addCheckbox(MW.mainFrame.scrollChild, nil, "")
					stepFrame:SetScript("OnClick", function()
						stepFrame.checked = stepFrame:GetChecked()
						if not stepFrame:GetChecked() or stepFrame.skipText == nil or stepFrame.skipText == "" then
							CG.setStepSkip(stepFrame:GetChecked(), i)
							CG.updateSteps()
						else
							stepFrame:SetChecked(false)
							stepFrame.checked = false
							local _, lines = stepFrame.skipText:gsub("\n", "\n")
							--if addon.debugging then print("LIME: " .. stepFrame.skipText .. lines) end
							F.createPopupFrame(stepFrame.skipText, function()
								stepFrame:SetChecked(true)
								stepFrame.checked = true
								CG.setStepSkip(true, i)
								CG.updateSteps()
							end, true, 120 + lines * 10):Show()
						end
					end)
					stepFrame.textBox = F.addMultilineText(stepFrame, nil, nil, "", function(self, button)
						self:HighlightText(0, 0)
						onMouseUp(self, button, true, i)
					end)
					stepFrame.textBox:SetFont(MW.getFontPath(), GuidelimeDataChar.mainFrameFontSize, "")
					stepFrame.textBox:HookScript("OnMouseDown", function(self, button)
						onMouseDown(self, button, CG.currentGuide.steps[i].clickable)
					end)
					stepFrame.textBox:SetBackdrop({
						bgFile = "Interface\\AddOns\\" .. addonName .. "\\Icons\\TitleHighlight",
						tile = false, edgeSize = 1
					})
					stepFrame.textBox:SetPoint("TOPLEFT", stepFrame, "TOPLEFT", 35, -9)
					setStepSearchHighlight(stepFrame, false)
					MW.mainFrame.steps[i] = stepFrame
				end
				if stepFrame.faded then
					stepFrame:SetAlpha(1)
					stepFrame.faded = false
				end
				stepFrame.visible = true
				stepFrame.optionalStep = step.optional and not step.completeWithNext
				if GuidelimeDataChar.pinOngoingSteps ~= "DISABLED" and step.active and stepFrame.optionalStep then
					if GuidelimeDataChar.pinOngoingSteps == "PINNED" then
						setStepFramePosition(stepFrame, MW.mainFrame.pinnedStepsFrame, pinnedPrev or MW.mainFrame.pinnedStepsFrame, pinnedPrev and "BOTTOMLEFT" or "TOPLEFT", pinnedPrev and -35 or 0, textWidth)
					else
						setStepFramePosition(stepFrame, MW.ongoingFrame, pinnedPrev or MW.ongoingFrame, pinnedPrev and "BOTTOMLEFT" or "TOPLEFT", pinnedPrev and -35 or 4, pinnedTextWidth)
					end
					pinnedPrev = stepFrame.textBox
					MW.pinnedBottomStep = stepFrame
				else
					setStepFramePosition(stepFrame, MW.mainFrame.scrollChild, prev or MW.mainFrame.scrollChild, prev and "BOTTOMLEFT" or "TOPLEFT", prev and -35 or 0, textWidth)
					prev = stepFrame.textBox
				end
				MW.updateStepCheckbox(stepFrame, step)
				setStepSearchHighlight(stepFrame, stepFrame.searchHighlight)
				-- texts of steps which are shown already are updated by CG.updateStepsText()
				if step.active or not stepFrame.shown or stepFrame.step ~= step then
					stepFrame.step = step
					CG.updateStepText(i)
				end
				if not stepFrame.shown then
					stepFrame.shown = true
					stepFrame:Show()
				end
			end
		end
		hideUnusedStepFrames()
		if not MW.pinnedBottomStep or GuidelimeDataChar.pinOngoingSteps == "DISABLED" then
			MW.mainFrame.pinnedStepsFrame:Hide()
			MW.ongoingFrame:Hide()
		elseif GuidelimeDataChar.pinOngoingSteps == "PINNED" then
			MW.mainFrame.pinnedStepsFrame:Show()
			MW.ongoingFrame:Hide()
		else
			MW.ongoingFrame:ClearAllPoints()
			if GuidelimeDataChar.pinOngoingSteps == "ABOVE" then
				MW.ongoingFrame:SetPoint("BOTTOMLEFT", MW.mainFrame, "TOPLEFT")
				MW.ongoingFrame.sizeGrabber:Hide()
			elseif GuidelimeDataChar.pinOngoingSteps == "BELOW" then
				MW.ongoingFrame:SetPoint("TOPLEFT", MW.mainFrame, "BOTTOMLEFT")
				MW.ongoingFrame.sizeGrabber:Hide()
			else -- MOVABLE
				MW.ongoingFrame:SetPoint(GuidelimeDataChar.ongoingFrameRelative, UIParent, GuidelimeDataChar.ongoingFrameRelative, GuidelimeDataChar.ongoingFrameX, GuidelimeDataChar.ongoingFrameY)
				MW.ongoingFrame.sizeGrabber:Show()
			end
			MW.ongoingFrame:SetWidth(GuidelimeDataChar.ongoingFrameWidth or GuidelimeDataChar.mainFrameWidth)
			MW.ongoingFrame:Show()
			updateOngoingFrameHeight()
			MW.mainFrame.pinnedStepsFrame:Hide()
		end
		layoutSearchBox()

		MW.mainFrame.bottomElement = prev

		for i, message in ipairs(MW.mainFrame.message) do
			if not prev then
				message:SetPoint("TOPLEFT", MW.mainFrame.scrollChild, "TOPLEFT", 10, -15)
			elseif i == 1 then
				message:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", -25, -15)
			else
				message:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -15)
			end
			prev = message
		end

		updateStepSearch()
		C_Timer.After(0.1, function()
			if MW.mainFrame.searchMatch == nil then CG.scrollToFirstActive() end
		end)
		if MW.mainFrame.waitMessage ~= nil then MW.mainFrame.waitMessage:Hide() end
		CG.updateStepsText()
		if addon.debugging then print("LIME: updateMainFrame " .. math.floor(debugprofilestop() - time) .. " ms"); time = debugprofilestop() end
	end
end

local function createWindow(frame)
	MW[frame] = CreateFrame("FRAME", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate")
	MW[frame]:SetBackdrop({
		bgFile = "Interface/Addons/" .. addonName .. "/Icons/Black",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 },
	})
	MW[frame]:SetBackdropColor(0, 0, 0, GuidelimeDataChar.mainFrameAlpha)
	MW[frame]:SetBackdropBorderColor(1, 1, 1, GuidelimeDataChar.mainFrameAlpha > 0 and 1 or 0)
	MW[frame]:SetFrameLevel(998)
	MW[frame]:SetMovable(true)
	MW[frame]:EnableMouse(true)
	MW[frame]:SetResizable(true)
	MW[frame]:SetClampedToScreen(true)
	MW[frame]:SetScript("OnMouseDown", onMouseDown)
	MW[frame]:SetScript("OnMouseUp", onMouseUp)

	MW[frame].sizeGrabber = CreateFrame("Button", nil, MW[frame])
	MW[frame].sizeGrabber:SetFrameLevel(999)
	MW[frame].sizeGrabber:SetSize(16, 16)
	MW[frame].sizeGrabber:SetPoint("BOTTOMRIGHT", MW[frame], "BOTTOMRIGHT", -1, 3)
	MW[frame].sizeGrabber:SetNormalTexture("Interface/CHATFRAME/UI-ChatIM-SizeGrabber-Down")
	MW[frame].sizeGrabber:SetHighlightTexture("Interface/CHATFRAME/UI-ChatIM-SizeGrabber-Highlight", "ADD")
	MW[frame].sizeGrabber:SetScript("OnMouseDown", function(self, button)
		if not GuidelimeDataChar[frame .. "Locked"] then MW[frame]:StartSizing(frame == "ongoingFrame" and "RIGHT" or nil) end
	end)
	MW[frame].sizeGrabber:SetScript("OnMouseUp", function(self, button)
		MW[frame]:StopMovingOrSizing()
		local width, height = MW[frame]:GetSize()
		GuidelimeDataChar[frame .. "Width"] = width
		if frame == "mainFrame" then 
			GuidelimeDataChar.mainFrameHeight = height 
			if GuidelimeDataChar.pinOngoingSteps == "ABOVE" or GuidelimeDataChar.pinOngoingSteps == "BELOW" then
				GuidelimeDataChar.ongoingFrameWidth = width
			end
		end
		if MW[frame].scrollChild then MW[frame].scrollChild:SetSize(MW[frame]:GetSize()) end
		if MW[frame].titleBox then MW[frame].titleBox:SetWidth(width - 40) end
		if O.optionsFrame and frame == "mainFrame" then 
			O.optionsFrame.mainFrameWidth.editbox:SetText(tostring(math.floor(GuidelimeDataChar.mainFrameWidth)))
			O.optionsFrame.mainFrameHeight.editbox:SetText(tostring(math.floor(GuidelimeDataChar.mainFrameHeight))) 
		end
		MW.updateMainFrame(true)
	end)
	if GuidelimeDataChar[frame .. "Locked"] then MW[frame].sizeGrabber:Hide() end

	MW[frame].lockBtn = CreateFrame("BUTTON", "lockBtn", MW[frame])
	MW[frame].lockBtn:SetFrameLevel(9999)
	MW[frame].lockBtn:SetSize(24, 24)
	MW[frame].lockBtn:SetPoint("TOPRIGHT", MW[frame], "TOPRIGHT", 0,0)
	if GuidelimeDataChar[frame .. "Locked"] then
		MW[frame].lockBtn:SetNormalTexture("Interface/Buttons/LockButton-Locked-Up")
		MW[frame].lockBtn:SetPushedTexture("Interface/Buttons/LockButton-Unlocked-Down")
	else
		MW[frame].lockBtn:SetNormalTexture("Interface/Buttons/LockButton-Unlocked-Down")
		MW[frame].lockBtn:SetPushedTexture("Interface/Buttons/LockButton-Unlocked-Down")
	end
	
	MW[frame].lockBtn:SetScript("OnMouseDown", function(self, button)
		if button == "LeftButton" then
			MW[frame]:StartMoving() 
		end
	end)
	MW[frame].lockBtn:SetScript("OnMouseUp", function(self, button)
		if button == "LeftButton" then
			MW[frame]:StopMovingOrSizing()
			if not saveFramePosition(MW[frame]) then
				GuidelimeDataChar[frame .."Locked"] = not GuidelimeDataChar[frame .. "Locked"]
			end
			if O.optionsFrame and frame == "mainFrame" then O.optionsFrame.mainFrameLocked:SetChecked(GuidelimeDataChar.mainFrameLocked) end
			if GuidelimeDataChar[frame .. "Locked"] then
				MW[frame].lockBtn:SetPushedTexture("Interface/Buttons/LockButton-Unlocked-Down")
				MW[frame].lockBtn:SetNormalTexture("Interface/Buttons/LockButton-Locked-Up")
				MW[frame].sizeGrabber:Hide()
			else
				MW[frame].lockBtn:SetNormalTexture("Interface/Buttons/LockButton-Unlocked-Down")
				MW[frame].lockBtn:SetPushedTexture("Interface/Buttons/LockButton-Unlocked-Down")
				if frame == "mainFrame" or GuidelimeDataChar.pinOngoingSteps == "MOVABLE" then MW[frame].sizeGrabber:Show() end
			end
		end
	end)
	MW[frame].lockBtn:SetScript("OnEnter", function(self, button)
		MW[frame].lockBtn:SetAlpha(1)
	end)
	MW[frame].lockBtn:SetScript("OnLeave", function(self, button)
		MW[frame].lockBtn:SetAlpha(0)
	end)
	MW[frame].lockBtn:SetAlpha(0)
end

function MW.showMainFrame()
	if not addon.dataLoaded then addon.loadData() end

	GuidelimeDataChar.mainFrameShowing = true
	if MW.mainFrame == nil then
		if addon.debugging then print("LIME: initializing main frame") end
		createWindow("mainFrame")
		_G["GuidelimeWindow"] = MW.mainFrame
		MW.mainFrame:SetWidth(GuidelimeDataChar.mainFrameWidth)
		MW.mainFrame:SetHeight(GuidelimeDataChar.mainFrameHeight)
		MW.mainFrame:SetPoint(GuidelimeDataChar.mainFrameRelative, UIParent, GuidelimeDataChar.mainFrameRelative, GuidelimeDataChar.mainFrameX, GuidelimeDataChar.mainFrameY)
		MW.mainFrame:SetScript("OnEnter", function() setSearchButtonVisible(true) end)
		MW.mainFrame:SetScript("OnLeave", updateSearchButtonVisibilitySoon)
		F.SetResizeBounds(MW.mainFrame, MW.MIN_WIDTH, MW.MIN_HEIGHT)

		MW.mainFrame.titleBox = F.addMultilineText(MW.mainFrame, nil, MW.mainFrame:GetWidth() - 40, "")
		MW.mainFrame.titleBox:SetPoint("TOPLEFT", MW.mainFrame, "TOPLEFT", 20, -5)
		MW.mainFrame.titleBox:SetJustifyH("CENTER")
		MW.mainFrame.titleBox:SetScript("OnMouseDown", onMouseDown)
		MW.mainFrame.titleBox:SetScript("OnMouseUp", function(self, button)
			CG.scrollToFirstActive()
			onMouseUp(self, button)
		end)
		MW.mainFrame.titleBox:Hide()
		MW.mainFrame.titleLine = MW.mainFrame:CreateLine()
		MW.mainFrame.titleLine:SetColorTexture(0.4, 0.4, 0.4)
		MW.mainFrame.titleLine:SetThickness(1)
		MW.mainFrame.titleLine:SetStartPoint("BOTTOMLEFT", MW.mainFrame.titleBox, -16, -5)
		MW.mainFrame.titleLine:SetEndPoint("BOTTOMRIGHT", MW.mainFrame.titleBox, 16, -5)
		MW.mainFrame.titleLine:Hide()
		MW.mainFrame.pinnedStepsFrame = CreateFrame("FRAME", nil, MW.mainFrame)
		MW.mainFrame.pinnedStepsFrame:SetPoint("TOPLEFT", MW.mainFrame, "TOPLEFT", 0, -5)
		MW.mainFrame.pinnedStepsFrame:SetPoint("RIGHT", MW.mainFrame, "RIGHT", -5, 0)
		MW.mainFrame.pinnedStepsFrame:SetHeight(1)
		MW.mainFrame.pinnedStepsFrame:Hide()

		MW.mainFrame.searchBtn = CreateFrame("BUTTON", nil, MW.mainFrame)
		MW.mainFrame.searchBtn:SetFrameLevel(9999)
		MW.mainFrame.searchBtn:SetSize(18, 18)
		MW.mainFrame.searchBtn.icon = MW.mainFrame.searchBtn:CreateTexture(nil, "ARTWORK")
		MW.mainFrame.searchBtn.icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
		MW.mainFrame.searchBtn.icon:SetSize(14, 14)
		MW.mainFrame.searchBtn.icon:SetPoint("CENTER")
		MW.mainFrame.searchBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		F.setTooltip(MW.mainFrame.searchBtn, SEARCH or "Search")
		MW.mainFrame.searchBtn:SetScript("OnClick", function()
			if MW.mainFrame.searchBox:IsShown() then
				hideStepSearch()
			else
				showStepSearch()
			end
		end)
		MW.mainFrame.searchBtn:SetScript("OnEnter", function() setSearchButtonVisible(true) end)
		MW.mainFrame.searchBtn:SetScript("OnLeave", updateSearchButtonVisibilitySoon)
		MW.mainFrame.searchBtn:Hide()

		MW.mainFrame.searchBox = CreateFrame("EditBox", nil, MW.mainFrame, "InputBoxTemplate")
		MW.mainFrame.searchBox:SetFrameLevel(9999)
		MW.mainFrame.searchBox:SetHeight(20)
		MW.mainFrame.searchBox:SetFontObject("GameFontNormal")
		MW.mainFrame.searchBox:SetAutoFocus(false)
		MW.mainFrame.searchBox:SetScript("OnTextChanged", function() updateStepSearch(true) end)
		MW.mainFrame.searchBox:SetScript("OnEnterPressed", nextStepSearchMatch)
		MW.mainFrame.searchBox:SetScript("OnEscapePressed", hideStepSearch)
		MW.mainFrame.searchBox:SetScript("OnEnter", function() setSearchButtonVisible(true) end)
		MW.mainFrame.searchBox:SetScript("OnLeave", updateSearchButtonVisibilitySoon)
		MW.mainFrame.searchBox:Hide()

		MW.mainFrame.scrollFrame = CreateFrame("SCROLLFRAME", nil, MW.mainFrame, "UIPanelScrollFrameTemplate")
		MW.mainFrame.scrollFrame:SetPoint("TOPLEFT", MW.mainFrame)
		MW.mainFrame.scrollFrame:SetPoint("BOTTOMRIGHT", MW.mainFrame, "BOTTOMRIGHT", -5, 5)
		MW.mainFrame.scrollFrame.ScrollBar:SetThumbTexture(addon.icons.SCROLL_THUMB)
		MW.mainFrame.scrollFrame.ScrollBar:SetPoint("RIGHT", 20, 0)
		MW.mainFrame.scrollFrame.ScrollBar.ScrollUpButton:SetNormalTexture("Interface/Addons/" .. addonName .. "/Icons/scrollupbutton-up")
		MW.mainFrame.scrollFrame.ScrollBar.ScrollUpButton:SetPushedTexture("Interface/Addons/" .. addonName .. "/Icons/scrollupbutton-down")
		MW.mainFrame.scrollFrame.ScrollBar.ScrollDownButton:SetNormalTexture("Interface/Addons/" .. addonName .. "/Icons/scrolldownbutton-up")
		MW.mainFrame.scrollFrame.ScrollBar.ScrollDownButton:SetPushedTexture("Interface/Addons/" .. addonName .. "/Icons/scrolldownbutton-down")
		MW.mainFrame.scrollChild = CreateFrame("FRAME", nil, MW.mainFrame)
		MW.mainFrame.scrollFrame:SetScrollChild(MW.mainFrame.scrollChild);
		MW.mainFrame.scrollChild:SetSize(MW.mainFrame:GetSize())
		
		if not GuidelimeDataChar.mainFrameShowScrollBar then 
			MW.mainFrame.scrollFrame.ScrollBar:SetAlpha(0) 
			MW.mainFrame.scrollFrame.ScrollBar:SetEnabled(false)
			MW.mainFrame.scrollFrame.ScrollBar:SetFrameLevel(0)
		end
		
		if addon.debugging then
			MW.mainFrame.reloadBtn = CreateFrame("BUTTON", nil, MW.mainFrame, "UIPanelButtonTemplate")
			MW.mainFrame.reloadBtn:SetFrameLevel(9999)
			MW.mainFrame.reloadBtn:SetSize(12, 16)
			MW.mainFrame.reloadBtn:SetText("R")
			MW.mainFrame.reloadBtn:SetPoint("TOPRIGHT", MW.mainFrame, "TOPRIGHT", -25, -4)
			MW.mainFrame.reloadBtn:SetScript("OnClick", function() ReloadUI() end)
			MW.mainFrame.inspectBtn = CreateFrame("BUTTON", nil, MW.mainFrame, "UIPanelButtonTemplate,SecureActionButtonTemplate")
			MW.mainFrame.inspectBtn:SetFrameLevel(9999)
			MW.mainFrame.inspectBtn:SetSize(12, 16)
			MW.mainFrame.inspectBtn:SetText("T")
			MW.mainFrame.inspectBtn:SetPoint("TOPRIGHT", MW.mainFrame, "TOPRIGHT", -40, -4)
			MW.mainFrame.inspectBtn:SetAttribute("type", "macro")
			MW.mainFrame.inspectBtn:SetAttribute("macrotext","/tinspect Guidelime.addon")
		end

		createWindow("ongoingFrame")
		_G["GuidelimeOngoingWindow"] = MW.ongoingFrame
		MW.ongoingFrame:SetHeight(1)
		MW.ongoingFrame:SetWidth(GuidelimeDataChar.ongoingFrameWidth or GuidelimeDataChar.mainFrameWidth)
		MW.ongoingFrame:Hide()
		
		if EV.firstLogUpdate then
			EV.updateFromQuestLog()
			MW.updateMainFrame()
			addon.yield()
		end
		
		if QUESTIE.waitingForQuestie then
			MW.mainFrame.waitMessage = F.addMultilineText(MW.mainFrame.scrollChild, L.PLEASE_WAIT, MW.mainFrame.scrollChild:GetWidth() - 20, nil, function(self, button)
				if (button == "RightButton") then
					MW.showContextMenu()
				end
			end)
			MW.mainFrame.waitMessage:SetFont(MW.getFontPath(), GuidelimeDataChar.mainFrameFontSize, "")
			MW.mainFrame.waitMessage:SetPoint("TOPLEFT", MW.mainFrame.scrollChild, "TOPLEFT", 10, -15)
		end
	end
	MW.mainFrame:Show()
	if GuidelimeDataChar.pinOngoingSteps ~= "DISABLED" and GuidelimeDataChar.pinOngoingSteps ~= "PINNED" and MW.pinnedBottomStep ~= nil then
		MW.ongoingFrame:Show()
	else
		MW.ongoingFrame:Hide()
	end
	if MW.mainFrame.waitMessage ~= nil then MW.mainFrame.waitMessage:Show() end
	if addon.debugging then print("LIME: show main frame done") end
	if not QUESTIE.waitingForQuestie then
		CG.updateSteps() 
	end
	if O.optionsFrame ~= nil then O.optionsFrame.mainFrameShowing:SetChecked(true) end
	addon.setupMinimapButton()
end

function MW.hideMainFrame()
	addon.finishBackgroundTasks()
	if MW.mainFrame ~= nil then MW.mainFrame:Hide() end
	if MW.ongoingFrame ~= nil then MW.ongoingFrame:Hide() end
	M.removeMapIcons()
	GuidelimeDataChar.mainFrameShowing = false
	if O.optionsFrame ~= nil then O.optionsFrame.mainFrameShowing:SetChecked(false) end
	addon.setupMinimapButton()
	addon.minimapButtonFlash:Play()
end

function Guidelime.toggleMainFrame()
	if GuidelimeDataChar.mainFrameShowing then 
		addon.MW.hideMainFrame() 
	else 
		addon.MW.showMainFrame()
	end
end

