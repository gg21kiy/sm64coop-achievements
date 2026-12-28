-- name: Achievements Mod
-- description: Moon64-style achievements for SM64CoopDX (v2.2.0).\nConfigurable from the Mod Menu. Open with /achievements or from the pause menu.\nIncludes AchievementsAPI v1.2.0, Auto-Language sync (EN, ES, CA, GL, EU, PT, FR, DE), categories, progress bars, and multiplayer announcements!

------------------------------------------------------------
-- 0) LOCALIZATION SYSTEM (namespaced to avoid global collisions)
------------------------------------------------------------
SM64_ACH_LANG = SM64_ACH_LANG or {}

local LANG_CODES = {
    [1] = "en", -- English
    [2] = "es", -- Español (Castellano)
    [3] = "ca", -- Català
    [4] = "gl", -- Galego
    [5] = "eu", -- Euskara
    [6] = "pt", -- Português
    [7] = "fr", -- Français
    [8] = "de", -- Deutsch
}

local LANG_CODE_TO_ID = { auto = 0 }
for idx, code in ipairs(LANG_CODES) do
    LANG_CODE_TO_ID[code] = idx
end

local function detect_game_language()
    if type(smlua_text_utils_get_language) ~= "function" then
        return "en"
    end
    local raw = smlua_text_utils_get_language()
    if type(raw) ~= "string" or raw == "" then
        return "en"
    end
    local low = string.lower(raw)
    if low:find("spanish") or low:find("espanol") or low:find("castellano") then return "es" end
    if low:find("catalan") or low:find("catala") then return "ca" end
    if low:find("galician") or low:find("galego") then return "gl" end
    if low:find("basque") or low:find("euskara") or low:find("euskera") then return "eu" end
    if low:find("portug") then return "pt" end
    if low:find("french") or low:find("francais") then return "fr" end
    if low:find("german") or low:find("deutsch") then return "de" end
    return "en"
end

------------------------------------------------------------
-- 1) ACHIEVEMENTS  { id, icon, title, description, category, counter, goal, fallback_icon }
------------------------------------------------------------
local LIST = {
    -- Stars
    { "get1Stars",   "stars_1",   "First Star!",             "Collect your very first star", "stars" },
    { "get8Stars",   "stars_8",   "Power Growing",           "Collect 8 stars",              "stars" },
    { "get30Stars",  "stars_30",  "A Quarter Complete",      "Collect 30 stars",             "stars" },
    { "get31Stars",  "stars_31",  "One More For Luck",       "Collect 31 stars",             "stars" },
    { "get50Stars",  "stars_50",  "Half Century",            "Collect 50 stars",             "stars" },
    { "get70Stars",  "stars_70",  "Making Progress",         "Collect 70 stars",             "stars" },
    { "get120Stars", "stars_120", "Star Collector",          "Collect all 120 stars",        "stars" },
    -- Caps
    { "unlockWingCap",   "caps_wing_cap",   "Take Flight",    "Unlock the Wing Cap",   "caps" },
    { "unlockMetalCap",  "caps_metal_cap",  "Solid Power",    "Unlock the Metal Cap",  "caps" },
    { "unlockVanishCap", "caps_vanish_cap", "Now You See Me", "Unlock the Vanish Cap", "caps" },
    -- Ranks
    { "get6MainStars",    "ranks_f",     "Six-Star Challenge",    "Collect all 6 main stars in a single course",      "ranks" },
    { "get100CoinStar",   "ranks_e",     "Coin Hoarder",          "Collect a 100-coin star",                          "ranks" },
    { "getAllCoins",      "ranks_d",     "Coin Master",           "Collect every coin in a course",                   "ranks" },
    { "getBasementStars", "ranks_c",     "Basement Explorer",     "Collect all main stars from the basement courses", "ranks" },
    { "getFloor1Stars",   "ranks_b",     "First Floor Champion",  "Collect all main stars from the first floor",      "ranks" },
    { "getFloor2Stars",   "ranks_a",     "Second Floor Champion", "Collect all main stars from the second floor",     "ranks" },
    { "getFloor3Stars",   "ranks_s",     "Third Floor Champion",  "Collect all main stars from the third floor",      "ranks" },
    { "getCastleStars",   "ranks_splus", "Castle Secrets",        "Find all 15 castle secret stars",                  "ranks" },
    -- Bosses
    { "beatMrI",          "bosses_mr_i",       "Eye To Eye",       "Defeat Mr. I",                                            "bosses" },
    { "beatWiggler",      "bosses_wiggler",    "Bug Squashed",     "Defeat Wiggler",                                          "bosses" },
    { "beatKingBobOmb",   "bosses_big_bob",    "Bombs Away",       "Defeat King Bob-omb",                                     "bosses" },
    { "beatBigBullies",   "bosses_big_bully",  "Bully Buster",     "Defeat both Big Bullies in LLL",                          "bosses" },
    { "beatEyerok",       "bosses_eyerok",     "Hands Down",       "Defeat Eyerok",                                           "bosses" },
    { "beatKingWhomp",    "bosses_king_whomp", "Whomp Down",       "Defeat King Whomp",                                       "bosses" },
    { "beatAllBoos",      "bosses_big_boo",    "Ghost Hunter",     "Defeat every Big Boo in BBH",                             "bosses" },
    { "beatFirstBowser",  "bowser_1",          "First Encounter",  "Defeat Bowser in the first battle",                       "bosses" },
    { "beatSecondBowser", "bowser_2",          "Back For More",    "Defeat Bowser in the second battle",                      "bosses" },
    { "beatFinalBowser",  "bowser_3",          "Final Showdown",   "Defeat Bowser in the final battle",                       "bosses" },
    { "beatGame120Stars", "bowser_3_with_120_stars", "True Completion", "Defeat the final Bowser after collecting all 120 stars", "bosses" },
    -- Deaths
    { "deathByFalling",  "deaths_falling",    "Watch Your Step", "Lose a life by falling",               "deaths" },
    { "deathBySand",     "deaths_quicksand",  "Sandy Situation", "Lose a life in quicksand",             "deaths" },
    { "deathByCrushing", "deaths_crushed",    "Squashed!",       "Get crushed and lose a life",          "deaths" },
    { "deathByBowser",   "deaths_bowser",     "Bowser Wins",     "Lose a life during a Bowser battle",   "deaths" },
    { "deathByBoss",     "deaths_boss",       "Boss Trouble",    "Lose a life to a boss",                "deaths" },
    { "deathByEnemy",    "deaths_standard",   "Wrong Move",      "Lose a life to a regular enemy",       "deaths" },
    { "deathByDrowning", "deaths_drowning",   "Out Of Breath",   "Lose a life by drowning",              "deaths" },
    { "deathByFire",     "deaths_fire",       "Too Hot!",        "Lose a life from fire or lava",        "deaths", nil, nil, "extras_carpet_burn" },
    -- Extras
    { "slide100Times",     "extras_carpet_burn", "Slide Expert",    "Perform 100 slides",                                           "extras", "slides", 100 },
    { "jump1000Times",     "extras_jumper",      "Jump Machine",    "Perform 1,000 jumps",                                          "extras", "jumps",  1000 },
    { "talk25Times",       "extras_talker",      "Chatty Plumber",  "Talk to NPCs 25 times",                                        "extras", "talks",  25 },
    { "beatEveryRace",     "extras_runner",      "Race Champion",   "Win every tracked race",                                       "extras" },
    { "talkWithYoshi",     "extras_yoshi",       "Hello, Yoshi!",   "Talk with Yoshi",                                              "extras" },
    { "releaseChainChomp", "extras_chain_chomp", "Free At Last",    "Release the Chain Chomp",                                      "extras" },
    { "swimmer",           "extras_swimmer",     "Metal-Free Dive", "Get the Metal-Head Mario star without using the Metal Cap",    "extras" },
    { "cheater",           "cheater",            "Caught Cheating", "Activate a cheat",                                             "extras" },
    { "watchEndCredits",   "extras_cake",        "Roll Credits",    "Reach the game's ending",                                      "extras" },
}

