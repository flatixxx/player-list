--[[

    ~~made by @flatixxx

]]

local PLAYER_LIST_VERSION = "1.0.3"
local check_version
do
    local base = "https://raw.githubusercontent.com/flatixxx/player-list/refs/heads/main/"
    local function version(s)
        local a, b, c = s:match("^v?(%d+)%.(%d+)%.(%d+)$")
        if not a or #a > 5 or #b > 5 or #c > 5 then return end
        return (tonumber(a) * 100000 + tonumber(b)) * 100000 + tonumber(c)
    end
    local function read(path)
        local f = io.open(path, "rb")
        if not f then return end
        local data = f:read(524289)
        f:close()
        return data
    end
    local function file_version(data)
        if not data or #data > 524288 then return end
        return version(data:match('^%-%-%[%[.-%]%]%s*local PLAYER_LIST_VERSION = "([^"]+)"') or "")
    end
    local function installed()
        for dir in (package.path or ""):gmatch("([^;]+)") do
            local root = dir:match("^(.-)[/\\]%?%.lua$")
            if root then
                root = root:gsub("\\", "/")
                if not root:lower():match("/deadlock_scripts$") then root = root .. "/deadlock_scripts" end
                local path = root .. "/player_list.lua"
                local old = read(path)
                if file_version(old) == version(PLAYER_LIST_VERSION) then return path, old end
            end
        end
    end
    local function install(path, old, target, body)
        body = body:gsub("^\239\187\191", "")
        if #body < 12000 or file_version(body) ~= target or not body:match("%-%- end player_list%s*$") then return end
        if not body:find('Menu.Create("Player List"', 1, true) or not body:find("callback.on_draw:set(", 1, true) then return end
        if type(load) == "function" and not load(body, "@player_list.lua", "t", {}) then return end
        if read(path) ~= old then return end
        local temp, backup = path .. ".tmp", path .. ".bak"
        local f = io.open(temp, "wb")
        if not f then return end
        local wrote = f:write(body)
        local closed = f:close()
        if not wrote or not closed or read(temp) ~= body then os.remove(temp); return end
        if file_version(read(backup)) then os.remove(backup) end
        if not os.rename(path, backup) then os.remove(temp); return end
        if not os.rename(temp, path) then
            os.rename(backup, path)
            os.remove(temp)
        end
    end
    check_version = function()
        if not (io and io.open and os and os.rename and os.remove and package and package.path) then return end
        http.request(base .. "version.txt"):timeout(8):send(function(code, data, ok)
            if not ok or code ~= 200 or not data or #data > 64 then return end
            local target = version(data:match("^%s*(%S+)%s*$") or "")
            if not target or target <= version(PLAYER_LIST_VERSION) then return end
            local path, old = installed()
            if not path then return end
            http.request(base .. "player_list.lua?v=" .. target):timeout(15):send(function(status, body, success)
                if success and status == 200 and body then install(path, old, target, body) end
            end)
        end)
    end
end

local qLocalization = {}
function qLocalization.new(translations)
    local lang = Menu.Find("SettingsHidden", "", "", "", "Main", "Language")
    local languages, objects, q = {}, {}, {}
    for i, name in ipairs(lang and lang:List() or {}) do
        local code = (name:match("%a+") or ""):lower()
        languages[i - 1] = (code == "ru" or code == "russian" or name:find("Русский", 1, true)) and "ru" or "en"
    end
    function q.GetLanguage()
        return lang and languages[lang:Get()] or "en"
    end
    function q.Get(path)
        local entry = translations[path]
        return entry and (q.language == "ru" and entry[2] or entry[1]) or path
    end
    function q.Register(obj, path)
        objects[obj] = path
        obj:ForceLocalization(q.Get(path))
    end
    function q.Update()
        local code = q.GetLanguage()
        if code == q.language then return false end
        q.language = code
        for obj, path in pairs(objects) do obj:ForceLocalization(q.Get(path)) end
        return true
    end
    q.Update()
    return q
end

