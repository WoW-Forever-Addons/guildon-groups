local _, ns = ...
local L = ns.L
local Kit = ns.Kit
-- (Blizzard look) the page takes its blocks from the window's kit (ns.PageKit), the form from its own pick when it is built
local UI, FUI = Kit, Kit

---------------------------------------------------------------------------
-- The tab "Groups" and the form for a new request (20.11.2026). Data and rules in Groups.lua, the cards in Toast.lua.
-- On top the filter chips (all, for my level, one per category), my role, do not disturb and "New request"; the requests in
-- groups (mine, the ones I joined, the open ones); right the picked request in a card with what the player may do (I'm in,
-- leave, whisper; the creator: invite all, renew, close). Under 960 px the card goes over the list.
-- The window itself is Shared/Window.lua (GuildShared, DonCore's Kit.Window); the options are in Options.lua.
---------------------------------------------------------------------------
local S = Kit.SIZE
local DETAIL_W = 320

ns.TABS = {
  { key = "groups", title = "Groups", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
}
ns.PANEL_NAME = "GuildonGroupsPanel"
ns.OPTIONS_ID = "Guildon Groups"
ns.SLASH = "/gng options"
function ns.TitleText() return "Groups" end

ns.GROUP_FILTERS = { "all", "level", "d", "z", "q", "i", "t" }
local FILTER_TEXT = { all = "All", level = "For my level" }

local function RoleText(role) return L[ns.ROLE_TEXT[role or ""] or "Any role"] end
-- the game's role symbol in front of a text, "" when the client has none
function ns.RoleIcon(role, size) return ns.Art and ns.Art.RoleIconTag(role, size or 14) or "" end

local function LevelText(r)
  local lo, hi = ns.LevelRange(r)
  if not lo then return nil end
  return hi and ("%d-%d"):format(lo, hi) or ("%d+"):format(lo)
end

---------------------------------------------------------------------------
-- What the form offers
---------------------------------------------------------------------------
-- the dungeons by level, the range on the right
local function DungeonItems()
  local ids = {}
  for id in pairs(ns.DUNGEONS) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b)
    local x, y = ns.DUNGEONS[a], ns.DUNGEONS[b]
    if x[4] ~= y[4] then return x[4] < y[4] end
    if x[2] ~= y[2] then return x[2] < y[2] end
    if x[3] ~= y[3] then return x[3] < y[3] end
    return x[1] < y[1]
  end)
  local out = {}
  for _, id in ipairs(ids) do
    local d = ns.DUNGEONS[id]
    -- (23.11.2026) the client's picture of the dungeon in front of its name
    local tex = ns.DungeonIcon(id)
    out[#out + 1] = { value = id, text = (tex and ("|T%s:16:16|t "):format(tostring(tex)) or "") .. ns.DungeonName(id),
      right = d[2] == d[3] and tostring(d[2]) or (d[2] .. "-" .. d[3]) }
  end
  return out
end