local VALID_CATEGORIES = {
    stars = true, caps = true, ranks = true, bosses = true,
    deaths = true, extras = true, custom = true,
}

local CATEGORY_ORDER = { "all", "stars", "caps", "ranks", "bosses", "deaths", "extras", "custom" }

local CATEGORY_BADGE = {
    stars  = { r = 245, g = 200, b = 55,  sym = "*" },
    caps   = { r = 80,  g = 175, b = 250, sym = "^" },
    ranks  = { r = 230, g = 140, b = 60,  sym = "#" },
    bosses = { r = 225, g = 75,  b = 75,  sym = "!" },
    deaths = { r = 175, g = 110, b = 225, sym = "X" },
    extras = { r = 95,  g = 210, b = 140, sym = "+" },
    custom = { r = 100, g = 215, b = 220, sym = "M" },
}

local ACH = {}
for _, a in ipairs(LIST) do
    ACH[a[1]] = {
        id            = a[1],
        icon          = a[2],
        title         = a[3],
        desc          = a[4],
        category      = a[5] or "extras",
        counter       = a[6],
        goal          = a[7],
        fallback_icon = a[8],
    }
end
ACH["__preview"] = {
    id = "__preview", icon = "stars_1", title = "Achievement preview",
    desc = "Popup position test", category = "stars",
}

-- Cached texture resolution to avoid calling get_texture_info() every frame
local tex_cache = {}
local function lookup_tex_by_name(name)
    if type(name) ~= "string" or name == "" then return nil end
    local cached = tex_cache[name]
    if cached ~= nil then
        return cached ~= false and cached or nil
    end
    local tex = get_texture_info(name)
    tex_cache[name] = tex or false
    return tex
end

local function resolve_texture(ach)
    if not ach then return nil end
    local icon = ach.icon
    if type(icon) == "userdata" or type(icon) == "table" then
        return icon
    elseif type(icon) == "string" then
        local tex = lookup_tex_by_name(icon)
        if tex then return tex end
    end
    if ach.fallback_icon then
        local fb = lookup_tex_by_name(ach.fallback_icon)
        if fb then return fb end
    end
    return lookup_tex_by_name("stars_1")
end

-- Game data -------------------------------------------------
local STAR_GOALS = { 1, 8, 30, 31, 50, 70, 120 }
local BOSS_STARS = {
    { LEVEL_BOB, 1, "beatKingBobOmb" },
    { LEVEL_WF,  1, "beatKingWhomp" },
    { LEVEL_BBH, 6, "beatMrI" },
    { LEVEL_SSL, 4, "beatEyerok" },
    { LEVEL_THI, 6, "beatWiggler" },
}
local BOSS_BHVS = {
    id_bhvKingBobomb, id_bhvWhompKingBoss, id_bhvBigBully, id_bhvBigBullyWithMinions,
    id_bhvBigChillBully, id_bhvGhostHuntBigBoo, id_bhvBalconyBigBoo, id_bhvMerryGoRoundBigBoo,
    id_bhvMrI, id_bhvMrIParticle, id_bhvWigglerHead, id_bhvEyerokBoss, id_bhvEyerokHand,
}

local function has_bhv(obj, id)
    if obj == nil or id == nil then return false end
    local r = obj_has_behavior_id(obj, id)
    return r == true or (type(r) == "number" and r ~= 0)
end

local function is_boss(obj)
    for _, id in ipairs(BOSS_BHVS) do
        if has_bhv(obj, id) then return true end
    end
    return false
end

local LEVEL_COINS = {
    [LEVEL_BOB] = 146, [LEVEL_WF] = 141, [LEVEL_JRB] = 104, [LEVEL_CCM] = 154,
    [LEVEL_BBH] = 151, [LEVEL_HMC] = 134, [LEVEL_LLL] = 133, [LEVEL_SSL] = 136,
    [LEVEL_DDD] = 106, [LEVEL_SL] = 125, [LEVEL_WDW] = 147, [LEVEL_TTM] = 135,
    [LEVEL_THI] = 182, [LEVEL_TTC] = 128, [LEVEL_RR] = 146,
}
local RACE_STARS = {
    { COURSE_BOB, 2 },
    { COURSE_THI, 3 },
    { COURSE_CCM, 3 },
}
local FLOORS = {
    { id = "getBasementStars", courses = { COURSE_HMC, COURSE_LLL, COURSE_SSL, COURSE_DDD } },
    { id = "getFloor1Stars",   courses = { COURSE_BOB, COURSE_WF, COURSE_JRB, COURSE_CCM, COURSE_BBH } },
    { id = "getFloor2Stars",   courses = { COURSE_SL, COURSE_WDW, COURSE_TTM, COURSE_THI } },
    { id = "getFloor3Stars",   courses = { COURSE_TTC, COURSE_RR } },
}
local CASTLE_SECRET_SINGLE_COURSES = {
    COURSE_BITDW, COURSE_BITFS, COURSE_BITS,
    COURSE_COTMC, COURSE_TOTWC, COURSE_VCUTM,
    COURSE_WMOTR, COURSE_SA,
}

local JUMP_ACTIONS = {
    [ACT_JUMP] = true,
    [ACT_DOUBLE_JUMP] = true,
    [ACT_TRIPLE_JUMP] = true,
    [ACT_LONG_JUMP] = true,
    [ACT_BACKFLIP] = true,
    [ACT_SIDE_FLIP] = true,
    [ACT_WALL_KICK_AIR] = true,
    [ACT_STEEP_JUMP] = true,
    [ACT_RIDING_SHELL_JUMP] = true,
}

local SLIDE_ACTIONS = {
    [ACT_BUTT_SLIDE] = true,
    [ACT_DIVE_SLIDE] = true,
    [ACT_CROUCH_SLIDE] = true,
    [ACT_STOMACH_SLIDE] = true,
}

------------------------------------------------------------
-- 2) SETTINGS
------------------------------------------------------------
local function load_num(k, d)
    local v = tonumber(mod_storage_load(k))
    if v == nil then return d end
    return v
end

local function load_bool(k, d)
    local v = mod_storage_load(k)
    if v == nil then return d end
    return v == "1"
end

local function save_val(k, v)
    if type(v) == "boolean" then v = v and "1" or "0" end
    mod_storage_save(k, tostring(v))
end

local SOUNDS = {
    [1] = SOUND_GENERAL_COIN,
    [2] = SOUND_GENERAL_RED_COIN,
    [3] = SOUND_GENERAL_COLLECT_1UP,
    [4] = SOUND_MENU_STAR_SOUND,
    [5] = SOUND_MENU_COLLECT_SECRET,
    [6] = SOUND_GENERAL_STAR_APPEARS,
}
local SOUND_MAX = 6

local function play_unlock_sound(id)
    local snd = SOUNDS[id]
    if snd then play_sound(snd, gGlobalSoundSource) end
end