local loc = qLocalization.new({
    roster = { "Roster", "Состав" },
    stats = { "Statistics", "Статистика" },
    unassigned = { "Unassigned", "Без команды" },
    king = { "The Hidden King", "Тайный Король" },
    mother = { "The Archmother", "Архиматерь" },
    own = { " (you)", " (вы)" },
    waiting = { "Waiting for players…", "Ожидание игроков…" },
    trust = { "Trust", "Доверие" },
    no_id = { "No Steam ID", "Нет Steam ID" },
    loading = { "Loading…", "Загрузка…" },
    incomplete = { "Incomplete data", "Данные неполные" },
    no_history = { "No public history", "Нет публичной истории" },
    not_loaded = { "History not loaded", "История не загружена" },
    too_few = { "At least 20 matches required", "Для оценки нужно 20 матчей" },
    insufficient = { "Not enough data", "Мало данных для оценки" },
    force = { "Force Update", "Обновить" },
    force_tip = { "Refresh all players", "Обновить статистику всех игроков" },
    mark_tip = { "Cycle your local tag. It does not affect trust.", "Сменить личную отметку. Она не влияет на доверие." },
    unmarked = { "No tag", "Без отметки" },
    trusted = { "Trusted", "Доверяю" },
    untrusted = { "Untrusted", "Не доверяю" },
    games = { "Matches", "Матчи" },
    wins = { "Wins", "Победы" },
    wr = { "Win rate", "Винрейт" },
    avg = { "Kills per match", "Убийств за матч" },
    acc = { "Accuracy", "Точность" },
    hs = { "Headshots", "В голову" },
    kd = { "K/D", "K/D" },
    kda = { "KDA", "KDA" },
    limit = { "Request limit reached", "Лимит запросов" },
    denied = { "History unavailable", "История недоступна" },
    offline = { "Service unavailable", "Нет связи с сервисом" },
    invalid = { "Invalid response", "Ошибка формата данных" },
    error = { "Request failed", "Ошибка запроса" },
    stale = { " • cached data", " • старые данные" }
})
local tr = loc.Get

local function rate(t)
    if t.games < 20 or t.acc <= 0 or not t.kd then return end
    t.score = 100
    if t.acc >= 66 - 1e-8 then t.score = t.score - 34 end
    if t.hs >= 26 - 1e-8 then t.score = t.score - 33 end
    if t.wr >= 65 - 1e-8 then t.score = t.score - 17 end
    if t.kd >= 2.9 - 1e-8 then t.score = t.score - 16 end
end

local function aggregate(rows, requested)
    local totals = {}
    for _, row in ipairs(rows) do
        local id = type(row) == "table" and tonumber(row.account_id)
        if requested[id] then
            local t = totals[id] or { games = 0, wins = 0, kills = 0, deaths = 0, assists = 0, acc = 0, hs = 0 }
            totals[id] = t
            local n, acc, hs = row.matches_played, row.accuracy, row.crit_shot_rate
            if type(n) ~= "number" or n <= 0 or n % 1 ~= 0
                or type(row.wins) ~= "number" or row.wins < 0 or row.wins > n or row.wins % 1 ~= 0
                or type(row.kills) ~= "number" or type(row.deaths) ~= "number" or type(row.assists) ~= "number"
                or type(acc) ~= "number" or acc < 0 or acc > 1 or type(hs) ~= "number" or hs < 0 or hs > 1 then
                t.incomplete = true
            else
                t.games, t.wins = t.games + n, t.wins + row.wins
                t.kills, t.deaths, t.assists = t.kills + row.kills, t.deaths + row.deaths, t.assists + row.assists
                t.acc, t.hs = t.acc + acc * n, t.hs + hs * n
            end
        end
    end
    for _, t in pairs(totals) do
        if not t.incomplete then
            t.acc, t.hs, t.wr = 100 * t.acc / t.games, 100 * t.hs / t.games, 100 * t.wins / t.games
            t.avg = t.kills / t.games
            if t.deaths > 0 then
                t.kd, t.kda = t.kills / t.deaths, (t.kills + t.assists) / t.deaths
            end
            rate(t)
        end
    end
    return totals
