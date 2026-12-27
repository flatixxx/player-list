--[[

    ~~made by @flatixxx

]]

local PLAYER_LIST_VERSION = "1.0.2"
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
    return (name or ""):gsub("[%z\1-\31\127]", ""):gsub("##", "# "):gsub("^ +", ""):gsub(" +$", "")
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

local function read_name(i, names)
    local bar = panorama.get_panel_by_id("TopBarPlayer" .. i)
    if not bar then return end
    local icon = bar:find_child_traverse("HeroImage")
    local hero = icon and icon:get_image_src():match("/heroes/([%w_]+)")
    if not hero then return end
    local label = bar:find_children_with_class_traverse("PlayerName")[1]
    if not label then return end
    hero = hero:gsub("_sm_psd$", ""):gsub("_psd$", ""):gsub("_sm$", "")
    names[hero] = names[hero] == nil and clean(label:get_text()) or ""
end

local function roster(previous)
    local players, order, known, missing = {}, {}, {}, false
    local me = entity_list.local_pawn()
    local own = me and me:valid() and me:get_index()
    if player_stats and player_stats.all then
        for _, row in ipairs(player_stats.all()) do
            if row.entity and row.entity:valid() then
                known[row.entity:get_index()] = clean(row.name)
            end
        end
    end
    for _, pawn in ipairs(entity_list.by_class_name("C_CitadelPlayerPawn")) do
        if pawn:valid() then
            local team, hero = pawn.m_iTeamNum, pawn:get_name()
            if (team == 2 or team == 3) and hero and hero ~= "" and hero ~= "hero_targetdummy" then
                local id = pawn.get_account_id and pawn:get_account_id() or 0
                if id == 0 then
                    local ctrl = pawn:get_player_controller()
                    local steam = ctrl and ctrl:valid() and tonumber(tostring(ctrl.m_steamID))
                    if steam then id = steam - 76561197960265728 end
                end
                local index = pawn:get_index()
                if id <= 0 or id > 4294967295 then id = -index - 1 end
                if not players[id] then
                    local image = (HERO_LIB.fix_hero_names[hero] or hero):gsub("^hero_", "")
                    local old = previous[id]
                    local name = known[index]
                    if not name or name == "" then
                        name = old and old.image == image and old.name or nil
                    end
                    if not name then missing = true end
                    local short = old and old.name == name and old.own == (index == own) and old.short
                    order[#order + 1] = id
                    players[id] = { id = id, team = team, name = name, short = short or short_name(name or image, index == own),
                        image = image, own = index == own, index = index }
                end
            end
        end
    end
    table.sort(order, function(a, b) return players[a].index < players[b].index end)
    return players, order, missing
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
local next_check, retry, opened, lookup = 0, 0, false, nil
local texts, icons, shown, tips, blocked = {}, {}, {}, {}, {}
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

local function portrait(widget, hero)
    if icons[widget] == hero then return end
    widget:Image(hero and "panorama/images/heroes/" .. hero .. "_sm_psd.vtex_c" or "")
    icons[widget] = hero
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
local function make_view()
    local list = tab:Create(tr("roster"), Enum.GroupSide.Left)
    local card = tab:Create(tr("stats"), Enum.GroupSide.Right)
    local v = { list = list, card = card, headers = {}, rows = { [2] = {}, [3] = {} }, cells = {} }
    local function add_row(team, slot)
        local row = {}
        row.button = list:Button("Player " .. team .. "." .. slot, function()
            if row.id and selected ~= row.id then
                selected = row.id
                redraw()
            end
        end)
        v.rows[team][slot] = row
    end
    v.empty = list:Label("Waiting")
    for team = 2, 3 do
        v.headers[team] = list:Label("Team " .. team)
        for slot = 1, 6 do add_row(team, slot) end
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

local function show_card(p)
    local v, t = view, p and history[p.id]
    local has_stats = t ~= nil and not t.incomplete
    visible(v.card, p ~= nil)
    visible(v.mark, p ~= nil and p.id > 0)
    for _, cell in ipairs(v.cells) do visible(cell, has_stats) end
    if not p then return end
    local name = p.short .. (p.own and tr("own") or "")
    caption(v.title, name)
    caption(v.score, trust_text(p, t))
    portrait(v.title, p.image)
    tooltip(v.title, (p.name or p.image) .. (p.id > 0 and "  •  ID " .. p.id or ""))
    local saved = db.flatix_player_marks
    local mark = saved and saved["id_" .. p.id]
    caption(v.mark, mark == 1 and "\a77DDB0" .. tr("trusted") or mark == 2 and "\aFF9868" .. tr("untrusted") or tr("unmarked"))
    tooltip(v.mark, tr("mark_tip"))
    if not has_stats then return end
    if t.lang ~= loc.language then
        t.cells, t.lang = format_stats(t), loc.language
    end
    for i, cell in ipairs(v.cells) do caption(cell, t.cells[i]) end
end

redraw = function()
    local v = view
    local counts, available = { [2] = 0, [3] = 0 }, false
    for _, id in ipairs(order) do
        local p, t = players[id], history[id]
        local team = p.team
        counts[team] = counts[team] + 1
        if id > 0 then available = true end
        local row = v.rows[team][counts[team]]
        if row then
            row.id = id
            local color = t and t.score and tone(t.score) or ""
            local prefix = selected == id and "› " or ""
            caption(row.button, color .. prefix .. p.short .. (p.own and tr("own") or ""))
            tooltip(row.button, p.name or p.image)
            portrait(row.button, p.image)
            visible(row.button, true)
        end
    end
    for team = 2, 3 do
        local label = team == 2 and "\aEEC372" .. tr("king") or "\a86ACFF" .. tr("mother")
        visible(v.headers[team], counts[team] > 0)
        caption(v.headers[team], label .. "   ·   " .. counts[team])
        for slot = counts[team] + 1, 6 do
            local row = v.rows[team][slot]
            row.id = nil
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

local function scan(current)
    if current ~= match then
        selected, match, history, fetched, pending, message = nil, current, {}, {}, nil, nil
        players, attempted, error_code = {}, {}, nil
    end
    local missing
    players, order, missing = roster(players)
    auto_due = #order > 0
    lookup = missing and { slot = 0, names = {} } or nil
    if not players[selected] then selected = order[1] end
end

local function lookup_step()
    read_name(lookup.slot, lookup.names)
    lookup.slot = lookup.slot + 1
    if lookup.slot <= 12 then return end
    local changed = false
    for _, p in pairs(players) do
        local name = lookup.names[p.image]
        if not p.name and name and name ~= "" then
            p.name, p.short = name, short_name(name, p.own)
            changed = true
        end
    end
    lookup = nil
    if changed then redraw() end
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
            local rows = ok and body and body:match("^%s*%[") and utils.json_decode(body)
            if not rows then
                message = code == 429 and "limit" or code == 403 and "denied"
                    or code == 0 and "offline" or ok and "invalid" or "error"
                if message == "error" then error_code = code end
            else
                local totals = aggregate(rows, requested)
                for id in pairs(requested) do
                    history[id], fetched[id] = totals[id], true
                end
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
    if not Menu.Opened() then opened = false; return end
    if opened and now < next_check then
        if lookup then lookup_step() end
        return
    end
    next_check = now + 1
    local changed = loc.Update()
    if changed then select_view() end
    local current = game_rules.match_id()
    if not opened or current ~= match or (#order == 0 and entity_list.local_pawn()) then
        local was_empty = #order == 0
        scan(current)
        if not was_empty or #order > 0 then changed = true end
    end
    opened = true
    if retry > 0 and now >= retry then
        retry = 0
        changed = true
    end
    if changed then redraw() end
    if auto_due and not pending and retry == 0 then update(true) end
end)
-- end player_list