local cfg = {
    enabled     = load_bool("cfg_enabled", true),
    sound       = load_num("cfg_sound_id", load_bool("cfg_sound", true) and 1 or 0),
    hide        = load_bool("cfg_hide", false),
    hpos        = load_num("cfg_hpos", 1),
    vpos        = load_num("cfg_vpos", 2),
    scale       = load_num("cfg_scale", 100),
    seconds     = load_num("cfg_seconds", 5),
    block       = load_bool("cfg_block", true),
    pause_bind  = load_num("cfg_pause_bind", 1),
    lang        = load_num("cfg_lang", 0), -- 0 = Auto-detect game language
    announce    = load_bool("cfg_announce", true),
    silent_sync = load_bool("cfg_silent_sync", true),
}

local cached_auto_lang = detect_game_language()

-- Localization helper functions ---------------------------
local function get_current_lang_code()
    if cfg.lang == 0 then
        return cached_auto_lang or "en"
    end
    return LANG_CODES[cfg.lang] or "en"
end

local function get_ui_text(key)
    local code = get_current_lang_code()
    if SM64_ACH_LANG[code] and SM64_ACH_LANG[code].ui and SM64_ACH_LANG[code].ui[key] then
        return SM64_ACH_LANG[code].ui[key]
    end
    if SM64_ACH_LANG["en"] and SM64_ACH_LANG["en"].ui and SM64_ACH_LANG["en"].ui[key] then
        return SM64_ACH_LANG["en"].ui[key]
    end
    return key
end

local function get_lang_display_name()
    local code = get_current_lang_code()
    local name = (SM64_ACH_LANG[code] and SM64_ACH_LANG[code].name) or code
    if cfg.lang == 0 then
        return string.format(get_ui_text("lang_auto"), name)
    end
    return name
end

local function get_ach_text(ach)
    if not ach then return "", "" end
    local code = get_current_lang_code()
    if ach.translations and ach.translations[code] then
        local t = ach.translations[code]
        return t.title or ach.title, t.desc or ach.desc
    end
    if SM64_ACH_LANG[code] and SM64_ACH_LANG[code].achievements and SM64_ACH_LANG[code].achievements[ach.id] then
        local t = SM64_ACH_LANG[code].achievements[ach.id]
        return t.title or ach.title, t.desc or ach.desc
    end
    if SM64_ACH_LANG["en"] and SM64_ACH_LANG["en"].achievements and SM64_ACH_LANG["en"].achievements[ach.id] then
        local t = SM64_ACH_LANG["en"].achievements[ach.id]
        return t.title or ach.title, t.desc or ach.desc
    end
    return ach.title, ach.desc
end

------------------------------------------------------------
-- 3) ACHIEVEMENT SAVE DATA & COUNTERS (RAM-cached)
------------------------------------------------------------
local cache = {}
local counter_cache = {}
local cheats_cache = {}
local synced_saves = {}
local queue = {}
local current = nil
local tracked_counters = { slides = true, jumps = true, talks = true }
local has_custom_achievements = false

local function key(id)
    return "s" .. get_current_save_file_num() .. "_" .. id
end

local function is_unlocked(id)
    local k = key(id)
    if cache[k] == nil then
        cache[k] = (mod_storage_load(k) == "1")
    end
    return cache[k]
end

local function is_cheats_used()
    local k = key("cheats_used")
    if cheats_cache[k] == nil then
        cheats_cache[k] = (mod_storage_load(k) == "1")
    end
    return cheats_cache[k]
end

local function mark_cheats_used()
    local k = key("cheats_used")
    if not cheats_cache[k] then
        cheats_cache[k] = true
        mod_storage_save(k, "1")
    end
end

local function blocked(id)
    return is_cheats_used() and cfg.block and id ~= "cheater"
end

local function get_counter(name)
    local k = key("count_" .. name)
    if counter_cache[k] == nil then
        counter_cache[k] = tonumber(mod_storage_load(k)) or 0
    end
    return counter_cache[k]
end

local function flush_counter(name)
    local k = key("count_" .. name)
    if counter_cache[k] ~= nil then
        mod_storage_save(k, tostring(counter_cache[k]))
    end
end

local function announce_unlock_mp(id)
    if not cfg.announce or id == "__preview" then return end
    local ach = ACH[id]
    if not ach then return end
    local np = gNetworkPlayers[0]
    local pname = (np and np.name and np.name ~= "") and np.name or "Player"
    local title_str = get_ach_text(ach)
    if type(network_send) == "function" then
        network_send(true, {
            type   = "sm64_ach_unlock",
            player = pname,
            id     = id,
            title  = title_str,
        })
    end
end

local function unlock(id, silent)
    if not ACH[id] or is_unlocked(id) or blocked(id) then return end
    local k = key(id)
    cache[k] = true
    mod_storage_save(k, "1")
    if not silent then
        if cfg.enabled then table.insert(queue, id) end
        announce_unlock_mp(id)
    end
end

local function set_progress_internal(name, val, goal, id, batch_stride)
    tracked_counters[name] = true
    if not ACH[id] or is_unlocked(id) or blocked(id) then return end
    local k = key("count_" .. name)
    val = math.max(0, math.floor(val))
    counter_cache[k] = val
    local reached = (goal ~= nil and val >= goal)
    if reached or not batch_stride or (val % batch_stride == 0) then
        mod_storage_save(k, tostring(val))
    end
    if reached then
        unlock(id, false)
    end
end

local function bump(name, goal, id, batch_stride)
    tracked_counters[name] = true
    if not ACH[id] or is_unlocked(id) or blocked(id) then return end
    local n = get_counter(name) + 1
    set_progress_internal(name, n, goal, id, batch_stride)
end

local function reset_current_save()
    for _, a in ipairs(LIST) do
        local k = key(a[1])
        cache[k] = false
        mod_storage_save(k, "0")
    end
    for cname, _ in pairs(tracked_counters) do
        local ck = key("count_" .. cname)
        counter_cache[ck] = 0
        mod_storage_save(ck, "0")
    end
    local cheat_k = key("cheats_used")
    cheats_cache[cheat_k] = false
    mod_storage_save(cheat_k, "0")
    synced_saves[get_current_save_file_num()] = nil
    queue = {}
    current = nil
end

local function count_unlocked()
    local n = 0
    for _, a in ipairs(LIST) do
        if is_unlocked(a[1]) then n = n + 1 end
    end
    return n
end

------------------------------------------------------------
-- 3.5) PUBLIC API FOR EXTERNAL MODS (_G.AchievementsAPI v1.2.0)
------------------------------------------------------------
_G.AchievementsAPI = {
    VERSION = "1.2.0",
    TRIGGER = {
        CUSTOM      = "custom",      -- Unlocked manually via AchievementsAPI.unlock(id)
        ACTION      = "action",      -- Unlocks when Mario performs an ACT_* (supports goal count)
        LEVEL_ENTER = "level_enter", -- Unlocks when entering a specific LEVEL_*
        STAR_COUNT  = "star_count",  -- Unlocks when reaching X stars
        COIN_COUNT  = "coin_count",  -- Unlocks when reaching X coins in a course
        INTERACT    = "interact",    -- Unlocks when interacting with a specific behavior ID (id_bhv*)
    }
}

local api_triggers = {}
local api_interact_dedup = {}