end

local function clean(name)
    if type(name) ~= "string" then return "" end
    return (name:gsub("[%z\1-\31\127]", ""):gsub("##", "# "):gsub("^ +", ""):gsub(" +$", ""))
end

local menu_font = Render.LoadFont("Museo Sans Cyrl 500", Enum.FontCreate.FONTFLAG_ANTIALIAS, 500)
local function short_name(name, own)
    local limit = own and 145 or 180
    if Render.TextSize(menu_font, 16, name).x <= limit then return name end
    local short = "…"
    for pos in name:gmatch("()[%z\1-\127\194-\244]") do
        local candidate = name:sub(1, pos - 1) .. "…"
        if Render.TextSize(menu_font, 16, candidate).x > limit then break end
        short = candidate
    end
    return short
end

-- Only strings and numbers survive the scan. Never retain a panel or pawn.
local function visible_panel(p)
    return p and p:is_valid() and p:is_visible()
end

local function lobby_rows()
    local rows = {}
    if not (panorama and panorama.get_panel_by_panel_type) then return rows end
    local page = panorama.get_panel_by_panel_type("CitadelPrivateLobbyPage")
    if not visible_panel(page) then return rows end
    for i, key in ipairs({"Team1Listing", "Team2Listing", "UnassignedListing"}) do
        local list = page:find_child_traverse(key)
        if visible_panel(list) then
            for n, label in ipairs(list:find_children_with_id_traverse("FriendName")) do
                if visible_panel(label) then
                    local name = label:get_text()
                    if name == "" then
                        for _, child in ipairs(label:children()) do
                            if visible_panel(child) and child:get_panel_type() == "Label" then
                                name = child:get_text()
                                if name ~= "" then break end
                            end
                        end
                    end
                    if clean(name) ~= "" then
                        rows[#rows + 1] = { name = name, team = i + 1, player_slot = 100 * i + n }
                    end
                end
            end
        end
    end
    return rows
end

-- Deadlock 27678042, pak01_dir.vpk. Only use known portrait resources.
local portraits = {}
for key in ([[
archer artist astro baba bebop bookworm bull cadence chessmaster chrono
deadpack digger doorman drifter druid engineer familiar fencer fortuna frank
genericperson gigawatt graf gunslinger haze inferno kali kelvin lash magician
mirage nano necro nurse operative priest punkgoat ratking rutger shiv
skyrunner slork spectre sumo swan synth tengu thumper trapper unicorn
vampirebat vandal viscous warden werewolf wraith wrecker yakuza yamato
]]):gmatch("%S+") do
    portraits[key] = "panorama/images/heroes/" .. key .. "_sm_psd.vtex_c"
end
portraits.hornet = "panorama/images/heroes/hornet_sm_png.vtex_c"

-- These internal names differ from the artwork, even without HERO_LIB.
local portrait_aliases = {
    atlas = "bull", dynamo = "sumo", forge = "engineer", ghost = "spectre",
    krill = "digger", orion = "archer", viper = "kali"
}

local function portrait_path(hero)
    if type(hero) ~= "string" or hero == "" then return end
    local key = hero:lower():gsub("^hero_", "")
    local path = portraits[portrait_aliases[key] or key]
    if path then return path end
    local aliases = HERO_LIB and HERO_LIB.fix_hero_names
    local fixed = aliases and (aliases[hero] or aliases["hero_" .. key] or aliases[key])
    if type(fixed) == "string" then
        key = fixed:lower():gsub("^hero_", "")
        return portraits[portrait_aliases[key] or key]
    end
end

local function roster(previous, current)
    local players, order = {}, {}
    local function add(id, team, name, own, slot, hero)
        if not id then return end
        local image = portrait_path(hero)
        if players[id] then
            players[id].image = players[id].image or image
            return
        end
        local old = previous[id]
        local fallback = clean(hero):gsub("^hero_", "")
        local missing = hero ~= nil and (name == "" or name == hero or name == fallback)
        if missing and old and not old.missing and (id > 0 or old.image == image) then
            name, missing = old.name, false
        end
        if name == "" then name = fallback ~= "" and fallback or "#" .. tostring(slot or id) end
        local short = old and old.name == name and old.own == own and old.short
        players[id] = { id = id, team = team, name = name, own = own, image = image, hero = hero, missing = missing,
            short = short or short_name(name, own), index = slot and slot >= 0 and slot or 99 }
        order[#order + 1] = id
    end
    local private = current == 0 and lobby_rows() or {}
    local world = #private == 0 and game_rules.get and game_rules.get()
    local me = world and current == 0 and entity_list and entity_list.local_pawn()
    local on_map = current > 0 or (me and me:valid())
    local rows = on_map and player_stats and player_stats.all and player_stats.all() or private
    local has_unknown = false
    for _, row in ipairs(rows) do
        local team, slot = row.team, row.player_slot
        local id = tonumber(row.steam_id) or 0
        if id >= 76561197960265728 then id = id - 76561197960265728 end
        if id <= 0 or id > 4294967295 then
            id = slot and slot >= 0 and -slot - 1 or nil
        end
        if id and (team == 2 or team == 3 or (team == 4 and not on_map)) and row.hero_name ~= "hero_targetdummy" then
            local name = clean(row.name)
            add(id, team, name, row.is_local == true, slot, row.hero_name or (on_map and "" or nil))
            if id < 0 then has_unknown = true end
        end
    end
    -- Before the first shot player_stats can be empty, including in practice.
    local incomplete = #order < 12 or has_unknown
    if on_map and incomplete and entity_list and world then
        me = me or entity_list.local_pawn()
        if me and me:valid() then
            local own_index = me:get_index()
            local taken, pending_pawns = {}, {}
            for _, pawn in ipairs(entity_list.by_class_name("C_CitadelPlayerPawn")) do
                if pawn:valid() then
                    local team, hero = pawn.m_iTeamNum, pawn:get_name()
                    if (team == 2 or team == 3) and hero and hero ~= "" and hero ~= "hero_targetdummy" then
                        local index = pawn:get_index()
                        local id = pawn.get_account_id and pawn:get_account_id() or 0
                        local own = index == own_index
                        if id <= 0 or id > 4294967295 then id = nil end
                        -- Reserve exact account matches before considering anonymous pawns.
                        if id and players[id] then
                            taken[id] = true
                            players[id].image = players[id].image or portrait_path(hero)
                        else
                            pending_pawns[#pending_pawns + 1] = {
                                id = id, index = index, own = own, team = team, hero = hero
                            }
                        end
                    end
                end
            end
            local stats_count = #order
            for _, pawn in ipairs(pending_pawns) do
                local id, hero = pawn.id, pawn.hero
                local image = portrait_path(hero)
                local found
                for j = 1, stats_count do
                    local key = order[j]
                    local row = players[key]
                    if not taken[key] and (not id or key < 0) and row.team == pawn.team
                        and row.own == pawn.own and (pawn.own or row.hero == hero or (image and row.image == image)) then
                        found = j
                        break
                    end
                end
                if found then
                    local key = order[found]
                    local entry = players[key]
                    if id and not players[id] then
                        players[key], players[id], entry.id, order[found] = nil, entry, id, id
                    end
                    taken[entry.id] = true
                    entry.image = entry.image or image
                else
                    add(id or -10000 - pawn.index, pawn.team, clean(hero):gsub("^hero_", ""),
                        pawn.own, 1000 + pawn.index, hero)
                end
            end
        end
    end
    table.sort(order, function(a, b)
        if players[a].index == players[b].index then return a < b end
        return players[a].index < players[b].index
    end)
    return players, order, incomplete
end

local tab = Menu.Create("Player List", "", "Player List", "Main")
tab:Parent():Parent():Parent():Icon("\u{f0c0}")
local previous = Menu.Find("Miscellaneous", "", "Player List", "Main")
if previous then
    for _, name in ipairs({ "Игроки", "Профиль", "Личная отметка", "История матчей", "Player List",
                            "Состав", "Статистика", "Roster", "Statistics" }) do
        local old = previous:Find(name)
        if old then old:Visible(false) end
    end
end

local players, order, history, fetched = {}, {}, {}, {}
local selected, match, pending, message, error_code
local attempted, auto_due = {}, false
local next_check, retry, opened, ready_at = 0, 0, false, nil
local texts, shown, tips, blocked = {}, {}, {}, {}
local update, redraw, view
local function visible(widget, value)
    if shown[widget] == value then return end
    widget:Visible(value)
    shown[widget] = value
end

local function disable(widget, value)
    if blocked[widget] == value then return end
    widget:Disabled(value)
    blocked[widget] = value
end

local function tooltip(widget, value)
    if tips[widget] == value then return end
    widget:ToolTip(value)
    tips[widget] = value
end

local function caption(widget, text)
    if texts[widget] == text then return end
    widget:ForceLocalization(text)
    texts[widget] = text
end

-- Coalesce quick switches and defer all native image writes to the draw callback.
local applied, queued, failed = {}, {}, {}
local function portrait(widget, path)
    if path and failed[path] then path = nil end
    if not path and applied[widget] then path = portraits.genericperson end
    if applied[widget] == path then queued[widget] = nil else queued[widget] = path end
end

local function flush_portrait()
    local widget = queued[view.title] and view.title or next(queued)
    if not widget then return end
    local path = queued[widget]
    queued[widget] = nil
    if failed[path] or not widget.Image then return end
    -- A failed native call must not be queued again on each roster refresh.
    failed[path] = true
    widget:Image(path)
    failed[path] = nil
    applied[widget] = path
end

local function tone(value)
    if value <= 40 then return "\aFF9868" end
    if value <= 75 then return "\aEDC56F" end
    return "\a77DDB0"
end

local function cycle_mark()
    if not selected or selected <= 0 then return end
    if not db.flatix_player_marks then db.flatix_player_marks = {} end
    local saved = db.flatix_player_marks
    local key = "id_" .. selected
    local next_mark = ((saved[key] or 0) + 1) % 3
    saved[key] = next_mark ~= 0 and next_mark or nil
    redraw()
end

local metrics = {
    { "games", "\u{f11b}", "%d" },
    { "wins",  "\u{f024}", "%d" },
    { "wr",    "\u{f091}", "%.1f%%" },
    { "avg",   "\u{f714}", "%.2f" },
    { "acc",   "\u{f05b}", "%.1f%%" },
    { "hs",    "\u{f140}", "%.1f%%" },
    { "kd",    "\u{f201}", "%.2f" },
    { "kda",   "\u{f080}", "%.2f" }
}

local profiles = {}
local show_card
local function make_view()
    local list = tab:Create(tr("roster"), Enum.GroupSide.Left)
    local card = tab:Create(tr("stats"), Enum.GroupSide.Right)
    local v = { list = list, card = card, headers = {}, rows = { [2] = {}, [3] = {}, [4] = {} }, cells = {} }
    local function add_row(team, slot)
        local row = {}
        row.button = list:Button("Player " .. team .. "." .. slot, function()
            if row.id and selected ~= row.id then
                selected = row.id
                show_card(players[selected])
            end
        end)
        v.rows[team][slot] = row
    end
    v.empty = list:Label("Waiting")
    for team = 2, 4 do
        v.headers[team] = list:Label("Team " .. team)
        for slot = 1, (team == 4 and 12 or 6) do add_row(team, slot) end
    end
    v.title = card:Label("Selected player")
    v.score = card:Label("Trust", "\u{f3ed}")
    for i, metric in ipairs(metrics) do
        v.cells[i] = card:Label("Stat " .. metric[1], metric[2])
    end
    v.mark = card:Button("Personal tag", cycle_mark)
    v.mark:Icon("\u{f02b}")
    v.load = list:Button("Force Update", function() update() end)
    v.load:Icon("\u{f2f1}")
    return v
end

local function select_view()
    queued = {}
    if view then
        visible(view.list, false)
        visible(view.card, false)
    end
    if not profiles[loc.language] then profiles[loc.language] = make_view() end
    view = profiles[loc.language]
    visible(view.list, true)
end

local function format_stats(t)
    local cells = {}
    local space = math.max(1, Render.TextSize(menu_font, 16, "    ").x / 4)
    for i, metric in ipairs(metrics) do
        local key, _, fmt = table.unpack(metric)
        local label = tr(key)
        local value = t[key] and string.format(fmt, t[key]) or "—"
        if value == "100.0%" then value = "100%" end
        local width = Render.TextSize(menu_font, 16, label).x + Render.TextSize(menu_font, 16, value).x
        local gap = math.max(1, math.floor((222 - width) / space + 0.5))
        cells[i] = "\aABB4C4" .. label .. string.rep(" ", gap) .. "\aF4F5FA" .. value
    end
    return cells
end

local function error_text(include_cache)
    if not message then return end
    return tr(message) .. (error_code and " " .. error_code or "") .. (include_cache and next(fetched) and tr("stale") or "")
end

local function trust_text(p, t)
    if p.id < 0 then return tr("no_id") end
    if not t then
        return pending and pending[p.id] and tr("loading") or error_text()
            or fetched[p.id] and tr("no_history") or tr("not_loaded")
    end
    if t.incomplete then return tr("incomplete") end
    if t.score then return tone(t.score) .. tr("trust") .. "  " .. t.score .. "/100" end
    return t.games < 20 and tr("too_few") or tr("insufficient")
end

show_card = function(p)
    local v, t = view, p and history[p.id]
    local has_stats = t ~= nil and not t.incomplete
    visible(v.card, p ~= nil)
    if not p then queued[v.title] = nil; return end
    portrait(v.title, p.image)
    disable(v.mark, p.id <= 0)
    local name = p.short .. (p.own and tr("own") or "")
    caption(v.title, name)
    caption(v.score, trust_text(p, t))
    tooltip(v.title, p.name .. (p.id > 0 and "  •  ID " .. p.id or ""))
    local saved = db.flatix_player_marks
    local mark = saved and saved["id_" .. p.id]
    caption(v.mark, mark == 1 and "\a77DDB0" .. tr("trusted") or mark == 2 and "\aFF9868" .. tr("untrusted") or tr("unmarked"))
    tooltip(v.mark, tr("mark_tip"))
    if has_stats and t.lang ~= loc.language then
        t.cells, t.lang = format_stats(t), loc.language
    end
    for i, cell in ipairs(v.cells) do
        if has_stats then caption(cell, t.cells[i]) end
        visible(cell, has_stats)
    end
end

redraw = function()
    local v = view
    local counts, available = { [2] = 0, [3] = 0, [4] = 0 }, false
    for _, id in ipairs(order) do
        local p, t = players[id], history[id]
        local team = p.team
        counts[team] = counts[team] + 1
        if id > 0 then available = true end
        local row = v.rows[team][counts[team]]
        if row then
            row.id = id
            portrait(row.button, p.image)
            local color = t and t.score and tone(t.score) or ""
            caption(row.button, color .. p.short .. (p.own and tr("own") or ""))
            tooltip(row.button, p.short ~= p.name and p.name or "")
            visible(row.button, true)
        end
    end
    for team = 2, 4 do
        local label = team == 4 and tr("unassigned") or team == 2 and "\aEEC372" .. tr("king") or "\a86ACFF" .. tr("mother")
        visible(v.headers[team], counts[team] > 0)
        caption(v.headers[team], label .. "   ·   " .. counts[team])
        for slot = counts[team] + 1, #v.rows[team] do
            local row = v.rows[team][slot]
            row.id = nil
            queued[row.button] = nil
            visible(row.button, false)
        end
    end
    visible(v.empty, #order == 0)
    caption(v.empty, tr("waiting"))
    disable(v.load, not available or pending ~= nil or retry > chronos.nanotime())
    caption(v.load, tr("force"))
    tooltip(v.load, error_text(true) or tr("force_tip"))
    show_card(players[selected])
end

-- TopBarPlayer uses zero-based slots. Do not retain native panel handles.
local function read_bar(slot)
    local bar = panorama.get_panel_by_id("TopBarPlayer" .. slot)
    if not bar or not bar:is_valid() then return end
    local labels = bar:find_children_with_class_traverse("PlayerName")
    local label = labels and labels[1]
    if not label or not label:is_valid() then return end
    local name = clean(label:get_text())
    if name == "" or name == "{s:player_name}" then return end
    if not bar:is_valid() then return end
    local icon = bar:find_child_traverse("HeroImage")
    local src = icon and icon:is_valid() and icon:get_image_src()
    local key = type(src) == "string" and src:lower():gsub("\\", "/"):match("heroes/([%w_]+)")
    if key then
        key = key:gsub("_psd.*$", ""):gsub("_png.*$", ""):gsub("_sm$", ""):gsub("_mm$", ""):gsub("_card$", "")
    end
    return name, portrait_path(key)
end

local lookup
local function start_lookup()
    lookup = nil
    if not (panorama and panorama.get_panel_by_id) then return end
    for _, id in ipairs(order) do
        if players[id].missing then
            lookup = {slot = 0, slots = {}, counts = {}, names = {}}
            return
        end
    end
end

local function lookup_step()
    local q = lookup
    if not q then return end
    local slot = q.slot
    q.slot = slot + 1
    local name, image = read_bar(slot)
    if name then
        q.slots[slot] = {name = name, image = image}
        if image then
            q.counts[image] = (q.counts[image] or 0) + 1
            q.names[image] = name
        end
    end
    if q.slot < 12 then return end
    lookup = nil
    local counts, changed = {}, false
    for _, p in pairs(players) do
        if p.image then counts[p.image] = (counts[p.image] or 0) + 1 end
    end
    for _, p in pairs(players) do
        if p.missing then
            local row = q.slots[p.index]
            local nick
            if row and (not row.image or not p.image or row.image == p.image) then
                nick = row.name
            elseif counts[p.image] == 1 and q.counts[p.image] == 1 then
                nick = q.names[p.image]
            end
            if nick then
                p.name, p.short, p.missing = nick, short_name(nick, p.own), false
                changed = true
            end
        end
    end
    if changed then redraw() end
end

-- One match only. IDs are strings because Umbrella stores numbers as floats.
-- Keep UI strings and player names out of the persistent record.
local match_cache
local function restore_stats(current)
    match_cache = nil
    if not current or current <= 0 then return end
    local key = tostring(current)
    local saved = db.flatix_player_list_v1
    if type(saved) == "userdata" or type(saved) == "table" then
        if type(saved.to_table) == "function" then saved = saved:to_table() end
        if saved.match == key then
            match_cache = saved
            for field, t in pairs(saved) do
                local id = type(field) == "string" and tonumber(field:match("^id_(%d+)$"))
                if id and id > 0 and type(t) == "table" then
                    if t.empty == true then
                        attempted[id], fetched[id] = true, true
                    elseif t.incomplete == true then
                        history[id], attempted[id], fetched[id] = {incomplete = true}, true, true
                    elseif type(t.games) == "number" and t.games > 0 and t.games % 1 == 0
                        and type(t.wins) == "number" and t.wins % 1 == 0
                        and type(t.acc) == "number" and type(t.hs) == "number"
                        and type(t.wr) == "number" and type(t.avg) == "number"
                        and (t.kd == nil or type(t.kd) == "number")
                        and (t.kda == nil or type(t.kda) == "number") then
                        local stats = {games=t.games, wins=t.wins, acc=t.acc, hs=t.hs,
                            wr=t.wr, avg=t.avg, kd=t.kd, kda=t.kda}
                        rate(stats)
                        history[id], attempted[id], fetched[id] = stats, true, true
                    end
                end
            end
            return
        end
    end
    match_cache = { match = key }
    db.flatix_player_list_v1 = match_cache
end

local function save_stats(requested)
    if not match_cache then return end
    for id in pairs(requested) do
        local t = history[id]
        match_cache["id_" .. id] = not t and {empty = true}
            or t.incomplete and {incomplete = true}
            or {games=t.games, wins=t.wins, acc=t.acc, hs=t.hs,
                wr=t.wr, avg=t.avg, kd=t.kd, kda=t.kda}
    end
    db.flatix_player_list_v1 = match_cache
end

local incomplete_roster = true
local function scan(current)
    if current ~= match then
        selected, match, history, fetched, pending, message = nil, current, {}, {}, nil, nil
        players, attempted, error_code = {}, {}, nil
        restore_stats(current)
    end
    players, order, incomplete_roster = roster(players, current)
    start_lookup()
    auto_due = false
    for _, id in ipairs(order) do
        if id > 0 and not attempted[id] then auto_due = true; break end
    end
    if not players[selected] then selected = order[1] end
end

update = function(automatic)
    if pending or chronos.nanotime() < retry then return end
    if not automatic then scan(game_rules.match_id()) end
    auto_due = false
    local ids, requested = {}, {}
    for _, id in ipairs(order) do
        if id > 0 and not (automatic and attempted[id]) then
            ids[#ids + 1] = tostring(id)
            requested[id], attempted[id] = true, true
        end
    end
    if #ids == 0 then
        if not automatic then redraw() end
        return
    end
    pending, message, error_code = requested, nil, nil
    redraw()
    http.request("https://api.deadlock-api.com/v1/players/hero-stats?account_ids=" .. table.concat(ids, ","))
        :timeout(15):send(function(code, body, ok)
            if pending ~= requested then return end
            pending = nil
            if match ~= game_rules.match_id() then return end
            retry = chronos.nanotime() + ((code == 429 or code == 503) and 60 or 15)
            local rows = code == 200 and ok and type(body) == "string"
                and body:match("^%s*%[") and utils.json_decode(body)
            if type(rows) ~= "table" then
                message = code == 429 and "limit" or code == 403 and "denied"
                    or code == 0 and "offline" or ok and "invalid" or "error"
                if message == "error" then error_code = code end
            else
                local totals = aggregate(rows, requested)
                for id in pairs(requested) do
                    history[id], fetched[id] = totals[id], true
                end
                save_stats(requested)
            end
            redraw()
        end)
end

select_view()
redraw()
local next_version_check = chronos.nanotime() + 1800
check_version()
callback.on_draw:set(function()
    local now = chronos.nanotime()
    if now >= next_version_check then
        next_version_check = now + 1800
        check_version()
    end
    if not Menu.Opened() then
        opened, ready_at, lookup = false, nil, nil
        return
    end
    -- Leave the menu opening frame free of roster reads and widget changes.
    if not opened then
        ready_at = ready_at or now + 0.25
        if now < ready_at then return end
    end
    if opened and now < next_check then
        if lookup then lookup_step() end
        flush_portrait()
        return
    end
    next_check = now + 1
    local changed = loc.Update()
    if changed then select_view() end
    local current = game_rules.match_id()
    local missing = false
    for _, p in pairs(players) do
        if p.missing then missing = true; break end
    end
    -- Do not restart a 12-frame name scan at every one-second tick.
    if not opened or current ~= match or (not lookup and (current == 0 or incomplete_roster or missing)) then
        local was_empty = #order == 0
        scan(current)
        if not was_empty or #order > 0 then changed = true end
    elseif lookup then
        lookup_step()
    end
    opened = true
    if retry > 0 and now >= retry then
        retry = 0
        changed = true
    end
    if changed then redraw() end
    if auto_due and not pending and retry == 0 then update(true) end
    flush_portrait()
end)
-- end player_list