local form -- (05.12.2026: declared here, the dungeon list below reads it)
-- the form's list: only what suits my level (ns.LevelFits, as the toasts), the chosen one always; the last line switches to
-- all and back. Nothing suits or everything does: all, without the line.
local DUNGEONS_ALL = "all"
local function FormDungeonItems()
  local all = DungeonItems()
  local level = ns.MyLevel()
  local fit = {}
  for _, it in ipairs(all) do
    if ns.LevelFits({ cat = "d", ref = it.value }, level) or (form and it.value == form.dungeonKey) then fit[#fit + 1] = it end
  end
  if #fit == 0 or #fit == #all then return all end
  local out = (form and form.allDungeons) and all or fit
  local more = { value = DUNGEONS_ALL, text = "|cffffd100" .. ((form and form.allDungeons) and L["Only those for my level"]
    or L["Show all (%d)"]:format(#all)) .. "|r" }
  local list = {}
  for i, it in ipairs(out) do list[i] = it end
  list[#list + 1] = more
  return list
end
ns.FormDungeonItems = FormDungeonItems -- (tests)

-- the zones of both continents as the client lists them (WoW Forever's own zones with them), else the classic ones
local zoneIDs
local function ZoneIDs()
  if zoneIDs then return zoneIDs end
  local ids, seen = {}, {}
  local zoneType = Enum and Enum.UIMapType and ns.Num(Enum.UIMapType.Zone) or 3
  if C_Map and type(C_Map.GetMapChildrenInfo) == "function" then
    for _, cont in ipairs(ns.CONTINENTS) do
      local kids = ns.Call(C_Map.GetMapChildrenInfo, cont, zoneType, true)
      for _, k in ipairs(type(kids) == "table" and kids or {}) do
        local m = type(k) == "table" and ns.Num(k.mapID)
        if m and not seen[m] then seen[m] = true ids[#ids + 1] = m end
      end
    end
  end
  if #ids == 0 then
    for id in pairs(ns.ZONES) do ids[#ids + 1] = id end
  else
    zoneIDs = ids -- the client answered: kept for the session
  end
  return ids
end

local function ZoneItems()
  local out = {}
  for _, id in ipairs(ZoneIDs()) do
    local z = ns.ZONES[id]
    out[#out + 1] = { value = id, text = ns.ZoneName(id), right = z and (z[2] .. "-" .. z[3]) or nil, lo = z and z[2] or 99, hi = z and z[3] or 99 }
  end
  table.sort(out, function(a, b)
    if a.lo ~= b.lo then return a.lo < b.lo end
    if a.hi ~= b.hi then return a.hi < b.hi end
    return a.text < b.text
  end)
  return out
end

-- the quests in the player's own log
local function QuestItems()
  local out = {}
  local QL = C_QuestLog
  if QL and type(QL.GetNumQuestLogEntries) == "function" and type(QL.GetInfo) == "function" then
    for i = 1, math.min(ns.Num(ns.Call(QL.GetNumQuestLogEntries)) or 0, 60) do
      local info = ns.Call(QL.GetInfo, i)
      if type(info) == "table" and ns.Usable(info.isHeader) and not info.isHeader and ns.Num(info.questID) and ns.Str(info.title) then
        out[#out + 1] = { value = info.questID, text = info.title, right = ns.Num(info.level) and tostring(info.level) or nil }
      end
    end
  elseif type(GetNumQuestLogEntries) == "function" and type(GetQuestLogTitle) == "function" then
    for i = 1, math.min(ns.Num(ns.Call(GetNumQuestLogEntries)) or 0, 60) do
      local title, level, _, header, _, _, _, id = ns.Call(GetQuestLogTitle, i)
      if ns.Str(title) and ns.Usable(header) and not header and ns.Num(id) and id > 0 then
        out[#out + 1] = { value = id, text = title, right = ns.Num(level) and tostring(level) or nil }
      end
    end
  end
  if #out == 0 then out[1] = { value = 0, text = L["Your quest log is empty."] } end
  -- (23.11.2026, Elmer Fudd: "Questgesuche per Quest ID wären zusätzlich toll") any quest by its ID, also one not in the log
  out[#out + 1] = { value = ns.QUEST_BY_ID, text = L["Another quest: by its ID"] }
  return out
end

-- a quest as the player names it: its ID, a quest link pasted into the field, or "quest:<id>"
ns.QUEST_BY_ID = -1
function ns.ParseQuest(text)
  text = tostring(text or "")
  local id = text:match("|Hquest:(%d+)") or text:match("quest:(%d+)") or text:match("^%s*(%d+)%s*$")
  id = tonumber(id)
  return id and id > 0 and id < 10000000 and id or nil
end

-- an item as the player names it: its ID, a link pasted into the field, or "item:<id>"
function ns.ParseItem(text)
  text = tostring(text or "")
  local id = text:match("|Hitem:(%d+)") or text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$")
  id = tonumber(id)
  return id and id > 0 and id < 1000000000 and id or nil
end

-- "20:30", "20.30", "2030", "20": hour and minute, nil when it is not a time of day
function ns.ParseClock(text)
  text = tostring(text or ""):gsub("%s", "")
  local h, m = text:match("^(%d%d?)[:%.](%d%d)$")
  if not h then h, m = text:match("^(%d%d)(%d%d)$") end
  if not h then h, m = text:match("^(%d%d?)$"), "0" end
  h, m = tonumber(h), tonumber(m)
  if not h or h > 23 or m > 59 then return nil end
  return h, m
end

local function DayItems()
  local now = ns.Now()
  local out = { { value = 0, text = L["Now"] }, { value = 1, text = L["Today"] }, { value = 2, text = L["Tomorrow"] } }
  for i = 3, 7 do
    local t = now + (i - 1) * 86400
    out[#out + 1] = { value = i, text = ns.DayName(tonumber(date("%w", t)) + 1) .. " " .. date(L["%m/%d"], t) }
  end
  return out
end

---------------------------------------------------------------------------
-- The form (Kit.Dialog): what, when, how many, a note, and whether a line goes into the guild chat
---------------------------------------------------------------------------
local FORM_W, LABEL_W = 460, 130
local ROW = S.button + S.gap
local WHAT = { d = "dungeon", z = "zone", q = "quest", i = "item" }

local function ById() return form.cat == "q" and form.questKey == ns.QUEST_BY_ID end
local function FormHeight(err)
  local rows = 6 + (form.cat ~= "t" and 1 or 0) + ((form.day or 0) > 0 and 1 or 0) + (ById() and 1 or 0)
  return rows * ROW + (err and 20 or 0)
end

local function SetError(text)
  form.err:SetText(text or "")
  form:SetBodySize(FORM_W - 2 * S.pad, FormHeight(text and text ~= ""))
  FUI.Fit(form.err, form:BodyWidth())
  form:Layout()
end

local WHY_TEXT = {
  name = "Please wait a moment: the game has not named your character yet.",
  guild = "You are not in a guild.",
  full = "You have too many open requests. Close one first.",
  bad = "Please choose what the group is for.",
  time = "Please check the day and the time: it must lie ahead, at most 30 days.",
  text = "Please write what the group is for.",
}

local function Send()
  local cat = form.cat
  local ref = 0
  if cat == "d" then ref = form.dungeonKey or 0
  elseif cat == "z" then ref = form.zoneKey or 0
  elseif cat == "q" then ref = ById() and (ns.ParseQuest(form.questId:GetText()) or 0) or form.questKey or 0
  elseif cat == "i" then ref = ns.ParseItem(form.item:GetText()) or 0 end
  local when
  if (form.day or 0) > 0 then
    local h, m = ns.ParseClock(form.clock:GetText())
    if not h then SetError(L["Please write the time as hour and minute, for example 20:30."]) return end
    local t = date("*t", ns.Now() + (form.day - 1) * 86400)
    t.hour, t.min, t.sec = h, m, 0
    when = time(t)
  end
  local r, why = ns.AddRequest(cat, ref, when, form.need:GetValue() or 0, form.note:GetText(), form.roleKey)
  if not r then SetError(L[WHY_TEXT[why] or WHY_TEXT.bad]) return end
  ns.db.postChat = form.chatKey == "y"
  if ns.db.postChat then ns.PostToGuildChat(r) end
  form:Hide()
  ns.Print(L["Request posted: %s. Members with Guildon Groups see it."]:format((ns.RequestTitle(r))))
  ns.OpenTab("groups")
  if ns.SelectRequest then ns.SelectRequest(r.key) end
  return r
end

local function LayoutForm(d, w)
  if not d.need then return end
  local fw = math.max(60, w - LABEL_W - S.gap)
  local fx = LABEL_W + S.gap
  local y = 0
  -- (05.12.2026, Daniel: "ist noch nicht gleich auf die einzelnen zeilen") in the game's look an input field draws its left
  -- border 5 px outside its frame (InputBoxTemplate: Left at x -5); it moves in by that much so every row has the same edges
  local edit = { [d.questId] = true, [d.item] = true, [d.clock] = true, [d.need] = true, [d.note] = true }
  local inset = FUI ~= Kit and 5 or 0
  local function Row(label, field, width, show)
    label:SetShown(show ~= false)
    field:SetShown(show ~= false)
    if show == false then return end
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", d.body, "TOPLEFT", 0, -y - 7)
    FUI.Fit(label, LABEL_W)
    local i = edit[field] and inset or 0
    field:ClearAllPoints()
    field:SetPoint("TOPLEFT", d.body, "TOPLEFT", fx + i, -y)
    field:Layout(width - i)
    y = y + ROW
  end
  Row(d.labels.cat, d.catBox, fw)
  -- one row for what the group is for: the field of the chosen category
  local what = WHAT[d.cat]
  for _, k in pairs(WHAT) do if k ~= what then d[k]:Hide() end end
  d.labels.what:SetText(d.cat == "d" and L["Dungeon"] or d.cat == "z" and L["Zone"] or d.cat == "q" and L["Quest"] or L["Item"])
  if what then Row(d.labels.what, d[what], fw) else d.labels.what:Hide() end
  -- the ID of another quest, its name right of the field once the game knows it
  local byId = ById()
  Row(d.labels.questId, d.questId, 90, byId)
  d.questName:SetShown(byId)
  if byId then
    d.questName:ClearAllPoints()
    d.questName:SetPoint("TOPLEFT", d.body, "TOPLEFT", fx + 90 + S.gap, -(y - ROW) - 7)
    FUI.Fit(d.questName, math.max(40, fw - 90 - S.gap))
  end
  Row(d.labels.day, d.dayBox, fw)
  -- (05.12.2026) time and number as wide as every other row
  Row(d.labels.clock, d.clock, fw, (d.day or 0) > 0)
  Row(d.labels.role, d.roleBox, fw)
  Row(d.labels.need, d.need, fw)
  Row(d.labels.note, d.note, fw)
  Row(d.labels.chat, d.chatBox, fw)
  d.err:ClearAllPoints()
  d.err:SetPoint("TOPLEFT", d.body, "TOPLEFT", 0, -y - 2)
  FUI.Fit(d.err, w)
end

local function Relayout()
  form.err:SetText("")
  form:SetBodySize(FORM_W - 2 * S.pad, FormHeight())
  form:Layout()
end

local function BuildFormIn()
  form = FUI.Dialog(FUI.blizzLook and "GuildonGroupsFormBlizz" or "GuildonGroupsForm", { width = FORM_W, height = 330, onLayout = function(d, w) LayoutForm(d, w) end })
  local b = form.body
  form.cat, form.day = "d", 0
  form.labels = {}
  for k, text in pairs({ cat = L["Looking for"], what = L["Dungeon"], day = L["When"], clock = L["Time"], need = L["Players wanted"], role = L["My role"],
    note = L["Note"], chat = L["Guild chat"], questId = L["Quest ID"] }) do
    local fs = FUI.Text(b, "row", Kit.C.muted)
    fs:SetText(text)
    form.labels[k] = fs
  end
  form.catBox = FUI.Dropdown(b, {
    items = function()
      local out = {}
      for _, c in ipairs(ns.CATS) do out[#out + 1] = { value = c, text = L[ns.CAT_TEXT[c]] } end
      return out
    end,
    get = function() return form.cat end,
    set = function(v) form.cat = v Relayout() end,
  })
  -- (05.12.2026, Daniel: "überlege dir, wie wir das kleiner machen können. vielleicht nur im levelbereich anzeigen lassen mit
  -- einer option schnell erreichbar alles anzeigen lassen?") the list shows the dungeons and raids for my level; its last line
  -- shows all (and back), the list opens again at once
  form.dungeon = FUI.Dropdown(b, { items = FormDungeonItems, get = function() return form.dungeonKey end, set = function(v, dd)
    if v ~= DUNGEONS_ALL then form.dungeonKey = v return end
    form.allDungeons = not form.allDungeons
    form.dungeon:Update(form.dungeonKey)
    ns.After(0, function()
      local d = form and form.dungeon
      if not (d and d:IsShown()) then return end
      if d.Open then d:Open() elseif d.OpenMenu then pcall(d.OpenMenu, d) end
    end)
  end })
  form.zone = FUI.Dropdown(b, { items = ZoneItems, get = function() return form.zoneKey end, set = function(v) form.zoneKey = v end })
  form.quest = FUI.Dropdown(b, { items = QuestItems, get = function() return form.questKey end, set = function(v) form.questKey = v Relayout() end })
  form.questName = FUI.Text(b, "row", Kit.C.muted)
  local function QuestPreview(text)
    local id = ns.ParseQuest(text)
    local name, known = id and ns.QuestName(id)
    form.questName:SetText(id and (known and name or L["Quest %d"]:format(id)) or "")
  end
  form.questId = FUI.EditBox(b, { maxLetters = 200, placeholder = L["Quest ID"], clear = true, onChange = QuestPreview })
  form.questId.Preview = QuestPreview
  form.item = FUI.EditBox(b, { maxLetters = 200, placeholder = L["Item ID, or drag the item here"], clear = true })
  -- an item dragged from the bags onto the field: its ID goes in (our own frame's script)
  form.item:SetScript("OnReceiveDrag", ns.Guard("item drop", function(self)
    local kind, id = ns.Call(GetCursorInfo)
    if ns.Usable(kind) and kind == "item" and ns.Num(id) then
      self:SetValue(tostring(id))
      ns.Call(ClearCursor)
    end
  end))
  form.dayBox = FUI.Dropdown(b, { items = DayItems, get = function() return form.day end, set = function(v) form.day = v Relayout() end })
  form.clock = FUI.EditBox(b, { maxLetters = 5, placeholder = "20:30" })
  -- what the creator plays himself: the group shows him in that place
  form.roleBox = FUI.Dropdown(b, {
    items = function()
      local out = {}
      for _, k in ipairs(ns.ROLES) do out[#out + 1] = { value = k, text = ns.RoleIcon(k) .. L[ns.ROLE_TEXT[k]] } end
      return out
    end,
    get = function() return form.roleKey or "" end,
    set = function(v) form.roleKey = v end,
  })
  form.need = FUI.EditBox(b, { numeric = true, min = 0, max = 39, maxLetters = 2, placeholder = "0" })
  form.note = FUI.EditBox(b, { maxLetters = ns.NOTE_MAX, placeholder = L["optional"], clear = true })
  -- (Daniel 24.11.2026, "So lassen, deutlicher machen") the role counts for this request only; the specs stay as they are
  form.roleBox:SetTooltip(L["My role"], { L["Only for this request. Your specs stay as they are."] })
  form.chatBox = FUI.Dropdown(b, {
    items = function() return { { value = "y", text = L["Also post one line in the guild chat"] }, { value = "n", text = L["Only for members with Guildon Groups"] } } end,
    get = function() return form.chatKey end,
    set = function(v) form.chatKey = v end,
  })
  form.chatBox:SetTooltip(L["Guild chat"], { L["One line in the guild chat reaches the members who do not have Guildon Groups."] })
  form.clock:SetNext(form.need) form.need:SetNext(form.note) form.note:SetNext(form.clock)
  form.err = FUI.Text(b, "sub", Kit.C.red)
  form:SetButtons({
    { text = L["Cancel"], onClick = function(d) d:Hide() end },
    { text = L["Post the request"], kind = "primary", onClick = function() Send() end },
  })
  form.Send = Send
  form:SetTitle(L["New group request"], ns.MODULE.icon)
  form:SetBodySize(FORM_W - 2 * S.pad, FormHeight())
end

-- the form in the game's look (option blizzLook): a build that fails there is done again with the Kit
local function BuildForm()
  FUI = ns.LookKit and ns.LookKit() or Kit
  if FUI == Kit then BuildFormIn() return end
  local ok, err = pcall(BuildFormIn)
  if ok then return end
  if form and form.Hide then pcall(form.Hide, form) end
  form, FUI = nil, Kit
  if ns.LookFailed then ns.LookFailed("request form", err) end
  BuildFormIn()
end
function ns.FormReset()
  if not form then return end
  form:Hide()
  form = nil
end
function ns.RequestForm() return form end -- (tests)

-- cat: the category the form starts with (default: dungeon)
function ns.ShowRequestForm(cat)
  if not ns.InGuild() then ns.Print(L["You are not in a guild."]) return nil end
  if not form then BuildForm() end
  form.cat = ns.CAT_TEXT[cat or ""] and cat or "d"
  form.day = 0
  -- the first dungeon that suits the player's level, the zone he stands in, the first quest of his log
  local level = ns.MyLevel()
  form.dungeonKey = nil
  form.allDungeons = false
  for _, it in ipairs(DungeonItems()) do
    if not form.dungeonKey then form.dungeonKey = it.value end
    if ns.LevelFits({ cat = "d", ref = it.value }, level) and level <= ns.DUNGEONS[it.value][3] then form.dungeonKey = it.value break end
  end
  local here = C_Map and ns.Num(ns.Call(C_Map.GetBestMapForUnit, "player"))
  local zones = ZoneItems()
  form.zoneKey = zones[1] and zones[1].value or nil
  for _, it in ipairs(zones) do if it.value == here then form.zoneKey = here end end
  local quests = QuestItems()
  form.questKey = quests[1].value ~= 0 and quests[1].value or ns.QUEST_BY_ID
  form.chatKey = ns.db.postChat == false and "n" or "y"
  form.roleKey = (ns.MyRoles())
  form.item:SetValue("")
  form.questId:SetValue("")
  form.questName:SetText("")
  form.clock:SetValue("")
  form.need:SetValue("")
  form.note:SetValue("")
  for _, k in ipairs({ "catBox", "dungeon", "zone", "quest", "dayBox", "roleBox", "chatBox" }) do form[k]:Update() end
  form.err:SetText("")
  form:SetBodySize(FORM_W - 2 * S.pad, FormHeight())
  form:Show()
  form:Layout()
  return form
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local page
local Refresh

-- a card over the list (narrow window) gets an opaque ground: the game's box is 85 % opaque, the Kit's card already full
-- (as in Guildon Crafts, 18.11.2026)
local function Opaque(d, on)
  if not (d and d.boxed and d.SetBackdropColor) then return end
  if d._opaque == (on and true or false) then return end
  d._opaque = on and true or false
  d:SetBackdropColor(0.09, 0.08, 0.07, on and 1 or 0.85)
end

local function State()
  local db = ns.db
  local ok = false
  for _, f in ipairs(ns.GROUP_FILTERS) do if f == db.groupFilter then ok = true end end
  if not ok then db.groupFilter = "level" end
  -- (0.2.2, Elmer Fudd 23.11.2026: "Show only Requests for my Level") the list starts with "For my level"; once for
  -- everyone who had the old default "All"
  if db.filterLevelDefault ~= 1 then
    if db.groupFilter == "all" then db.groupFilter = "level" end
    db.filterLevelDefault = 1
  end
  return db
end

local function Entry(r)
  local title, icon, itemID = ns.RequestTitle(r)
  local pill
  if r.mine then pill = { L["yours"], "yellow" }
  elseif ns.Joined(r.key) ~= nil then pill = { L["you are in"], "green" }
  elseif #r.joiners > 0 then pill = { L["%d in"]:format(#r.joiners), "blue" }
  else pill = { L["open"], "blue" } end
  return { key = r.key, req = r, icon = icon, title = title, sub = ns.PortraitName(r.owner, r.look, 12) .. "  " .. ns.RequestSubLine(r),
    pill = pill, status = pill[2], itemID = itemID, rightWidth = 90 }
end

-- the rows of the list and how many requests they show
function ns.GroupEntries()
  local db = State()
  local level = ns.MyLevel()
  local mine, joined, open = {}, {}, {}
  for _, r in ipairs(ns.Requests()) do
    local f = db.groupFilter
    if f == "all" or (f == "level" and ns.LevelFits(r, level)) or f == r.cat then
      if r.mine then mine[#mine + 1] = r elseif ns.Joined(r.key) ~= nil then joined[#joined + 1] = r else open[#open + 1] = r end
    end
  end
  local out = {}
  local closed = type(db.groupFold) == "table" and db.groupFold or {}
  local function Group(list, key, title)
    if #list == 0 then return end
    -- (05.12.2026, Daniel's Flow design "My requests (4)") the number in the head itself, no second count on the right
    out[#out + 1] = { kind = "group", key = "h:" .. key, fold = key, text = ("%s (%d)"):format(title, #list), collapsed = closed[key] and true or false }
    if not closed[key] then for _, r in ipairs(list) do out[#out + 1] = Entry(r) end end
  end
  Group(mine, "mine", L["My requests"])
  Group(joined, "joined", L["I'm in"])
  Group(open, "open", L["Open requests"])
  return out, #mine + #joined + #open
end

-- what the player may do with a request: label, kind of the button, action
local function Actions(r)
  local out = {}
  local function Add(label, fn, kind) out[#out + 1] = { label = label, fn = fn, kind = kind } end
  if r.mine then
    if #r.joiners > 0 then
      Add(L["Invite all"], function() for _, j in ipairs(r.joiners) do if ns.IsOnline(j.name) then ns.InviteMember(j.name) end end end, "primary")
    end
    if r.now then Add(L["Renew"], function() ns.RenewRequest(r.id) end) end
    Add(L["Close request"], function() ns.CloseRequest(r.id) end)
    return out
  end
  if ns.Joined(r.key) ~= nil then
    Add(L["Leave"], function() ns.Leave(r.key) end)
  else
    -- (23.11.2026) one button per role of mine that still has a place (first and second spec), else plain "I'm in"
    local roles = ns.RolesFor(r)
    if #roles == 0 then
      Add(L["I'm in"], function() ns.Join(r.key) end, "primary")
    else
      for i, x in ipairs(roles) do
        Add(L["I'm in as %s"]:format(RoleText(x)), function() ns.Join(r.key, x) end, i == 1 and "primary" or nil)
      end
    end
  end
  Add(L["Whisper %s"]:format(ns.ShortName(r.owner)), function() ns.WhisperMember(r.owner) end)
  return out
end
ns.RequestActions = Actions

-- the rows of the group card: { role, name } in the order tank, healer, damage, any role; a dungeon (not a raid) has one
-- tank, one healer and three damage dealers, and a place nobody took yet is a row without a name
local SLOTS = { { "t", 1 }, { "h", 1 }, { "d", 3 } }
function ns.GroupRows(r)
  local group, out = ns.GroupOf(r), {}
  local party = r.cat == "d" and not ns.IsRaid(r.ref)
  for _, slot in ipairs(SLOTS) do
    local n = 0
    for _, m in ipairs(group) do
      if m.role == slot[1] then n = n + 1 out[#out + 1] = { role = m.role, name = m.name, owner = m.owner, look = m.look } end
    end
    if party then for _ = n + 1, slot[2] do out[#out + 1] = { role = slot[1] } end end
  end
  for _, m in ipairs(group) do
    if m.role == "" then out[#out + 1] = { role = "", name = m.name, owner = m.owner, look = m.look } end
  end
  return out
end

-- the map of a zone as a picture block of the detail (DonCore Art minor 3); one frame, drawn again when the zone or the
-- width changes
local banner
local BANNER_H = 130
local function ZoneBanner(d, mapID)
  local Art = ns.Art
  if not (Art and Art.DrawZoneMap and Art.ZoneArt and Art.ZoneArt(mapID)) then return end
  if not banner then
    banner = CreateFrame("Frame")
    banner.bg = banner:CreateTexture(nil, "BACKGROUND")
    banner.bg:SetAllPoints(banner)
    banner.bg:SetColorTexture(0, 0, 0, 0.6)
    function banner:Layout(w, h)
      w, h = math.floor(w or 0), h or BANNER_H
      self:SetSize(math.max(1, w), h)
      if self.map ~= self.drawnMap or w ~= self.drawnW then
        self.drawnMap, self.drawnW = self.map, w
        self.ok = Art.DrawZoneMap(self, self.map, w, h)
      end
    end
  end
  banner.map = mapID
  d:Block(banner, BANNER_H)
  d:Space(4)
end

-- withGroup: the group as lines in the card (narrow window); else it stands in the strip under list and card
local function FillDetail(d, r, withGroup)
  local title, icon, itemID = ns.RequestTitle(r)
  local pill = r.mine and { L["yours"], "yellow" } or (ns.Joined(r.key) ~= nil and { L["you are in"], "green" }) or { L["open"], "blue" }
  d:SetHead({ icon = icon, title = title, pill = pill, itemID = itemID, meta = L[ns.CAT_TEXT[r.cat]] })
  local acts = {}
  for i, a in ipairs(Actions(r)) do
    if i > 4 then break end
    acts[#acts + 1] = { text = a.label, kind = a.kind, onClick = function() a.fn() Refresh() end }
  end
  d:SetActions(acts)
  d:Begin()
  -- (23.11.2026, Daniel: "oben könnte ne zonenvorschau ... sein") the zone's world map on top of a zone request
  if r.cat == "z" then ZoneBanner(d, r.ref) end
  local on = ns.IsOnline(r.owner)
  -- (23.11.2026, Daniel: "bei from was abgeschnitten") the name alone on the right, online or offline in the line under it
  d:Line(L["From"], Kit.C.muted, ns.PortraitName(r.owner, r.look), Kit.C.body)
  -- (23.11.2026, Daniel: "online dann bitte rechtsbündig") under the name, on the right
  d:Line("", Kit.C.muted, on and L["online"] or L["offline"], on and Kit.C.green or Kit.C.quiet)
  d:Line(L["When"], Kit.C.muted, ns.WhenText(r), Kit.C.title)
  d:Line(ns.LeftText(r), Kit.C.quiet)
  if (r.need or 0) > 0 then d:Line(L["Players wanted"], Kit.C.muted, tostring(r.need), Kit.C.title) end
  -- (Daniel 24.11.2026) the role of a request is fixed when it is posted: a hint when it is none of my specs now
  if r.mine and (r.role or "") ~= "" then
    local a, b = ns.MyRoles()
    if a ~= "" and r.role ~= a and r.role ~= b then d:Line(L["Role differs from your specs"], Kit.C.quiet) end
  end
  local range = LevelText(r)
  if range then
    local fits = ns.LevelFits(r, ns.MyLevel())
    d:Line(L["Level"], Kit.C.muted, range, fits and Kit.C.green or Kit.C.red)
  end
  if r.cat == "q" then
    local st = ns.QuestState(r.ref)
    local t = ns.QuestStateText(r.ref)
    d:Line(L["Me"], Kit.C.muted, t, st == "log" and Kit.C.green or st == "done" and Kit.C.quiet or Kit.C.yellow or Kit.C.title)
  end
  if r.note ~= "" and r.cat ~= "t" then
    d:Section(L["Note"])
    d:Para(r.note, Kit.C.body)
  end
  -- the group as it stands (Daniel 20.11.2026): tank on top, the healer second, the damage dealers under them, the names
  -- in the game's class colours; a dungeon group shows its free places
  if withGroup then d:Section(L["Group: %d"]:format(#r.joiners + 1)) end
  for _, row in ipairs(withGroup and ns.GroupRows(r) or {}) do
    if row.name then
      local online = ns.IsOnline(row.name)
      -- (23.11.2026, Daniel: "ein Charakterbild mit drin") race picture and class symbol in front of the name
      d:Line(ns.RoleIcon(row.role) .. RoleText(row.role), Kit.C.muted, ns.PortraitName(row.name, row.look) .. (online and "" or ("  (" .. L["offline"] .. ")")), Kit.C.body)
    else
      d:Line(ns.RoleIcon(row.role) .. RoleText(row.role), Kit.C.quiet, L["free"], Kit.C.quiet)
    end
  end
  if #r.joiners == 0 then
    d:Para(r.mine and L["Nobody else yet. Members see your request in their list and as a toast."] or L["Nobody else yet. Be the first."], Kit.C.muted)
  end
  d:End()
end

---------------------------------------------------------------------------
-- (05.12.2026, Daniel: Flow design v1, "Das soll wirklich wie eine Bombe einschlagen") the requests as cards: picture of
-- the dungeon or zone, the title large, who and when, a green level plate, the time left, "yours"; two cards side by side
-- when the list is wide enough. The list's own kind "reqcards" (DonCore List opts.kinds, both looks): one item per line of
-- cards, item.cards = { entry, ... }. A card is a button of its own; a click picks its request.
---------------------------------------------------------------------------
-- CARD_MIN_W: two cards side by side from this width each; low enough that the grid does not jump from two to one column
-- when a click opens the card on the right in Daniel's window (about 880 wide, list then about 520)
local CARD_H, CARD_ART, CARD_MIN_W = 72, 54, 230
-- (05.12.2026, Daniel: "bei großen gilden könnte die liste links sehr schnell voll werden", chose "Kompakt bei vielen") when the
-- cards no longer fit the list, every card shrinks to one line: small picture, title, level, time left
local MINI_H, MINI_ART = 30, 22
local ROLE_RGB = { t = Kit.C.blue, h = Kit.C.green, d = Kit.C.red }

-- a 1 px edge of four textures (r, g, b, a)
local function Edge(f, layer)
  local e = {}
  for _, s in ipairs({ "top", "bottom", "left", "right" }) do
    local t = f:CreateTexture(nil, layer or "BORDER")
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    e[s] = t
  end
  e.top:SetPoint("TOPLEFT") e.top:SetPoint("TOPRIGHT") e.top:SetHeight(1)
  e.bottom:SetPoint("BOTTOMLEFT") e.bottom:SetPoint("BOTTOMRIGHT") e.bottom:SetHeight(1)
  e.left:SetPoint("TOPLEFT") e.left:SetPoint("BOTTOMLEFT") e.left:SetWidth(1)
  e.right:SetPoint("TOPRIGHT") e.right:SetPoint("BOTTOMRIGHT") e.right:SetWidth(1)
  function e:SetColor(c, a) for _, s in ipairs({ "top", "bottom", "left", "right" }) do self[s]:SetVertexColor(c[1], c[2], c[3], a or 1) end end
  return e
end
local function Ground(f, c, a, layer)
  local t = f:CreateTexture(nil, layer or "BACKGROUND")
  t:SetTexture("Interface\\Buttons\\WHITE8X8")
  t:SetAllPoints(f)
  t:SetVertexColor(c[1], c[2], c[3], a or 1)
  return t
end

-- (05.12.2026, Daniel: "wäre hier nicht noch ne anzeige sinnvoll mit 1/5 3/5 x/x je nachdem was da gesucht wird?") how many
-- are in and of how many: a dungeon group of 5 (its places, as the strip), else the players wanted plus the creator ("need"
-- counts the others, at most 39 for 40); without a number wanted only the count
function ns.GroupCount(r)
  if r.cat == "d" and not ns.IsRaid(r.ref) then
    local rows, taken = ns.GroupRows(r), 0
    for _, row in ipairs(rows) do if row.name then taken = taken + 1 end end
    return taken, #rows
  end
  local taken = #(r.joiners or {}) + 1
  if (r.need or 0) > 0 then return taken, r.need + 1 end
  return taken, nil
end
local function GroupCountText(r)
  local taken, total = ns.GroupCount(r)
  return total and L["Group: %d/%d"]:format(taken, total) or L["Group: %d"]:format(taken), total ~= nil and taken >= total
end

local function PaintCard(c, st)
  local sel = st == "selected"
  c.edge:SetColor(sel and Kit.C.goldBright or st == "hover" and Kit.C.gold or Kit.C.goldMuted, 1)
  c.glow:SetAlpha(sel and 0.28 or st == "hover" and 0.12 or 0)
  c.mark:SetShown(sel)
end

local function MakeCard(row)
  local c = CreateFrame("Button", nil, row)
  c:SetHeight(CARD_H)
  c.bg = Ground(c, { 0, 0, 0 }, 0.45)
  c.glow = Ground(c, Kit.C.goldBright, 1, "BORDER")
  c.glow:SetAlpha(0)
  c.edge = Edge(c, "ARTWORK")
  c.mark = c:CreateTexture(nil, "OVERLAY")
  c.mark:SetTexture("Interface\\Buttons\\WHITE8X8")
  c.mark:SetVertexColor(Kit.C.goldBright[1], Kit.C.goldBright[2], Kit.C.goldBright[3], 1)
  c.mark:SetPoint("TOPLEFT") c.mark:SetPoint("BOTTOMLEFT") c.mark:SetWidth(3)
  c.art = c:CreateTexture(nil, "ARTWORK")
  c.art:SetSize(CARD_ART, CARD_ART)
  c.art:SetPoint("LEFT", 9, 0)
  c.artEdge = CreateFrame("Frame", nil, c)
  c.artEdge:SetAllPoints(c.art)
  c.artEdgeLines = Edge(c.artEdge, "OVERLAY")
  c.artEdgeLines:SetColor(Kit.C.gold, 1)
  c.title = UI.Text(c, "title", Kit.C.txGold)
  c.title:SetPoint("TOPLEFT", CARD_ART + 18, -9)
  c.who = UI.Text(c, "row", Kit.C.body)
  c.who:SetPoint("TOPLEFT", CARD_ART + 18, -31)
  c.level = UI.Pill(c, "", "green")
  c.level:SetPoint("BOTTOMLEFT", CARD_ART + 18, 8)
  c.left = UI.Text(c, "sub", Kit.C.muted)
  c.pill = UI.Pill(c, "", "yellow")
  c.pill:SetPoint("TOPRIGHT", -8, -8)
  c.group = UI.Pill(c, "", "info")
  c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  c:SetScript("OnClick", function(self, button)
    if self.entry and page and page.PickEntry then page.PickEntry(self.entry, button) end
  end)
  Kit.Stateful(c, PaintCard)
  c._tipFn = function(self)
    local e = self.entry
    if not (e and e.req) then return nil end
    local lines = { ns.RequestSubLine(e.req) }
    return e.title, lines
  end
  function c:SetEntry(e)
    self.entry = e
    local r = e.req
    self.art:SetTexture(e.icon or ns.CAT_ICON[r.cat] or "Interface\\Icons\\INV_Misc_GroupLooking")
    self.art:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- the icon's own frame cut off, as the Kit's rows do
    self.title:SetText(e.title or "")
    self.who:SetText(ns.PortraitName(r.owner, r.look, 14) .. "  |cffd2c8b4" .. ns.WhenText(r) .. "|r")
    local range = LevelText(r)
    if range then
      self.level:SetPill(L["Level %s"]:format(range), ns.LevelFits(r, ns.MyLevel()) and "green" or "red")
      self.level:Show()
    else
      self.level:Hide()
    end
    local extra = {}
    if (r.need or 0) > 0 then extra[#extra + 1] = L["need %d"]:format(r.need) end
    if r.cat == "q" then local t, col = ns.QuestStateText(r.ref) extra[#extra + 1] = col .. t .. "|r" end
    self.left:SetText(ns.LeftText(r) .. (#extra > 0 and ("  ·  " .. table.concat(extra, ", ")) or ""))
    self.pill:SetPill(e.pill[1], e.pill[2])
    local gt, full = GroupCountText(r)
    self.group:SetPill(gt, full and "ready" or "info")
    self:SetSelected(page and page.selected == e.key)
  end
  function c:SetCompact(on)
    on = on and true or false
    if self.compact == on then return end
    self.compact = on
    self:SetHeight(on and MINI_H or CARD_H)
    local a = on and MINI_ART or CARD_ART
    self.art:SetSize(a, a)
    self.art:ClearAllPoints()
    self.art:SetPoint("LEFT", on and 6 or 9, 0)
    self.who:SetShown(not on)
  end
  function c:Layout(w)
    self:SetWidth(w)
    if self.compact then
      -- one line: picture, title, then from the right the time left and the level
      self.pill:Hide()
      local tx = MINI_ART + 14
      -- (05.12.2026, Daniel's screenshot "alles übereinander") the time left gets exactly its text's width, right aligned:
      -- a wider box put the text under the level and the count
      self.left:ClearAllPoints()
      self.left:SetPoint("RIGHT", self, "RIGHT", -8, 0)
      if self.left.SetJustifyH then self.left:SetJustifyH("RIGHT") end
      local fs = self.left
      if not fs.GetUnboundedStringWidth and fs.SetWidth then fs:SetWidth(0) end -- (0: no limit, so the measure is the whole text)
      local natural = (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or (fs.GetStringWidth and fs:GetStringWidth()) or 60
      local lw = math.max(20, math.min(math.ceil(natural) + 2, math.floor(w * 0.3)))
      UI.Fit(self.left, lw)
      lw = math.min(lw, math.ceil(self.left:GetWidth() or lw)) -- (the Don look's fitting may take less)
      local right = 8 + lw + 8
      self.level:ClearAllPoints()
      if self.level:IsShown() then
        self.level:SetPoint("RIGHT", self, "RIGHT", -right, 0)
        right = right + (self.level:GetWidth() or 60) + 8
      end
      self.group:ClearAllPoints()
      self.group:SetPoint("RIGHT", self, "RIGHT", -right, 0)
      right = right + (self.group:GetWidth() or 60) + 8
      self.title:ClearAllPoints()
      self.title:SetPoint("LEFT", self, "LEFT", tx, 0)
      UI.Fit(self.title, math.max(20, w - tx - right))
      return
    end
    self.pill:Show()
    self.title:ClearAllPoints()
    self.title:SetPoint("TOPLEFT", CARD_ART + 18, -9)
    self.level:ClearAllPoints()
    self.level:SetPoint("BOTTOMLEFT", CARD_ART + 18, 8)
    local tx = CARD_ART + 18
    local pw = self.pill:GetWidth() or 40
    UI.Fit(self.title, math.max(20, w - tx - pw - 16))
    UI.Fit(self.who, math.max(20, w - tx - 8))
    self.left:ClearAllPoints()
    if self.left.SetJustifyH then self.left:SetJustifyH("LEFT") end
    local lx = tx + (self.level:IsShown() and ((self.level:GetWidth() or 60) + 8) or 0)
    self.left:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", lx, 10)
    self.group:ClearAllPoints()
    self.group:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -8, 8)
    UI.Fit(self.left, math.max(20, w - lx - (self.group:GetWidth() or 60) - 16))
  end
  return c
end

local function MakeCardRow()
  local r = CreateFrame("Frame")
  r.cards = {}
  function r:SetItem(it)
    self.item = it
    for i, e in ipairs(it.cards or {}) do
      local c = self.cards[i]
      if not c then c = MakeCard(self) self.cards[i] = c end
      c:SetCompact(it.kind == "reqmini")
      c:SetEntry(e)
      c:Show()
    end
    for i = #(it.cards or {}) + 1, #self.cards do self.cards[i]:Hide() end
    self:Layout(self._w or (self.GetWidth and self:GetWidth()) or 0)
  end
  function r:Layout(w)
    w = tonumber(w) or 0
    self._w = w
    local cols = math.max(1, (self.item and self.item.cols) or 1)
    local each = math.floor((w - (cols - 1) * S.gap) / cols)
    for i, c in ipairs(self.cards) do
      if c:IsShown() then
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", self, "TOPLEFT", (i - 1) * (each + S.gap), -2)
        c:Layout(math.max(40, each))
      end
    end
  end
  return r
end
ns.CARD_KINDS = { reqcards = { make = function() return MakeCardRow() end, h = CARD_H + S.gap },
  reqmini = { make = function() return MakeCardRow() end, h = MINI_H + S.gap } }

local function Lines(entries, cols, mini)
  local out, line = {}, nil
  for _, e in ipairs(entries) do
    if e.req then
      if not line or #line.cards >= cols then
        line = { kind = mini and "reqmini" or "reqcards", key = "c:" .. e.key, cards = {}, cols = cols }
        out[#out + 1] = line
      end
      line.cards[#line.cards + 1] = e
    else
      line = nil
      out[#out + 1] = e
    end
  end
  return out
end
local function LinesHeight(items)
  local h = 0
  for _, it in ipairs(items) do
    h = h + (it.kind == "reqcards" and CARD_H + S.gap or it.kind == "reqmini" and MINI_H + S.gap or (S.sub or 28))
  end
  return h
end
-- the entries of ns.GroupEntries as lines of the list: heads as they are, the requests in lines of cols cards; room (the
-- list's height): when the cards do not fit, the one-line cards. Second value: true for the one-line cards.
function ns.CardItems(entries, cols, room)
  local items = Lines(entries, cols, false)
  if room and LinesHeight(items) > room then return Lines(entries, cols, true), true end
  return items, false
end
-- the line of the list that holds a request
local function LineOf(items, key)
  for _, it in ipairs(items or {}) do
    for _, e in ipairs(it.cards or {}) do if e.key == key then return it end end
  end
end

---------------------------------------------------------------------------
-- (05.12.2026, Flow design) the group under the list and the card: "Group: 3/5" with a bar in five parts, then one big
-- place per role (tank, healer, three damage dealers): taken ones with the race picture and the name in the class colour,
-- free ones as an empty socket with the role's symbol and "Seeking ...". A request other than a dungeon shows its members.
---------------------------------------------------------------------------
local STRIP_H, SOCKET, SLOT_W = 132, 52, 120

local function MakeSlot(parent)
  local s = CreateFrame("Frame", nil, parent)
  s:SetSize(SLOT_W, STRIP_H - 30)
  s.role = UI.Text(s, "row", Kit.C.muted, "CENTER")
  s.role:SetPoint("TOP", 0, 0)
  s.socket = CreateFrame("Frame", nil, s)
  s.socket:SetSize(SOCKET, SOCKET)
  s.socket:SetPoint("TOP", 0, -18)
  s.socket.bg = Ground(s.socket, { 0, 0, 0 }, 0.6)
  s.socket.glow = Ground(s.socket, Kit.C.goldBright, 1, "BORDER")
  s.socket.edge = Edge(s.socket, "OVERLAY")
  s.pic = s.socket:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  s.pic:SetPoint("CENTER", 0, 0)
  s.name = UI.Text(s, "row", Kit.C.body, "CENTER")
  s.name:SetPoint("TOP", s.socket, "BOTTOM", 0, -4)
  s.sub = UI.Text(s, "sub", Kit.C.muted, "CENTER")
  s.sub:SetPoint("TOP", s.name, "BOTTOM", 0, -1)
  function s:SetRow(row)
    local c = ROLE_RGB[row.role or ""] or Kit.C.gold
    self.role:SetText(row.role ~= "" and RoleText(row.role) or "")
    self.role:SetTextColor(c[1], c[2], c[3], 1)
    if row.name then
      local race, sex
      if ns.Art then race, sex = ns.Art.ParseLook(row.look) end
      local pic = race and ns.Art.RaceIconTag(race, sex, SOCKET - 8) or ""
      if pic == "" then pic = ns.RoleIcon(row.role, SOCKET - 16) end
      self.pic:SetText(pic)
      self.name:SetText(ns.ClassName(row.name))
      local online = ns.IsOnline(row.name)
      self.sub:SetText(row.name == ns.MyName() and L["you"] or (online and "" or L["offline"]))
      self.socket.edge:SetColor(c, 1)
      self.socket.glow:SetVertexColor(c[1], c[2], c[3], 1)
      self.socket.glow:SetAlpha(0.22)
      self.socket.bg:SetAlpha(0.6)
    else
      self.pic:SetText(ns.RoleIcon(row.role, SOCKET - 16))
      self.name:SetText(L["Seeking %s"]:format(RoleText(row.role)))
      self.name:SetTextColor(Kit.C.muted[1], Kit.C.muted[2], Kit.C.muted[3], 1)
      self.sub:SetText("")
      self.socket.edge:SetColor(Kit.C.goldMuted, 1)
      self.socket.glow:SetAlpha(0)
      self.socket.bg:SetAlpha(0.8)
    end
    self.pic:SetAlpha(row.name and 1 or 0.45)
    UI.Fit(self.name, SLOT_W - 4)
    UI.Fit(self.sub, SLOT_W - 4)
  end
  return s
end

local function MakeStrip(p)
  local st = CreateFrame("Frame", nil, p)
  st:SetHeight(STRIP_H)
  st.bg = Ground(st, { 0, 0, 0 }, 0.3)
  st.edge = Edge(st, "BORDER")
  st.edge:SetColor(Kit.C.goldMuted, 1)
  st.label = UI.Text(st, "title", Kit.C.txGold)
  st.label:SetPoint("TOPLEFT", S.pad, -8)
  st.more = UI.Text(st, "row", Kit.C.muted, "RIGHT")
  st.segs, st.slots = {}, {}
  for i = 1, 5 do
    local b = UI.ProgressBar(st, Kit.C.goldBright)
    b:SetHeight(8)
    st.segs[i] = b
  end
  function st:SetRequest(r, w)
    self.rows = ns.GroupRows(r)
    local party = r.cat == "d" and not ns.IsRaid(r.ref)
    local taken = 0
    for _, row in ipairs(self.rows) do if row.name then taken = taken + 1 end end
    self.label:SetText(party and L["Group: %d/%d"]:format(taken, #self.rows) or L["Group: %d"]:format(taken))
    UI.Fit(self.label, 140)
    -- the bar in five parts beside the head (a dungeon only)
    local segW = math.floor(math.min(70, (w - 180 - 2 * S.pad) / 5))
    for i, b in ipairs(self.segs) do
      b:SetShown(party and segW > 8)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad + 150 + (i - 1) * (segW + 4), -14)
      b:Layout(math.max(8, segW))
      b:SetValue(i <= taken and 1 or 0)
    end
    -- the places, as many as fit; the rest as "+3"
    local fit = math.max(1, math.floor((w - 2 * S.pad) / SLOT_W))
    local n = math.min(#self.rows, fit)
    local each = math.floor((w - 2 * S.pad) / math.max(n, party and 5 or n))
    for i = 1, n do
      local s = self.slots[i]
      if not s then s = MakeSlot(self) self.slots[i] = s end
      s:SetRow(self.rows[i])
      s:ClearAllPoints()
      s:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad + (i - 1) * each + math.floor((each - SLOT_W) / 2), -30)
      s:Show()
    end
    for i = n + 1, #self.slots do self.slots[i]:Hide() end
    if #self.rows > n then
      self.more:SetText(("+%d"):format(#self.rows - n))
      self.more:ClearAllPoints()
      self.more:SetPoint("TOPRIGHT", self, "TOPRIGHT", -S.pad, -10)
      self.more:Show()
    else
      self.more:Hide()
    end
  end
  return st
end

function Refresh()
  if not page then return end
  ns.InvalidateRequests()
  local db = State()
  local data, n = ns.GroupEntries()
  page.chips:SetActive(db.groupFilter)
  page.role1:Update()
  page.role2:Update()
  page.dnd:Update()
  page.entries = data
  page.count:SetText(n == 1 and L["1 request"] or L["%d requests"]:format(n)) -- (24.11.2026, as Crafts "1 wishes")
  local sel = page.selected
  if sel and not ns.Request(sel) then sel = nil page.overlay = nil end
  page.selected = sel
  page.items, page.compact = ns.CardItems(data, page.cols or 1, page._room)
  page.list:SetItems(page.items)
  page.list:Select(LineOf(page.items, sel))
  if page._w then page:Layout(page._w, page._h, page._mode) end
end
ns.RefreshGroups = Refresh

function ns.SelectRequest(key)
  if not page then return end
  page.selected = key
  page.overlay = key ~= nil or nil
  Refresh()
end

ns.PAGE_BUILDERS.groups = function(p)
  UI = ns.PageKit and ns.PageKit() or Kit
  page = p
  State()
  p.chips = UI.ChipBar(p, { onChange = function(key)
    State().groupFilter = key
    p.selected, p.overlay = nil, nil
    Refresh()
  end })
  for _, f in ipairs(ns.GROUP_FILTERS) do p.chips:Add(f, L[FILTER_TEXT[f] or ns.CAT_SHORT[f]]) end
  -- (23.11.2026, Daniel: "2 Rollen, First und Second Spec") the roles of this character: what "I'm in" offers and which
  -- dungeon requests show a toast (a free place for one of them); also in the options
  local function RoleBox(i)
    local key, label = "role" .. i, i == 1 and L["1st spec"] or L["2nd spec"]
    local box = UI.Dropdown(p, {
      items = function()
        local out = {}
        for _, k in ipairs(ns.ROLES) do out[#out + 1] = { value = k, text = label .. ": " .. ns.RoleIcon(k) .. (k == "" and L["none"] or RoleText(k)) } end
        return out
      end,
      get = function() return ns.db[key] or "" end,
      set = function(v) ns.db[key] = v ns.SaveRoles() Refresh() end,
    })
    box:SetTooltip(label, { L["The roles of this character (first and second spec). \"I'm in\" offers them, and a dungeon request shows a toast only while one of them has a free place."] }, L["Click: choose"])
    return box
  end
  p.role1, p.role2 = RoleBox(1), RoleBox(2)
  -- (05.12.2026, Daniel: "der button gefällt mir auch nicht", chose "Häkchen des Spiels") a check box instead of a button
  -- that names its state; in the Don look the Kit's switch
  p.dnd = UI.Toggle(p, { label = L["Do not disturb"], get = function() return ns.db.dnd end,
    set = function(v) ns.SetDND(v) Refresh() end })
  if p.dnd.SetTooltip then
    p.dnd:SetTooltip(L["Do not disturb"], { L["On: no toasts, no sound and no chat line for new requests. The list still shows them."], L["Also: /gng dnd"] })
  end
  p.count = UI.Text(p, "sub", Kit.C.muted, "RIGHT")
  p.new = UI.Button(p, L["New request"], { kind = "primary", onClick = function() ns.ShowRequestForm() end })
  p.new:SetTooltip(L["New request"], { L["Look for a group in the guild: a dungeon, questing in a zone, a quest, an item or anything else."] }, L["Also: /gng new"])
  p.list = UI.List(p, {
    kinds = ns.CARD_KINDS,
    onToggle = function(e)
      if not e.fold then return end
      local db = State()
      db.groupFold = type(db.groupFold) == "table" and db.groupFold or {}
      db.groupFold[e.fold] = e.collapsed or nil
      Refresh()
    end,
    onClick = function(e)
      if not e.req then return end
      if p.selected == e.key and p.detail:IsShown() then p.CloseCard() return end
      p.selected, p.overlay = e.key, true
      p.list:Select(e)
      ns.Relayout()
    end,
  })
  p.list:SetEmpty(L["No open group requests. \"New request\" posts one."])
  -- a click on a card: its request into the card on the right, a second click closes it
  p.PickEntry = function(e)
    if not (e and e.req) then return end
    if p.selected == e.key and p.detail:IsShown() then p.CloseCard() return end
    p.selected, p.overlay = e.key, true
    p.list:Select(LineOf(p.items, e.key))
    ns.Relayout()
  end
  p.strip = MakeStrip(p)
  p.strip:Hide()
  p.CloseCard = function()
    p.overlay, p.selected = nil, nil
    p.list:Select(nil)
    ns.Relayout()
  end
  p.detail = UI.Detail(p, { onClose = p.CloseCard })
  p.Hint = function() return L["Requests run out by themselves: \"now\" after 45 minutes, planned ones 2 hours after their time."] end
  p.Layout = function(self, w, h, mode)
    self._w, self._h, self._mode = w, h, mode
    local full = w - 2 * S.pad
    -- (05.12.2026, Daniel's screenshot at about 930 px) the cards need less room than the old rows: list and card stand side
    -- by side as long as the list keeps one card's width; only then the card lies over the list
    local narrow = mode == "rail" or (full - DETAIL_W - S.pad - 24) < CARD_MIN_W
    local r = self.selected and ns.Request(self.selected)
    local lw = (r and not narrow) and full - DETAIL_W - S.pad or full
    local y = S.gap
    -- first line: the chips, right of them the count and "New request"
    local nw = math.min(self.new.natural or 110, 150)
    self.new:Layout(nw)
    self.new:ClearAllPoints()
    self.new:SetPoint("TOPRIGHT", self, "TOPLEFT", S.pad + full, -y)
    self.count:ClearAllPoints()
    self.count:SetPoint("TOPRIGHT", self, "TOPLEFT", S.pad + full - nw - S.gap, -y - 7)
    UI.Fit(self.count, 90)
    self.chips:ClearAllPoints()
    self.chips:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad, -y - 2)
    self.chips:Layout(math.max(40, full - nw - 90 - 2 * S.gap))
    y = y + S.button + S.gap
    -- second line: my two roles and do not disturb
    local rw = math.max(120, math.min(170, math.floor((full - 2 * S.gap) * 0.3)))
    self.role1:ClearAllPoints()
    self.role1:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad, -y)
    self.role1:Layout(rw)
    self.role2:ClearAllPoints()
    self.role2:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad + rw + S.gap, -y)
    self.role2:Layout(rw)
    self.dnd:ClearAllPoints()
    self.dnd:SetPoint("LEFT", self, "TOPLEFT", S.pad + 2 * (rw + S.gap) + 4, -y - math.floor(S.button / 2))
    y = y + S.button + S.gap
    -- (05.12.2026) the group in its own strip whenever list and card stand side by side and the window is tall enough
    local strip = r and not narrow and h - y >= STRIP_H + 140
    local bottom = strip and (STRIP_H + S.gap) or 0
    -- two cards side by side when each still gets CARD_MIN_W (list scroll bar aside)
    local cols = (lw - 24) >= 2 * CARD_MIN_W + S.gap and 2 or 1
    -- the room counts the strip as there whenever it could be, so a click on a card does not switch big and one-line cards
    local canStrip = not narrow and h - y >= STRIP_H + 140
    local room = math.max(40, h - y - S.gap - (canStrip and (STRIP_H + S.gap) or 0))
    local compact = self.entries and select(2, ns.CardItems(self.entries, cols, room)) or false
    self._room = room
    if cols ~= self.cols or compact ~= self.compact then
      self.cols, self.compact = cols, compact
      if self.entries then
        self.items = ns.CardItems(self.entries, cols, room)
        self.list:SetItems(self.items)
        self.list:Select(LineOf(self.items, self.selected))
      end
    end
    self.list:ClearAllPoints()
    self.list:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad, -y)
    self.list:Resize(lw, math.max(40, h - y - S.gap - bottom))
    local show = r and true or false
    self.detail:SetShown(show)
    if show then
      local cw = narrow and math.min(DETAIL_W, full) or DETAIL_W
      self.detail:ClearAllPoints()
      self.detail:SetPoint("TOPRIGHT", self, "TOPRIGHT", -S.pad, -y)
      self.detail:Layout(cw, h - y - S.gap - bottom)
      Opaque(self.detail, narrow)
      if narrow then pcall(self.detail.SetFrameLevel, self.detail, (self.list:GetFrameLevel() or 1) + 20) end
      self.detail.close:Show()
      FillDetail(self.detail, r, not strip)
    end
    self.strip:SetShown(strip and true or false)
    if strip then
      self.strip:ClearAllPoints()
      self.strip:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", S.pad, S.gap)
      self.strip:SetWidth(full)
      self.strip:SetRequest(r, full)
    end
  end
  p.Refresh = function() Refresh() end
end