--- Register a new achievement from an external mod
-- @param data table: { id, title, desc, icon, trigger, value, goal, category, hidden, translations }
function _G.AchievementsAPI.register(data)
    if type(data) ~= "table" or not data.id or type(data.id) ~= "string" then
        return false
    end
    if ACH[data.id] then
        return false -- Prevent duplicate IDs
    end

    local icon_ref = data.icon or data.id
    local title_str = data.title or "Custom Achievement"
    local desc_str = data.desc or ""
    local cat = (type(data.category) == "string" and VALID_CATEGORIES[data.category]) and data.category or "custom"
    local trig = data.trigger or _G.AchievementsAPI.TRIGGER.CUSTOM
    local goal = (type(data.goal) == "number" and data.goal > 1) and math.floor(data.goal) or 1
    local counter_name = "api_" .. data.id

    if cat == "custom" then
        has_custom_achievements = true
    end

    table.insert(LIST, { data.id, icon_ref, title_str, desc_str, cat })
    ACH[data.id] = {
        id           = data.id,
        icon         = icon_ref,
        title        = title_str,
        desc         = desc_str,
        category     = cat,
        hidden       = data.hidden == true,
        counter      = goal > 1 and counter_name or nil,
        goal         = goal > 1 and goal or nil,
        translations = data.translations, -- Optional table: { es = { title = "...", desc = "..." }, ... }
    }

    tracked_counters[counter_name] = true

    if trig ~= _G.AchievementsAPI.TRIGGER.CUSTOM then
        table.insert(api_triggers, {
            id      = data.id,
            trigger = trig,
            value   = data.value,
            goal    = goal,
        })
    end

    return true
end

--- Manually unlock an achievement
function _G.AchievementsAPI.unlock(id)
    unlock(id, false)
end

--- Add +1 progress to a counter-based achievement
function _G.AchievementsAPI.add_progress(id, goal)
    if type(id) ~= "string" then return end
    local ach = ACH[id]
    local g = (type(goal) == "number" and goal > 0) and goal or (ach and ach.goal) or 1
    if ach and g > 1 then
        ach.counter = "api_" .. id
        ach.goal = g
    end
    bump("api_" .. id, g, id)
end

--- Get current numeric progress for an achievement counter
function _G.AchievementsAPI.get_progress(id)
    if type(id) ~= "string" then return 0 end
    local ach = ACH[id]
    if ach and ach.counter then
        return get_counter(ach.counter)
    end
    return get_counter("api_" .. id)
end

--- Set numeric progress directly for a counter-based achievement
function _G.AchievementsAPI.set_progress(id, value, goal)
    if type(id) ~= "string" or type(value) ~= "number" then return end
    local ach = ACH[id]
    local g = (type(goal) == "number" and goal > 0) and goal or (ach and ach.goal) or 1
    if ach and g > 1 then
        ach.counter = "api_" .. id
        ach.goal = g
    end
    set_progress_internal("api_" .. id, value, g, id)
end

--- Check if an achievement is already unlocked
function _G.AchievementsAPI.is_unlocked(id)
    return is_unlocked(id)
end

--- Get current active language code ("en", "es", "ca", "gl", "eu", "pt", "fr", "de")
function _G.AchievementsAPI.get_language()
    return get_current_lang_code()
end

--- Get unlocked and total achievement counts
function _G.AchievementsAPI.get_count()
    return count_unlocked(), #LIST
end

------------------------------------------------------------
-- 4) CONDITIONS
------------------------------------------------------------
local prev_action = 0
local prev_health = 0x880
local tick = 0
local last_boss_contact = -1000
local last_boss_damage = -1000
local last_fire_tick = -1000
local last_fall_damage = -1000
local used_metal_cap_in_hmc = false
local reset_confirm_until = -1

local function reset_level_tracking()
    flush_counter("jumps")
    used_metal_cap_in_hmc = false
    last_boss_contact = -1000
    last_boss_damage = -1000
    last_fire_tick = -1000
    last_fall_damage = -1000
    prev_health = gMarioStates[0] and gMarioStates[0].health or 0x880
    api_interact_dedup = {}
end

local function on_death(m)
    if m == nil or m.playerIndex ~= 0 then return true end
    local lvl = gNetworkPlayers[0].currLevelNum
    local a = m.action
    local f = m.floor
    local in_void = (f ~= nil and f.type == SURFACE_DEATH_PLANE and m.pos.y < m.floorHeight + 2100)

    if lvl == LEVEL_BOWSER_1 or lvl == LEVEL_BOWSER_2 or lvl == LEVEL_BOWSER_3 then
        unlock("deathByBowser", false)
    elseif in_void or (tick - last_fall_damage <= 30) then
        unlock("deathByFalling", false)
    elseif a == ACT_QUICKSAND_DEATH then
        unlock("deathBySand", false)
    elseif a == ACT_DROWNING or a == ACT_WATER_DEATH then
        unlock("deathByDrowning", false)
    elseif a == ACT_SQUISHED or m.squishTimer > 0 then
        unlock("deathByCrushing", false)
    elseif a == ACT_BURNING_JUMP or a == ACT_BURNING_FALL or a == ACT_BURNING_GROUND
        or a == ACT_LAVA_BOOST or (tick - last_fire_tick <= 45) then
        unlock("deathByFire", false)
    elseif tick - last_boss_damage <= 90 then
        unlock("deathByBoss", false)
    elseif a == ACT_STANDING_DEATH or a == ACT_DEATH_ON_BACK
        or a == ACT_DEATH_ON_STOMACH or a == ACT_ELECTROCUTION then
        unlock("deathByEnemy", false)
    end
    return true
end

local function check_save_progress(m)
    local save_num = get_current_save_file_num()
    local file = save_num - 1
    local silent = false
    if not synced_saves[save_num] then
        synced_saves[save_num] = true
        if cfg.silent_sync then
            silent = true
        end
    end

    for course = COURSE_BOB, COURSE_RR do
        local flags = save_file_get_star_flags(file, course - 1)
        if (flags & 0x3F) == 0x3F then unlock("get6MainStars", silent) end
        if (flags & 0x40) ~= 0 then unlock("get100CoinStar", silent) end
    end

    -- Multi-boss course checks:
    -- BBH: Star 1 (Ghost Hunt), Star 2 (Merry-Go-Round), Star 5 (Big Boo's Balcony) => bits 0,1,4 (0x13)
    if (save_file_get_star_flags(file, COURSE_BBH - 1) & 0x13) == 0x13 then
        unlock("beatAllBoos", silent)
    end
    -- LLL: Star 1 (Boil the Big Bully) & Star 2 (Bully the Bullies) => bits 0,1 (0x03)
    if (save_file_get_star_flags(file, COURSE_LLL - 1) & 0x03) == 0x03 then
        unlock("beatBigBullies", silent)
    end

    for _, floor in ipairs(FLOORS) do
        local all = true
        for _, course in ipairs(floor.courses) do
            if (save_file_get_star_flags(file, course - 1) & 0x3F) ~= 0x3F then
                all = false
                break
            end
        end
        if all then unlock(floor.id, silent) end
    end

    local all_races = true
    for _, r in ipairs(RACE_STARS) do
        if (save_file_get_star_flags(file, r[1] - 1) & (1 << (r[2] - 1))) == 0 then
            all_races = false
            break
        end
    end
    if all_races then unlock("beatEveryRace", silent) end

    -- All 15 Castle Secret Stars:
    -- 5 Toad/MIPS (-1: 0x1F) + 2 PSS (0x03) + 8 single secret stages (0x01 each)
    local all_castle = ((save_file_get_star_flags(file, -1) & 0x1F) == 0x1F)
        and ((save_file_get_star_flags(file, COURSE_PSS - 1) & 0x03) == 0x03)
    if all_castle then
        for _, c in ipairs(CASTLE_SECRET_SINGLE_COURSES) do
            if (save_file_get_star_flags(file, c - 1) & 0x01) == 0 then
                all_castle = false
                break
            end
        end
    end
    if all_castle then unlock("getCastleStars", silent) end

    local flags = save_file_get_flags()
    if (flags & SAVE_FLAG_HAVE_WING_CAP)   ~= 0 then unlock("unlockWingCap", silent) end
    if (flags & SAVE_FLAG_HAVE_METAL_CAP)  ~= 0 then unlock("unlockMetalCap", silent) end
    if (flags & SAVE_FLAG_HAVE_VANISH_CAP) ~= 0 then unlock("unlockVanishCap", silent) end

    for _, n in ipairs(STAR_GOALS) do
        if m.numStars >= n then unlock("get" .. n .. "Stars", silent) end
    end
end

local function check_chain_chomp()
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_BOB then return end
    local o = obj_get_first_with_behavior_id(id_bhvChainChomp)
    if o == nil then return end
    local st = o.oChainChompReleaseStatus
    if st ~= nil and st ~= CHAIN_CHOMP_NOT_RELEASED then unlock("releaseChainChomp", false) end
end

local CHEAT_CODES = {
    "moonJump", "godMode", "infiniteLives", "superSpeed",
    "responsiveControls", "rapidFire", "bljAnywhere", "alwaysTripleJump",
}
local function check_cheats()
    local t = gPlayerSyncTable[0]
    if not t then return end
    for _, code in ipairs(CHEAT_CODES) do
        if t[code] == true then
            mark_cheats_used()
            unlock("cheater", false)
            return
        end
    end
end

local function check_api_triggers_update(m, action_changed)
    local lvl = gNetworkPlayers[0].currLevelNum
    for _, t in ipairs(api_triggers) do
        if not is_unlocked(t.id) then
            if t.trigger == _G.AchievementsAPI.TRIGGER.ACTION and action_changed then
                if m.action == t.value then
                    if t.goal > 1 then
                        bump("api_" .. t.id, t.goal, t.id)
                    else
                        unlock(t.id, false)
                    end
                end
            elseif t.trigger == _G.AchievementsAPI.TRIGGER.LEVEL_ENTER then
                if lvl == t.value then unlock(t.id, false) end
            elseif t.trigger == _G.AchievementsAPI.TRIGGER.STAR_COUNT then
                if m.numStars >= (t.value or 1) then unlock(t.id, false) end
            elseif t.trigger == _G.AchievementsAPI.TRIGGER.COIN_COUNT then
                if m.numCoins >= (t.value or 1) then unlock(t.id, false) end
            end
        end
    end
end

local function on_mario_update(m)
    if m.playerIndex ~= 0 then return end
    tick = tick + 1
    check_cheats()

    local lvl = gNetworkPlayers[0].currLevelNum
    local a = m.action
    if lvl == LEVEL_HMC and (m.flags & MARIO_METAL_CAP) ~= 0 then
        used_metal_cap_in_hmc = true
    end

    -- Track recent damage sources accurately for HOOK_ON_DEATH
    if a == ACT_BURNING_JUMP or a == ACT_BURNING_FALL or a == ACT_BURNING_GROUND or a == ACT_LAVA_BOOST then
        last_fire_tick = tick
    end
    if m.health < prev_health or m.hurtCounter > 0 then
        if tick - last_boss_contact <= 15 then
            last_boss_damage = tick
        end
        if a == ACT_HARD_BACKWARD_GROUND_KB or a == ACT_HARD_FORWARD_GROUND_KB
            or prev_action == ACT_FREEFALL or prev_action == ACT_FREEFALL_LAND
            or prev_action == ACT_DOUBLE_JUMP_LAND or prev_action == ACT_TRIPLE_JUMP_LAND then
            if tick - last_boss_contact > 15 and tick - last_fire_tick > 15 then
                last_fall_damage = tick
            end
        end
    end
    prev_health = m.health

    local action_changed = (a ~= prev_action)
    if action_changed then
        if SLIDE_ACTIONS[a] then
            bump("slides", 100, "slide100Times")
        elseif JUMP_ACTIONS[a] then
            bump("jumps", 1000, "jump1000Times", 5)
        elseif a == ACT_READING_NPC_DIALOG then
            bump("talks", 25, "talk25Times")
        end
        prev_action = a
    end

    check_api_triggers_update(m, action_changed)

    local need = LEVEL_COINS[lvl]
    if need and m.numCoins >= need then unlock("getAllCoins", false) end
    if lvl == LEVEL_ENDING then unlock("watchEndCredits", false) end

    if tick % 15 == 0 then
        check_save_progress(m)
        check_chain_chomp()
    end
end

local function on_interact(m, obj, itype)
    if m.playerIndex ~= 0 then return end
    if is_boss(obj) then
        last_boss_contact = tick
        if (itype & (INTERACT_DAMAGE | INTERACT_SHOCK | INTERACT_FLAME)) ~= 0 then
            last_boss_damage = tick
        end
    end
    if has_bhv(obj, id_bhvYoshi) then unlock("talkWithYoshi", false) end

    -- Check API interact triggers with per-object cooldown deduplication
    for _, t in ipairs(api_triggers) do
        if not is_unlocked(t.id) and t.trigger == _G.AchievementsAPI.TRIGGER.INTERACT then
            if has_bhv(obj, t.value) then
                local prev = api_interact_dedup[t.id]
                local same_recent = prev and (prev.obj == obj) and (tick - prev.tick < 20)
                if not same_recent then
                    api_interact_dedup[t.id] = { obj = obj, tick = tick }
                    if t.goal > 1 then
                        bump("api_" .. t.id, t.goal, t.id)
                    else
                        unlock(t.id, false)
                    end
                end
            end
        end
    end

    if (itype & INTERACT_STAR_OR_KEY) == 0 then return end
    local lvl = gNetworkPlayers[0].currLevelNum
    if lvl == LEVEL_BOWSER_1 then
        unlock("beatFirstBowser", false)
    elseif lvl == LEVEL_BOWSER_2 then
        unlock("beatSecondBowser", false)
    elseif lvl == LEVEL_BOWSER_3 then
        unlock("beatFinalBowser", false)
        if m.numStars >= 120 then unlock("beatGame120Stars", false) end
    else
        local act = ((obj.oBehParams >> 24) & 0xFF) + 1
        if lvl == LEVEL_HMC and act == 3 and not used_metal_cap_in_hmc and (m.flags & MARIO_METAL_CAP) == 0 then
            unlock("swimmer", false)
        end
        for _, b in ipairs(BOSS_STARS) do
            if b[1] == lvl and b[2] == act then unlock(b[3], false) end
        end
    end
end

local function on_packet_receive(data)
    if type(data) ~= "table" or data.type ~= "sm64_ach_unlock" then return end
    if not cfg.announce then return end
    local pname = type(data.player) == "string" and data.player or "Player"
    local ach = type(data.id) == "string" and ACH[data.id] or nil
    local title_str = ach and get_ach_text(ach) or (type(data.title) == "string" and data.title or tostring(data.id or ""))
    djui_chat_message_create(string.format(get_ui_text("chat_unlocked"), pname, title_str))
end

------------------------------------------------------------
-- 5) ACHIEVEMENTS MENU: state & input
------------------------------------------------------------
local gallery = { open = false, page = 1, pages = 1, only_unlocked = false, cat_idx = 1 }
local PAUSE_BINDS = {
    [1] = { mask = X_BUTTON, name = "X" },
    [2] = { mask = Y_BUTTON, name = "Y" },
    [3] = { mask = L_TRIG,   name = "L" },
}

local function get_active_categories()
    local cats = {}
    for _, c in ipairs(CATEGORY_ORDER) do
        if c ~= "custom" or has_custom_achievements then
            cats[#cats + 1] = c
        end
    end
    return cats
end

local function get_current_category()
    local cats = get_active_categories()
    if gallery.cat_idx > #cats then gallery.cat_idx = 1 end
    return cats[gallery.cat_idx] or "all"
end

local function cycle_category(dir)
    local cats = get_active_categories()
    gallery.cat_idx = ((gallery.cat_idx - 1 + (dir or 1)) % #cats) + 1
    gallery.page = 1
    play_sound(SOUND_MENU_CLICK_CHANGE_VIEW, gGlobalSoundSource)
end

local function menu_is_allowed(m)
    if m == nil then m = gMarioStates[0] end
    if m.action == ACT_FIRST_PERSON or (m.prevAction == ACT_FIRST_PERSON and is_game_paused()) then
        return false
    elseif m.prevAction == ACT_FIRST_PERSON and not is_game_paused() then
        m.prevAction = ACT_WALKING
    end
    if (m.action & ACT_GROUP_CUTSCENE) ~= 0 then return false end
    if m.action == ACT_INTRO_CUTSCENE then return false end
    if m.action == ACT_EXIT_LAND_SAVE_DIALOG then return false end
    if gNetworkPlayers[0].currActNum == 99 then return false end
    if obj_get_first_with_behavior_id(id_bhvActSelector) ~= nil then return false end
    return true
end

local function nullify_inputs(m)
    local c = m.controller
    c.buttonDown = 0
    c.buttonPressed = 0
    c.extStickX = 0
    c.extStickY = 0
    c.rawStickX = 0
    c.rawStickY = 0
    c.stickMag = 0
    c.stickX = 0
    c.stickY = 0
end

local input_cooldowns = {}
local FUNC_PAGE, FUNC_FILTER, FUNC_CAT, FUNC_CLOSE = 1, 2, 3, 4

local function run_with_cooldown(idx, condition, func, cooldown)
    if input_cooldowns[idx] == nil then input_cooldowns[idx] = 0 end
    if not condition then return end
    if input_cooldowns[idx] == 0 then
        func()
        input_cooldowns[idx] = cooldown or 4
    end
end

local function open_gallery()
    if gallery.open then return true end
    if not menu_is_allowed() then
        djui_chat_message_create(get_ui_text("menu_unavailable"))
        return false
    end
    gallery.open = true
    gallery.page = 1
    input_cooldowns[FUNC_PAGE] = 10
    input_cooldowns[FUNC_FILTER] = 10
    input_cooldowns[FUNC_CAT] = 10
    input_cooldowns[FUNC_CLOSE] = 10
    play_sound(SOUND_MENU_MESSAGE_APPEAR, gGlobalSoundSource)
    return true
end

local function close_gallery()
    if not gallery.open then return end
    gallery.open = false
    play_sound(SOUND_MENU_MESSAGE_DISAPPEAR, gGlobalSoundSource)
end

local function change_page(dir)
    gallery.page = ((gallery.page - 1 + dir) % gallery.pages) + 1
    play_sound(SOUND_MENU_MESSAGE_NEXT_PAGE, gGlobalSoundSource)
end

local function toggle_filter()
    gallery.only_unlocked = not gallery.only_unlocked
    gallery.page = 1
    play_sound(SOUND_MENU_CLICK_CHANGE_VIEW, gGlobalSoundSource)
end

local function on_before_mario_update(m)
    if m.playerIndex ~= 0 then return end
    for idx, n in pairs(input_cooldowns) do
        if n > 0 then input_cooldowns[idx] = n - 1 end
    end
    local c = m.controller
    local bind = PAUSE_BINDS[cfg.pause_bind]
    if not gallery.open and bind ~= nil and is_game_paused()
        and m.action ~= ACT_EXIT_LAND_SAVE_DIALOG
        and (c.buttonPressed & bind.mask) ~= 0 then
        open_gallery()
    end
    if not gallery.open then return end
    if not menu_is_allowed(m) then
        gallery.open = false
        return
    end
    run_with_cooldown(FUNC_PAGE,
        (c.buttonPressed & (L_TRIG | L_JPAD)) ~= 0 or c.stickX < -45,
        function() change_page(-1) end, 8)
    run_with_cooldown(FUNC_PAGE,
        (c.buttonPressed & (R_TRIG | R_JPAD)) ~= 0 or c.stickX > 45,
        function() change_page(1) end, 8)
    run_with_cooldown(FUNC_FILTER,
        (c.buttonPressed & A_BUTTON) ~= 0,
        toggle_filter, 6)
    run_with_cooldown(FUNC_CAT,
        (c.buttonPressed & (X_BUTTON | Y_BUTTON)) ~= 0,
        function() cycle_category(1) end, 6)
    run_with_cooldown(FUNC_CLOSE,
        (c.buttonPressed & (B_BUTTON | START_BUTTON)) ~= 0,
        close_gallery, 6)
    nullify_inputs(m)
    if is_game_paused() then
        game_unpause()
    end
end

------------------------------------------------------------
-- 6) NOTIFICATION (popup) & ICON RENDERING
------------------------------------------------------------
local function render_icon_or_badge(ach, x, y, size, unlocked, alpha)
    local tex = resolve_texture(ach)
    if tex then
        if unlocked then
            djui_hud_set_color(255, 255, 255, alpha)
        else
            djui_hud_set_color(45, 45, 45, alpha)
        end
        djui_hud_render_texture(tex, x, y, size / tex.width, size / tex.height)
        return
    end
    -- Clean geometric fallback badge when user has not installed custom PNG icons
    local badge = CATEGORY_BADGE[ach.category or "extras"] or CATEGORY_BADGE.extras
    local bgA = math.floor((unlocked and 200 or 90) * (alpha / 255))
    if unlocked then
        djui_hud_set_color(badge.r, badge.g, badge.b, bgA)
    else
        djui_hud_set_color(55, 55, 62, bgA)
    end
    djui_hud_render_rect(x, y, size, size)
    djui_hud_set_color(15, 15, 20, math.floor(160 * (alpha / 255)))
    djui_hud_render_rect(x + 2, y + 2, size - 4, size - 4)
    if unlocked then
        djui_hud_set_color(badge.r, badge.g, badge.b, alpha)
    else
        djui_hud_set_color(120, 120, 128, alpha)
    end
    local sym = badge.sym
    local sc = size / 24
    local sw = djui_hud_measure_text(sym) * sc
    djui_hud_print_text(sym, x + (size - sw) / 2, y + (size - 16 * sc) / 2, sc)
end

local function on_update()
    if not current and #queue > 0 then
        local next_id = table.remove(queue, 1)
        if ACH[next_id] then
            current = { a = ACH[next_id], t = 0 }
            play_unlock_sound(cfg.sound)
        end
    end
    if current then
        current.t = current.t + 1
        if current.t >= cfg.seconds * 30 then current = nil end
    end
end

local function render_popup()
    if not current then return end
    local a, t = current.a, current.t
    local title_str, desc_str = get_ach_text(a)
    local total = cfg.seconds * 30
    local S = cfg.scale / 100
    local h = 32 * S
    local titleScale, descScale = 0.6 * S, 0.45 * S
    local pad = 6 * S
    local textW = math.max(djui_hud_measure_text(title_str) * titleScale,
                           djui_hud_measure_text(desc_str) * descScale)
    local w = h + pad * 2 + textW
    local sw, sh = djui_hud_get_screen_width(), djui_hud_get_screen_height()
    local margin = 8
    local slide = 1
    if t < 10 then slide = t / 10
    elseif t > total - 10 then slide = math.max(0, (total - t) / 10) end
    local x
    if cfg.hpos == 0 then x = margin
    elseif cfg.hpos == 1 then x = (sw - w) / 2
    else x = sw - w - margin end
    local y
    if cfg.vpos == 0 then y = margin - (1 - slide) * (h + margin)
    elseif cfg.vpos == 1 then y = (sh - h) / 2
    else y = sh - h - margin + (1 - slide) * (h + margin) end
    local alpha = math.floor(255 * slide)
    djui_hud_set_color(0, 0, 0, math.floor(175 * slide))
    djui_hud_render_rect(x, y, w, h)
    render_icon_or_badge(a, x, y, h, true, alpha)
    djui_hud_set_color(255, 225, 110, alpha)
    djui_hud_print_text(title_str, x + h + pad, y + 3 * S,  titleScale)
    djui_hud_set_color(240, 240, 240, alpha)
    djui_hud_print_text(desc_str,  x + h + pad, y + 17 * S, descScale)
end

local function render_pause_hint()
    local bind = PAUSE_BINDS[cfg.pause_bind]
    if bind == nil or not is_game_paused() or djui_hud_is_pause_menu_created() then return end
    if gMarioStates[0].action == ACT_EXIT_LAND_SAVE_DIALOG then return end
    djui_hud_set_resolution(RESOLUTION_DJUI)
    djui_hud_set_font(FONT_NORMAL)
    local text = menu_is_allowed() and string.format(get_ui_text("pause_open"), bind.name)
                                    or get_ui_text("pause_unavailable")
    local sw, sh = djui_hud_get_screen_width(), djui_hud_get_screen_height()
    djui_hud_set_color(255, 255, 255, 255)
    djui_hud_print_text(text, sw - djui_hud_measure_text(text) - 20, sh - 40, 1)
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_font(FONT_NORMAL)
end

------------------------------------------------------------
-- 7) ACHIEVEMENTS MENU rendering (UTF-8 safe truncation + progress bars + categories)
------------------------------------------------------------
local function utf8_chop_last(str)
    local len = #str
    if len <= 1 then return "" end
    local i = len
    -- Skip UTF-8 continuation bytes (10xxxxxx) to remove one full character
    while i > 1 and (string.byte(str, i) & 0xC0) == 0x80 do
        i = i - 1
    end
    return str:sub(1, i - 1)
end

local function fit(text, scale, maxW)
    if djui_hud_measure_text(text) * scale <= maxW then return text end
    while #text > 1 and djui_hud_measure_text(text .. "...") * scale > maxW do
        text = utf8_chop_last(text)
    end
    return text .. "..."
end

local function centered(text, scale, y, sw)
    djui_hud_print_text(text, (sw - djui_hud_measure_text(text) * scale) / 2, y, scale)
end

local MOUSE_LEFT = (type(MOUSE_BUTTON_LEFT) == "number") and MOUSE_BUTTON_LEFT or 1

local function gallery_layout(sw, sh)
    local barH, margin, gap = 16, 6, 6
    local barY = sh - barH - margin
    local closeW, closeH = 26, 14
    local prevW, nextW = 24, 24
    local midAvail = math.max(120, sw - (margin * 2 + prevW + nextW + gap * 3))
    local catW = math.floor(midAvail * 0.44)
    local filterW = math.floor(midAvail * 0.56)
    local totalMid = catW + gap + filterW
    local midX = (sw - totalMid) / 2
    return {
        close  = { x = sw - closeW - margin, y = margin, w = closeW, h = closeH, label = "X" },
        prev   = { x = margin, y = barY, w = prevW, h = barH, label = "<" },
        cat    = { x = midX, y = barY, w = catW, h = barH, label = nil },
        filter = { x = midX + catW + gap, y = barY, w = filterW, h = barH, label = nil },
        next   = { x = sw - nextW - margin, y = barY, w = nextW, h = barH, label = ">" },
    }
end

local function point_in(b, px, py)
    return px >= b.x and px <= b.x + b.w and py >= b.y and py <= b.y + b.h
end

local function label_in_box(text, scale, b)
    local clipped = fit(text, scale, b.w - 4)
    local w = djui_hud_measure_text(clipped) * scale
    djui_hud_print_text(clipped, b.x + (b.w - w) / 2, b.y + (b.h - 10 * scale) / 2, scale)
end

local function handle_gallery_mouse()
    local mp = djui_hud_get_mouse_buttons_pressed()
    if mp == nil or (mp & MOUSE_LEFT) == 0 then return end
    local sw, sh = djui_hud_get_screen_width(), djui_hud_get_screen_height()
    local L = gallery_layout(sw, sh)
    local mx, my = djui_hud_get_mouse_x(), djui_hud_get_mouse_y()
    if point_in(L.close, mx, my) then
        close_gallery()
    elseif point_in(L.prev, mx, my) then
        change_page(-1)
    elseif point_in(L.next, mx, my) then
        change_page(1)
    elseif point_in(L.cat, mx, my) then
        cycle_category(1)
    elseif point_in(L.filter, mx, my) then
        toggle_filter()
    end
end

local function render_gallery()
    local sw, sh = djui_hud_get_screen_width(), djui_hud_get_screen_height()
    djui_hud_set_color(0, 0, 0, 220)
    djui_hud_render_rect(0, 0, sw, sh)
    djui_hud_set_color(255, 255, 255, 255)
    centered(string.format(get_ui_text("header"), count_unlocked(), #LIST), 1, 8, sw)

    local active_cat = get_current_category()
    local items = {}
    for _, a in ipairs(LIST) do
        local ach = ACH[a[1]]
        local cat_ok = (active_cat == "all" or ach.category == active_cat)
        local unl_ok = (not gallery.only_unlocked or is_unlocked(ach.id))
        if cat_ok and unl_ok then
            items[#items + 1] = ach
        end
    end

    local margin, gap = 14, 8
    local top, bottom = 30, sh - 58
    local cellH = 38
    local cols = (sw >= 400) and 2 or 1
    local rows = math.max(1, math.floor((bottom - top) / cellH))
    local per = cols * rows
    local cellW = (sw - margin * 2 - (cols - 1) * gap) / cols
    gallery.pages = math.max(1, math.ceil(#items / per))
    if gallery.page > gallery.pages then gallery.page = gallery.pages end
    if gallery.page < 1 then gallery.page = 1 end

    for i = 1, per do
        local it = items[(gallery.page - 1) * per + i]
        if not it then break end
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local x = margin + col * (cellW + gap)
        local y = top + row * cellH
        local got = is_unlocked(it.id)
        local hide_details = (not got) and (cfg.hide or it.hidden)

        djui_hud_set_color(255, 255, 255, got and 35 or 12)
        djui_hud_render_rect(x, y, cellW, cellH - 4)

        render_icon_or_badge(it, x + 3, y + 3, 28, got, 255)

        local title, desc = get_ach_text(it)
        if hide_details then
            title = get_ui_text("locked_title")
            desc  = get_ui_text("locked_desc")
        end

        local tx, maxW = x + 35, cellW - 39
        local show_prog = (not hide_details) and it.counter ~= nil and it.goal ~= nil and it.goal > 1
        local prog_cur = show_prog and math.min(it.goal, got and it.goal or get_counter(it.counter)) or 0

        if got then djui_hud_set_color(255, 225, 110, 255) else djui_hud_set_color(145, 145, 145, 255) end
        if show_prog then
            local prog_txt = string.format("%d/%d", prog_cur, it.goal)
            local pw = djui_hud_measure_text(prog_txt) * 0.42
            djui_hud_print_text(fit(title, 0.52, maxW - pw - 4), tx, y + 2, 0.52)
            djui_hud_set_color(got and 130 or 160, got and 235 or 180, got and 140 or 200, 255)
            djui_hud_print_text(prog_txt, x + cellW - pw - 4, y + 3, 0.42)
        else
            djui_hud_print_text(fit(title, 0.54, maxW), tx, y + 3, 0.54)
        end

        if got then djui_hud_set_color(235, 235, 235, 255) else djui_hud_set_color(115, 115, 115, 255) end
        djui_hud_print_text(fit(desc, 0.39, maxW), tx, y + 16, 0.39)

        if show_prog then
            local barW = maxW
            local barY = y + cellH - 8
            djui_hud_set_color(255, 255, 255, 28)
            djui_hud_render_rect(tx, barY, barW, 2.5)
            local ratio = math.min(1, prog_cur / it.goal)
            if ratio > 0 then
                if got then djui_hud_set_color(110, 225, 120, 230) else djui_hud_set_color(245, 200, 70, 210) end
                djui_hud_render_rect(tx, barY, barW * ratio, 2.5)
            end
        end
    end

    djui_hud_set_color(200, 200, 200, 255)
    centered(string.format(get_ui_text("page"), gallery.page, gallery.pages), 0.5, sh - 52, sw)
    centered(get_ui_text("controls"), 0.38, sh - 41, sw)

    local L = gallery_layout(sw, sh)
    L.cat.label = get_ui_text("cat_" .. active_cat)
    L.filter.label = gallery.only_unlocked and get_ui_text("show_all") or get_ui_text("unlocked_only")
    local mx, my = djui_hud_get_mouse_x(), djui_hud_get_mouse_y()
    for _, b in pairs(L) do
        local hover = mx ~= nil and point_in(b, mx, my)
        djui_hud_set_color(255, 255, 255, hover and 70 or 35)
        djui_hud_render_rect(b.x, b.y, b.w, b.h)
        djui_hud_set_color(255, 255, 255, 255)
        label_in_box(b.label, 0.46, b)
    end
end

local function on_hud_render()
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_font(FONT_NORMAL)
    if gallery.open and not menu_is_allowed() then gallery.open = false end
    if gallery.open then
        handle_gallery_mouse()
        if gallery.open then render_gallery() end
    else
        render_popup()
        render_pause_hint()
    end
end

------------------------------------------------------------
-- 8) MOD MENU and commands
------------------------------------------------------------
hook_mod_menu_slider("Language (0:Auto 1:EN 2:ES 3:CA 4:GL 5:EU 6:PT 7:FR 8:DE)", cfg.lang, 0, #LANG_CODES, function(_, v)
    cfg.lang = v
    if v == 0 then cached_auto_lang = detect_game_language() end
    save_val("cfg_lang", v)
end)
hook_mod_menu_checkbox("Show notifications", cfg.enabled, function(_, v) cfg.enabled = v save_val("cfg_enabled", v) end)
hook_mod_menu_checkbox("Announce in chat", cfg.announce, function(_, v) cfg.announce = v save_val("cfg_announce", v) end)
hook_mod_menu_checkbox("Silent save sync", cfg.silent_sync, function(_, v) cfg.silent_sync = v save_val("cfg_silent_sync", v) end)
hook_mod_menu_slider("Unlock sound (0-6)", cfg.sound, 0, SOUND_MAX, function(_, v)
    cfg.sound = v
    save_val("cfg_sound_id", v)
end)
hook_mod_menu_slider("Horizontal pos (0:L 1:C 2:R)", cfg.hpos, 0, 2, function(_, v) cfg.hpos = v save_val("cfg_hpos", v) end)
hook_mod_menu_slider("Vertical pos (0:T 1:C 2:B)", cfg.vpos, 0, 2, function(_, v) cfg.vpos = v save_val("cfg_vpos", v) end)
hook_mod_menu_slider("Popup size (%)", cfg.scale, 50, 200, function(_, v) cfg.scale = v save_val("cfg_scale", v) end)
hook_mod_menu_slider("Duration (seconds)", cfg.seconds, 2, 15, function(_, v) cfg.seconds = v save_val("cfg_seconds", v) end)
hook_mod_menu_button("Test popup", function()
    table.insert(queue, "__preview")
end)
hook_mod_menu_checkbox("Lock on cheats", cfg.block, function(_, v) cfg.block = v save_val("cfg_block", v) end)
hook_mod_menu_slider("Pause bind (0:Off 1:X 2:Y 3:L)", cfg.pause_bind, 0, #PAUSE_BINDS, function(_, v) cfg.pause_bind = v save_val("cfg_pause_bind", v) end)
hook_mod_menu_checkbox("Hide locked details", cfg.hide, function(_, v) cfg.hide = v save_val("cfg_hide", v) end)

local function apply_lang_id(id)
    cfg.lang = id
    if id == 0 then cached_auto_lang = detect_game_language() end
    save_val("cfg_lang", id)
    djui_chat_message_create(string.format(get_ui_text("lang_changed"), get_lang_display_name()))
end

local function on_command(msg)
    msg = string.lower(msg or ""):match("^%s*(.-)%s*$")
    if msg == "reset" then
        reset_confirm_until = tick + 15 * 30
        djui_chat_message_create(get_ui_text("reset_confirm"))
        return true
    elseif msg == "reset confirm" then
        if tick <= reset_confirm_until then
            reset_confirm_until = -1
            reset_current_save()
            djui_chat_message_create(get_ui_text("reset_msg"))
        else
            reset_confirm_until = tick + 15 * 30
            djui_chat_message_create(get_ui_text("reset_confirm"))
        end
        return true
    end
    if msg == "" or msg == "menu" then
        if gallery.open then
            close_gallery()
        else
            open_gallery()
        end
        return true
    end
    local sub, arg = msg:match("^(%S+)%s*(%S*)$")
    if sub == "lang" and arg and LANG_CODE_TO_ID[arg] ~= nil then
        apply_lang_id(LANG_CODE_TO_ID[arg])
        return true
    elseif LANG_CODE_TO_ID[msg] ~= nil then
        apply_lang_id(LANG_CODE_TO_ID[msg])
        return true
    end
    djui_chat_message_create(get_ui_text("cmd_help"))
    return true
end

hook_chat_command("achievements", "[menu|reset|lang] opens the achievements menu", on_command)

local has_notified = false
local function on_level_init()
    reset_level_tracking()
    if not has_notified then
        djui_chat_message_create(get_ui_text("chat_notify"))
        has_notified = true
    end
end

local function on_warp()
    reset_level_tracking()
end

hook_event(HOOK_MARIO_UPDATE, on_mario_update)
hook_event(HOOK_BEFORE_MARIO_UPDATE, on_before_mario_update)
hook_event(HOOK_ON_INTERACT, on_interact)
hook_event(HOOK_ON_DEATH, on_death)
hook_event(HOOK_UPDATE, on_update)
hook_event(HOOK_ON_HUD_RENDER, on_hud_render)
hook_event(HOOK_ON_LEVEL_INIT, on_level_init)
hook_event(HOOK_ON_WARP, on_warp)
hook_event(HOOK_ON_PACKET_RECEIVE, on_packet_receive)
if HOOK_ON_LANGUAGE_CHANGED then
    hook_event(HOOK_ON_LANGUAGE_CHANGED, function()
        cached_auto_lang = detect_game_language()
    end)
end
