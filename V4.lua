--[[
    MASTERSTRAP MOBILE - LUA BRIDGE v4.0 METALLIC (ORCA-STYLE UI)
    Build: 045 — TextBox Integrations: unlimited mobile JSON flags, tách khỏi 35 UI toggles
    Target: Roblox Mobile (Android ARM64 + iOS)
    Design: Premium Glassmorphism UI + Zero-Sync Injection
    Logic: Inject v26 — hook libroblox FFlag getter + file-based queue_on_teleport boot
    UI: Masterstrap desktop gray theme (square main window corners)
--]]

-- [0] ENVIRONMENT SETUP & AUTO-EXECUTE INTEGRATION
if not game:IsLoaded() then game.Loaded:Wait() end
if setfpscap then setfpscap(999) end

local RAW_SCRIPT_URL = "https://raw.githubusercontent.com/Masterstrap/Mobilestrap/main/v4.lua"
local CACHED_SCRIPT_FILE = "Masterstrap_Cached_Script.lua"
local TELEPORT_LOADER_FILE = "Masterstrap_TeleportLoader.lua"

-- Minimal loader queued by Delta queue_on_teleport (must stay small — reads full script from file)
local MASTERSTRAP_TELEPORT_LOADER_LUA = [=[
task.spawn(function()
    repeat task.wait(0.15) until game:IsLoaded()
    task.wait(0.85)
    local function run(src)
        if type(src) ~= "string" or #src < 3000 then return false end
        local loader = loadstring or load
        if not loader then return false end
        local chunk = loader(src)
        if not chunk then return false end
        return pcall(chunk)
    end
    if getgenv then
        local g = getgenv()
        g.MasterstrapTeleportBoot = true
        g.MasterstrapAutoInjectOnRejoin = true
        g.MasterstrapAutoInjectSession = true
    end
    if getgenv and run(getgenv().MasterstrapScriptSource) then return end
    if run(_G.MasterstrapScriptSource) then return end
    if run(shared.MasterstrapScriptSource) then return end
    if readfile and isfile and isfile("Masterstrap_Cached_Script.lua") then
        local ok, fsrc = pcall(readfile, "Masterstrap_Cached_Script.lua")
        if ok and run(fsrc) then return end
    end
    if game and game.HttpGet then
        local ok, src = pcall(function()
            return game:HttpGet("https://raw.githubusercontent.com/Masterstrap/Mobilestrap/main/v4.lua", true)
        end)
        if ok then run(src) end
    end
end)
]=]

local function masterstrap_write_teleport_loader_file()
    if not writefile then return false end
    local ok = pcall(function() writefile(TELEPORT_LOADER_FILE, MASTERSTRAP_TELEPORT_LOADER_LUA) end)
    return ok
end

local function masterstrap_queue_teleport_boot(get_queue_fn)
    if not get_queue_fn then return false end
    masterstrap_write_teleport_loader_file()
    local queued = false
    pcall(function()
        get_queue_fn('loadstring(readfile("' .. TELEPORT_LOADER_FILE .. '"))()')
        queued = true
    end)
    if not queued then
        pcall(function()
            get_queue_fn(MASTERSTRAP_TELEPORT_LOADER_LUA)
            queued = true
        end)
    end
    return queued
end

local function masterstrap_bootstrap_script_source()
    local src = nil
    pcall(function()
        if getgenv then
            local g = getgenv()
            if type(g.MasterstrapScriptSource) == "string" and #g.MasterstrapScriptSource > 5000 then
                src = g.MasterstrapScriptSource
            end
        end
    end)
    if not src then
        pcall(function()
            src = _G.MasterstrapScriptSource or shared.MasterstrapScriptSource
            if type(src) ~= "string" or #src <= 5000 then src = nil end
        end)
    end
    if not src and readfile and isfile then
        for _, path in ipairs({
            CACHED_SCRIPT_FILE,
            "v4.lua", "Masterstrap/v4.lua", "scripts/v4.lua", "Script/v4.lua",
        }) do
            if isfile(path) then
                local ok, content = pcall(readfile, path)
                if ok and type(content) == "string" and #content > 5000 then
                    src = content
                    break
                end
            end
        end
    end
    if not src then
        pcall(function()
            if game.HttpGet then
                local ok, fetched = pcall(function() return game:HttpGet(RAW_SCRIPT_URL, true) end)
                if ok and type(fetched) == "string" and #fetched > 5000 then
                    src = fetched
                end
            end
        end)
    end
    if src and #src > 5000 then
        pcall(function()
            if getgenv then getgenv().MasterstrapScriptSource = src end
            _G.MasterstrapScriptSource = src
            shared.MasterstrapScriptSource = src
            if writefile then pcall(function() writefile(CACHED_SCRIPT_FILE, src) end) end
        end)
    end
    return src
end

local function masterstrap_build_teleport_boot_code()
    masterstrap_write_teleport_loader_file()
    return 'loadstring(readfile("' .. TELEPORT_LOADER_FILE .. '"))()'
end

masterstrap_bootstrap_script_source()
masterstrap_write_teleport_loader_file()

-- Silent Anti-Ban & Telemetry Shield (Activated instantly at execution)
pcall(function()
    local setf = setfflag or set_fflag
    if setf then
        setf("FFlagDebugDisableTelemetry", "True")
        setf("DFFlagDisableTelemetry", "True")
        setf("FFlagDebugDisableCrashReporting", "True")
        setf("FFlagDisableCrashUpload", "True")
        setf("DFFlagCrashUploadFullDumps", "False")
        setf("FFlagGoogleAnalytics", "False")
        setf("FFlagRbxAnalyticsDisable", "True")
        setf("FFlagRobloxAnalyticsActive", "False")
        setf("FFlagDisableRobloxTelemetry", "True")
        setf("FFlagEnableTelemetryV2", "False")
        -- Pre-inject: critical FPS / scheduler flags (engine reads early)
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen", "False")
        setf("DFFlagVariableMaxFpsEnabled", "True")
        setf("DFIntTaskSchedulerTargetFps", "999")
        setf("FIntFRMMaxFPS", "999")
    end
end)
pcall(function()
    local env = getgenv and getgenv()
    if env and env.MasterstrapScriptErrorConnection then
        pcall(function() env.MasterstrapScriptErrorConnection:Disconnect() end)
        env.MasterstrapScriptErrorConnection = nil
    end
    local con = game:GetService("ScriptContext").Error:Connect(function(message, stackTrace, script)
        -- Swallow internal executor error traces to prevent upload to Roblox servers
    end)
    if env then env.MasterstrapScriptErrorConnection = con end
end)

-- Silent Anti-AFK Engine (Prevents idle disconnect kick after 20 mins)
pcall(function()
    local env = getgenv and getgenv()
    if env and env.MasterstrapAntiAfkConnection then
        pcall(function() env.MasterstrapAntiAfkConnection:Disconnect() end)
        env.MasterstrapAntiAfkConnection = nil
    end
    local vu = game:GetService("VirtualUser")
    local con = game:GetService("Players").LocalPlayer.Idled:Connect(function()
        vu:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
        task.wait(1)
        vu:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
    end)
    if env then env.MasterstrapAntiAfkConnection = con end
end)

-- Teleport / Rejoin Auto Re-Execute Engine for Mobile Executors
pcall(function()
    local g = getgenv and getgenv()
    local get_queue
    if g then
        if type(g.queue_on_teleport) == "function" then get_queue = g.queue_on_teleport
        elseif type(g.queueonteleport) == "function" then get_queue = g.queueonteleport
        elseif type(g.delta) == "table" then
            get_queue = g.delta.queue_on_teleport or g.delta.queueonteleport
        elseif type(g.Delta) == "table" then
            get_queue = g.Delta.queue_on_teleport or g.Delta.queueonteleport
        end
    end
    if not get_queue then
        get_queue = (syn and syn.queue_on_teleport)
            or queue_on_teleport
            or queueonteleport
            or (fluxus and fluxus.queue_on_teleport)
            or (Fluxus and Fluxus.queue_on_teleport)
            or (type(delta) == "table" and (delta.queue_on_teleport or delta.queueonteleport))
            or (type(Delta) == "table" and (Delta.queue_on_teleport or Delta.queueonteleport))
            or (solara and solara.queue_on_teleport)
    end

    local auto_code = masterstrap_build_teleport_boot_code()

    if get_queue then
        pcall(function() masterstrap_queue_teleport_boot(get_queue) end)
    end

    -- Lưu script source vào getgenv ngay tại startup (Delta queue_on_teleport dùng bản cache local)
    masterstrap_bootstrap_script_source()

    local env = getgenv and getgenv()
    if env and env.MasterstrapTeleportConnection then
        pcall(function() env.MasterstrapTeleportConnection:Disconnect() end)
        env.MasterstrapTeleportConnection = nil
    end

    local Players = game:GetService("Players")
    if Players.LocalPlayer then
        local con = Players.LocalPlayer.OnTeleport:Connect(function(state)
            if get_queue then
                pcall(function() masterstrap_queue_teleport_boot(get_queue) end)
            end
            pcall(function()
                local inst = getgenv and getgenv().MasterstrapInstance
                if inst and type(inst.SaveRejoinSessionState) == "function" then
                    inst:SaveRejoinSessionState()
                    if type(inst.CaptureRunningScriptSource) == "function" then
                        inst:CaptureRunningScriptSource()
                    end
                end
            end)
            if not get_queue then
                pcall(function()
                    if getgenv then
                        local g = getgenv()
                        g.MasterstrapAutoInjectOnRejoin = true
                        g.MasterstrapPendingReExecute = true
                    end
                end)
            end
        end)
        if env then env.MasterstrapTeleportConnection = con end
    end
end)

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait(0.1)
    LocalPlayer = Players.LocalPlayer
end
while not LocalPlayer.UserId or LocalPlayer.UserId == 0 do
    task.wait(0.1)
end
local UserId = tostring(LocalPlayer.UserId)
local ConfigFile = "Masterstrap_Config_" .. UserId .. ".json"
local REJOIN_SESSION_FILE = "Masterstrap_Rejoin_Session.json"
local MASTERSTRAP_TELEPORT_BOOT = false

pcall(function()
    if getgenv and getgenv().MasterstrapTeleportBoot then
        MASTERSTRAP_TELEPORT_BOOT = true
    end
    if readfile and isfile and isfile(REJOIN_SESSION_FILE) then
        local ok, raw = pcall(readfile, REJOIN_SESSION_FILE)
        if ok and type(raw) == "string" and raw ~= "" then
            local dok, data = pcall(function() return HttpService:JSONDecode(raw) end)
            if dok and type(data) == "table" and data.HasInjected == true and (data.PendingExecute == true or data.AutoInject == true) then
                MASTERSTRAP_TELEPORT_BOOT = true
                if getgenv then
                    local g = getgenv()
                    g.MasterstrapAutoInjectOnRejoin = true
                    g.MasterstrapAutoInjectSession = true
                    g.MasterstrapTeleportBoot = true
                end
            end
        end
    end
end)

local function masterstrap_config_paths()
    return {
        ConfigFile,
        "Masterstrap/" .. ConfigFile,
        "masterstrap/" .. ConfigFile,
    }
end

pcall(function()
    if HttpService.HttpEnabled == false then
        HttpService.HttpEnabled = true
    end
end)

local function masterstrap_extract_http_body(res)
    if res == nil then return nil end
    if type(res) == "string" then return res end
    if type(res) == "table" then
        return res.Body or res.body or res.Content or res.content or res.Data or res.data
    end
    return nil
end

local function masterstrap_extract_http_status(res)
    if type(res) ~= "table" then return nil end
    return res.StatusCode or res.status_code or res.Status or res.status
end

local function masterstrap_http_ok_status(status)
    return status == nil or (status >= 200 and status < 300) or status == 404
end

local function masterstrap_is_ios_platform()
    local ok, platform = pcall(function()
        return game:GetService("UserInputService"):GetPlatform()
    end)
    return ok and platform == Enum.Platform.IOS
end

-- JSON helpers: iOS executors often fail HttpService:JSONEncode on nil/boolean/userdata or return empty strings.
local function masterstrap_coerce_json_scalar(value)
    if value == nil then return nil end
    local t = type(value)
    if t == "boolean" then
        return value and "True" or "False"
    elseif t == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return 0
        end
        return value
    elseif t == "string" then
        return value
    elseif t == "table" then
        return nil
    end
    local ok, s = pcall(function() return tostring(value) end)
    if ok and s and s ~= "" then return s end
    return nil
end

-- Presets = { ["name"] = { flag = value } } needs 3 levels (root → preset → flags).
local MASTERSTRAP_JSON_TABLE_DEPTH = 4

local function masterstrap_sanitize_json_table(src, depth)
    depth = depth or 0
    if type(src) ~= "table" or depth > MASTERSTRAP_JSON_TABLE_DEPTH then return {} end
    local out = {}
    for k, v in pairs(src) do
        local key
        if type(k) == "string" then
            key = k
        elseif type(k) == "number" then
            key = tostring(k)
        end
        if key and key ~= "" then
            if type(v) == "table" and depth < MASTERSTRAP_JSON_TABLE_DEPTH then
                local nested = masterstrap_sanitize_json_table(v, depth + 1)
                if next(nested) ~= nil then
                    out[key] = nested
                end
            else
                local scalar = masterstrap_coerce_json_scalar(v)
                if scalar ~= nil then
                    out[key] = scalar
                end
            end
        end
    end
    return out
end

local function masterstrap_json_escape_string(s)
    s = tostring(s)
    s = s:gsub("\\", "\\\\")
    s = s:gsub('"', '\\"')
    s = s:gsub("\n", "\\n")
    s = s:gsub("\r", "\\r")
    s = s:gsub("\t", "\\t")
    return s
end

local function masterstrap_json_string_literal(s)
    return '"' .. masterstrap_json_escape_string(s) .. '"'
end

local function masterstrap_json_encode_number(n)
    if n ~= n or n == math.huge or n == -math.huge then return "0" end
    if math.floor(n) == n and math.abs(n) < 1e15 then
        return string.format("%.0f", n)
    end
    return string.format("%.14g", n)
end

local function masterstrap_json_encode_value(val, depth)
    depth = depth or 0
    if depth > 12 then return "null" end
    local t = type(val)
    if val == nil or t == "nil" then return "null" end
    if t == "boolean" then return val and "true" or "false" end
    if t == "number" then return masterstrap_json_encode_number(val) end
    if t == "string" then return masterstrap_json_string_literal(val) end
    if t == "table" then
        local parts = {}
        for k, v in pairs(val) do
            if type(k) == "string" and k ~= "" then
                local encoded = masterstrap_json_encode_value(v, depth + 1)
                parts[#parts + 1] = masterstrap_json_string_literal(k) .. ":" .. encoded
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    local coerced = masterstrap_coerce_json_scalar(val)
    if coerced == nil then return "null" end
    return masterstrap_json_encode_value(coerced, depth + 1)
end

local function masterstrap_encode_json(tbl)
    if type(tbl) ~= "table" then return nil, "not a table" end
    -- BuildSavePayload already sanitizes; re-sanitizing the full blob used to strip Presets (depth bug).
    local ok, res = pcall(function()
        return HttpService:JSONEncode(tbl)
    end)
    if ok and type(res) == "string" and res ~= "" then
        return res, nil
    end
    local err = ok and "JSONEncode returned empty" or tostring(res)
    local fb_ok, fb = pcall(function()
        return masterstrap_json_encode_value(tbl, 0)
    end)
    if fb_ok and type(fb) == "string" and fb ~= "" then
        return fb, nil
    end
    return nil, err .. " | fallback: " .. tostring(fb)
end

local function masterstrap_encode_cloud_wrap(user_id, settings_json)
    local wrap = { userId = tostring(user_id), settingsData = settings_json }
    local ok, res = pcall(function()
        return HttpService:JSONEncode(wrap)
    end)
    if ok and type(res) == "string" and res ~= "" then
        return res
    end
    return '{"userId":' .. masterstrap_json_string_literal(tostring(user_id))
        .. ',"settingsData":' .. masterstrap_json_string_literal(settings_json) .. "}"
end

-- Unified HTTP for Android + iOS executors (request API, RequestAsync, HttpGet/HttpPost fallbacks)
local function masterstrap_http_request(method, url, body, headers)
    headers = headers or { ["Content-Type"] = "application/json" }
    local last_err = "no transport"

    local http_req = request or http_request or (syn and syn.request) or (http and http.request)
        or (fluxus and fluxus.request) or (krnl and krnl.request) or requestInternal

    if http_req then
        local ok, res = pcall(function()
            return http_req({
                Url = url,
                Method = method,
                Headers = headers,
                Body = body,
            })
        end)
        if ok and res then
            local status = masterstrap_extract_http_status(res)
            local response_body = masterstrap_extract_http_body(res)
            if masterstrap_http_ok_status(status) then
                return true, response_body or "", status
            end
            if status and status >= 400 and status < 500 and status ~= 408 then
                return false, response_body or "", status
            end
            last_err = "executor http status " .. tostring(status)
        elseif not ok then
            last_err = tostring(res)
        end
    end

    local ok2, res2 = pcall(function()
        return HttpService:RequestAsync({
            Url = url,
            Method = method,
            Headers = headers,
            Body = body,
        })
    end)
    if ok2 and res2 then
        local status2 = res2.StatusCode
        if res2.Success or masterstrap_http_ok_status(status2) then
            return true, res2.Body or "", status2
        end
        if status2 and status2 >= 400 and status2 < 500 and status2 ~= 408 then
            return false, res2.Body or "", status2
        end
        last_err = "RequestAsync status " .. tostring(status2)
    elseif not ok2 then
        last_err = tostring(res2)
    end

    if method == "GET" then
        local ok3, res3 = pcall(function() return game:HttpGet(url, true) end)
        if not ok3 or not res3 or res3 == "" then
            ok3, res3 = pcall(function() return game:HttpGet(url) end)
        end
        if ok3 and res3 and res3 ~= "" then
            return true, res3, 200
        end
        if not ok3 then last_err = tostring(res3) end
    elseif method == "POST" and body then
        local ok4, res4 = pcall(function()
            return game:HttpPost(url, body, headers["Content-Type"] or "application/json")
        end)
        if ok4 then
            if type(res4) == "string" and res4 ~= "" then
                local parsed_ok, parsed = pcall(function() return HttpService:JSONDecode(res4) end)
                if parsed_ok and parsed and parsed.success == false then
                    last_err = parsed.error or "cloud save rejected"
                else
                    return true, res4, 200
                end
            else
                return true, "", 200
            end
        elseif not ok4 then
            last_err = tostring(res4)
        end
    end

    return false, nil, last_err
end

-- Telemetry disabled to conserve Cloudflare Worker limits
-- task.spawn(function() ... end)

local TweenService = game:GetService("TweenService")
local Masterstrap = {
    Config = { Version = "4.0.0", Logo = "rbxassetid://103107746630945" },
    ActiveFlags = {},
    InjectCatalog = {},
    NativeFlags = {},
    UIForcedFlags = {},
    UIRegistry = {},
    OriginalNames = {},
    Callbacks = {}, 
    SavedPresets = {},
    LastUsedPreset = nil,
    ConfigFilePath = nil,
    System = { 
        IsRunning = true,
        AccessGranted = true,
        Connections = {},
        IsHooked = false,
        IsInjecting = false,
        CurrentInjectId = 0,
        HookGeneration = 0,
        LastInjectStats = { applied = 0, verified = 0, checked = 0 },
        LastCustomInjectValues = {},
        LastCustomInjectStates = {},
        LastCustomInjectJobId = nil,
        Capabilities = {},
        _lifecycleConnected = false,
        VisualStrip = {
            noTextures = false,
            noMeshes = false,
            noLightsParticles = false,
            lowSky = false,
            graySky = false,
            terrainWater = false,
            vulkanRenderer = false,
            conTextures = nil,
            conMeshes = nil,
            conLightsParticles = nil,
            conLowSky = nil,
            conGraySky = nil,
            conGraySkyMaintain = nil,
            conTerrainWater = nil,
            savedTerrainState = nil,
            conVulkan = nil,
            conVulkanLighting = nil,
            conVulkanMaintain = nil,
            savedLighting = nil,
            savedLowGraphicsLighting = nil,
            savedLowSkyLighting = nil,
            savedGraySkyLighting = nil,
            savedGraySkyColorShift = nil,
            savedSkyBox = nil,
            savedGraySkyBox = nil,
            savedGraySkyAtmosphere = nil,
            savedGraySkyHadAtmosphere = false,
            savedGraySkyCreatedAtmosphere = false,
            savedGraySkyClouds = nil,
            savedGraySkyHadClouds = false,
            savedGraySkyPostFx = nil,
            savedGraySkyCC = nil,
            savedGraySkyHadTechnology = nil,
            savedGraySkyFFlag = nil,
            savedGraySkyFog = nil,
            graySkyRestored = {},
            savedLowSkyDisabledFx = nil,
            savedAtmosphereProps = nil,
            savedQuality = nil,
            fpsUnlock = false,
            potatoFps = false,
            conTexturesMaintain = nil,
            noTextureMatCache = {},
            conLowSkyMaintain = nil,
            conLowSkyLighting = nil,
            _lifecycle = false,
            megaPreset = {
                ultra = false,
                mega = false,
                potato = false,
                descConn = nil,
                freezeConn = nil,
                restored = {},
                texCache = {},
                savedOrigLighting = nil,
                savedCameraFov = nil,
            },
            megaBoost = {
                fpsBoost = false,
                antiLag = false,
                antiFreeze = false,
                boostRestored = {},
                conAntiLag = nil,
                conAntiFreeze = nil,
                savedBoostLighting = nil,
                savedBoostQuality = nil,
                savedCameraMaxDist = nil,
            },
        },
    },
    UI = { Tabs = {}, ActiveTab = "Mods" },
    Theme = {
        -- Masterstrap desktop dark (Black) — DARK_THEME.md
        MainBg = Color3.fromRGB(44, 44, 44),       -- #2C2C2C shell backdrop
        SidebarBg = Color3.fromRGB(27, 27, 27),   -- #1B1B1B nav / sidebar
        Accent = Color3.fromRGB(196, 199, 205),   -- v4 metallic silver
        AccentAlt = Color3.fromRGB(112, 116, 124), -- darker silver gradient
        Card = Color3.fromRGB(46, 46, 46),        -- #2E2E2E interactive surface
        CardHover = Color3.fromRGB(60, 60, 60),   -- #3C3C3C hover
        TabActiveBg = Color3.fromRGB(56, 56, 58), -- sidebar tab selected fill
        TabActiveBar = Color3.fromRGB(175, 175, 180), -- single active rail
        CardBorder = Color3.fromRGB(58, 58, 58),  -- #3A3A3A border
        Text = Color3.fromRGB(255, 255, 255),     -- #FFFFFF
        Muted = Color3.fromRGB(160, 160, 160),    -- #A0A0A0
        ToggleOn = Color3.fromRGB(182, 185, 192),
        ToggleOff = Color3.fromRGB(37, 37, 37),    -- #252525
        Terminal = Color3.fromRGB(210, 213, 219), -- silver text accent
        Green = Color3.fromRGB(46, 204, 113),     -- #2ECC71 success
        Red = Color3.fromRGB(236, 66, 61),
        ScrollBar = Color3.fromRGB(74, 74, 74),       -- #4A4A4A thumb (Masterstrap)
        ScrollBarTransparency = 0.3,
        GlowImg = "rbxassetid://8992230677",
        GlowSmall = "rbxassetid://8992230903"
    }
}

function Masterstrap:SetTopHUDVisible(visible)
    if self.UI and self.UI.TopHUD then
        pcall(function()
            self.UI.TopHUD.Enabled = visible
        end)
    end
end

function Masterstrap:ApplyScrollBarStyle(scroll, thickness)
    if not scroll then return end
    scroll.ScrollBarThickness = thickness or 4
    scroll.ScrollBarImageColor3 = self.Theme.ScrollBar
    pcall(function()
        scroll.ScrollBarImageTransparency = self.Theme.ScrollBarTransparency or 0.3
    end)
end

local MASTERSTRAP_STRETCH_RENDER_STEP = "MasterstrapStretchRes"

function Masterstrap:GetStretchResolutionScale()
    local s_val = self.ActiveFlags["StretchResolution"] or 100
    return math.clamp((tonumber(s_val) or 100) / 100, 0.01, 1.0)
end

function Masterstrap:IsStretchResolutionEnabled()
    return self:GetStretchResolutionScale() < 1
end

function Masterstrap:StopStretchResolution()
    pcall(function()
        game:GetService("RunService"):UnbindFromRenderStep(MASTERSTRAP_STRETCH_RENDER_STEP)
    end)
    if self.System.stretchResConnection then
        pcall(function() self.System.stretchResConnection:Disconnect() end)
        self.System.stretchResConnection = nil
    end
    local g = getgenv and getgenv()
    if g and g.Masterstrap_StretchResConn then
        pcall(function() g.Masterstrap_StretchResConn:Disconnect() end)
        g.Masterstrap_StretchResConn = nil
    end
end

function Masterstrap:ApplyStretchResolutionToCamera(cam)
    if not cam or not self:IsStretchResolutionEnabled() then return end
    local s_scale = self:GetStretchResolutionScale()
    -- Classic stretch-res multiply (once per frame on Roblox's fresh camera CFrame)
    cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, s_scale, 0, 0, 0, 1)
end

function Masterstrap:StartStretchResolution()
    self:StopStretchResolution()
    if not self:IsStretchResolutionEnabled() then return end
    local rs = game:GetService("RunService")
    rs:BindToRenderStep(MASTERSTRAP_STRETCH_RENDER_STEP, Enum.RenderPriority.Last.Value, function()
        if not self:IsStretchResolutionEnabled() then return end
        self:ApplyStretchResolutionToCamera(workspace.CurrentCamera)
    end)
end

function Masterstrap:SyncStretchResolutionFromFlags()
    if self:IsStretchResolutionEnabled() then
        self:StartStretchResolution()
    else
        self:StopStretchResolution()
    end
end

-- [1] DATA PERSISTENCE (OPTIMIZED V7.6)
function Masterstrap:IsOptimizerEphemeralFlag(clean)
    if type(MASTERSTRAP_OPTIMIZER_EPHEMERAL) ~= "table" then
        return false
    end
    return MASTERSTRAP_OPTIMIZER_EPHEMERAL[clean] == true
end

function Masterstrap:BuildPersistedActiveFlags()
    local out = {}
    for clean_name, _ in pairs(self.UIRegistry) do
        if not self:IsOptimizerEphemeralFlag(clean_name) then
            local val = self.ActiveFlags[clean_name]
            if val ~= nil then
                local t = type(val)
                if t == "boolean" then
                    out[clean_name] = val and "True" or "False"
                elseif t == "string" or t == "number" then
                    out[clean_name] = val
                end
            end
        end
    end
    return out
end

function Masterstrap:BuildSettingsPayload()
    pcall(function() self:SanitizeSavedPresetsOptimizerFlags() end)
    local payload = {
        Presets = self.SavedPresets or {},
        CustomFlags = "",
        ActiveFlags = self:BuildPersistedActiveFlags(),
        Timestamp = tonumber(os.time()) or 0,
    }
    if self.LastUsedPreset ~= nil and tostring(self.LastUsedPreset) ~= "" then
        payload.LastUsed = tostring(self.LastUsedPreset)
    end
    return payload
end

function Masterstrap:EncodeSettingsBlob(payload)
    local ok, res = pcall(function()
        return HttpService:JSONEncode(payload)
    end)
    if ok and type(res) == "string" and res ~= "" then
        return res, nil
    end
    local first_err = ok and "JSONEncode returned empty" or tostring(res)
    local safe = {
        Presets = masterstrap_sanitize_json_table(payload.Presets or {}, 0),
        CustomFlags = masterstrap_coerce_json_scalar(payload.CustomFlags) or "",
        ActiveFlags = masterstrap_sanitize_json_table(payload.ActiveFlags or {}, 0),
        Timestamp = tonumber(payload.Timestamp) or 0,
    }
    if payload.LastUsed then
        safe.LastUsed = tostring(payload.LastUsed)
    end
    local ok2, res2 = pcall(function()
        return HttpService:JSONEncode(safe)
    end)
    if ok2 and type(res2) == "string" and res2 ~= "" then
        return res2, nil
    end
    local manual, manual_err = masterstrap_encode_json(safe)
    if manual then
        return manual, nil
    end
    return nil, first_err .. " | " .. tostring(manual_err)
end

function Masterstrap:MigrateLegacyActiveFlagsBloat()
    local custom = self.ActiveFlags["_CustomBox"] or self.CustomBoxData or ""
    if custom == "" then return end
    local catalog = self:ParseCustomFlagsToCatalog(custom)
    local removed = 0
    for key in pairs(self.ActiveFlags) do
        -- Never strip UI toggle state — large TextBox catalogs often duplicate UIRegistry keys
        if key ~= "_CustomBox" and catalog[key] and not self.UIRegistry[key] then
            self.ActiveFlags[key] = nil
            removed = removed + 1
        end
    end
    if removed > 0 then
        self.InjectCatalog = catalog
    end
end

function Masterstrap:PurgeInjectBloat()
    if not self.UIRegistry or next(self.UIRegistry) == nil then
        return
    end
    local keep = { _CustomBox = true }
    for clean_name, _ in pairs(self.UIRegistry) do
        keep[clean_name] = true
    end
    for key in pairs(self.ActiveFlags) do
        if not keep[key] then
            self.ActiveFlags[key] = nil
        end
    end
    for clean, _ in pairs(self.OriginalNames) do
        if not keep[clean] and not (self.InjectCatalog and self.InjectCatalog[clean]) then
            self.OriginalNames[clean] = nil
        end
    end
end

function Masterstrap:GetFlagOverride(clean)
    -- Hook / reinforcer overrides only after user presses INJECT
    if not self.System or not self.System.UserHasInjected then
        return nil
    end
    -- UI forced layer always wins over 500+ custom NativeFlags (hook + reinforcer)
    if self.UIForcedFlags and self.UIForcedFlags[clean] ~= nil then
        return self.UIForcedFlags[clean]
    end
    if self.UIRegistry and self.UIRegistry[clean] then
        local v = self.ActiveFlags[clean]
        if v ~= nil then return v end
    end
    if self.NativeFlags and self.NativeFlags[clean] ~= nil then
        return self.NativeFlags[clean]
    end
    local v = self.ActiveFlags[clean]
    if v ~= nil then return v end
    local entry = self.InjectCatalog and self.InjectCatalog[clean]
    if entry then return entry.val end
    return nil
end

function Masterstrap:HasLocalFilesystem()
    return (writefile ~= nil) and (readfile ~= nil)
end

function Masterstrap:WriteConfigFile(data)
    if not writefile or not data then return false end
    if self.ConfigFilePath then
        local ok = pcall(function() writefile(self.ConfigFilePath, data) end)
        if ok then return true end
    end
    for _, path in ipairs(masterstrap_config_paths()) do
        local ok = pcall(function()
            local folder = path:match("^(.+)/[^/]+$")
            if folder and makefolder then
                pcall(function() makefolder(folder) end)
            end
            writefile(path, data)
        end)
        if ok then
            self.ConfigFilePath = path
            return true
        end
    end
    return false
end

function Masterstrap:ReadConfigFile()
    if not readfile then return nil end
    local try_paths = {}
    if self.ConfigFilePath then
        try_paths[1] = self.ConfigFilePath
    end
    for _, path in ipairs(masterstrap_config_paths()) do
        if path ~= self.ConfigFilePath then
            try_paths[#try_paths + 1] = path
        end
    end
    for _, path in ipairs(try_paths) do
        local can_read = true
        if isfile then
            can_read = isfile(path)
        end
        if can_read then
            local ok, content = pcall(function() return readfile(path) end)
            if ok and content and content ~= "" then
                self.ConfigFilePath = path
                return content
            end
        end
    end
    return nil
end

function Masterstrap:CacheSettingsBlob(data)
    local env = getgenv and getgenv()
    if env then env.MasterstrapSettingsCache = data end
end

function Masterstrap:LoadCachedSettings()
    local env = getgenv and getgenv()
    if not env or not env.MasterstrapSettingsCache then return nil end
    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(env.MasterstrapSettingsCache)
    end)
    if ok and decoded then return decoded end
    return nil
end

function Masterstrap:ApplyLastUsedPresetCustomBox()
    self.CustomBoxData = ""
    self.ActiveFlags["_CustomBox"] = nil
    local name = self.LastUsedPreset
    if not name or name == "" then return end
    local preset = self.SavedPresets and self.SavedPresets[name]
    if type(preset) ~= "table" then return end
    local custom = preset._CustomBox
    if type(custom) ~= "string" or custom == "" then return end
    self.CustomBoxData = custom
    self.ActiveFlags["_CustomBox"] = custom
end

function Masterstrap:ApplyCustomBoxToUI()
    local text = tostring(self.CustomBoxData or self.ActiveFlags["_CustomBox"] or "")
    if self.UI and self.UI.CustomInput then
        self.UI.CustomInput.Text = text
    end
    return text
end

function Masterstrap:CapturePresetCustomBox()
    if self.UI and self.UI.CustomInput then
        return tostring(self.UI.CustomInput.Text or "")
    end
    return tostring(self.ActiveFlags["_CustomBox"] or self.CustomBoxData or "")
end

function Masterstrap:ApplyLoadedSettings(target, source_label)
    if not target then return false end
    self.SavedPresets = target.Presets or {}
    self.LastUsedPreset = target.LastUsed
    self.CustomBoxData = ""
    self.ActiveFlags["_CustomBox"] = nil
    if target.ActiveFlags then
        for k, v in pairs(target.ActiveFlags) do
            if k ~= "_CustomBox" then
                self.ActiveFlags[k] = v
            end
        end
    end
    self:ApplyLastUsedPresetCustomBox()
    self:SanitizeSavedPresetsOptimizerFlags()
    self:MigrateLegacyActiveFlagsBloat()
    local had_legacy_custom = (type(target.CustomFlags) == "string" and target.CustomFlags ~= "")
        or (type(target.ActiveFlags) == "table" and type(target.ActiveFlags._CustomBox) == "string" and target.ActiveFlags._CustomBox ~= "")
    if had_legacy_custom then
        task.defer(function()
            pcall(function() self:SaveToDisk() end)
        end)
    end
    self:Log("Loaded settings from " .. (source_label or "storage"))
    return true
end

function Masterstrap:CapturePresetConfig()
    local current_config = {}
    for clean_name, registry in pairs(self.UIRegistry) do
        if not self:IsOptimizerEphemeralFlag(clean_name) then
            local val = self.ActiveFlags[clean_name]
            if val == nil and type(registry) == "table" then
                for _, ui in ipairs(registry) do
                    if ui.Type == "Input" and ui.TextBox then
                        val = ui.TextBox.Text
                    elseif ui.Type == "Toggle" and ui.Bg then
                        local is_on = (ui.Bg.BackgroundColor3 == self.Theme.ToggleOn)
                        val = is_on and "True" or "False"
                    elseif ui.Type == "Slider" and ui.LastValue ~= nil then
                        val = ui.LastValue
                    end
                end
            end
            if val ~= nil then
                local t = type(val)
                if t == "boolean" then
                    current_config[clean_name] = val and "True" or "False"
                elseif t == "string" or t == "number" then
                    current_config[clean_name] = val
                end
            end
        end
    end
    local custom_text = self:CapturePresetCustomBox()
    if custom_text ~= "" then
        current_config._CustomBox = custom_text
    end
    return current_config
end

function Masterstrap:ScheduleCloudSave(json_data, delay_sec)
    -- Cloud save disabled to conserve Cloudflare limits
end

function Masterstrap:SaveToDisk(opts)
    opts = opts or {}
    self:PurgeInjectBloat()
    if opts.migrate_custom_bloat then
        self:MigrateLegacyActiveFlagsBloat()
    end
    local payload = self:BuildSettingsPayload()
    local data, encode_err = self:EncodeSettingsBlob(payload)
    if not data then
        warn("[Masterstrap] SaveToDisk: JSON encode failed:", tostring(encode_err))
        self:Log("Save Error: Failed to encode settings")
        return false
    end

    self:CacheSettingsBlob(data)

    local local_ok = self:WriteConfigFile(data)
    if writefile and not local_ok then
        warn("[Masterstrap] writefile failed for all config paths")
    end

    return local_ok == true or (not self:HasLocalFilesystem() and data ~= nil)
end

function Masterstrap:SaveToCloud(json_data)
    -- Cloud save disabled to conserve Cloudflare limits
    return true
end

function Masterstrap:LoadSettingsFromCloud()
    -- Cloud load disabled to conserve Cloudflare limits
    return nil
end

function Masterstrap:LoadSettings()
    self.SavedPresets = self.SavedPresets or {}
    pcall(function()
        local local_data = nil
        local has_fs = self:HasLocalFilesystem()

        if has_fs then
            local disk_raw = self:ReadConfigFile()
            if disk_raw then
                pcall(function()
                    local decoded = HttpService:JSONDecode(disk_raw)
                    if decoded then
                        local_data = decoded
                    end
                end)
            end
        end

        local target = nil
        local source_label = nil

        if has_fs and local_data then
            target = local_data
            source_label = "local disk"
        else
            local cached = self:LoadCachedSettings()
            if cached then
                target = cached
                source_label = "session cache"
            end
        end

        if target then
            self:ApplyLoadedSettings(target, source_label)
            local cache_payload = {
                Presets = masterstrap_sanitize_json_table(target.Presets or {}, 0),
                CustomFlags = masterstrap_coerce_json_scalar(target.CustomFlags) or "",
                ActiveFlags = masterstrap_sanitize_json_table(target.ActiveFlags or {}, 0),
                Timestamp = tonumber(target.Timestamp) or 0,
            }
            if target.LastUsed then
                cache_payload.LastUsed = tostring(target.LastUsed)
            end
            local cache_blob = self:EncodeSettingsBlob(cache_payload)
            if cache_blob then
                self:CacheSettingsBlob(cache_blob)
            end
        else
            self:Log("No saved settings found")
        end
    end)
end

-- [2] FLAG & UI SYNC LOGIC
local function normalize_flag(name)
    if not name then return "" end
    -- Optimize string operations to prevent GC bloat
    local p = name:sub(1, 2)
    if p ~= "DF" and p ~= "FF" and p ~= "FI" and p ~= "FS" then return name end
    return name:gsub("^DFInt", ""):gsub("^DFFlag", ""):gsub("^FFlag", ""):gsub("^FInt", ""):gsub("^DFString", ""):gsub("^FString", "")
end

-- Inject helpers (v13): catalog smart-prefix + UI full multi-prefix + purge bloat
local INJECT_PRIORITY_KEYWORDS = {
    "telemetry", "analytics", "crash", "taskscheduler", "targetfps", "frm",
    "fps", "ping", "network", "raknet", "physics", "unlock240", "variablemaxfps",
}

local function masterstrap_flag_priority(clean)
    local n = string.lower(clean or "")
    for i, kw in ipairs(INJECT_PRIORITY_KEYWORDS) do
        if n:find(kw, 1, true) then return i end
    end
    return 50
end

local MASTERSTRAP_LARGE_CATALOG_THRESHOLD = 100
local MASTERSTRAP_REINFORCE_MAX_PER_CYCLE = 40

-- Mobile-only script: block desktop / Windows / Mac / console-specific FastFlags
local MASTERSTRAP_MOBILE_FLAG_BLOCK_PATTERNS = {
    "MacPlayer", "WindowsPlayer", "Windows", "Win32", "UWP", "Xbox",
    "MacOS", "Darwin", "BacktraceMac", "BacktraceWindows", "WindowsLaunch",
    "MicrosoftEdge", "Direct3D", "D3D11", "D3D12", "WinRT", "DesktopClient",
    "Win64", "Win32Player", "MacClient", "WindowsClient",
}

function Masterstrap:IsMobileBlockedFlag(key)
    if type(key) ~= "string" or key == "" then return true end
    local lower = string.lower(key)
    for _, pat in ipairs(MASTERSTRAP_MOBILE_FLAG_BLOCK_PATTERNS) do
        if lower:find(string.lower(pat), 1, true) then
            return true
        end
    end
    return false
end

local function masterstrap_orig_has_engine_prefix(name)
    if not name or name == "" then return false end
    return name:match("^FFlag") ~= nil
        or name:match("^DFFlag") ~= nil
        or name:match("^DFInt") ~= nil
        or name:match("^FInt") ~= nil
        or name:match("^DFString") ~= nil
        or name:match("^FString") ~= nil
end

local function masterstrap_flag_name_variants(clean, orig, opts)
    opts = opts or {}
    local seen, list = {}, {}
    local function add(name)
        if name and name ~= "" and not seen[name] then
            seen[name] = true
            list[#list + 1] = name
        end
    end
    -- Catalog JSON with explicit prefix: one native call (large-batch safe).
    if opts.prefer_orig_only and masterstrap_orig_has_engine_prefix(orig) then
        add(orig)
        return list
    end
    add(orig)
    add(clean)
    if clean and not clean:match("^FFlag") and not clean:match("^DF") and not clean:match("^FI") then
        add("FFlag" .. clean)
        add("DFFlag" .. clean)
        add("DFInt" .. clean)
        add("FInt" .. clean)
    end
    return list
end

local function masterstrap_apply_opts_for_entry(clean, orig, is_custom)
    if is_custom and masterstrap_orig_has_engine_prefix(orig) then
        return { prefer_orig_only = true }
    end
    if Masterstrap.InjectCatalog and Masterstrap.InjectCatalog[clean] and masterstrap_orig_has_engine_prefix(orig) then
        return { prefer_orig_only = true }
    end
    return nil
end

local function masterstrap_count_table_entries(t)
    local n = 0
    if type(t) ~= "table" then return 0 end
    for _ in pairs(t) do n = n + 1 end
    return n
end

local function masterstrap_reinforce_interval(native_count)
    if native_count < MASTERSTRAP_LARGE_CATALOG_THRESHOLD then return 10 end
    return math.min(120, 15 + math.floor(native_count / 20))
end

local function masterstrap_should_reinforce_flag(clean, large_catalog)
    if Masterstrap.UIForcedFlags and Masterstrap.UIForcedFlags[clean] ~= nil then return true end
    if not large_catalog then return true end
    if Masterstrap.UIRegistry[clean] then return true end
    if masterstrap_flag_priority(clean) < 50 then return true end
    return false
end

local function masterstrap_values_match(expected, actual)
    if actual == nil then return false end
    local exp = string.lower(tostring(expected))
    local act = string.lower(tostring(actual))
    if exp == act then return true end
    local ne, na = tonumber(exp), tonumber(act)
    return ne ~= nil and na ~= nil and ne == na
end

function Masterstrap:SetFlagInternal(name, value, suppress_callback)
    local clean = normalize_flag(name)
    if value == nil then 
        self.ActiveFlags[clean] = nil
        self.NativeFlags[clean] = nil
    else
        local final_val = value
        if type(value) == "string" then
            if value:lower() == "true" then final_val = "True"
            elseif value:lower() == "false" then final_val = "False" end
        end
        self.ActiveFlags[clean] = final_val
        if self.System and self.System.UserHasInjected then
            self.NativeFlags[clean] = final_val
        end
        -- Store original→clean mapping for dual setfflag
        if name ~= clean then
            self.OriginalNames[clean] = name
        end
    end
    
    if not suppress_callback and self.Callbacks[clean] then
        local cb_val = value
        local s_v = tostring(value or ""):lower()
        if s_v == "true" or s_v == "1" or s_v == "on" then
            cb_val = true
        elseif s_v == "false" or s_v == "0" or s_v == "off" then
            cb_val = false
        elseif tonumber(value) ~= nil then
            cb_val = tonumber(value)
        end
        pcall(function() self.Callbacks[clean](cb_val) end)
    end
end

local MASTERSTRAP_OPTIMIZER_PRESET_KEYS = {
    OptimizerUltraMode = true,
    OptimizerMegaBoost = true,
    OptimizerPotatoMode = true,
}

local MASTERSTRAP_OPTIMIZER_MANUAL_KEYS = {
    NoTexturesEnable = true,
    NoMeshesEnable = true,
    OptimizerVulkanEnable = true,
    FFlagDebugGraphicsPreferVulkan = true,
    OptimizerFpsUnlock = true,
    OptimizerLowSkyEnable = true,
    OptimizerGraySkyEnable = true,
    OptimizerNoLightsParticlesEnable = true,
    OptimizerTerrainWaterEnable = true,
    OptimizerMegaFpsBoost = true,
    OptimizerMegaAntiLag = true,
    OptimizerMegaAntiFreeze = true,
}

function Masterstrap:SetFlag(name, value, suppress_native)
    if not self.System.AccessGranted then return end
    self.LastUsedPreset = nil
    local clean = normalize_flag(name)
    local s_on = tostring(value or ""):lower() == "true"
    if MASTERSTRAP_OPTIMIZER_MANUAL_KEYS[clean] and s_on then
        self:ClearOptimizerPresets(nil)
    end
    if MASTERSTRAP_OPTIMIZER_PRESET_KEYS[clean] and s_on then
        self:ClearOptimizerPresets(clean)
    end
    self:SetFlagInternal(name, value, false)
    if self.UIRegistry and self.UIRegistry[clean] then
        pcall(function() self:RebuildUIForcedFlags() end)
    end
    if not suppress_native and value ~= nil and (setfflag or set_fflag) then
        local orig = (name ~= clean) and name or self.OriginalNames[clean]
        local variants = masterstrap_flag_name_variants(clean, orig)
        for _, vname in ipairs(variants) do
            pcall(function()
                local setf = setfflag or set_fflag
                setf(vname, tostring(value))
            end)
        end
    end
    self:RefreshUIVisuals(clean)
    self:SaveToDisk()
end

function Masterstrap:RefreshUIVisuals(clean_name)
    local registry = self.UIRegistry[clean_name]
    if not registry then return end
    local val = self.ActiveFlags[clean_name]
    local s_val = tostring(val or ""):lower()
    for _, ui in ipairs(registry) do
        if ui.Type == "Toggle" then
            local is_on = (s_val == "true" or s_val == "1" or s_val == "on")
            if clean_name == "TextureCompositorActiveJobs" then is_on = (val == 0 or val == "0") end
            ui.Bg.BackgroundColor3 = is_on and self.Theme.ToggleOn or self.Theme.ToggleOff
            ui.Knob:TweenPosition(is_on and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9), "Out", "Quad", 0.2, true)
        elseif ui.Type == "Input" then
            ui.TextBox.Text = tostring(val or "")
        end
    end
end

local function masterstrap_format_inject_log_line(clean, val, orig)
    local flag_label = (orig and orig ~= "") and orig or clean
    return flag_label .. " = " .. tostring(val)
end

function Masterstrap:LogInjectFlagLine(clean, val, orig)
    self:Log(masterstrap_format_inject_log_line(clean, val, orig))
end

function Masterstrap:ClearConsole()
    if self.UI and self.UI.ConsoleClear then
        pcall(self.UI.ConsoleClear)
    end
end

-- [3] INJECTION ENGINE v24 (TEXTBOX LIVE LOG · UI RECAP · NO ENGINE/CLOUD NOISE)
local function masterstrap_inject_yield_frames(n)
    n = n or 1
    local rs = game:GetService("RunService")
    for _ = 1, n do
        rs.Heartbeat:Wait()
    end
end

local MASTERSTRAP_INJECT_VERIFY_SKIP_THRESHOLD = 80
local MASTERSTRAP_INJECT_NO_READBACK_THRESHOLD = 80
local MASTERSTRAP_REINFORCE_POST_INJECT_PAUSE = 180
local MASTERSTRAP_SAFE_BATCH_THRESHOLD = 180

local function masterstrap_flag_variants_limited(clean, orig, val, max_n)
    max_n = max_n or 3
    local seen, list = {}, {}
    local function add(name)
        if name and name ~= "" and not seen[name] then
            seen[name] = true
            list[#list + 1] = name
        end
    end
    if masterstrap_orig_has_engine_prefix(orig) then
        add(orig)
    else
        add(orig)
        add(clean)
        add("FFlag" .. clean)
        add("DFFlag" .. clean)
        if tonumber(val) ~= nil then
            add("DFInt" .. clean)
            add("FInt" .. clean)
        end
    end
    local out = {}
    for i = 1, math.min(max_n, #list) do
        out[i] = list[i]
    end
    return out
end

-- Ordered variant list (type-aware). Drip uses first N; audit retry uses full list.
local function masterstrap_flag_variants_smart(clean, orig, val)
    local seen, list = {}, {}
    local function add(name)
        if name and name ~= "" and not seen[name] then
            seen[name] = true
            list[#list + 1] = name
        end
    end
    add(orig)
    add(clean)
    local s_val = tostring(val):lower()
    local is_bool = (s_val == "true" or s_val == "false")
    local is_num = tonumber(val) ~= nil
    if is_num then
        add("DFInt" .. clean)
        add("FInt" .. clean)
        add("DFFlag" .. clean)
        add("FFlag" .. clean)
    elseif is_bool then
        add("FFlag" .. clean)
        add("DFFlag" .. clean)
    else
        add("FFlag" .. clean)
        add("DFFlag" .. clean)
    end
    return list
end

local function masterstrap_compute_inject_pacing(total)
    local pacing = {
        drip_wait = 0.012,
        variant_wait = 0.003,
        batch_every = 0,
        batch_pause = 0,
        batch_frames = 0,
        chunk_every = 0,
        chunk_pause = 0,
        verify_limit = 28,
        retry_limit = 24,
        log_stride = 1,
        skip_verify = false,
        drip_max_attempts = 0,
    }
    if total >= 400 then
        pacing.drip_wait = 0.008
        pacing.variant_wait = 0
        pacing.batch_every = 20
        pacing.batch_pause = 0.12
        pacing.batch_frames = 2
        pacing.chunk_every = 60
        pacing.chunk_pause = 0.35
        pacing.verify_limit = 24
        pacing.skip_verify = true
        pacing.log_stride = 20
        pacing.drip_max_attempts = 1
    elseif total >= 200 then
        pacing.drip_wait = 0.035
        pacing.variant_wait = 0.025
        pacing.batch_every = 10
        pacing.batch_pause = 0.12
        pacing.batch_frames = 2
        pacing.chunk_every = 40
        pacing.chunk_pause = 0.35
        pacing.verify_limit = 26
        pacing.skip_verify = true
        pacing.log_stride = 10
        pacing.drip_max_attempts = 2
    elseif total >= 100 then
        pacing.drip_wait = 0.006
        pacing.variant_wait = 0.001
        pacing.batch_every = 24
        pacing.batch_pause = 0.035
        pacing.batch_frames = 1
        pacing.chunk_every = 96
        pacing.chunk_pause = 0.12
        pacing.verify_limit = 28
        pacing.skip_verify = true
        pacing.log_stride = 6
        pacing.drip_max_attempts = 2
    elseif total >= 30 then
        pacing.drip_wait = 0.018
        pacing.batch_every = 15
        pacing.batch_pause = 0.08
        pacing.batch_frames = 1
    end
    if total >= MASTERSTRAP_INJECT_VERIFY_SKIP_THRESHOLD then
        pacing.skip_verify = true
    end
    return pacing
end

local function masterstrap_dedupe_inject_queue(queue)
    local index_by_clean, deduped = {}, {}
    for _, data in ipairs(queue) do
        local clean = data[1]
        local slot = index_by_clean[clean]
        if slot then
            deduped[slot] = data
        else
            deduped[#deduped + 1] = data
            index_by_clean[clean] = #deduped
        end
    end
    return deduped
end

function Masterstrap:ParseCustomFlagsToCatalog(text)
    local catalog = {}
    local stats = { accepted = 0, blocked = 0, rejected = 0 }
    if not text or text == "" then return catalog, stats end

    local function add_entry(key, val)
        if type(key) ~= "string" or key == "" or #key > 160 then
            stats.rejected = stats.rejected + 1
            return
        end
        if not key:match("^[%w_]+$") then
            stats.rejected = stats.rejected + 1
            return
        end
        if self:IsMobileBlockedFlag(key) then
            stats.blocked = stats.blocked + 1
            return
        end
        if val == nil then
            stats.rejected = stats.rejected + 1
            return
        end
        local value_type = type(val)
        if value_type ~= "string" and value_type ~= "number" and value_type ~= "boolean" then
            stats.rejected = stats.rejected + 1
            return
        end
        if val == "null" or val == "" then
            stats.rejected = stats.rejected + 1
            return
        end
        local clean = normalize_flag(key)
        if value_type == "boolean" then
            val = val and "True" or "False"
        elseif value_type == "string" then
            if #val > 2048 then
                stats.rejected = stats.rejected + 1
                return
            end
            if val:lower() == "true" then val = "True"
            elseif val:lower() == "false" then val = "False" end
        end
        catalog[clean] = { val = val, orig = key }
        self.OriginalNames[clean] = key
        stats.accepted = stats.accepted + 1
    end

    -- Decode valid JSON once instead of scanning a 200–500 flag textbox
    -- four times. Pattern parsing remains as a fallback for loose JSON.
    local decoded_ok, decoded = pcall(function()
        return HttpService:JSONDecode(text)
    end)
    if decoded_ok and type(decoded) == "table" then
        for key, val in pairs(decoded) do
            add_entry(key, val)
        end
        return catalog, stats
    end

    for key, val in text:gmatch('"(.-)"%s*:%s*"(.-)"') do
        add_entry(key, val)
    end
    for key, val in text:gmatch('"(.-)"%s*:%s*(%d+)') do
        add_entry(key, tonumber(val))
    end
    for key in text:gmatch('"(.-)"%s*:%s*(true)') do
        add_entry(key, "True")
    end
    for key in text:gmatch('"(.-)"%s*:%s*(false)') do
        add_entry(key, "False")
    end
    return catalog, stats
end

local function masterstrap_get_setfflag_fn()
    if setfflag and type(setfflag) == "function" then return setfflag end
    if set_fflag and type(set_fflag) == "function" then return set_fflag end
    if getgenv and type(getgenv) == "function" then
        local g = getgenv()
        if g then
            if type(g.setfflag) == "function" then return g.setfflag end
            if type(g.set_fflag) == "function" then return g.set_fflag end
        end
    end
    return nil
end

local function masterstrap_get_getfflag_fn()
    if getfflag and type(getfflag) == "function" then return getfflag end
    if get_fflag and type(get_fflag) == "function" then return get_fflag end
    if getgenv and type(getgenv) == "function" then
        local g = getgenv()
        if g then
            if type(g.getfflag) == "function" then return g.getfflag end
            if type(g.get_fflag) == "function" then return g.get_fflag end
        end
    end
    return nil
end

local function masterstrap_try_setfflag_method(method, name, val)
    if not method or type(method) ~= "function" then return false, "unavailable" end
    local ok, result = pcall(function()
        return method(name, val)
    end)
    if not ok then return false, "error" end
    if result == false then
        local s_val = tostring(val):lower()
        local ok2, result2 = pcall(function()
            return method(name, s_val)
        end)
        if ok2 and result2 ~= false then
            result = result2
        end
    end
    if result == false then return false, "rejected" end
    if result == true then return true, "accepted" end
    return true, "submitted"
end

local function masterstrap_typed_value(name, val)
    local s = tostring(val):lower()
    if name:match("^D?FFlag") or s == "true" or s == "false" then
        return (s == "true" or s == "1" or s == "on")
    elseif name:match("^D?FInt") or tonumber(val) ~= nil then
        return tonumber(val) or 0
    else
        return tostring(val)
    end
end

local function masterstrap_setfflag(name, val)
    local fn = masterstrap_get_setfflag_fn()
    if not fn then return false, "unavailable" end
    local typed_val = masterstrap_typed_value(name, val)
    local ok, state = masterstrap_try_setfflag_method(fn, name, typed_val)
    if ok then return ok, state end
    return masterstrap_try_setfflag_method(fn, name, tostring(val))
end

local function masterstrap_getfflag(name)
    local getf = masterstrap_get_getfflag_fn()
    if not getf then return nil end
    local ok, result = pcall(function() return getf(name) end)
    if ok then return result end
    return nil
end

local function masterstrap_verify_flag_applied(name, expected)
    local actual = masterstrap_getfflag(name)
    if actual == nil then return nil end
    return masterstrap_values_match(expected, actual)
end

local function masterstrap_apply_lua_rendering_fallbacks(clean, val)
    if not Masterstrap.System or not Masterstrap.System.UserHasInjected then return end

    local s_v = tostring(val):lower()
    local is_on = (s_v == "true" or s_v == "1" or s_v == "on")
    local num_val = tonumber(val)

    pcall(function()
        local renderSettings = settings():GetService("RenderSettings")
        if (clean == "DebugFRMQualityLevelOverride" or clean == "DFIntDebugFRMQualityLevelOverride") and num_val then
            renderSettings.EditQualityLevel = num_val
            renderSettings.QualityLevel = num_val
            pcall(function() settings():GetService("Rendering").QualityLevel = num_val end)
        end
    end)
    pcall(function()
        if clean == "DebugSkyGray" or clean == "FFlagDebugSkyGray" or clean == "DFFlagDebugSkyGray" or clean == "OptimizerGraySkyEnable" then
            if is_on and Masterstrap.EnableGraySky then
                Masterstrap:EnableGraySky(true)
            elseif not is_on and Masterstrap.DisableGraySky then
                Masterstrap:DisableGraySky()
            end
        end
    end)
    pcall(function()
        if (clean == "DebugTextureManagerSkipMips" and num_val and num_val >= 6) or clean == "DebugDisableOTAMaterialTexture" or clean == "NoTexturesEnable" or clean == "OptimizerNoTexturesEnable" then
            if (is_on or (num_val and num_val >= 6)) and Masterstrap.EnableNoTextures then
                Masterstrap:EnableNoTextures(true)
            end
        end
    end)
    pcall(function()
        if clean == "DebugForceDisableShadows" or clean == "FFlagDebugForceDisableShadows" then
            game:GetService("Lighting").GlobalShadows = not is_on
        end
    end)
    pcall(function()
        if (clean == "RenderShadowIntensity" or clean == "FIntRenderShadowIntensity") and num_val then
            game:GetService("Lighting").ShadowSoftness = num_val
        end
    end)
    pcall(function()
        if (clean == "RenderGrassHeightScaler" or clean == "FintRenderGrassHeightScaler" or clean == "DisableGrass") and num_val then
            workspace.GrassLength = num_val
        end
    end)
    pcall(function()
        if clean == "DebugDisableParticles" or clean == "FFlagDebugDisableParticles" or clean == "OptimizerNoLightsParticlesEnable" then
            if is_on and Masterstrap.EnableNoLightsParticles then
                Masterstrap:EnableNoLightsParticles(true)
            end
        end
    end)
end

local function masterstrap_normalize_orig_flag_for_setfflag(clean, orig, val)
    local name = (orig and orig ~= "") and orig or clean
    if name:match("^D?FFlag") or name:match("^D?FInt") or name:match("^D?FString") or name:match("^D?FLog") then
        return name
    end
    local s_val = tostring(val):lower()
    if s_val == "true" or s_val == "false" then
        return "FFlag" .. clean
    elseif tonumber(val) ~= nil then
        return "DFInt" .. clean
    else
        return "FString" .. clean
    end
end

-- Per-flag inject: drip may cap attempts; large batches never call getfflag.
local function masterstrap_apply_flag_full(clean, val, orig, variant_wait, inject_opts)
    inject_opts = inject_opts or {}
    
    -- Always execute script-level rendering/feature fallbacks first
    masterstrap_apply_lua_rendering_fallbacks(clean, val)

    local variants = {}
    local seen = {}
    local function add_v(name)
        if name and name ~= "" and not seen[name] then
            seen[name] = true
            variants[#variants + 1] = name
        end
    end

    if orig and orig ~= "" then add_v(orig) end
    add_v(clean)

    local s_v = tostring(val):lower()
    local is_bool = (s_v == "true" or s_v == "false" or s_v == "1" or s_v == "0")
    local is_num = tonumber(val) ~= nil

    if is_num then
        add_v("DFInt" .. clean)
        add_v("FInt" .. clean)
        add_v("DFFlag" .. clean)
        add_v("FFlag" .. clean)
    elseif is_bool then
        add_v("FFlag" .. clean)
        add_v("DFFlag" .. clean)
    else
        add_v("FString" .. clean)
        add_v("DFString" .. clean)
    end

    local max_i = math.min(#variants, (inject_opts.max_attempts and inject_opts.max_attempts > 0) and inject_opts.max_attempts or 2)

    for i = 1, max_i do
        local vname = variants[i]
        local native_ok, native_state = masterstrap_setfflag(vname, val)
        if native_ok then
            return true, vname, native_state
        end
    end

    -- If flag belongs to UI registry or has script callback, mark as script_applied success
    if (Masterstrap.Callbacks and Masterstrap.Callbacks[clean]) or (Masterstrap.UIRegistry and Masterstrap.UIRegistry[clean]) then
        return true, clean, "script_applied"
    end

    return false, nil, "rejected"
end

local function masterstrap_read_flag_any(clean, orig, read_opts)
    local variants = masterstrap_flag_name_variants(clean, orig, read_opts)
    for _, vname in ipairs(variants) do
        local actual = masterstrap_getfflag(vname)
        if actual ~= nil then return actual, vname end
    end
    return nil, nil
end

local function masterstrap_is_queue_entry_verified(clean, val, orig)
    local actual = masterstrap_read_flag_any(clean, orig, nil)
    if actual == nil then return false end
    return masterstrap_values_match(val, actual)
end

-- Paced read-back audit (small queues only — full sweep crashes on 500+ getfflag calls).
local function masterstrap_audit_inject_queue(inject_queue, wait_every_n, wait_sec, max_entries)
    if not masterstrap_get_getfflag_fn() then return nil, {} end
    wait_every_n = wait_every_n or 10
    wait_sec = wait_sec or 0.008
    max_entries = max_entries or #inject_queue
    local verified = 0
    local failed_entries = {}
    local limit = math.min(#inject_queue, max_entries)
    for i = 1, limit do
        local data = inject_queue[i]
        local clean, val, orig = data[1], data[2], data[3]
        if masterstrap_is_queue_entry_verified(clean, val, orig) then
            verified = verified + 1
        else
            failed_entries[#failed_entries + 1] = data
        end
        if wait_sec > 0 and i % wait_every_n == 0 then
            masterstrap_inject_yield_frames(1)
            task.wait(wait_sec)
        end
    end
    return verified, failed_entries
end

local function masterstrap_retry_inject_entries(entries, variant_wait, retry_opts, chunk_pause)
    chunk_pause = chunk_pause or 0.12
    for i, data in ipairs(entries) do
        local clean, val, orig = data[1], data[2], data[3]
        masterstrap_apply_flag_full(clean, val, orig, variant_wait, retry_opts)
        if i % 15 == 0 then
            masterstrap_inject_yield_frames(3)
            task.wait(chunk_pause)
        else
            task.wait(math.max(variant_wait or 0.002, 0.01))
        end
    end
end

function Masterstrap:DetectCapabilities()
    local cap = {
        setfflag = false,
        getfflag = false,
        hookfunction = false,
        get_module_base = false,
        setfpscap = false,
        clipboard = false,
        filesystem = false,
        platform = "Unknown",
    }
    cap.setfflag = (masterstrap_get_setfflag_fn() ~= nil)
    cap.getfflag = (masterstrap_get_getfflag_fn() ~= nil)
    cap.hookfunction = (hookfunction ~= nil)
    cap.get_module_base = (get_module_base ~= nil)
    cap.setfpscap = (setfpscap ~= nil)
    cap.clipboard = (setclipboard ~= nil) or (toclipboard ~= nil)
    cap.filesystem = (writefile ~= nil) and (readfile ~= nil)
    pcall(function()
        cap.platform = tostring(game:GetService("UserInputService"):GetPlatform())
    end)
    self.System.Capabilities = cap
    return cap
end

function Masterstrap:GetCapabilitySummary()
    local c = self.System.Capabilities
    if not c or c.platform == nil then
        c = self:DetectCapabilities()
    end
    local hook_state = self.System.IsHooked and "ON" or "OFF"
    return string.format(
        "Hook %s | setfflag:%s getfflag:%s | %s",
        hook_state,
        c.setfflag and "OK" or "NO",
        c.getfflag and "OK" or "NO",
        c.platform
    )
end

function Masterstrap:VerifyInjectedFlags(sample_limit)
    local getf = getfflag or get_fflag or (getgenv and type(getgenv) == "function" and (getgenv().getfflag or getgenv().get_fflag))
    if not getf then return nil end

    sample_limit = sample_limit or 30
    local verified, failed, checked = 0, 0, 0
    local failed_names = {}

    for clean_name, val in pairs(self.NativeFlags) do
        if checked >= sample_limit then break end
        local orig = self.OriginalNames[clean_name]
        local read_opts = nil
        local actual = masterstrap_read_flag_any(clean_name, orig, read_opts)
        if actual ~= nil then
            checked = checked + 1
            if masterstrap_values_match(val, actual) then
                verified = verified + 1
            else
                failed = failed + 1
                failed_names[#failed_names + 1] = clean_name
            end
        end
    end

    return { checked = checked, verified = verified, failed = failed, failed_names = failed_names }
end

function Masterstrap:TrackConnection(conn)
    if not conn then return nil end
    local sys = self.System
    if not sys then return conn end
    sys.Connections = sys.Connections or {}
    table.insert(sys.Connections, conn)
    return conn
end

function Masterstrap:TrackPersistentConnection(conn)
    if not conn then return nil end
    local sys = self.System
    if not sys then return conn end
    sys.PersistentConnections = sys.PersistentConnections or {}
    table.insert(sys.PersistentConnections, conn)
    return conn
end

function Masterstrap:Shutdown(opts)
    opts = opts or {}
    if opts.preserve_effects == true then
        pcall(function() self:SaveToDisk() end)
        pcall(function() self:SaveBackgroundStateToEnv() end)
        pcall(function() self:WriteRejoinSessionFile() end)
        pcall(function()
            if self.UI and self.UI.ScreenGui then self.UI.ScreenGui:Destroy() end
            if self.UI and self.UI.TopHUD then self.UI.TopHUD:Destroy() end
            if self.UI then self.UI.ScreenGui = nil self.UI.TopHUD = nil end
        end)
        local sys = self.System
        if sys then
            local cons = sys.Connections or {}
            for i = #cons, 1, -1 do
                pcall(function() cons[i]:Disconnect() end)
                cons[i] = nil
            end
            sys.IsRunning = false
            sys._lifecycleConnected = false
        end
        pcall(function()
            local g = getgenv and getgenv()
            if g then g.MasterstrapVisualHolder = self end
        end)
        return
    end
    if opts.hard == false then
        self:CloseUI()
        return
    end
    local sys = self.System
    if not sys or not sys.IsRunning then return end
    -- Cancel an in-flight drip before a replacement bridge instance starts.
    sys.CurrentInjectId = (sys.CurrentInjectId or 0) + 1
    sys.IsInjecting = false
    pcall(function() self:DisableNoTextures() end)
    pcall(function() self:DisableNoMeshes() end)
    pcall(function() self:DisableLowTextureSky() end)
    pcall(function() self:DisableGraySky() end)
    pcall(function() self:DisableNoLightsParticles() end)
    pcall(function() self:DisableTerrainWaterOptimize() end)
    pcall(function() self:DisableVulkanRenderer() end)
    pcall(function() self:ApplyOptimizerFpsUnlock(false) end)
    pcall(function() self:ApplyOptimizerPresetPotato(false) end)
    pcall(function() self:ApplyOptimizerPresetMega(false) end)
    pcall(function() self:ApplyOptimizerPresetUltra(false) end)
    pcall(function() self:ApplyOptimizerMegaAntiFreeze(false) end)
    pcall(function() self:ApplyOptimizerMegaAntiLag(false) end)
    pcall(function() self:ApplyOptimizerMegaFpsBoost(false) end)
    sys.IsRunning = false
    sys._lifecycleConnected = false
    local cons = sys.Connections or {}
    for i = #cons, 1, -1 do
        pcall(function() cons[i]:Disconnect() end)
        cons[i] = nil
    end
    local pcons = sys.PersistentConnections or {}
    for i = #pcons, 1, -1 do
        pcall(function() pcons[i]:Disconnect() end)
        pcons[i] = nil
    end
    pcall(function() if self.UI and self.UI.ScreenGui then self.UI.ScreenGui:Destroy() end end)
    pcall(function() if self.UI and self.UI.TopHUD then self.UI.TopHUD:Destroy() end end)
    local env = getgenv and getgenv()
    if env then
        env.MasterstrapBackgroundActive = false
        if env.MasterstrapInstance == self then
            env.MasterstrapInstance = nil
        end
    end
end

function Masterstrap:SaveBackgroundStateToEnv()
    pcall(function()
        local g = getgenv and getgenv()
        if not g then return end
        g.MasterstrapBackgroundActive = true
        g.MasterstrapBackgroundFlags = {}
        for k, v in pairs(self.ActiveFlags) do
            g.MasterstrapBackgroundFlags[k] = v
        end
        g.MasterstrapNativeFlagsSnapshot = {}
        for k, v in pairs(self.NativeFlags or {}) do
            g.MasterstrapNativeFlagsSnapshot[k] = v
        end
        g.MasterstrapInstance = self
    end)
end

function Masterstrap:CloseUI()
    pcall(function() self:SaveToDisk() end)
    pcall(function() self:SaveBackgroundStateToEnv() end)
    pcall(function() self:WriteRejoinSessionFile() end)
    pcall(function()
        if self.UI and self.UI.ScreenGui then
            self.UI.ScreenGui:Destroy()
            self.UI.ScreenGui = nil
        end
    end)
    pcall(function()
        if self.UI and self.UI.TopHUD then
            self.UI.TopHUD:Destroy()
            self.UI.TopHUD = nil
        end
    end)
    pcall(function() self:SetTopHUDVisible(false) end)
    if self.System then
        self.System.UIClosed = true
    end
    pcall(function() self:Log("UI closed — optimizer & injected flags remain active.") end)
end

function Masterstrap:WriteRejoinSessionFile()
    if not writefile then return false end
    self:RebuildUIForcedFlags()
    local native_count = masterstrap_count_table_entries(self.NativeFlags)
    local payload = {
        AutoInject = true,
        PendingExecute = true,
        HasInjected = (self.System.LastInjectFinish ~= nil),
        ActiveFlags = self:BuildPersistedActiveFlags(),
        CustomBox = tostring(self.ActiveFlags["_CustomBox"] or self.CustomBoxData or ""),
        UIForcedFlags = {},
        NativeFlags = {},
        Timestamp = tonumber(os.time()) or 0,
    }
    for k, v in pairs(self.UIForcedFlags or {}) do
        payload.UIForcedFlags[k] = v
    end
    -- Large catalogs: avoid JSON bloat / encode failure — CustomBox + UIForcedFlags is enough
    if native_count < MASTERSTRAP_LARGE_CATALOG_THRESHOLD then
        for k, v in pairs(self.NativeFlags or {}) do
            payload.NativeFlags[k] = v
        end
    end
    local ok, blob = pcall(function() return HttpService:JSONEncode(payload) end)
    if not ok or not blob then return false end
    pcall(function() writefile(REJOIN_SESSION_FILE, blob) end)
    return true
end

function Masterstrap:MarkRejoinSessionComplete()
    if not writefile then return end
    pcall(function()
        local sess = self:ReadRejoinSessionFile() or {}
        sess.PendingExecute = false
        sess.AutoInject = true
        sess.HasInjected = true
        sess.Timestamp = tonumber(os.time()) or 0
        local ok, blob = pcall(function() return HttpService:JSONEncode(sess) end)
        if ok and blob then writefile(REJOIN_SESSION_FILE, blob) end
    end)
end

function Masterstrap:ReadRejoinSessionFile()
    if not readfile or not isfile or not isfile(REJOIN_SESSION_FILE) then return nil end
    local ok, content = pcall(readfile, REJOIN_SESSION_FILE)
    if not ok or not content or content == "" then return nil end
    local decoded_ok, decoded = pcall(function() return HttpService:JSONDecode(content) end)
    if decoded_ok and type(decoded) == "table" then return decoded end
    return nil
end

function Masterstrap:ClearRejoinSessionFile()
    if not writefile then return end
    pcall(function()
        if delfile and isfile and isfile(REJOIN_SESSION_FILE) then
            delfile(REJOIN_SESSION_FILE)
        else
            writefile(REJOIN_SESSION_FILE, "{}")
        end
    end)
end

function Masterstrap:RestoreBackgroundStateFromEnv()
    local g = getgenv and getgenv()
    if not g then return false end
    local flags = g.MasterstrapBackgroundFlags or g.MasterstrapSessionInjectedFlags
    if type(flags) ~= "table" then return false end
    for k, v in pairs(flags) do
        self.ActiveFlags[k] = v
    end
    if type(g.MasterstrapNativeFlagsSnapshot) == "table" then
        self.NativeFlags = {}
        for k, v in pairs(g.MasterstrapNativeFlagsSnapshot) do
            self.NativeFlags[k] = v
        end
    end
    if type(g.MasterstrapUIForcedFlagsSnapshot) == "table" then
        self.UIForcedFlags = {}
        for k, v in pairs(g.MasterstrapUIForcedFlagsSnapshot) do
            self.UIForcedFlags[k] = v
        end
    end
    if g.MasterstrapSessionCustomBox then
        self.ActiveFlags["_CustomBox"] = g.MasterstrapSessionCustomBox
        self.CustomBoxData = g.MasterstrapSessionCustomBox
    end
    return true
end

function Masterstrap:InstallPersistentDaemon()
    local g = getgenv and getgenv()
    if not g or g.MasterstrapDaemonActive then return end
    g.MasterstrapDaemonActive = true
    task.spawn(function()
        local last_job = tostring(game.JobId or "")
        while true do
            task.wait(1.5)
            if not self.System or not self.System.IsRunning then
                task.wait(2)
            else
                local job = tostring(game.JobId or "")
                if job ~= "" and job ~= last_job then
                    last_job = job
                    if self.System._rejoinInjectScheduled or self.System.IsInjecting then
                        continue
                    end
                    task.wait(2.5)
                    pcall(function() self:SaveRejoinSessionState() end)
                    pcall(function() self:ApplyUIForcedToNativeFlags() end)
                    pcall(function() self:InitializeHook(true) end)
                    pcall(function() self:SyncVisualStripFromFlags() end)
                    if self.System.AccessGranted and not self.System.IsInjecting and self.System.UserHasInjected then
                        pcall(function() self:InjectAll() end)
                    end
                end
            end
        end
    end)
end

function Masterstrap:SetupInjectLifecycle()
    if self.System._lifecycleConnected then return end
    self.System._lifecycleConnected = true
    pcall(function() self:InstallPersistentDaemon() end)

    local function rearm_hook()
        task.wait(0.5)
        pcall(function() self:ApplyUIForcedToNativeFlags() end)
        pcall(function() self:InitializeHook(true) end)
        if self.System and self.System.UserHasInjected then
            pcall(function() self:SyncVisualStripFromFlags() end)
            pcall(function() self:ReinforceUIForcedFlagsOnly() end)
        end
        if self.NativeFlags and next(self.NativeFlags) and self.System and self.System.UserHasInjected then
            task.spawn(function()
                for clean_name, val in pairs(self.NativeFlags) do
                    if self.UIForcedFlags and self.UIForcedFlags[clean_name] ~= nil then
                        continue
                    end
                    if self.UIRegistry[clean_name] or masterstrap_should_reinforce_flag(clean_name, false) then
                        local orig = self.OriginalNames[clean_name]
                        masterstrap_apply_flag_full(clean_name, tostring(val), orig, 0, {
                            skip_verify = true,
                            max_attempts = 3,
                        })
                    end
                end
            end)
        end
    end

    pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        self:TrackPersistentConnection(lp.CharacterAdded:Connect(function()
            task.spawn(rearm_hook)
        end))
    end)

    pcall(function()
        local last_job = game.JobId
        task.spawn(function()
            while self.System.IsRunning do
                task.wait(1.25)
                if game.JobId ~= last_job then
                    last_job = game.JobId
                    task.spawn(rearm_hook)
                end
            end
        end)
    end)

    -- Persistent Background Reinforcer: throttled for large catalogs (avoids 500× getfflag every 10s)
    pcall(function()
        task.spawn(function()
            while self.System.IsRunning do
                local native_count = masterstrap_count_table_entries(self.NativeFlags)
                task.wait(masterstrap_reinforce_interval(native_count))
                local paused_until = self.System.ReinforcerPausedUntil
                local is_paused = paused_until and os.time() < paused_until
                if is_paused then
                    -- Large inject pauses custom readback — UI forced flags still reinforced every cycle
                    pcall(function() self:ReinforceUIForcedFlagsOnly() end)
                elseif not self.System.IsInjecting and self.NativeFlags and self.System.UserHasInjected then
                    native_count = masterstrap_count_table_entries(self.NativeFlags)
                    local large_catalog = native_count >= MASTERSTRAP_LARGE_CATALOG_THRESHOLD
                    local re_inject_needed = {}
                    for clean_name, val in pairs(self.NativeFlags) do
                        if masterstrap_should_reinforce_flag(clean_name, large_catalog) then
                            local orig = self.OriginalNames[clean_name]
                            local read_opts = masterstrap_apply_opts_for_entry(clean_name, orig, false)
                            local current = masterstrap_read_flag_any(clean_name, orig, read_opts)
                            if current ~= nil and tostring(current) ~= tostring(val) then
                                re_inject_needed[#re_inject_needed + 1] = { clean_name, val }
                            end
                        end
                    end
                    if #re_inject_needed > 0 then
                        local max_apply = large_catalog and MASTERSTRAP_REINFORCE_MAX_PER_CYCLE or #re_inject_needed
                        -- Re-enforce im lặng (Build 027): không spam Diagnostics Console
                        for i = 1, math.min(#re_inject_needed, max_apply) do
                            local item = re_inject_needed[i]
                            local clean, val = item[1], item[2]
                            local orig = self.OriginalNames[clean]
                            masterstrap_apply_flag_full(clean, tostring(val), orig, 0, { skip_verify = true, max_variants = 3 })
                        end
                    end
                end
            end
        end)
    end)
end

function Masterstrap:IsUIFlagToggle(clean_name)
    local registry = self.UIRegistry[clean_name]
    if not registry then return false end
    for _, ui in ipairs(registry) do
        if ui.Type == "Toggle" then return true end
    end
    return false
end

-- UI tab flags: toggles only when ON; inputs/sliders when user has a value selected.
function Masterstrap:ShouldInjectUIFlag(clean_name)
    if not self.UIRegistry[clean_name] then return false end
    local val = self.ActiveFlags[clean_name]
    if val == nil then return false end

    if clean_name == "TextureCompositorActiveJobs" then
        return val == 3 or val == "3"
    end

    if clean_name == "DebugFRMQualityLevelOverride" or clean_name == "DFIntDebugFRMQualityLevelOverride" then
        local n = tonumber(val)
        return n ~= nil and n <= 1
    end

    if clean_name == "DebugTextureManagerSkipMips" or clean_name == "FIntDebugTextureManagerSkipMips" then
        local n = tonumber(val)
        return n ~= nil and n >= 6
    end

    if clean_name == "DebugLimitMinTextureResolutionWhenSkipMips" then
        local n = tonumber(val)
        return n ~= nil and n > 0
    end

    if clean_name == "RenderShadowIntensity" or clean_name == "FIntRenderShadowIntensity" then
        local n = tonumber(val)
        return n ~= nil and n == 0
    end

    if clean_name == "RenderGrassHeightScaler" or clean_name == "FintRenderGrassHeightScaler" then
        local n = tonumber(val)
        return n ~= nil and n == 0
    end

    if self:IsUIFlagToggle(clean_name) then
        return self:IsFlagToggleOn(clean_name)
    end

    if clean_name == normalize_flag("StretchResolution") then
        return self:IsStretchResolutionEnabled()
    end

    local registry = self.UIRegistry[clean_name]
    for _, ui in ipairs(registry) do
        if ui.Type == "Input" then
            return tostring(val) ~= ""
        end
        if ui.Type == "Slider" then
            return true
        end
    end
    return true
end

function Masterstrap:BuildUIInjectQueue()
    local queue = {}
    local added = {}

    local function add_ui_flag(clean_name, val, orig)
        if not added[clean_name] then
            added[clean_name] = true
            queue[#queue + 1] = { clean_name, tostring(val), orig, false }
        end
    end

    for clean_name, _ in pairs(self.UIRegistry) do
        if self:ShouldInjectUIFlag(clean_name) then
            local val = self.ActiveFlags[clean_name]
            local orig = self.OriginalNames[clean_name]
            add_ui_flag(clean_name, val, orig)
        end
    end

    -- Explicitly add underlying Roblox FastFlags for mapped UI feature toggles
    if self:IsFlagToggleOn("OptimizerGraySkyEnable") or self:IsFlagToggleOn("GraySkyEnable") then
        add_ui_flag("DebugSkyGray", "True", "FFlagDebugSkyGray")
    end

    if self:IsFlagToggleOn("OptimizerNoTexturesEnable") or self:IsFlagToggleOn("NoTexturesEnable") then
        add_ui_flag("DebugDisableOTAMaterialTexture", "True", "FFlagDebugDisableOTAMaterialTexture")
        add_ui_flag("DebugTextureManagerSkipMips", "8", "FIntDebugTextureManagerSkipMips")
    end

    if self:IsFlagToggleOn("OptimizerNoLightsParticlesEnable") or self:IsFlagToggleOn("Shadows") then
        add_ui_flag("DebugForceDisableShadows", "True", "FFlagDebugForceDisableShadows")
        add_ui_flag("RenderShadowIntensity", "0", "FIntRenderShadowIntensity")
    end

    if self:IsFlagToggleOn("OptimizerNoLightsParticlesEnable") or self:IsFlagToggleOn("NoLightsParticlesEnable") then
        add_ui_flag("DebugDisableParticles", "True", "FFlagDebugDisableParticles")
    end

    if self:IsFlagToggleOn("DisplayFPS") then
        add_ui_flag("DebugDisplayFPS", "True", "FFlagDebugDisplayFPS")
    end

    if self:IsFlagToggleOn("OptimizerUltraMode") then
        add_ui_flag("DebugFRMQualityLevelOverride", "1", "DFIntDebugFRMQualityLevelOverride")
    end

    if self:IsFlagToggleOn("OptimizerFpsUnlock") then
        add_ui_flag("TaskSchedulerTargetFps", "999", "DFIntTaskSchedulerTargetFps")
        add_ui_flag("FRMMaxFPS", "999", "FIntFRMMaxFPS")
    end

    if self:IsFlagToggleOn("DisableGrass") then
        add_ui_flag("RenderGrassHeightScaler", "0", "FIntRenderGrassHeightScaler")
    end

    if self:IsFlagToggleOn("DesyncToggle") or self:IsFlagToggleOn("Desync") then
        add_ui_flag("ClampIncomingReplicationLag", "True", "DFFlagClampIncomingReplicationLag")
        add_ui_flag("ReplicationLagCompensation", "1", "DFIntReplicationLagCompensation")
        add_ui_flag("ClientPacketMaxDelayMs", "1", "DFIntClientPacketMaxDelayMs")
        add_ui_flag("NetworkLatencyTolerance", "1", "DFIntNetworkLatencyTolerance")
        add_ui_flag("DataSenderRate", "38760", "DFIntDataSenderRate")
        add_ui_flag("S2PhysicsSenderRate", "38760", "DFIntS2PhysicsSenderRate")
    end

    table.sort(queue, function(a, b)
        local pa = masterstrap_flag_priority(a[1])
        local pb = masterstrap_flag_priority(b[1])
        if pa ~= pb then return pa < pb end
        return a[1] < b[1]
    end)
    return masterstrap_dedupe_inject_queue(queue)
end

local function masterstrap_custom_value_matches_prefix(orig, val)
    if type(orig) ~= "string" or orig == "" then return true end
    local lower_value = tostring(val):lower()
    if orig:match("^D?FFlag") then
        return lower_value == "true" or lower_value == "false"
    end
    if orig:match("^D?FInt") then
        return tonumber(val) ~= nil
    end
    if orig:match("^D?FString") then
        return type(val) == "string"
    end
    return true
end

function Masterstrap:GetEngineFlagUIOverride(json_key)
    if not json_key or type(json_key) ~= "string" then return nil, nil end
    local clean = normalize_flag(json_key)

    -- Mapped UI feature toggles (FORCE UI TOGGLES OVER TEXTBOX CUSTOM INPUTS)
    if self:IsFlagToggleOn("OptimizerUltraMode") then
        if clean == "DebugFRMQualityLevelOverride" or clean == "DFIntDebugFRMQualityLevelOverride" then return 1, "1" end
    end

    if self:IsFlagToggleOn("OptimizerNoLightsParticlesEnable") or self:IsFlagToggleOn("Shadows") then
        if clean == "DebugForceDisableShadows" or clean == "FFlagDebugForceDisableShadows" then return true, "True" end
        if clean == "RenderShadowIntensity" or clean == "FIntRenderShadowIntensity" then return 0, "0" end
    end

    if self:IsFlagToggleOn("OptimizerNoLightsParticlesEnable") or self:IsFlagToggleOn("NoLightsParticlesEnable") then
        if clean == "DebugDisableParticles" or clean == "FFlagDebugDisableParticles" then return true, "True" end
    end

    if self:IsFlagToggleOn("DisableGrass") then
        if clean:find("GrassDistance") or clean:find("GrassDetail") or clean:find("GrassHeight") then return 0, "0" end
    end

    if self:IsFlagToggleOn("OptimizerNoTexturesEnable") or self:IsFlagToggleOn("NoTexturesEnable") then
        if clean == "DebugDisableOTAMaterialTexture" or clean == "FFlagDebugDisableOTAMaterialTexture" then return true, "True" end
        if clean == "RenderUseTextureManager224" or clean == "FFlagRenderUseTextureManager224" then return false, "False" end
        if clean == "TextureQualityOverride" or clean == "DFIntTextureQualityOverride" then return 0, "0" end
        if clean == "TextureQualityOverrideEnabled" or clean == "DFFlagTextureQualityOverrideEnabled" then return true, "True" end
        if clean == "DebugTextureManagerSkipMips" or clean == "FIntDebugTextureManagerSkipMips" or clean == "DebugLimitMinTextureResolutionWhenSkipMips" then return 8, "8" end
    end

    if self:IsFlagToggleOn("DesyncToggle") or self:IsFlagToggleOn("Desync") then
        if clean == "DesyncToggle" then return true, "True" end
        if clean == "ClampIncomingReplicationLag" or clean == "DFFlagClampIncomingReplicationLag" then return true, "True" end
        if clean == "ReplicationLagCompensation" or clean == "DFIntReplicationLagCompensation" then return 1, "1" end
        if clean == "ClientPacketMaxDelayMs" or clean == "DFIntClientPacketMaxDelayMs" then return 1, "1" end
        if clean == "NetworkLatencyTolerance" or clean == "DFIntNetworkLatencyTolerance" then return 1, "1" end
        if clean == "DataSenderRate" or clean == "DFIntDataSenderRate" or clean == "FIntDataSenderRate" then return 38760, "38760" end
        if clean == "S2PhysicsSenderRate" or clean == "DFIntS2PhysicsSenderRate" or clean == "FIntS2PhysicsSenderRate" then return 38760, "38760" end
    end

    if self:IsFlagToggleOn("OptimizerGraySkyEnable") or self:IsFlagToggleOn("GraySkyEnable") then
        if clean == "DebugSkyGray" or clean == "FFlagDebugSkyGray" or clean == "DFFlagDebugSkyGray" then return true, "True" end
    end

    if self:IsFlagToggleOn("DisplayFPS") then
        if clean == "DebugDisplayFPS" or clean == "FFlagDebugDisplayFPS" then return true, "True" end
    end

    if self:IsFlagToggleOn("OptimizerFpsUnlock") then
        if clean == "TaskSchedulerTargetFps" or clean == "DFIntTaskSchedulerTargetFps" then return 999, "999" end
        if clean == "FRMMaxFPS" or clean == "FIntFRMMaxFPS" then return 999, "999" end
        if clean == "TaskSchedulerLimitTargetFpsToScreen" or clean == "FFlagTaskSchedulerLimitTargetFpsToScreen" then return false, "False" end
        if clean == "VariableMaxFpsEnabled" or clean == "DFFlagVariableMaxFpsEnabled" then return true, "True" end
    end

    if self:IsFlagToggleOn("OptimizerNoMeshesEnable") or self:IsFlagToggleOn("NoMeshesEnable") then
        if clean == "CreateMeshPartAtRuntime" or clean == "DFFlagCreateMeshPartAtRuntime" then return false, "False" end
    end

    -- Direct UI Toggle check
    if self:IsUIFlagToggle(clean) and self:IsFlagToggleOn(clean) then
        return true, "True"
    end

    -- Direct UI Flag match
    local direct_val = self.ActiveFlags[clean] or self.ActiveFlags[json_key]
    if direct_val ~= nil then
        local s_val = tostring(direct_val):lower()
        if s_val == "true" or s_val == "1" or s_val == "on" then
            return true, "True"
        elseif s_val == "false" or s_val == "0" or s_val == "off" then
            return false, "False"
        elseif tonumber(direct_val) ~= nil then
            return tonumber(direct_val), tostring(direct_val)
        end
    end

    return nil, nil
end

function Masterstrap:BuildCustomInjectQueue()
    local queue = {}
    local skipped_invalid = 0
    local skipped_ui_managed = 0
    for clean, entry in pairs(self.InjectCatalog or {}) do
        -- Built-in UI toggles inject in phase 2; TextBox is for extra mobile flags only
        if self.UIRegistry and self.UIRegistry[clean] and self:ShouldInjectUIFlag(clean) then
            skipped_ui_managed = skipped_ui_managed + 1
        else
            local val_to_use = entry.val
            local override_val_native, override_val_str = self:GetEngineFlagUIOverride(entry.orig or clean)
            if override_val_str ~= nil then
                val_to_use = override_val_str
            end
            if masterstrap_custom_value_matches_prefix(entry.orig, val_to_use) then
                queue[#queue + 1] = { clean, tostring(val_to_use), entry.orig, true }
            else
                skipped_invalid = skipped_invalid + 1
            end
        end
    end
    if self.System then
        self.System.LastCustomInjectSkipStats = {
            invalid = skipped_invalid,
            ui_managed = skipped_ui_managed,
        }
    end
    table.sort(queue, function(a, b)
        local pa = masterstrap_flag_priority(a[1])
        local pb = masterstrap_flag_priority(b[1])
        if pa ~= pb then return pa < pb end
        return a[1] < b[1]
    end)
    return masterstrap_dedupe_inject_queue(queue), skipped_invalid
end

function Masterstrap:IsFlagToggleOn(clean)
    local val = self.ActiveFlags[clean]
    if val == nil and type(clean) == "string" then
        val = self.ActiveFlags[normalize_flag(clean)]
    end
    if val == nil then return false end
    local s = tostring(val):lower()
    return s == "true" or s == "1" or s == "on"
end

local function masterstrap_skip_visual_inst(inst)
    local p = inst
    while p do
        if p:IsA("ScreenGui") or p:IsA("BillboardGui") or p:IsA("SurfaceGui") or p:IsA("LayerCollector") then
            return true
        end
        p = p.Parent
    end
    return false
end

local function masterstrap_show_optimizer_toast(title, subtitle, stack_index)
    stack_index = stack_index or 0
    pcall(function()
        local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        local sg = Instance.new("ScreenGui")
        sg.Name = "MasterstrapNotification_" .. tostring(os.clock())
        sg.ResetOnSpawn = false
        sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        sg.DisplayOrder = 9999
        sg.Parent = pg

        local card = Instance.new("Frame", sg)
        card.AnchorPoint = Vector2.new(1, 1)
        card.Position = UDim2.new(1, -20, 1, -20 - (stack_index * 68))
        card.Size = UDim2.new(0, 310, 0, 60)
        card.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
        card.BackgroundTransparency = 0.15
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)

        local stroke = Instance.new("UIStroke", card)
        stroke.Color = Color3.fromRGB(45, 45, 50)
        stroke.Thickness = 1
        stroke.Transparency = 0.4

        -- Logo Frame / Image Icon
        local logoImg = Instance.new("ImageLabel", card)
        logoImg.Size = UDim2.new(0, 42, 0, 42)
        logoImg.Position = UDim2.new(0, 9, 0.5, -21)
        logoImg.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
        logoImg.BackgroundTransparency = 0.3
        logoImg.BorderSizePixel = 0
        logoImg.ScaleType = Enum.ScaleType.Fit
        Instance.new("UICorner", logoImg).CornerRadius = UDim.new(0, 8)

        local logoLbl = Instance.new("TextLabel", logoImg)
        logoLbl.Size = UDim2.new(1, 0, 1, 0)
        logoLbl.BackgroundTransparency = 1
        logoLbl.Font = Enum.Font.GothamBold
        logoLbl.TextSize = 20
        logoLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        logoLbl.Text = "M"

        -- Load Masterstrap Logo Image (using the same Asset ID as MiniLogo bubble)
        task.spawn(function()
            pcall(function()
                logoImg.Image = "rbxthumb://type=Asset&id=103107746630945&w=150&h=150"
                logoImg.BackgroundTransparency = 1
                if logoLbl then logoLbl:Destroy() end
            end)
            if not logoImg.Image or logoImg.Image == "" then
                pcall(function()
                    logoImg.Image = "rbxassetid://103107746630945"
                    logoImg.BackgroundTransparency = 1
                    if logoLbl then logoLbl:Destroy() end
                end)
            end
        end)

        -- Title Label
        local titleLbl = Instance.new("TextLabel", card)
        titleLbl.Size = UDim2.new(1, -62, 0, 22)
        titleLbl.Position = UDim2.new(0, 58, 0, 10)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.TextSize = 15
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        titleLbl.Text = title or "Masterstrap"

        -- Subtitle Label
        local subLbl = Instance.new("TextLabel", card)
        subLbl.Size = UDim2.new(1, -62, 0, 18)
        subLbl.Position = UDim2.new(0, 58, 0, 31)
        subLbl.BackgroundTransparency = 1
        subLbl.Font = Enum.Font.Gotham
        subLbl.TextSize = 12
        subLbl.TextXAlignment = Enum.TextXAlignment.Left
        subLbl.TextColor3 = Color3.fromRGB(150, 150, 155)
        subLbl.Text = subtitle or ""

        task.delay(4.0, function()
            pcall(function()
                local TweenService = game:GetService("TweenService")
                local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                TweenService:Create(card, info, { BackgroundTransparency = 1 }):Play()
                TweenService:Create(stroke, info, { Transparency = 1 }):Play()
                TweenService:Create(titleLbl, info, { TextTransparency = 1 }):Play()
                TweenService:Create(subLbl, info, { TextTransparency = 1 }):Play()
                if logoLbl and logoLbl.Parent then TweenService:Create(logoLbl, info, { TextTransparency = 1 }):Play() end
                TweenService:Create(logoImg, info, { ImageTransparency = 1, BackgroundTransparency = 1 }):Play()
                task.wait(0.36)
                sg:Destroy()
            end)
        end)
    end)
end

function Masterstrap:ShowOptimizerToast(title, subtitle, stack_index)
    masterstrap_show_optimizer_toast(title, subtitle, stack_index)
end

-- MEGA ULTRA v5.0 — Boost FPS section (FPS BOOST / ANTI LAG / ANTI FREEZE)
local MEGA_BOOST_LFX = {
    "BloomEffect", "BlurEffect", "ColorCorrectionEffect",
    "DepthOfFieldEffect", "SunRaysEffect",
}
local MEGA_BOOST_EFF = {
    "ParticleEmitter", "Fire", "Smoke", "Sparkles",
    "Beam", "Trail", "Decal", "Texture",
    "SelectionBox", "SelectionSphere", "BillboardGui",
}

function Masterstrap:GetMegaBoostState()
    local vs = self.System.VisualStrip
    if not vs.megaBoost then
        vs.megaBoost = {
            fpsBoost = false, antiLag = false, antiFreeze = false,
            boostRestored = {}, conAntiLag = nil, conAntiFreeze = nil,
            savedBoostLighting = nil, savedBoostQuality = nil, savedCameraMaxDist = nil,
        }
    end
    return vs.megaBoost
end

function Masterstrap:MegaBoostPushRestore(mb, obj, prop, old)
    table.insert(mb.boostRestored, { obj = obj, prop = prop, old = old })
end

function Masterstrap:MegaBoostRestoreWhere(mb, matchFn)
    for i = #mb.boostRestored, 1, -1 do
        local r = mb.boostRestored[i]
        if r.obj and matchFn(r.obj) then
            pcall(function() r.obj[r.prop] = r.old end)
            table.remove(mb.boostRestored, i)
        end
    end
end

function Masterstrap:ApplyOptimizerMegaFpsBoost(on)
    local mb = self:GetMegaBoostState()
    local lighting = game:GetService("Lighting")
    if on then
        mb.fpsBoost = true
        pcall(function()
            local gs = UserSettings():GetService("UserGameSettings")
            if mb.savedBoostQuality == nil then
                mb.savedBoostQuality = gs.SavedQualityLevel
            end
            gs.SavedQualityLevel = Enum.QualityLevel.Level01
        end)
        if not mb.savedBoostLighting then
            mb.savedBoostLighting = {
                GlobalShadows = lighting.GlobalShadows,
                Brightness = lighting.Brightness,
                Ambient = lighting.Ambient,
                EnvDiff = lighting.EnvironmentDiffuseScale,
                EnvSpec = lighting.EnvironmentSpecularScale,
            }
        end
        lighting.GlobalShadows = false
        lighting.Brightness = 0.7
        lighting.Ambient = Color3.fromRGB(70, 70, 70)
        lighting.EnvironmentDiffuseScale = 0
        lighting.EnvironmentSpecularScale = 0
        for _, v in ipairs(lighting:GetDescendants()) do
            for _, cls in ipairs(MEGA_BOOST_LFX) do
                if v:IsA(cls) and v.Enabled then
                    self:MegaBoostPushRestore(mb, v, "Enabled", v.Enabled)
                    pcall(function() v.Enabled = false end)
                    break
                end
            end
        end
    else
        mb.fpsBoost = false
        pcall(function()
            if mb.savedBoostQuality ~= nil then
                UserSettings():GetService("UserGameSettings").SavedQualityLevel = mb.savedBoostQuality
                mb.savedBoostQuality = nil
            end
        end)
        if mb.savedBoostLighting then
            local o = mb.savedBoostLighting
            lighting.GlobalShadows = o.GlobalShadows
            lighting.Brightness = o.Brightness
            lighting.Ambient = o.Ambient
            lighting.EnvironmentDiffuseScale = o.EnvDiff
            lighting.EnvironmentSpecularScale = o.EnvSpec
            mb.savedBoostLighting = nil
        end
        self:MegaBoostRestoreWhere(mb, function(o)
            for _, cls in ipairs(MEGA_BOOST_LFX) do
                if o:IsA(cls) then return true end
            end
            return false
        end)
    end
end

function Masterstrap:MegaBoostDisableEffObj(mb, inst)
    for _, cls in ipairs(MEGA_BOOST_EFF) do
        if inst:IsA(cls) then
            local p = (inst:IsA("Decal") or inst:IsA("Texture")) and "Transparency" or "Enabled"
            local bad = p == "Transparency" and 1 or false
            if inst[p] ~= bad then
                self:MegaBoostPushRestore(mb, inst, p, inst[p])
                pcall(function() inst[p] = bad end)
            end
            break
        end
    end
end

function Masterstrap:ApplyOptimizerMegaAntiLag(on)
    local mb = self:GetMegaBoostState()
    local ws = workspace
    if on then
        mb.antiLag = true
        for _, v in ipairs(ws:GetDescendants()) do
            self:MegaBoostDisableEffObj(mb, v)
        end
        if not mb.conAntiLag then
            mb.conAntiLag = ws.DescendantAdded:Connect(function(v)
                task.defer(function()
                    if mb.antiLag then self:MegaBoostDisableEffObj(mb, v) end
                end)
            end)
            self:TrackPersistentConnection(mb.conAntiLag)
        end
    else
        mb.antiLag = false
        if mb.conAntiLag then
            pcall(function() mb.conAntiLag:Disconnect() end)
            mb.conAntiLag = nil
        end
        self:MegaBoostRestoreWhere(mb, function(o)
            for _, cls in ipairs(MEGA_BOOST_EFF) do
                if o:IsA(cls) then return true end
            end
            return false
        end)
    end
end

function Masterstrap:ApplyOptimizerMegaAntiFreeze(on)
    local mb = self:GetMegaBoostState()
    local cam = workspace.CurrentCamera
    local ws = workspace
    if on then
        mb.antiFreeze = true
        pcall(function()
            if cam and mb.savedCameraMaxDist == nil then
                mb.savedCameraMaxDist = cam.MaxDistance
            end
            if cam then cam.MaxDistance = 512 end
        end)
        pcall(function()
            ws.StreamingMinRadius = 64
            ws.StreamingTargetRadius = 128
        end)
        if not mb.conAntiFreeze then
            local budget = 0
            mb.conAntiFreeze = game:GetService("RunService").Heartbeat:Connect(function(dt)
                if not mb.antiFreeze then return end
                budget = budget + dt
                if budget > 0.05 then
                    budget = 0
                    pcall(function() collectgarbage("step", 64) end)
                end
            end)
            self:TrackPersistentConnection(mb.conAntiFreeze)
        end
    else
        mb.antiFreeze = false
        pcall(function()
            if cam and mb.savedCameraMaxDist ~= nil then
                cam.MaxDistance = mb.savedCameraMaxDist
                mb.savedCameraMaxDist = nil
            end
        end)
        pcall(function()
            ws.StreamingMinRadius = 64
            ws.StreamingTargetRadius = 512
        end)
        if mb.conAntiFreeze then
            pcall(function() mb.conAntiFreeze:Disconnect() end)
            mb.conAntiFreeze = nil
        end
    end
end

-- NO TEXTURE (MEGA ULTRA v5.0): BasePart → SmoothPlastic, restore Material khi tắt.

local function masterstrap_save_quality_level01(vs)
    pcall(function()
        local gs = UserSettings():GetService("UserGameSettings")
        if vs.savedQuality == nil then
            vs.savedQuality = gs.SavedQualityLevel
        end
        gs.SavedQualityLevel = Enum.QualityLevel.Level01
    end)
end

local function masterstrap_restore_quality_if_unused(vs)
    if vs.noTextures or vs.vulkanRenderer then return end
    if vs.megaBoost and vs.megaBoost.fpsBoost then return end
    if vs.savedQuality ~= nil then
        pcall(function()
            UserSettings():GetService("UserGameSettings").SavedQualityLevel = vs.savedQuality
        end)
        vs.savedQuality = nil
    end
end

local function masterstrap_mega_apply_tex_to_part(v, vs)
    if not v:IsA("BasePart") then return end
    if v.Material == Enum.Material.SmoothPlastic then return end
    vs.noTextureMatCache = vs.noTextureMatCache or {}
    table.insert(vs.noTextureMatCache, { obj = v, old = v.Material })
    pcall(function() v.Material = Enum.Material.SmoothPlastic end)
end

local function masterstrap_strip_meshes_root(root)
    if masterstrap_skip_visual_inst(root) then return end
    pcall(function()
        if root:IsA("SpecialMesh") or root:IsA("Decal") or root:IsA("Texture") then
            root:Destroy()
            return
        end
        if root:IsA("BasePart") then
            root.Color = Color3.fromRGB(255, 255, 255)
        end
        for _, v in ipairs(root:GetDescendants()) do
            if v:IsA("SpecialMesh") or v:IsA("Decal") or v:IsA("Texture") then
                v:Destroy()
            elseif v:IsA("BasePart") then
                v.Color = Color3.fromRGB(255, 255, 255)
            end
        end
    end)
end

function Masterstrap:EnableNoTextures(force)
    local vs = self.System.VisualStrip
    if vs.noTextures and not force then return end
    vs.noTextures = true
    if vs.conTextures then pcall(function() vs.conTextures:Disconnect() end) vs.conTextures = nil end
    if vs.conTexturesMaintain then pcall(function() vs.conTexturesMaintain:Disconnect() end) vs.conTexturesMaintain = nil end
    vs.noTextureMatCache = vs.noTextureMatCache or {}

    task.spawn(function()
        for _, v in ipairs(workspace:GetDescendants()) do
            if not vs.noTextures then return end
            masterstrap_mega_apply_tex_to_part(v, vs)
        end
    end)

    vs.conTextures = workspace.DescendantAdded:Connect(function(v)
        if not vs.noTextures then return end
        task.defer(function()
            if vs.noTextures and v.Parent then
                masterstrap_mega_apply_tex_to_part(v, vs)
            end
        end)
    end)
    self:TrackPersistentConnection(vs.conTextures)

    if not force then
        self:ShowOptimizerToast("NO TEXTURE", "BasePart → SmoothPlastic · hemat VRAM", 0)
    end
end

function Masterstrap:DisableNoTextures()
    local vs = self.System.VisualStrip
    vs.noTextures = false
    vs._lowGfxTick = 0
    if vs.conTextures then pcall(function() vs.conTextures:Disconnect() end) vs.conTextures = nil end
    if vs.conTexturesMaintain then pcall(function() vs.conTexturesMaintain:Disconnect() end) vs.conTexturesMaintain = nil end
    for _, r in ipairs(vs.noTextureMatCache or {}) do
        pcall(function()
            if r.obj and r.obj.Parent then
                r.obj.Material = r.old
            end
        end)
    end
    vs.noTextureMatCache = {}
end

function Masterstrap:EnableNoMeshes(force)
    local vs = self.System.VisualStrip
    if vs.noMeshes and not force then return end
    vs.noMeshes = true
    if vs.conMeshes then pcall(function() vs.conMeshes:Disconnect() end) vs.conMeshes = nil end

    task.spawn(function()
        for _, v in ipairs(game:GetDescendants()) do
            if not vs.noMeshes then return end
            masterstrap_strip_meshes_root(v)
        end
    end)

    vs.conMeshes = workspace.DescendantAdded:Connect(function(item)
        if vs.noMeshes then
            masterstrap_strip_meshes_root(item)
        end
    end)
    self:TrackPersistentConnection(vs.conMeshes)
end

function Masterstrap:DisableNoMeshes()
    local vs = self.System.VisualStrip
    vs.noMeshes = false
    if vs.conMeshes then pcall(function() vs.conMeshes:Disconnect() end) vs.conMeshes = nil end
end

local function masterstrap_save_sky_props(sky)
    return {
        SkyboxBk = sky.SkyboxBk,
        SkyboxDn = sky.SkyboxDn,
        SkyboxFt = sky.SkyboxFt,
        SkyboxLf = sky.SkyboxLf,
        SkyboxRt = sky.SkyboxRt,
        SkyboxUp = sky.SkyboxUp,
        SunTextureId = sky.SunTextureId,
        MoonTextureId = sky.MoonTextureId,
        SunAngularSize = sky.SunAngularSize,
        StarCount = sky.StarCount,
        CelestialBodiesShown = sky.CelestialBodiesShown,
    }
end

-- Chỉ xóa texture skybox (giống script ảnh 2) — không phủ xám / đổi Ambient (ms-build-012).
local function masterstrap_strip_sky_textures(sky)
    local blank = ""
    sky.SkyboxBk = blank
    sky.SkyboxDn = blank
    sky.SkyboxFt = blank
    sky.SkyboxLf = blank
    sky.SkyboxRt = blank
    sky.SkyboxUp = blank
    sky.SunTextureId = blank
    sky.MoonTextureId = blank
    sky.StarCount = 0
    sky.CelestialBodiesShown = false
end

local function masterstrap_restore_sky_props(sky, props)
    if not sky or not props then return end
    for key, val in pairs(props) do
        pcall(function() sky[key] = val end)
    end
end

-- Low-Texture Sky: xóa texture Sky + GlobalShadows/Fog/Brightness tối thiểu (khớp script khác).
local function masterstrap_apply_low_texture_sky(vs)
    if vs.graySky then return end
    local lighting = game:GetService("Lighting")
    pcall(function()
        if not vs.savedLowSkyLighting then
            vs.savedLowSkyLighting = {
                GlobalShadows = lighting.GlobalShadows,
                FogEnd = lighting.FogEnd,
                Brightness = lighting.Brightness,
            }
        end

        local sky = lighting:FindFirstChildOfClass("Sky")
        if sky and not vs.savedSkyBox then
            vs.savedSkyBox = masterstrap_save_sky_props(sky)
        end
        if not sky then
            sky = Instance.new("Sky")
            sky.Parent = lighting
        end
        masterstrap_strip_sky_textures(sky)

        lighting.GlobalShadows = false
        lighting.FogEnd = 9e9
        lighting.Brightness = 0
    end)
end

local function masterstrap_restore_low_texture_sky(vs)
    local lighting = game:GetService("Lighting")
    pcall(function()
        if vs.savedSkyBox then
            local sky = lighting:FindFirstChildOfClass("Sky")
            masterstrap_restore_sky_props(sky, vs.savedSkyBox)
            vs.savedSkyBox = nil
        end
        if vs.savedLowSkyLighting then
            local s = vs.savedLowSkyLighting
            lighting.GlobalShadows = s.GlobalShadows
            lighting.FogEnd = s.FogEnd
            lighting.Brightness = s.Brightness
            vs.savedLowSkyLighting = nil
        end
    end)
end

local LIGHTS_PARTICLES_LFX = {
    "BloomEffect", "BlurEffect", "SunRaysEffect",
    "DepthOfFieldEffect", "ColorCorrectionEffect",
}

local function masterstrap_is_lights_particles_target(inst)
    if inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then return true end
    if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then return true end
    if inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then return true end
    for _, cls in ipairs(LIGHTS_PARTICLES_LFX) do
        if inst:IsA(cls) then return true end
    end
    return false
end

-- Disable thay vì Destroy (nhẹ hơn) — cùng hiệu quả hiển thị, ít spike/GC.
local function masterstrap_strip_lights_particles(inst)
    if masterstrap_skip_visual_inst(inst) then return end
    pcall(function()
        if inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
            inst.Brightness = 0
            inst.Range = 0
            pcall(function()
                if inst.Shadows ~= nil then inst.Shadows = false end
            end)
            return
        end
        if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
            or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
            inst.Enabled = false
            return
        end
        for _, cls in ipairs(LIGHTS_PARTICLES_LFX) do
            if inst:IsA(cls) then
                inst.Enabled = false
                break
            end
        end
    end)
end

local function masterstrap_is_terrain_water_target(inst)
    if inst:IsA("Terrain") then return true end
    if not inst:IsA("BasePart") then return false end
    if inst.Material == Enum.Material.Water then return true end
    local n = inst.Name
    if #n < 4 then return false end
    return string.find(string.lower(n), "water", 1, true) ~= nil
end

local function masterstrap_apply_terrain_globals(vs)
    local terrain = workspace.Terrain
    if not vs.savedTerrainState then
        vs.savedTerrainState = {
            Decoration = terrain.Decoration,
            WaterWaveSize = terrain.WaterWaveSize,
            WaterWaveSpeed = terrain.WaterWaveSpeed,
            WaterReflectance = terrain.WaterReflectance,
        }
    end
    pcall(function()
        terrain.Decoration = false
        terrain.WaterWaveSize = 0
        terrain.WaterWaveSpeed = 0
        terrain.WaterReflectance = 0
    end)
end

local function masterstrap_restore_terrain_globals(vs)
    if not vs.savedTerrainState then return end
    local s = vs.savedTerrainState
    pcall(function()
        local terrain = workspace.Terrain
        terrain.Decoration = s.Decoration
        terrain.WaterWaveSize = s.WaterWaveSize
        terrain.WaterWaveSpeed = s.WaterWaveSpeed
        terrain.WaterReflectance = s.WaterReflectance
    end)
    vs.savedTerrainState = nil
end

local function masterstrap_optimize_terrain_water_inst(inst)
    if masterstrap_skip_visual_inst(inst) then return end
    pcall(function()
        if inst:IsA("Terrain") then
            inst.Decoration = false
            return
        end
        if inst:IsA("BasePart") then
            if inst.Material == Enum.Material.Water
                or string.find(string.lower(inst.Name), "water", 1, true) then
                inst.Material = Enum.Material.SmoothPlastic
                inst.Reflectance = 0
                inst.Transparency = 0.2
            end
        end
    end)
end

function Masterstrap:EnableLowTextureSky(force)
    local vs = self.System.VisualStrip
    if vs.lowSky and not force then return end
    vs.lowSky = true
    if vs.conLowSky then pcall(function() vs.conLowSky:Disconnect() end) vs.conLowSky = nil end

    masterstrap_apply_low_texture_sky(vs)

    local lighting = game:GetService("Lighting")
    vs.conLowSky = lighting.ChildAdded:Connect(function(child)
        if not vs.lowSky or vs.graySky then return end
        if child:IsA("Sky") then
            if not vs.savedSkyBox then
                vs.savedSkyBox = masterstrap_save_sky_props(child)
            end
            pcall(function() masterstrap_strip_sky_textures(child) end)
        end
    end)
    self:TrackPersistentConnection(vs.conLowSky)

    if not force then
        local stack = self:IsFlagToggleOn("NoTexturesEnable") and 1 or 0
        self:ShowOptimizerToast("No-Texture Sky", "Sky textures removed.", stack)
    end
end

function Masterstrap:DisableLowTextureSky()
    local vs = self.System.VisualStrip
    local was = vs.lowSky
    vs.lowSky = false
    if vs.conLowSky then pcall(function() vs.conLowSky:Disconnect() end) vs.conLowSky = nil end
    if was then
        masterstrap_restore_low_texture_sky(vs)
    end
end

-- Gray Sky + FULL FOG OFF (MEGA ULTRA v5.0): fog/atmosphere/sky glow off, fast sky strip (no rebuild/preload).
local MASTERSTRAP_GRAY_SKY_COLOR = Color3.fromRGB(160, 160, 168)
local GRAY_SKY_FOG_ATM_PROPS = { "Density", "Haze", "Glare", "Offset" }
local GRAY_SKY_POST_FX = {
    "BloomEffect", "BlurEffect", "SunRaysEffect",
    "DepthOfFieldEffect", "ColorCorrectionEffect",
}

local function masterstrap_gray_sky_push_restore(vs, obj, prop, old)
    vs.graySkyRestored = vs.graySkyRestored or {}
    table.insert(vs.graySkyRestored, { obj = obj, prop = prop, old = old })
end

local function masterstrap_gray_sky_set_prop(vs, obj, prop, val)
    if obj[prop] == val then return end
    masterstrap_gray_sky_push_restore(vs, obj, prop, obj[prop])
    pcall(function() obj[prop] = val end)
end

-- MEGA applyFog: FogEnd/Start + Atmosphere zero + Sky sun/moon/stars off
local function masterstrap_gray_sky_apply_full_fog_off(lighting, vs)
    if not vs.savedGraySkyFog then
        vs.savedGraySkyFog = {
            FogEnd = lighting.FogEnd,
            FogStart = lighting.FogStart,
            FogColor = lighting.FogColor,
        }
    end
    lighting.FogEnd = 1e10
    lighting.FogStart = 9e9
    lighting.FogColor = Color3.fromRGB(0, 0, 0)

    for _, v in ipairs(lighting:GetChildren()) do
        if v:IsA("Atmosphere") then
            for _, p in ipairs(GRAY_SKY_FOG_ATM_PROPS) do
                masterstrap_gray_sky_set_prop(vs, v, p, 0)
            end
        elseif v:IsA("Sky") then
            masterstrap_gray_sky_set_prop(vs, v, "MoonTextureId", "")
            masterstrap_gray_sky_set_prop(vs, v, "SunTextureId", "")
            masterstrap_gray_sky_set_prop(vs, v, "StarCount", 0)
            pcall(function()
                if v.CelestialBodiesShown then
                    masterstrap_gray_sky_push_restore(vs, v, "CelestialBodiesShown", v.CelestialBodiesShown)
                    v.CelestialBodiesShown = false
                end
            end)
        end
    end
end

local function masterstrap_gray_sky_restore_full_fog_off(lighting, vs)
    if vs.savedGraySkyFog then
        local f = vs.savedGraySkyFog
        lighting.FogEnd = f.FogEnd
        lighting.FogStart = f.FogStart
        lighting.FogColor = f.FogColor
        vs.savedGraySkyFog = nil
    end
    if vs.graySkyRestored then
        for i = #vs.graySkyRestored, 1, -1 do
            local r = vs.graySkyRestored[i]
            if r.obj and r.obj.Parent then
                pcall(function() r.obj[r.prop] = r.old end)
            end
            table.remove(vs.graySkyRestored, i)
        end
    end
end

local MASTERSTRAP_GRAY_SKY_FAST_TEX = "rbxassetid://11687355"

local function masterstrap_gray_sky_fast_sky(lighting, vs)
    local sky = lighting:FindFirstChildOfClass("Sky")
    if not sky then
        sky = Instance.new("Sky")
        sky.Name = "MasterstrapGraySky"
        sky.Parent = lighting
    elseif sky.Name ~= "MasterstrapGraySky" and not vs.savedGraySkyBox then
        vs.savedGraySkyBox = masterstrap_save_sky_props(sky)
    end
    masterstrap_strip_sky_textures(sky)
    local tex = MASTERSTRAP_GRAY_SKY_FAST_TEX
    sky.SkyboxBk = tex
    sky.SkyboxDn = tex
    sky.SkyboxFt = tex
    sky.SkyboxLf = tex
    sky.SkyboxRt = tex
    sky.SkyboxUp = tex
    sky.SunTextureId = ""
    sky.MoonTextureId = ""
    sky.StarCount = 0
    sky.CelestialBodiesShown = false
    sky.SunAngularSize = 0
end

local function masterstrap_gray_sky_strip_post_fx(lighting, vs)
    for _, v in ipairs(lighting:GetChildren()) do
        if v:IsA("PostEffect") then
            if v.Enabled then
                masterstrap_gray_sky_set_prop(vs, v, "Enabled", false)
            end
        else
            for _, cls in ipairs(GRAY_SKY_POST_FX) do
                if v:IsA(cls) and v.Enabled then
                    masterstrap_gray_sky_set_prop(vs, v, "Enabled", false)
                    break
                end
            end
        end
    end
end

local function masterstrap_gray_sky_disable_clouds(lighting, vs)
    local clouds = lighting:FindFirstChildOfClass("Clouds")
    if not clouds then return end
    if not vs.savedGraySkyClouds then
        vs.savedGraySkyClouds = {
            Enabled = clouds.Enabled,
            Cover = clouds.Cover,
            Density = clouds.Density,
        }
        vs.savedGraySkyHadClouds = true
    end
    clouds.Enabled = false
end

local function masterstrap_gray_sky_restore_atmosphere(lighting, vs)
    if not vs.savedGraySkyHadAtmosphere or not vs.savedGraySkyAtmosphere then return end
    if vs.savedGraySkyCreatedAtmosphere then
        pcall(function()
            local atm = lighting:FindFirstChild("MasterstrapGraySkyAtm")
            if atm then atm:Destroy() end
            atm = lighting:FindFirstChildOfClass("Atmosphere")
            if atm and atm.Name == "MasterstrapGraySkyAtm" then atm:Destroy() end
        end)
    else
        local atm = lighting:FindFirstChildOfClass("Atmosphere")
        if not atm then
            pcall(function()
                atm = Instance.new("Atmosphere")
                local s = vs.savedGraySkyAtmosphere
                atm.Density = s.Density
                atm.Offset = s.Offset
                atm.Color = s.Color
                atm.Decay = s.Decay
                atm.Glare = s.Glare
                atm.Haze = s.Haze
                atm.Parent = lighting
            end)
        else
            local s = vs.savedGraySkyAtmosphere
            atm.Density = s.Density
            atm.Offset = s.Offset
            atm.Color = s.Color
            atm.Decay = s.Decay
            atm.Glare = s.Glare
            atm.Haze = s.Haze
        end
    end
    vs.savedGraySkyAtmosphere = nil
    vs.savedGraySkyHadAtmosphere = false
    vs.savedGraySkyCreatedAtmosphere = false
end

local function masterstrap_gray_sky_restore_clouds(lighting, vs)
    if not vs.savedGraySkyHadClouds or not vs.savedGraySkyClouds then return end
    local clouds = lighting:FindFirstChildOfClass("Clouds")
    if clouds then
        local s = vs.savedGraySkyClouds
        clouds.Enabled = s.Enabled
        clouds.Cover = s.Cover
        clouds.Density = s.Density
    end
    vs.savedGraySkyClouds = nil
    vs.savedGraySkyHadClouds = false
end

local function masterstrap_gray_sky_patch_child(child, lighting, vs)
    if child:IsA("Atmosphere") or child:IsA("Sky") then
        masterstrap_gray_sky_apply_full_fog_off(lighting, vs)
        if child:IsA("Sky") then
            masterstrap_gray_sky_fast_sky(lighting, vs)
        end
    elseif child:IsA("Clouds") then
        masterstrap_gray_sky_disable_clouds(lighting, vs)
    elseif child:IsA("PostEffect") then
        masterstrap_gray_sky_set_prop(vs, child, "Enabled", false)
    else
        for _, cls in ipairs(GRAY_SKY_POST_FX) do
            if child:IsA(cls) then
                masterstrap_gray_sky_set_prop(vs, child, "Enabled", false)
                break
            end
        end
    end
end

local function masterstrap_apply_gray_sky(vs)
    local lighting = game:GetService("Lighting")
    pcall(function()
        masterstrap_gray_sky_apply_full_fog_off(lighting, vs)
        masterstrap_gray_sky_fast_sky(lighting, vs)
        masterstrap_gray_sky_disable_clouds(lighting, vs)
        masterstrap_gray_sky_strip_post_fx(lighting, vs)

        if not vs.savedGraySkyColorShift then
            vs.savedGraySkyColorShift = {
                ColorShift_Top = lighting.ColorShift_Top,
                ColorShift_Bottom = lighting.ColorShift_Bottom,
            }
        end
        local gray = MASTERSTRAP_GRAY_SKY_COLOR
        lighting.ColorShift_Top = gray
        lighting.ColorShift_Bottom = gray
    end)
end

local function masterstrap_restore_gray_sky(vs)
    local lighting = game:GetService("Lighting")
    pcall(function()
        masterstrap_gray_sky_restore_full_fog_off(lighting, vs)
        if vs.savedGraySkyBox then
            local sky = lighting:FindFirstChildOfClass("Sky")
            masterstrap_restore_sky_props(sky, vs.savedGraySkyBox)
            vs.savedGraySkyBox = nil
        end
        masterstrap_gray_sky_restore_atmosphere(lighting, vs)
        masterstrap_gray_sky_restore_clouds(lighting, vs)
        pcall(function()
            local cc = lighting:FindFirstChild("MasterstrapGraySkyCC")
            if cc then cc:Destroy() end
        end)
        vs.savedGraySkyCC = nil
        if vs.savedGraySkyPostFx then
            for _, entry in ipairs(vs.savedGraySkyPostFx) do
                pcall(function()
                    if entry.ref and entry.ref.Parent then
                        entry.ref.Enabled = entry.enabled
                    end
                end)
            end
            vs.savedGraySkyPostFx = nil
        end
        if vs.savedGraySkyColorShift then
            local s = vs.savedGraySkyColorShift
            lighting.ColorShift_Top = s.ColorShift_Top
            lighting.ColorShift_Bottom = s.ColorShift_Bottom
            vs.savedGraySkyColorShift = nil
        elseif vs.savedGraySkyLighting then
            local s = vs.savedGraySkyLighting
            lighting.ColorShift_Top = s.ColorShift_Top
            lighting.ColorShift_Bottom = s.ColorShift_Bottom
            lighting.Ambient = s.Ambient
            lighting.OutdoorAmbient = s.OutdoorAmbient
            lighting.Brightness = s.Brightness
            lighting.ExposureCompensation = s.ExposureCompensation
            lighting.FogColor = s.FogColor
            lighting.FogEnd = s.FogEnd
            lighting.FogStart = s.FogStart
            lighting.GlobalShadows = s.GlobalShadows
            lighting.ClockTime = s.ClockTime
            lighting.GeographicLatitude = s.GeographicLatitude
            pcall(function()
                lighting.EnvironmentDiffuseScale = s.EnvironmentDiffuseScale
                lighting.EnvironmentSpecularScale = s.EnvironmentSpecularScale
            end)
            vs.savedGraySkyLighting = nil
        end
        if vs.savedGraySkyHadTechnology ~= nil then
            pcall(function()
                sethiddenproperty(lighting, "Technology", vs.savedGraySkyHadTechnology)
            end)
            vs.savedGraySkyHadTechnology = nil
        end
    end)
end

function Masterstrap:EnableGraySky(force)
    local vs = self.System.VisualStrip
    if vs.graySky and not force then return end
    vs.graySky = true
    vs.graySkyRestored = {}
    if vs.conGraySky then pcall(function() vs.conGraySky:Disconnect() end) vs.conGraySky = nil end
    if vs.conGraySkyMaintain then pcall(function() vs.conGraySkyMaintain:Disconnect() end) vs.conGraySkyMaintain = nil end

    if self:IsFlagToggleOn("OptimizerLowSkyEnable") then
        self:DisableLowTextureSky()
    end

    pcall(function()
        if not vs.savedGraySkyFFlag then
            vs.savedGraySkyFFlag = masterstrap_getfflag("FFlagDebugSkyGray")
        end
        masterstrap_setfflag("FFlagDebugSkyGray", "True")
        masterstrap_setfflag("DFFlagDebugSkyGray", "True")
        masterstrap_setfflag("DebugSkyGray", "True")
        self:SetFlagInternal("FFlagDebugSkyGray", "True")
        self:SetFlagInternal("DFFlagDebugSkyGray", "True")
        self:SetFlagInternal("DebugSkyGray", "True")
    end)

    local lighting = game:GetService("Lighting")
    masterstrap_apply_gray_sky(vs)

    vs.conGraySky = lighting.ChildAdded:Connect(function(child)
        if not vs.graySky then return end
        masterstrap_gray_sky_patch_child(child, lighting, vs)
    end)
    self:TrackPersistentConnection(vs.conGraySky)

    vs.conGraySkyMaintain = game:GetService("RunService").Heartbeat:Connect(function()
        if not vs.graySky then return end
        vs._graySkyTick = (vs._graySkyTick or 0) + 1
        if vs._graySkyTick % 120 ~= 0 then return end
        masterstrap_gray_sky_apply_full_fog_off(lighting, vs)
    end)
    self:TrackPersistentConnection(vs.conGraySkyMaintain)

    if not force then
        local stack = 0
        if self:IsFlagToggleOn("NoTexturesEnable") then stack = stack + 1 end
        if self:IsFlagToggleOn("OptimizerLowSkyEnable") then stack = stack + 1 end
        self:ShowOptimizerToast("Gray Sky", "FULL FOG OFF + sky FX stripped.", stack)
    end
end

function Masterstrap:DisableGraySky()
    local vs = self.System.VisualStrip
    local was = vs.graySky
    vs.graySky = false
    vs._graySkyTick = 0
    if vs.conGraySky then pcall(function() vs.conGraySky:Disconnect() end) vs.conGraySky = nil end
    if vs.conGraySkyMaintain then pcall(function() vs.conGraySkyMaintain:Disconnect() end) vs.conGraySkyMaintain = nil end
    if was then
        pcall(function()
            local prev = vs.savedGraySkyFFlag
            if prev == nil then
                masterstrap_setfflag("FFlagDebugSkyGray", "False")
                masterstrap_setfflag("DFFlagDebugSkyGray", "False")
                masterstrap_setfflag("DebugSkyGray", "False")
                self:SetFlagInternal("FFlagDebugSkyGray", "False", true)
                self:SetFlagInternal("DFFlagDebugSkyGray", "False", true)
                self:SetFlagInternal("DebugSkyGray", "False", true)
            else
                masterstrap_setfflag("FFlagDebugSkyGray", tostring(prev))
                masterstrap_setfflag("DFFlagDebugSkyGray", tostring(prev))
                masterstrap_setfflag("DebugSkyGray", tostring(prev))
                self:SetFlagInternal("FFlagDebugSkyGray", tostring(prev), true)
                self:SetFlagInternal("DFFlagDebugSkyGray", tostring(prev), true)
                self:SetFlagInternal("DebugSkyGray", tostring(prev), true)
            end
            vs.savedGraySkyFFlag = nil
        end)
        masterstrap_restore_gray_sky(vs)
    end
end

function Masterstrap:GetQueueOnTeleport()
    local g = getgenv and getgenv()
    if g then
        if type(g.queue_on_teleport) == "function" then return g.queue_on_teleport end
        if type(g.queueonteleport) == "function" then return g.queueonteleport end
        if type(g.delta) == "table" then
            if type(g.delta.queue_on_teleport) == "function" then return g.delta.queue_on_teleport end
            if type(g.delta.queueonteleport) == "function" then return g.delta.queueonteleport end
        end
        if type(g.Delta) == "table" then
            if type(g.Delta.queue_on_teleport) == "function" then return g.Delta.queue_on_teleport end
            if type(g.Delta.queueonteleport) == "function" then return g.Delta.queueonteleport end
        end
    end
    return (syn and syn.queue_on_teleport)
        or queue_on_teleport
        or queueonteleport
        or (fluxus and fluxus.queue_on_teleport)
        or (Fluxus and Fluxus.queue_on_teleport)
        or (type(delta) == "table" and (delta.queue_on_teleport or delta.queueonteleport))
        or (type(Delta) == "table" and (Delta.queue_on_teleport or Delta.queueonteleport))
        or (solara and solara.queue_on_teleport)
end

function Masterstrap:CaptureRunningScriptSource()
    return masterstrap_bootstrap_script_source()
end

function Masterstrap:SaveRejoinSessionState()
    pcall(function()
        local flags_copy, custom_box, snap = {}, nil, {}
        for k, v in pairs(self.ActiveFlags) do flags_copy[k] = v end
        custom_box = self.ActiveFlags["_CustomBox"] or self.CustomBoxData or ""
        self:RebuildUIForcedFlags()
        local native_count = masterstrap_count_table_entries(self.NativeFlags)
        if native_count >= MASTERSTRAP_LARGE_CATALOG_THRESHOLD then
            for k, v in pairs(self.UIForcedFlags or {}) do snap[k] = v end
            for clean_name, _ in pairs(self.UIRegistry or {}) do
                if self:ShouldInjectUIFlag(clean_name) then
                    snap[clean_name] = self.ActiveFlags[clean_name]
                end
            end
        elseif self.NativeFlags and next(self.NativeFlags) then
            for k, v in pairs(self.NativeFlags) do snap[k] = v end
        else
            for k, entry in pairs(self.InjectCatalog or {}) do
                snap[k] = type(entry) == "table" and entry.val or entry
            end
            for clean_name, _ in pairs(self.UIRegistry or {}) do
                if self:ShouldInjectUIFlag(clean_name) then
                    snap[clean_name] = self.ActiveFlags[clean_name]
                end
            end
        end
        local ui_forced_copy = {}
        for k, v in pairs(self.UIForcedFlags or {}) do ui_forced_copy[k] = v end
        if getgenv then
            local g = getgenv()
            g.MasterstrapAutoInjectOnRejoin = true
            g.MasterstrapAutoInjectSession = true
            g.MasterstrapSessionInjectedFlags = flags_copy
            g.MasterstrapSessionCustomBox = custom_box
            g.MasterstrapNativeFlagsSnapshot = snap
            g.MasterstrapUIForcedFlagsSnapshot = ui_forced_copy
        end
        _G.MasterstrapAutoInjectOnRejoin = true
        _G.MasterstrapSessionInjectedFlags = flags_copy
        _G.MasterstrapSessionCustomBox = custom_box
        _G.MasterstrapNativeFlagsSnapshot = snap
        _G.MasterstrapUIForcedFlagsSnapshot = ui_forced_copy
        shared.MasterstrapAutoInjectOnRejoin = true
        shared.MasterstrapSessionInjectedFlags = flags_copy
        shared.MasterstrapSessionCustomBox = custom_box
        shared.MasterstrapNativeFlagsSnapshot = snap
        shared.MasterstrapUIForcedFlagsSnapshot = ui_forced_copy
    end)
    pcall(function() self:WriteRejoinSessionFile() end)
end

function Masterstrap:PersistRejoinSession()
    self:SaveRejoinSessionState()
    self:CaptureRunningScriptSource()
    self:QueueAutoInjectOnTeleport()
end

function Masterstrap:QueueAutoInjectOnTeleport()
    self:CaptureRunningScriptSource()
    masterstrap_write_teleport_loader_file()
    pcall(function()
        local src = (getgenv and getgenv().MasterstrapScriptSource) or _G.MasterstrapScriptSource or shared.MasterstrapScriptSource
        if src and #tostring(src) > 3000 and writefile then
            pcall(function() writefile(CACHED_SCRIPT_FILE, src) end)
        end
    end)

    local queue_teleport = self:GetQueueOnTeleport()
    if not queue_teleport then return false end
    return masterstrap_queue_teleport_boot(queue_teleport)
end

function Masterstrap:GetJoinAccessCode()
    local code = ""
    pcall(function()
        local jd = game:GetService("Players").LocalPlayer:GetJoinData()
        if jd and type(jd.AccessCode) == "string" and jd.AccessCode ~= "" then
            code = jd.AccessCode
        end
    end)
    return code
end

function Masterstrap:CaptureRejoinTarget()
    local prev
    if getgenv then
        local g = getgenv()
        if g and type(g.MasterstrapRejoin) == "table" then
            prev = g.MasterstrapRejoin
        end
    end
    local accessCode = self:GetJoinAccessCode()
    if accessCode == "" and prev and tonumber(prev.PlaceId) == tonumber(game.PlaceId) then
        local prevAccess = tostring(prev.AccessCode or "")
        if prevAccess ~= "" then
            accessCode = prevAccess
        end
    end
    local snap = {
        PlaceId = game.PlaceId,
        JobId = tostring(game.JobId or ""),
        AccessCode = accessCode,
    }
    if getgenv then
        getgenv().MasterstrapRejoin = snap
    end
    return snap
end

-- ms-build-029: private/reserved — TeleportAsync(ReservedServerAccessCode); không gộp JobId (773).
function Masterstrap:IsPrivateServerSession()
    if self:GetJoinAccessCode() ~= "" then
        return true
    end
    local isPrivate = false
    pcall(function()
        local jd = Players.LocalPlayer:GetJoinData()
        if type(jd) == "table" then
            local jdAccess = tostring(jd.AccessCode or "")
            local jdPrivate = tostring(jd.PrivateServerId or "")
            if jdAccess ~= "" then isPrivate = true end
            if jdPrivate ~= "" then isPrivate = true end
        end
        local ownerId = tonumber(game.PrivateServerOwnerId) or 0
        local vipOwner = tonumber(game.VIPServerOwnerId) or 0
        local psid = game.PrivateServerId or ""
        if ownerId > 0 then isPrivate = true end
        if vipOwner > 0 then isPrivate = true end
        if psid ~= "" then isPrivate = true end
    end)
    return isPrivate
end

function Masterstrap:TryDeltaNativeRejoin()
    local ok = false
    pcall(function()
        local g = getgenv and getgenv()
        if g then
            if g.Delta and type(g.Delta.Rejoin) == "function" then
                g.Delta.Rejoin()
                ok = true
            elseif g.delta and type(g.delta.rejoin) == "function" then
                g.delta.rejoin()
                ok = true
            elseif type(g.Rejoin) == "function" then
                g.Rejoin()
                ok = true
            elseif type(g.rejoin) == "function" then
                g.rejoin()
                ok = true
            end
        end
        if not ok and type(delta) == "table" and type(delta.rejoin) == "function" then
            delta.rejoin()
            ok = true
        end
        if not ok and type(Delta) == "table" and type(Delta.Rejoin) == "function" then
            Delta.Rejoin()
            ok = true
        end
    end)
    return ok
end

function Masterstrap:TryTeleportAsyncRejoin(placeId, accessCode, jobId, isRestricted)
    local TeleportService = game:GetService("TeleportService")
    local player = Players.LocalPlayer
    local teleported = false
    pcall(function()
        if isRestricted and accessCode and accessCode ~= "" then
            local opts = Instance.new("TeleportOptions")
            opts.ReservedServerAccessCode = accessCode
            TeleportService:TeleportAsync(placeId, { player }, opts)
            teleported = true
            return
        end
        if jobId and jobId ~= "" then
            local opts = Instance.new("TeleportOptions")
            opts.ServerInstanceId = jobId
            TeleportService:TeleportAsync(placeId, { player }, opts)
            teleported = true
        end
    end)
    if not teleported and isRestricted and accessCode and accessCode ~= "" then
        pcall(function()
            TeleportService:TeleportToPrivateServer(placeId, accessCode, { player })
            teleported = true
        end)
    end
    return teleported
end

function Masterstrap:GetPrivateLinkCode(joinAccessCode)
    if joinAccessCode and joinAccessCode ~= "" then
        return joinAccessCode
    end
    if getgenv then
        local g = getgenv()
        if g and type(g.MasterstrapRejoin) == "table" then
            local prevAccess = tostring(g.MasterstrapRejoin.AccessCode or "")
            if prevAccess ~= "" then
                return prevAccess
            end
        end
    end
    return ""
end

function Masterstrap:CopyRejoinUrl(url)
    pcall(function()
        if setclipboard then
            setclipboard(url)
        elseif toclipboard then
            toclipboard(url)
        elseif writeclipboard then
            writeclipboard(url)
        end
    end)
end

function Masterstrap:TryRejoinViaLinkingService(placeId, jobId, joinAccessCode, isPrivate)
    local ls = game:GetService("LinkingService")
    local urls = {}
    local linkCode = self:GetPrivateLinkCode(joinAccessCode)

    if isPrivate and linkCode ~= "" then
        urls[#urls + 1] = string.format(
            "https://www.roblox.com/games/%d?privateServerLinkCode=%s",
            placeId, linkCode
        )
        urls[#urls + 1] = string.format(
            "roblox://experiences/start?placeId=%d&accessCode=%s",
            placeId, linkCode
        )
        urls[#urls + 1] = string.format(
            "https://www.roblox.com/games/start?placeId=%d&accessCode=%s",
            placeId, linkCode
        )
    elseif not isPrivate then
        urls[#urls + 1] = string.format(
            "https://www.roblox.com/games/%d?serverJobId=%s",
            placeId, jobId
        )
        urls[#urls + 1] = string.format(
            "roblox://experiences/start?placeId=%d&gameInstanceId=%s",
            placeId, jobId
        )
    end

    for _, url in ipairs(urls) do
        local opened = false
        pcall(function()
            ls:OpenURL(url)
            opened = true
        end)
        if opened then
            self:CopyRejoinUrl(url)
            return true, url
        end
    end
    return false, nil
end

function Masterstrap:RejoinSameServer()
    local placeId = game.PlaceId
    if not placeId or placeId == 0 then return end

    self:PersistRejoinSession()

    if self:TryDeltaNativeRejoin() then return end

    local TeleportService = game:GetService("TeleportService")
    local player = Players.LocalPlayer
    local joined = false
    pcall(function()
        TeleportService:Teleport(placeId, player)
        joined = true
    end)
    if joined then return end

    pcall(function()
        if game.JobId and game.JobId ~= "" then
            TeleportService:TeleportToPlaceInstance(placeId, game.JobId, player)
            joined = true
        end
    end)
    if joined then return end

    local opened = self:TryRejoinViaLinkingService(placeId, game.JobId or "", "", false)
    if opened then return end
end

function Masterstrap:EnableNoLightsParticles(force)
    local vs = self.System.VisualStrip
    if vs.noLightsParticles and not force then return end
    vs.noLightsParticles = true
    if vs.conLightsParticles then pcall(function() vs.conLightsParticles:Disconnect() end) vs.conLightsParticles = nil end

    local lighting = game:GetService("Lighting")
    pcall(function()
        for _, v in ipairs(lighting:GetChildren()) do
            if masterstrap_is_lights_particles_target(v) then
                masterstrap_strip_lights_particles(v)
            end
        end
        lighting.Brightness = 1
        lighting.ExposureCompensation = 0
    end)

    task.spawn(function()
        local desc = game:GetDescendants()
        for i = 1, #desc do
            if not vs.noLightsParticles then return end
            local inst = desc[i]
            if masterstrap_is_lights_particles_target(inst) then
                masterstrap_strip_lights_particles(inst)
            end
            if i % 400 == 0 then task.wait() end
        end
    end)

    vs.conLightsParticles = game.DescendantAdded:Connect(function(inst)
        if not vs.noLightsParticles then return end
        if not masterstrap_is_lights_particles_target(inst) then return end
        task.defer(function()
            if vs.noLightsParticles and inst.Parent then
                masterstrap_strip_lights_particles(inst)
            end
        end)
    end)
    self:TrackPersistentConnection(vs.conLightsParticles)

    if not force then
        self:ShowOptimizerToast("Lights & Particles", "Stripping in background…", 0)
    end
end

function Masterstrap:DisableNoLightsParticles()
    local vs = self.System.VisualStrip
    vs.noLightsParticles = false
    if vs.conLightsParticles then pcall(function() vs.conLightsParticles:Disconnect() end) vs.conLightsParticles = nil end
end

function Masterstrap:EnableTerrainWaterOptimize(force)
    local vs = self.System.VisualStrip
    if vs.terrainWater and not force then return end
    vs.terrainWater = true
    if vs.conTerrainWater then pcall(function() vs.conTerrainWater:Disconnect() end) vs.conTerrainWater = nil end

    pcall(function()
        self:SetFlagInternal("FFlagDisableTerrainTextures", "True")
        self:SetFlagInternal("FIntTerrainArraySliceSize", 0)
        if setfflag or set_fflag then
            local setf = setfflag or set_fflag
            setf("FFlagDisableTerrainTextures", "True")
            setf("FIntTerrainArraySliceSize", "0")
        end
    end)

    masterstrap_apply_terrain_globals(vs)

    task.spawn(function()
        local desc = game:GetDescendants()
        for i = 1, #desc do
            if not vs.terrainWater then return end
            local inst = desc[i]
            if masterstrap_is_terrain_water_target(inst) then
                masterstrap_optimize_terrain_water_inst(inst)
            end
            if i % 400 == 0 then task.wait() end
        end
    end)

    vs.conTerrainWater = workspace.DescendantAdded:Connect(function(item)
        if not vs.terrainWater then return end
        if not masterstrap_is_terrain_water_target(item) then return end
        task.defer(function()
            if vs.terrainWater and item.Parent then
                masterstrap_optimize_terrain_water_inst(item)
            end
        end)
    end)
    self:TrackPersistentConnection(vs.conTerrainWater)

    if not force then
        self:ShowOptimizerToast("Terrain & Water", "Optimizing in background…", 0)
    end
end

function Masterstrap:DisableTerrainWaterOptimize()
    local vs = self.System.VisualStrip
    local was = vs.terrainWater
    vs.terrainWater = false
    if vs.conTerrainWater then pcall(function() vs.conTerrainWater:Disconnect() end) vs.conTerrainWater = nil end
    if was then
        masterstrap_restore_terrain_globals(vs)
        pcall(function()
            self:SetFlagInternal("FFlagDisableTerrainTextures", "False", true)
            self:SetFlagInternal("FIntTerrainArraySliceSize", 64, true)
            if setfflag or set_fflag then
                local setf = setfflag or set_fflag
                setf("FFlagDisableTerrainTextures", "False")
                setf("FIntTerrainArraySliceSize", "64")
            end
        end)
    end
end

local function masterstrap_apply_vulkan_lighting(vs)
    local lighting = game:GetService("Lighting")
    pcall(function()
        if not vs.savedLighting then
            vs.savedLighting = {
                GlobalShadows = lighting.GlobalShadows,
                Brightness = lighting.Brightness,
                FogEnd = lighting.FogEnd,
                Technology = nil,
            }
            if gethiddenproperty and sethiddenproperty then
                local ok, tech = pcall(function() return gethiddenproperty(lighting, "Technology") end)
                if ok then vs.savedLighting.Technology = tech end
            end
        end
        lighting.GlobalShadows = false
        lighting.Brightness = 2
        lighting.FogEnd = 900000
        lighting.EnvironmentDiffuseScale = 0
        lighting.EnvironmentSpecularScale = 0
        if sethiddenproperty then
            pcall(function() sethiddenproperty(lighting, "Technology", Enum.Technology.Compatibility) end)
        end
        for _, child in ipairs(lighting:GetChildren()) do
            if child:IsA("BloomEffect") or child:IsA("BlurEffect") or child:IsA("SunRaysEffect")
                or child:IsA("DepthOfFieldEffect") or child:IsA("ColorCorrectionEffect") then
                child:Destroy()
            end
        end
    end)
    pcall(function()
        local gs = UserSettings():GetService("UserGameSettings")
        if vs.savedQuality == nil then
            vs.savedQuality = gs.SavedQualityLevel
        end
        gs.SavedQualityLevel = Enum.QualityLevel.Level01
    end)
end

local function masterstrap_restore_vulkan_lighting(vs)
    local lighting = game:GetService("Lighting")
    if vs.savedLighting then
        pcall(function()
            lighting.GlobalShadows = vs.savedLighting.GlobalShadows
            lighting.Brightness = vs.savedLighting.Brightness
            if vs.savedLighting.FogEnd ~= nil then
                lighting.FogEnd = vs.savedLighting.FogEnd
            end
            if vs.savedLighting.Technology ~= nil and sethiddenproperty then
                sethiddenproperty(lighting, "Technology", vs.savedLighting.Technology)
            end
        end)
        vs.savedLighting = nil
    end
    if vs.savedQuality ~= nil then
        pcall(function()
            UserSettings():GetService("UserGameSettings").SavedQualityLevel = vs.savedQuality
        end)
        vs.savedQuality = nil
    end
end

local function masterstrap_apply_vulkan_renderer_inst(inst)
    if masterstrap_skip_visual_inst(inst) then return end
    pcall(function()
        if inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
            inst:Destroy()
            return
        end
        if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
            or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
            inst:Destroy()
            return
        end
        if inst:IsA("Terrain") then
            inst.Decoration = false
            return
        end
        if inst:IsA("BasePart") then
            if inst.Material ~= Enum.Material.SmoothPlastic then
                inst.Material = Enum.Material.SmoothPlastic
            end
            inst.CastShadow = false
            inst.Reflectance = 0
            if inst:IsA("MeshPart") then
                inst.TextureID = "rbxassetid://0"
            end
            local mesh = inst:FindFirstChildOfClass("SpecialMesh")
            if mesh then
                mesh.TextureId = "rbxassetid://0"
            end
            for _, child in ipairs(inst:GetChildren()) do
                if child:IsA("Decal") or child:IsA("Texture") then
                    child:Destroy()
                end
            end
            return
        end
        if inst:IsA("Decal") or inst:IsA("Texture") then
            inst:Destroy()
        end
    end)
end

function Masterstrap:EnableVulkanRenderer(force)
    local vs = self.System.VisualStrip
    if vs.vulkanRenderer and not force then return end
    vs.vulkanRenderer = true
    if vs.conVulkan then pcall(function() vs.conVulkan:Disconnect() end) vs.conVulkan = nil end
    if vs.conVulkanLighting then pcall(function() vs.conVulkanLighting:Disconnect() end) vs.conVulkanLighting = nil end
    if vs.conVulkanMaintain then pcall(function() vs.conVulkanMaintain:Disconnect() end) vs.conVulkanMaintain = nil end

    masterstrap_apply_vulkan_lighting(vs)

    local function is_vulkan_target(inst)
        if not inst then return false end
        if inst:IsA("BasePart") then return true end
        if inst:IsA("Decal") or inst:IsA("Texture") then return true end
        if inst:IsA("SurfaceAppearance") then return true end
        if inst:IsA("Shirt") or inst:IsA("Pants") or inst:IsA("ShirtGraphic") or inst:IsA("PantsGraphic") then return true end
        if inst:IsA("Sky") or inst:IsA("Clouds") or inst:IsA("Atmosphere") then return true end
        if inst:IsA("BloomEffect") or inst:IsA("BlurEffect") or inst:IsA("SunRaysEffect")
            or inst:IsA("DepthOfFieldEffect") or inst:IsA("ColorCorrectionEffect") then
            return true
        end
        return false
    end

    task.spawn(function()
        local desc = game:GetDescendants()
        for i = 1, #desc do
            if not vs.vulkanRenderer then return end
            local inst = desc[i]
            if is_vulkan_target(inst) and not masterstrap_skip_visual_inst(inst) then
                masterstrap_apply_vulkan_renderer_inst(inst)
            end
            if i % 120 == 0 then task.wait() end
        end
    end)

    vs.conVulkan = game.DescendantAdded:Connect(function(inst)
        if vs.vulkanRenderer and is_vulkan_target(inst) and not masterstrap_skip_visual_inst(inst) then
            masterstrap_apply_vulkan_renderer_inst(inst)
        end
    end)

    local lighting = game:GetService("Lighting")
    vs.conVulkanLighting = lighting.ChildAdded:Connect(function(child)
        if not vs.vulkanRenderer then return end
        if child:IsA("BloomEffect") or child:IsA("BlurEffect") or child:IsA("SunRaysEffect")
            or child:IsA("DepthOfFieldEffect") or child:IsA("ColorCorrectionEffect") then
            pcall(function() child:Destroy() end)
        end
    end)

    vs.conVulkanMaintain = game:GetService("RunService").Heartbeat:Connect(function()
        if not vs.vulkanRenderer then return end
        vs._vulkanTick = (vs._vulkanTick or 0) + 1
        if vs._vulkanTick % 240 == 0 then
            masterstrap_apply_vulkan_lighting(vs)
        end
    end)
    self:TrackPersistentConnection(vs.conVulkan)
    self:TrackPersistentConnection(vs.conVulkanLighting)
    self:TrackPersistentConnection(vs.conVulkanMaintain)
end

function Masterstrap:DisableVulkanRenderer()
    local vs = self.System.VisualStrip
    vs.vulkanRenderer = false
    vs._vulkanTick = 0
    if vs.conVulkan then pcall(function() vs.conVulkan:Disconnect() end) vs.conVulkan = nil end
    if vs.conVulkanLighting then pcall(function() vs.conVulkanLighting:Disconnect() end) vs.conVulkanLighting = nil end
    if vs.conVulkanMaintain then pcall(function() vs.conVulkanMaintain:Disconnect() end) vs.conVulkanMaintain = nil end
    masterstrap_restore_vulkan_lighting(vs)
end

function Masterstrap:EnableRealisticGraphics()
    pcall(function()
        local Lighting = game:GetService("Lighting")
        pcall(function() settings():GetService("RenderSettings").QualityLevel = 21 end)
        Lighting.GlobalShadows = true
        Lighting.FogEnd = 1000
        Lighting.Brightness = 2
        Lighting.ColorShift_Top = Color3.fromRGB(255, 255, 255)
        Lighting.ColorShift_Bottom = Color3.fromRGB(150, 150, 255)
        Lighting.EnvironmentDiffuseScale = 1
        Lighting.EnvironmentSpecularScale = 1

        if not Lighting:FindFirstChild("RealisticAtmosphere") then
            local atmosphere = Instance.new("Atmosphere")
            atmosphere.Name = "RealisticAtmosphere"
            atmosphere.Density = 0.2
            atmosphere.Offset = 0.5
            atmosphere.Color = Color3.fromRGB(200, 200, 255)
            atmosphere.Decay = Color3.fromRGB(100, 100, 150)
            atmosphere.Glare = 0.3
            atmosphere.Parent = Lighting
        end

        if not Lighting:FindFirstChild("RealisticColor") then
            local colorCorrection = Instance.new("ColorCorrectionEffect")
            colorCorrection.Name = "RealisticColor"
            colorCorrection.Contrast = 0.2
            colorCorrection.Saturation = 0.1
            colorCorrection.TintColor = Color3.fromRGB(255, 240, 220)
            colorCorrection.Parent = Lighting
        end

        if not Lighting:FindFirstChild("RealisticBloom") then
            local bloom = Instance.new("BloomEffect")
            bloom.Name = "RealisticBloom"
            bloom.Intensity = 0.5
            bloom.Size = 30
            bloom.Threshold = 0.8
            bloom.Parent = Lighting
        end

        if not Lighting:FindFirstChild("RealisticSunRays") then
            local sunRays = Instance.new("SunRaysEffect")
            sunRays.Name = "RealisticSunRays"
            sunRays.Intensity = 0.1
            sunRays.Spread = 0.5
            sunRays.Parent = Lighting
        end

        task.spawn(function()
            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("BasePart") and v.Material == Enum.Material.Plastic then
                    v.Material = Enum.Material.SmoothPlastic
                    v.Reflectance = 0.1
                end
            end
        end)
    end)
end

function Masterstrap:DisableRealisticGraphics()
    pcall(function()
        local Lighting = game:GetService("Lighting")
        if Lighting:FindFirstChild("RealisticAtmosphere") then Lighting.RealisticAtmosphere:Destroy() end
        if Lighting:FindFirstChild("RealisticColor") then Lighting.RealisticColor:Destroy() end
        if Lighting:FindFirstChild("RealisticBloom") then Lighting.RealisticBloom:Destroy() end
        if Lighting:FindFirstChild("RealisticSunRays") then Lighting.RealisticSunRays:Destroy() end
        Lighting.GlobalShadows = false
        Lighting.Brightness = 1
    end)
end

-- Potato Mode FPS cap (change here to 240, 360, etc.)
local MASTERSTRAP_POTATO_TARGET_FPS = 300

local function masterstrap_push_fps_flags(setf, cap, unlock)
    if not setf then return end
    local s = tostring(math.floor(tonumber(cap) or MASTERSTRAP_POTATO_TARGET_FPS))
    if unlock then
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen", "False")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen2", "False")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen3", "False")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen4", "False")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen5", "False")
        setf("DFFlagVariableMaxFpsEnabled", "True")
        setf("DFIntTaskSchedulerTargetFps", s)
        setf("FIntFRMMaxFPS", s)
        setf("FFlagFrameRateManagerActive", "False")
        setf("FFlagFrameRateManager", "False")
        setf("FFlagFrameRateManager2", "False")
        setf("FFlagFrameRateManager3", "False")
    else
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen", "True")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen2", "True")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen3", "True")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen4", "True")
        setf("FFlagTaskSchedulerLimitTargetFpsToScreen5", "True")
        setf("DFIntTaskSchedulerTargetFps", s)
        setf("FIntFRMMaxFPS", s)
        setf("FFlagFrameRateManagerActive", "True")
        setf("FFlagFrameRateManager", "True")
        setf("FFlagFrameRateManager2", "True")
        setf("FFlagFrameRateManager3", "True")
    end
end

function Masterstrap:ApplyOptimizerFpsUnlock(on)
    pcall(function()
        local fps_fn = setfpscap or set_fps_cap or (getgenv and type(getgenv) == "function" and (getgenv().setfpscap or getgenv().set_fps_cap))
        if fps_fn then
            fps_fn(on and 9999 or 60)
        end
        local setf = masterstrap_get_setfflag_fn()
        if setf then
            masterstrap_push_fps_flags(setf, on and 9999 or 60, on)
        end
    end)
end

-- MEGA ULTRA EDITION presets (ported v5.0 — Ultra / Mega / Potato)
local MEGA_PRESET_LFX = {
    "BloomEffect", "BlurEffect", "ColorCorrectionEffect",
    "DepthOfFieldEffect", "SunRaysEffect",
}
local MEGA_PRESET_EFF = {
    "ParticleEmitter", "Fire", "Smoke", "Sparkles",
    "Beam", "Trail", "Decal", "Texture",
    "SelectionBox", "SelectionSphere", "BillboardGui",
}

function Masterstrap:GetMegaPresetState()
    local vs = self.System.VisualStrip
    if not vs.megaPreset then
        vs.megaPreset = {
            ultra = false, mega = false, potato = false,
            descConn = nil, freezeConn = nil,
            restored = {}, texCache = {},
            savedOrigLighting = nil, savedCameraFov = nil,
        }
    end
    return vs.megaPreset
end

function Masterstrap:MegaPresetDisableProp(obj, prop, val)
    local mp = self:GetMegaPresetState()
    table.insert(mp.restored, { obj = obj, prop = prop, old = obj[prop] })
    pcall(function() obj[prop] = val end)
end

function Masterstrap:MegaPresetRestoreWhere(matchFn)
    local mp = self:GetMegaPresetState()
    for i = #mp.restored, 1, -1 do
        local r = mp.restored[i]
        if r.obj and matchFn(r.obj) then
            pcall(function() r.obj[r.prop] = r.old end)
            table.remove(mp.restored, i)
        end
    end
end

function Masterstrap:MegaPresetCaptureOrigLighting()
    local mp = self:GetMegaPresetState()
    if mp.savedOrigLighting then return end
    local lighting = game:GetService("Lighting")
    mp.savedOrigLighting = {
        GlobalShadows = lighting.GlobalShadows,
        Brightness = lighting.Brightness,
        Ambient = lighting.Ambient,
        FogEnd = lighting.FogEnd,
        FogStart = lighting.FogStart,
        FogColor = lighting.FogColor,
        EnvDiff = lighting.EnvironmentDiffuseScale,
        EnvSpec = lighting.EnvironmentSpecularScale,
        ClockTime = lighting.ClockTime,
        GeoLat = lighting.GeographicLatitude,
    }
    local cam = workspace.CurrentCamera
    if cam and mp.savedCameraFov == nil then
        mp.savedCameraFov = cam.FieldOfView
    end
end

function Masterstrap:MegaPresetApplyFps(on)
    local lighting = game:GetService("Lighting")
    if on then
        self:MegaPresetCaptureOrigLighting()
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        lighting.GlobalShadows = false
        lighting.Brightness = 0.7
        lighting.Ambient = Color3.fromRGB(70, 70, 70)
        lighting.EnvironmentDiffuseScale = 0
        lighting.EnvironmentSpecularScale = 0
        for _, v in ipairs(lighting:GetDescendants()) do
            for _, cls in ipairs(MEGA_PRESET_LFX) do
                if v:IsA(cls) and v.Enabled then
                    self:MegaPresetDisableProp(v, "Enabled", false)
                    break
                end
            end
        end
    else
        local mp = self:GetMegaPresetState()
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
        if mp.savedOrigLighting then
            local o = mp.savedOrigLighting
            lighting.GlobalShadows = o.GlobalShadows
            lighting.Brightness = o.Brightness
            lighting.Ambient = o.Ambient
            lighting.EnvironmentDiffuseScale = o.EnvDiff
            lighting.EnvironmentSpecularScale = o.EnvSpec
        end
        self:MegaPresetRestoreWhere(function(o)
            for _, cls in ipairs(MEGA_PRESET_LFX) do
                if o:IsA(cls) then return true end
            end
            return false
        end)
    end
end

function Masterstrap:MegaPresetDisableEffObj(v)
    for _, cls in ipairs(MEGA_PRESET_EFF) do
        if v:IsA(cls) then
            local p = (v:IsA("Decal") or v:IsA("Texture")) and "Transparency" or "Enabled"
            local bad = p == "Transparency" and 1 or false
            if v[p] ~= bad then self:MegaPresetDisableProp(v, p, bad) end
            break
        end
    end
end

function Masterstrap:MegaPresetApplyLag(on)
    local mp = self:GetMegaPresetState()
    local ws = workspace
    if on then
        for _, v in ipairs(ws:GetDescendants()) do
            self:MegaPresetDisableEffObj(v)
        end
        if not mp.descConn then
            mp.descConn = ws.DescendantAdded:Connect(function(inst)
                task.defer(function() self:MegaPresetDisableEffObj(inst) end)
            end)
            self:TrackConnection(mp.descConn)
        end
    else
        if mp.descConn then
            pcall(function() mp.descConn:Disconnect() end)
            mp.descConn = nil
        end
        self:MegaPresetRestoreWhere(function(o)
            for _, cls in ipairs(MEGA_PRESET_EFF) do
                if o:IsA(cls) then return true end
            end
            return false
        end)
    end
end

function Masterstrap:MegaPresetApplyFog(on)
    local lighting = game:GetService("Lighting")
    if on then
        self:MegaPresetCaptureOrigLighting()
        lighting.FogEnd = 1e10
        lighting.FogStart = 9e9
        lighting.FogColor = Color3.fromRGB(0, 0, 0)
        for _, v in ipairs(lighting:GetChildren()) do
            if v:IsA("Atmosphere") then
                for _, p in ipairs({ "Density", "Haze", "Glare", "Offset" }) do
                    self:MegaPresetDisableProp(v, p, 0)
                end
            end
            if v:IsA("Sky") then
                self:MegaPresetDisableProp(v, "MoonTextureId", "")
                self:MegaPresetDisableProp(v, "SunTextureId", "")
                self:MegaPresetDisableProp(v, "StarCount", 0)
            end
        end
    else
        local mp = self:GetMegaPresetState()
        if mp.savedOrigLighting then
            local o = mp.savedOrigLighting
            lighting.FogEnd = o.FogEnd
            lighting.FogStart = o.FogStart
            lighting.FogColor = o.FogColor
        end
        self:MegaPresetRestoreWhere(function(o)
            return o:IsA("Atmosphere") or o:IsA("Sky")
        end)
    end
end

function Masterstrap:MegaPresetApplyTex(on)
    local mp = self:GetMegaPresetState()
    local ws = workspace
    if on then
        for _, v in ipairs(ws:GetDescendants()) do
            if v:IsA("BasePart") and v.Material ~= Enum.Material.SmoothPlastic then
                table.insert(mp.texCache, { obj = v, old = v.Material })
                pcall(function() v.Material = Enum.Material.SmoothPlastic end)
            end
        end
    else
        for _, r in ipairs(mp.texCache) do
            pcall(function() r.obj.Material = r.old end)
        end
        table.clear(mp.texCache)
    end
end

function Masterstrap:MegaPresetApplyAntiFreeze(on)
    local mp = self:GetMegaPresetState()
    local cam = workspace.CurrentCamera
    local ws = workspace
    if on then
        pcall(function() if cam then cam.MaxDistance = 512 end end)
        pcall(function()
            ws.StreamingMinRadius = 64
            ws.StreamingTargetRadius = 128
        end)
        local budget = 0
        mp.freezeConn = game:GetService("RunService").Heartbeat:Connect(function(dt)
            budget = budget + dt
            if budget > 0.05 then
                budget = 0
                pcall(function() collectgarbage("step", 64) end)
            end
        end)
        self:TrackConnection(mp.freezeConn)
    else
        pcall(function() if cam then cam.MaxDistance = 1000 end end)
        pcall(function()
            ws.StreamingMinRadius = 64
            ws.StreamingTargetRadius = 512
        end)
        if mp.freezeConn then
            pcall(function() mp.freezeConn:Disconnect() end)
            mp.freezeConn = nil
        end
    end
end

function Masterstrap:MegaPresetApplyTerrainCamera(on, fov, maxDist)
    local ws = workspace
    local cam = workspace.CurrentCamera
    local mp = self:GetMegaPresetState()
    if on then
        pcall(function()
            ws.Terrain.WaterWaveSize = 0
            ws.Terrain.WaterWaveSpeed = 0
            ws.Terrain.WaterReflectance = 0
            ws.Terrain.Decoration = false
        end)
        pcall(function()
            if cam then
                if mp.savedCameraFov == nil then mp.savedCameraFov = cam.FieldOfView end
                cam.FieldOfView = fov or 60
                if maxDist then cam.MaxDistance = maxDist end
            end
        end)
    else
        pcall(function()
            ws.Terrain.WaterWaveSize = 0.15
            ws.Terrain.WaterWaveSpeed = 0.5
            ws.Terrain.WaterReflectance = 0.5
            ws.Terrain.Decoration = true
        end)
        pcall(function()
            if cam and mp.savedCameraFov then
                cam.FieldOfView = mp.savedCameraFov
                mp.savedCameraFov = nil
            end
        end)
    end
end

function Masterstrap:MegaPresetApplyPotatoExtras(on)
    local lighting = game:GetService("Lighting")
    if on then
        self:MegaPresetCaptureOrigLighting()
        lighting.ClockTime = 14
        lighting.GeographicLatitude = 0
        lighting.Brightness = 0.5
        for _, v in ipairs(lighting:GetChildren()) do
            if v:IsA("PostEffect") then
                if v.Enabled then self:MegaPresetDisableProp(v, "Enabled", false) end
            elseif v:IsA("Sky") or v:IsA("Atmosphere") then
                local mp = self:GetMegaPresetState()
                table.insert(mp.restored, { obj = v, prop = "Parent", old = lighting })
                pcall(function() v.Parent = nil end)
            end
        end
    else
        local mp = self:GetMegaPresetState()
        if mp.savedOrigLighting then
            local o = mp.savedOrigLighting
            lighting.ClockTime = o.ClockTime
            lighting.GeographicLatitude = o.GeoLat
            lighting.Brightness = o.Brightness
        end
        self:MegaPresetRestoreWhere(function(o)
            return o:IsA("PostEffect") or o:IsA("Sky") or o:IsA("Atmosphere")
        end)
    end
end

function Masterstrap:MegaPresetApplyCore(on)
    self:MegaPresetApplyFps(on)
    self:MegaPresetApplyLag(on)
    self:MegaPresetApplyFog(on)
    self:MegaPresetApplyTex(on)
end

function Masterstrap:ClearOptimizerPresets(except_clean)
    local keys = { "OptimizerUltraMode", "OptimizerMegaBoost", "OptimizerPotatoMode" }
    for _, k in ipairs(keys) do
        if k ~= except_clean and self:IsFlagToggleOn(k) then
            self:SetFlagInternal(k, "False", true)
            if k == "OptimizerUltraMode" then self:ApplyOptimizerPresetUltra(false)
            elseif k == "OptimizerMegaBoost" then self:ApplyOptimizerPresetMega(false)
            else self:ApplyOptimizerPresetPotato(false) end
            self:RefreshUIVisuals(k)
        end
    end
end

function Masterstrap:ApplyOptimizerPresetUltra(on)
    local mp = self:GetMegaPresetState()
    mp.ultra = on
    if on then mp.mega = false; mp.potato = false end
    self:MegaPresetApplyCore(on)
    if not on then
        mp.savedOrigLighting = nil
    end
    if on then
        self:Log("Ultra Mode: FPS + Lag + Fog + Tex.")
        self:ShowOptimizerToast("Ultra Mode", "FPS, lag, fog & texture boost.", 0)
    end
end

function Masterstrap:ApplyOptimizerPresetMega(on)
    local mp = self:GetMegaPresetState()
    mp.mega = on
    if on then mp.ultra = false; mp.potato = false end
    self:MegaPresetApplyCore(on)
    self:MegaPresetApplyAntiFreeze(on)
    self:MegaPresetApplyTerrainCamera(on, 60, nil)
    if not on then
        self:MegaPresetApplyAntiFreeze(false)
        self:MegaPresetApplyTerrainCamera(false)
        mp.savedOrigLighting = nil
    end
    if on then
        self:Log("Mega Boost: Ultra + Anti-Freeze + Terrain + Camera.")
        self:ShowOptimizerToast("Mega Boost", "Ultra stack + stability + terrain.", 0)
    end
end

function Masterstrap:ApplyOptimizerPresetPotato(on)
    local mp = self:GetMegaPresetState()
    mp.potato = on
    if on then mp.ultra = false; mp.mega = false end
    if on and self:IsFlagToggleOn("OptimizerGraySkyEnable") then
        self:SetFlagInternal("OptimizerGraySkyEnable", "False", true)
        self:DisableGraySky()
        self:RefreshUIVisuals("OptimizerGraySkyEnable")
    end
    self:MegaPresetApplyCore(on)
    self:MegaPresetApplyAntiFreeze(on)
    if on then
        self:MegaPresetApplyPotatoExtras(true)
        self:MegaPresetApplyTerrainCamera(true, 55, 256)
        local vs = self.System.VisualStrip
        vs.potatoFps = true
        self:ApplyFpsCap(MASTERSTRAP_POTATO_TARGET_FPS)
        self:Log("Potato Mode: max lightweight · FPS cap " .. tostring(MASTERSTRAP_POTATO_TARGET_FPS) .. ".")
        self:ShowOptimizerToast("Potato Mode", "Lightweight preset · " .. tostring(MASTERSTRAP_POTATO_TARGET_FPS) .. " FPS cap.", 0)
    else
        self:MegaPresetApplyCore(false)
        self:MegaPresetApplyPotatoExtras(false)
        self:MegaPresetApplyAntiFreeze(false)
        self:MegaPresetApplyTerrainCamera(false)
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam then cam.MaxDistance = 1000 end
        end)
        mp.savedOrigLighting = nil
        self:ReleasePotatoFpsCap()
    end
end

function Masterstrap:ApplyOptimizerVulkan(on)
    if on then
        self:EnableVulkanRenderer(false)
    else
        self:DisableVulkanRenderer()
    end
end

function Masterstrap:ApplyFpsCap(maxFps)
    local cap = math.floor(tonumber(maxFps) or MASTERSTRAP_POTATO_TARGET_FPS)
    if cap < 1 then cap = MASTERSTRAP_POTATO_TARGET_FPS end
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen", "False", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen2", "False", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen3", "False", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen4", "False", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen5", "False", true)
    self:SetFlagInternal("DFFlagVariableMaxFpsEnabled", "True", true)
    self:SetFlagInternal("DFIntTaskSchedulerTargetFps", cap, true)
    self:SetFlagInternal("FIntFRMMaxFPS", cap, true)
    self:SetFlagInternal("FFlagFrameRateManagerActive", "False", true)
    self:SetFlagInternal("FFlagFrameRateManager", "False", true)
    self:SetFlagInternal("FFlagFrameRateManager2", "False", true)
    self:SetFlagInternal("FFlagFrameRateManager3", "False", true)
    if setfflag or set_fflag then
        pcall(function()
            masterstrap_push_fps_flags(setfflag or set_fflag, cap, true)
        end)
    end
    if setfpscap then pcall(function() setfpscap(cap) end) end
end

function Masterstrap:RestoreDefaultFpsCap()
    local target = tonumber(self.ActiveFlags[normalize_flag("DFIntTaskSchedulerTargetFps")])
        or tonumber(self.ActiveFlags["DFIntTaskSchedulerTargetFps"]) or 60
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen", "True", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen2", "True", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen3", "True", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen4", "True", true)
    self:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen5", "True", true)
    self:SetFlagInternal("DFIntTaskSchedulerTargetFps", target, true)
    self:SetFlagInternal("FIntFRMMaxFPS", target, true)
    self:SetFlagInternal("FFlagFrameRateManagerActive", "True", true)
    self:SetFlagInternal("FFlagFrameRateManager", "True", true)
    self:SetFlagInternal("FFlagFrameRateManager2", "True", true)
    self:SetFlagInternal("FFlagFrameRateManager3", "True", true)
    if setfflag or set_fflag then
        pcall(function()
            masterstrap_push_fps_flags(setfflag or set_fflag, target, false)
        end)
    end
    if setfpscap then pcall(function() setfpscap(target) end) end
end

function Masterstrap:ReleasePotatoFpsCap()
    local vs = self.System.VisualStrip
    if not vs then return end
    vs.potatoFps = false
    if vs.fpsUnlock or self:IsFlagToggleOn("OptimizerFpsUnlock") then
        self:ApplyFpsCap(9999)
        vs.fpsUnlock = true
    else
        self:RestoreDefaultFpsCap()
    end
end

function Masterstrap:ApplyOptimizerFpsUnlock(on)
    local vs = self.System.VisualStrip
    if not on then
        vs.fpsUnlock = false
        if vs.potatoFps then return end
        self:RestoreDefaultFpsCap()
        return
    end
    vs.fpsUnlock = true
    self:ApplyFpsCap(9999)
end

-- Optimizer tab toggles persist to disk (Build 040). Only preset keys stay out of presets save sanitize.
local MASTERSTRAP_OPTIMIZER_PERSIST_KEY = "FFlagDebugGraphicsPreferVulkan"

local MASTERSTRAP_OPTIMIZER_TOGGLES = {
    "NoTexturesEnable",
    "NoMeshesEnable",
    "OptimizerVulkanEnable",
    MASTERSTRAP_OPTIMIZER_PERSIST_KEY,
    "OptimizerFpsUnlock",
    "OptimizerLowSkyEnable",
    "OptimizerGraySkyEnable",
    "OptimizerNoLightsParticlesEnable",
    "OptimizerTerrainWaterEnable",
    "OptimizerMegaFpsBoost",
    "OptimizerMegaAntiLag",
    "OptimizerMegaAntiFreeze",
    "OptimizerUltraMode",
    "OptimizerMegaBoost",
    "OptimizerPotatoMode",
}

local MASTERSTRAP_OPTIMIZER_EPHEMERAL = {}

function Masterstrap:HasAnyOptimizerEnabled()
    for _, key in ipairs(MASTERSTRAP_OPTIMIZER_TOGGLES) do
        if self:IsFlagToggleOn(key) then return true end
    end
    return false
end

function Masterstrap:StripEphemeralOptimizerFlags()
    if getgenv then
        local g = getgenv()
        if g and g.MasterstrapAutoInjectSession and type(g.MasterstrapSessionInjectedFlags) == "table" then
            return
        end
    end
    for key in pairs(MASTERSTRAP_OPTIMIZER_EPHEMERAL) do
        self.ActiveFlags[key] = "False"
    end
end

function Masterstrap:SanitizeSavedPresetsOptimizerFlags()
    for _, preset in pairs(self.SavedPresets or {}) do
        if type(preset) == "table" then
            for key in pairs(MASTERSTRAP_OPTIMIZER_EPHEMERAL) do
                preset[key] = nil
            end
        end
    end
end

function Masterstrap:MigrateOptimizerFlags()
    if self.ActiveFlags["PotatoMode"] ~= nil then
        self.ActiveFlags["PotatoMode"] = nil
    end
    if self.ActiveFlags["Unlock240FPS"] ~= nil then
        self.ActiveFlags["Unlock240FPS"] = nil
    end
    self:SanitizeSavedPresetsOptimizerFlags()
end

function Masterstrap:FinalizeOptimizerTab()
    self:SyncVisualStripFromFlags()
end

function Masterstrap:SyncVisualStripFromFlags()
    if not self.System.AccessGranted then return end
    if not self.System.UserHasInjected then return end
    local vs = self.System.VisualStrip
    local mp = self:GetMegaPresetState()
    local presetOn = self:IsFlagToggleOn("OptimizerUltraMode")
        or self:IsFlagToggleOn("OptimizerMegaBoost")
        or self:IsFlagToggleOn("OptimizerPotatoMode")

    if self:IsFlagToggleOn("OptimizerUltraMode") then
        self:ApplyOptimizerPresetUltra(true)
    elseif mp and mp.ultra then
        self:ApplyOptimizerPresetUltra(false)
    end

    if self:IsFlagToggleOn("OptimizerMegaBoost") then
        self:ApplyOptimizerPresetMega(true)
    elseif mp and mp.mega then
        self:ApplyOptimizerPresetMega(false)
    end

    if self:IsFlagToggleOn("OptimizerPotatoMode") then
        self:ApplyOptimizerPresetPotato(true)
    elseif mp and mp.potato then
        self:ApplyOptimizerPresetPotato(false)
    end

    if presetOn then return end

    if self:IsFlagToggleOn("NoMeshesEnable") then
        self:EnableNoMeshes(true)
    elseif vs.noMeshes then
        self:DisableNoMeshes()
    end
    if self:IsFlagToggleOn("OptimizerLowSkyEnable") then
        self:EnableLowTextureSky(true)
    elseif vs.lowSky then
        self:DisableLowTextureSky()
    end
    local isGraySky = self:IsFlagToggleOn("OptimizerGraySkyEnable")
        or self:IsFlagToggleOn("GraySkyEnable")
        or self:IsFlagToggleOn("DebugSkyGray")
        or self:IsFlagToggleOn("FFlagDebugSkyGray")
        or self:IsFlagToggleOn("DFFlagDebugSkyGray")

    if isGraySky then
        self:EnableGraySky(true)
    elseif vs.graySky then
        self:DisableGraySky()
    end

    local isNoTextures = self:IsFlagToggleOn("NoTexturesEnable")
        or self:IsFlagToggleOn("OptimizerNoTexturesEnable")
        or self:IsFlagToggleOn("DebugDisableOTAMaterialTexture")
        or self:IsFlagToggleOn("FFlagDebugDisableOTAMaterialTexture")
        or (tonumber(self.ActiveFlags["DebugTextureManagerSkipMips"]) and tonumber(self.ActiveFlags["DebugTextureManagerSkipMips"]) >= 6)
        or (tonumber(self.ActiveFlags["FIntDebugTextureManagerSkipMips"]) and tonumber(self.ActiveFlags["FIntDebugTextureManagerSkipMips"]) >= 6)

    if isNoTextures then
        self:EnableNoTextures(true)
    elseif vs.noTextures then
        self:DisableNoTextures()
    end

    local isNoParticles = self:IsFlagToggleOn("OptimizerNoLightsParticlesEnable")
        or self:IsFlagToggleOn("NoLightsParticlesEnable")
        or self:IsFlagToggleOn("DebugDisableParticles")
        or self:IsFlagToggleOn("FFlagDebugDisableParticles")

    if isNoParticles then
        self:EnableNoLightsParticles(true)
    elseif vs.noLightsParticles then
        self:DisableNoLightsParticles()
    end

    local isNoShadows = self:IsFlagToggleOn("DebugForceDisableShadows")
        or self:IsFlagToggleOn("FFlagDebugForceDisableShadows")
        or self:IsFlagToggleOn("Shadows")
        or (tonumber(self.ActiveFlags["RenderShadowIntensity"]) and tonumber(self.ActiveFlags["RenderShadowIntensity"]) == 0)
        or (tonumber(self.ActiveFlags["FIntRenderShadowIntensity"]) and tonumber(self.ActiveFlags["FIntRenderShadowIntensity"]) == 0)

    if isNoShadows then
        pcall(function()
            game:GetService("Lighting").GlobalShadows = false
            game:GetService("Lighting").ShadowSoftness = 0
        end)
    end

    local isDisableGrass = self:IsFlagToggleOn("DisableGrass")
        or (tonumber(self.ActiveFlags["RenderGrassHeightScaler"]) and tonumber(self.ActiveFlags["RenderGrassHeightScaler"]) == 0)
        or (tonumber(self.ActiveFlags["FintRenderGrassHeightScaler"]) and tonumber(self.ActiveFlags["FintRenderGrassHeightScaler"]) == 0)

    if isDisableGrass then
        pcall(function()
            workspace.GrassLength = 0
        end)
    end

    local frmQuality = tonumber(self.ActiveFlags["DebugFRMQualityLevelOverride"]) or tonumber(self.ActiveFlags["DFIntDebugFRMQualityLevelOverride"])
    if frmQuality and frmQuality <= 1 then
        pcall(function()
            settings():GetService("RenderSettings").EditQualityLevel = frmQuality
            settings():GetService("RenderSettings").QualityLevel = frmQuality
            pcall(function() settings():GetService("Rendering").QualityLevel = frmQuality end)
        end)
    end

    if self:IsFlagToggleOn("OptimizerTerrainWaterEnable") then
        self:EnableTerrainWaterOptimize(true)
    elseif vs.terrainWater then
        self:DisableTerrainWaterOptimize()
    end
    if self:IsFlagToggleOn("OptimizerVulkanEnable") then
        self:EnableVulkanRenderer(true)
    elseif vs.vulkanRenderer then
        self:DisableVulkanRenderer()
    end
    if self:IsFlagToggleOn("OptimizerFpsUnlock") then
        self:ApplyOptimizerFpsUnlock(true)
    elseif vs.fpsUnlock then
        self:ApplyOptimizerFpsUnlock(false)
    end
    local mb = vs.megaBoost
    if self:IsFlagToggleOn("OptimizerMegaFpsBoost") then
        self:ApplyOptimizerMegaFpsBoost(true)
    elseif mb and mb.fpsBoost then
        self:ApplyOptimizerMegaFpsBoost(false)
    end
    if self:IsFlagToggleOn("OptimizerMegaAntiLag") then
        self:ApplyOptimizerMegaAntiLag(true)
    elseif mb and mb.antiLag then
        self:ApplyOptimizerMegaAntiLag(false)
    end
    if self:IsFlagToggleOn("OptimizerMegaAntiFreeze") then
        self:ApplyOptimizerMegaAntiFreeze(true)
    elseif mb and mb.antiFreeze then
        self:ApplyOptimizerMegaAntiFreeze(false)
    end
end

function Masterstrap:ReapplyVisualStripAfterJoin()
    task.spawn(function()
        if not game:IsLoaded() then
            pcall(function() game.Loaded:Wait() end)
        end
        task.wait(0.65)
        if not self.System or not self.System.VisualStrip then return end
        if not self.System.UserHasInjected then return end
        self:SyncVisualStripFromFlags()
    end)
end

function Masterstrap:SetupVisualStripLifecycle()
    local vs = self.System.VisualStrip
    if vs._lifecycle then return end
    vs._lifecycle = true

    pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        self:TrackPersistentConnection(lp.CharacterAdded:Connect(function()
            self:ReapplyVisualStripAfterJoin()
        end))
    end)

    pcall(function()
        local last_job = game.JobId
        task.spawn(function()
            while self.System.IsRunning do
                task.wait(1.25)
                if game.JobId ~= last_job then
                    last_job = game.JobId
                    self:ReapplyVisualStripAfterJoin()
                end
            end
        end)
    end)
end

function Masterstrap:EnforceUIOverridesOnCustomBox()
    local text = ""
    if self.UI and self.UI.CustomInput then
        text = self.UI.CustomInput.Text or ""
    end
    if text == "" then
        text = tostring(self.ActiveFlags["_CustomBox"] or self.CustomBoxData or "")
    end
    if text == "" then return "" end

    local decoded_ok, decoded = pcall(function()
        return HttpService:JSONDecode(text)
    end)

    if not decoded_ok or type(decoded) ~= "table" then
        return text
    end

    local modified = false
    for json_key, json_val in pairs(decoded) do
        local override_val_native, override_val_str = self:GetEngineFlagUIOverride(json_key)
        if override_val_native ~= nil then
            if decoded[json_key] ~= override_val_native then
                decoded[json_key] = override_val_native
                modified = true
            end
        end
    end

    -- Thêm / ép đè flag derived từ toggle UI (GraySky, SkipMips, DisplayFPS…) kể cả khi chưa có trong TextBox
    local ui_queue = self:BuildUIInjectQueue()
    for _, data in ipairs(ui_queue) do
        local clean, val, orig = data[1], data[2], data[3]
        local json_key = (orig and orig ~= "") and orig or clean
        local override_native, _ = self:GetEngineFlagUIOverride(json_key)
        local use_val
        if override_native ~= nil then
            use_val = override_native
        else
            local s = tostring(val):lower()
            if s == "true" then use_val = true
            elseif s == "false" then use_val = false
            else use_val = tonumber(val) or val end
        end
        if decoded[json_key] ~= use_val then
            decoded[json_key] = use_val
            modified = true
        end
        if clean ~= json_key and decoded[clean] ~= use_val then
            decoded[clean] = use_val
            modified = true
        end
    end

    if modified then
        local encode_ok, new_json = pcall(function()
            return HttpService:JSONEncode(decoded)
        end)
        if encode_ok and new_json then
            text = new_json
            -- Synchronize in memory only; updating large Text property on UI during injection triggers heap rendering crashes on mobile
            self.ActiveFlags["_CustomBox"] = text
            self.CustomBoxData = text
        end
    end

    return text
end

function Masterstrap:ApplyUIForcedOverridesToCatalog()
    local ui_queue = self:BuildUIInjectQueue()
    for _, data in ipairs(ui_queue) do
        local clean, val, orig = data[1], data[2], data[3]
        local key = (orig and orig ~= "") and orig or clean
        self.InjectCatalog[clean] = { val = tostring(val), orig = key }
        self.OriginalNames[clean] = key
    end
end

function Masterstrap:RebuildUIForcedFlags()
    self.UIForcedFlags = {}
    local ui_queue = self:BuildUIInjectQueue()
    for _, data in ipairs(ui_queue) do
        local clean, val, orig = data[1], data[2], data[3]
        local sval = tostring(val)
        self.UIForcedFlags[clean] = sval
        if orig and orig ~= "" then
            self.UIForcedFlags[normalize_flag(orig)] = sval
        end
    end
    for clean, entry in pairs(self.InjectCatalog or {}) do
        local orig = type(entry) == "table" and entry.orig or clean
        local _, forced = self:GetEngineFlagUIOverride(orig or clean)
        if forced ~= nil then
            self.UIForcedFlags[clean] = tostring(forced)
        end
    end
    return self.UIForcedFlags
end

function Masterstrap:ApplyUIForcedToNativeFlags()
    self:RebuildUIForcedFlags()
    for clean, val in pairs(self.UIForcedFlags) do
        self.NativeFlags[clean] = val
    end
end

function Masterstrap:ReinforceUIForcedFlagsOnly()
    if not self.UIForcedFlags or not next(self.UIForcedFlags) then return end
    for clean_name, val in pairs(self.UIForcedFlags) do
        local orig = self.OriginalNames[clean_name]
        masterstrap_apply_flag_full(clean_name, tostring(val), orig, 0, {
            skip_verify = true,
            no_readback = true,
            max_attempts = 3,
        })
    end
end

function Masterstrap:SyncCustomBoxFromUI()
    local text = self:EnforceUIOverridesOnCustomBox()
    if text == "" then
        if self.UI and self.UI.CustomInput then
            text = self.UI.CustomInput.Text or ""
        end
        if text == "" then
            text = tostring(self.ActiveFlags["_CustomBox"] or self.CustomBoxData or "")
        end
    end
    self.ActiveFlags["_CustomBox"] = text
    self.CustomBoxData = text
    return text
end

function Masterstrap:GetCustomBoxRawText()
    if self.UI and self.UI.CustomInput then
        local t = self.UI.CustomInput.Text
        if t and t ~= "" then return t end
    end
    return tostring(self.ActiveFlags["_CustomBox"] or self.CustomBoxData or "")
end

function Masterstrap:PrepareCustomCatalogFromTextbox(opts)
    opts = opts or {}
    local text
    if opts.raw == true then
        text = self:GetCustomBoxRawText()
    else
        text = self:SyncCustomBoxFromUI()
    end
    local catalog, stats = self:ParseCustomFlagsToCatalog(text)
    self.System.LastCustomParseStats = stats
    self.InjectCatalog = catalog
    if opts.merge_ui == true then
        self:ApplyUIForcedOverridesToCatalog()
    end
    return stats.accepted or 0, stats
end

function Masterstrap:RefreshInjectButtonText()
    if not self.UI or not self.UI.InjectBtn then return end
    local collapsed = self.UI.SidebarCollapsed == true
    local injecting = self.System and self.System.IsInjecting == true
    local text
    if injecting then
        text = collapsed and "..." or "RUNNING"
    else
        text = collapsed and "INJ" or "INJECT"
    end
    if self.UI.InjectText then
        self.UI.InjectText.Text = text
    else
        self.UI.InjectBtn.Text = text
    end
end

function Masterstrap:RunPostRejoinAutoInject()
    if self.System._rejoinInjectScheduled then return end
    self.System._rejoinInjectScheduled = true
    task.spawn(function()
        if not game:IsLoaded() then
            pcall(function() game.Loaded:Wait() end)
        end
        task.wait(2.5)
        local lp = Players.LocalPlayer
        if lp and not lp.Character then
            pcall(function() lp.CharacterAdded:Wait() end)
            task.wait(0.8)
        end
        if not self.System or not self.System.IsRunning or not self.System.AccessGranted then return end
        pcall(function() self:ApplyUIForcedToNativeFlags() end)
        pcall(function() self:InitializeHook(true) end)
        pcall(function() self:ReinforceUIForcedFlagsOnly() end)
        pcall(function() self:InjectAll() end)
        local deadline = os.clock() + 120
        while self.System.IsInjecting and os.clock() < deadline do
            task.wait(0.25)
        end
        task.wait(1)
        pcall(function() self:InitializeHook(true) end)
        pcall(function() self:SyncVisualStripFromFlags() end)
        pcall(function() self:ReapplyVisualStripAfterJoin() end)
        task.wait(2)
        pcall(function() self:SyncVisualStripFromFlags() end)
        for clean_name, _ in pairs(self.UIRegistry or {}) do
            if self:IsFlagToggleOn(clean_name) and self.Callbacks[clean_name] then
                pcall(function() self.Callbacks[clean_name](true) end)
            end
        end
        pcall(function()
            if getgenv then getgenv().MasterstrapAutoInjectSession = false end
        end)
        pcall(function() self:MarkRejoinSessionComplete() end)
        pcall(function() self:QueueAutoInjectOnTeleport() end)
        self:Log("[Rejoin] Auto-inject + visual strip restored.")
        self.System._rejoinInjectScheduled = false
    end)
end

function Masterstrap:InjectAll()
    if not self.System.AccessGranted then
        self:SetInjectProgressLine("Key required")
        return
    end
    if self.System.IsInjecting then return end
    self.System.IsInjecting = true
    self.System.CurrentInjectId = (self.System.CurrentInjectId or 0) + 1
    local inject_id = self.System.CurrentInjectId

    self:ClearConsole()
    self:MigrateLegacyActiveFlagsBloat()
    self:PurgeInjectBloat()
    self.System.UserHasInjected = true

    -- Always read latest Custom Box text before building inject queue
    -- TextBox JSON only (built-in ~35 UI toggles inject separately in phase 2)
    local custom_parsed, parse_stats = self:PrepareCustomCatalogFromTextbox({ raw = true, merge_ui = false })

    if self.UI.InjectBtn then 
        if self.UI.InjectBg then self.UI.InjectBg.BackgroundColor3 = self.Theme.ToggleOff end
        self:RefreshInjectButtonText()
    end

    self:DetectCapabilities()
    local cap = self.System.Capabilities
    if not cap.setfflag and not self.System.IsHooked then
        warn("[Masterstrap] Limited executor — few flags may apply.")
    end

    -- Do NOT hook libroblox during inject (wrong offset = instant crash on mobile builds)

    -- Step 2: rebuild NativeFlags
    self.NativeFlags = {}
    for clean, entry in pairs(self.InjectCatalog) do
        self.NativeFlags[clean] = entry.val
    end

    for clean_name, _ in pairs(self.UIRegistry) do
        if self:ShouldInjectUIFlag(clean_name) then
            self.NativeFlags[clean_name] = self.ActiveFlags[clean_name]
        end
    end
    self:ApplyUIForcedToNativeFlags()
    local ui_queue = self:BuildUIInjectQueue()

    local custom_text = self:GetCustomBoxRawText()
    if custom_parsed == 0 and custom_text ~= "" then
        local blocked = parse_stats and parse_stats.blocked or 0
        local rejected = parse_stats and parse_stats.rejected or 0
        if blocked > 0 or rejected > 0 then
            warn("[Masterstrap] Custom box: 0 mobile flags queued · blocked=" .. blocked .. " rejected=" .. rejected)
        else
            warn("[Masterstrap] Custom box has text but 0 flags parsed — check JSON format.")
        end
    elseif custom_parsed > 0 then
        local blocked = parse_stats and parse_stats.blocked or 0
        if blocked > 0 then
            self:Log("[Custom] Parsed " .. custom_parsed .. " mobile flags · " .. blocked .. " desktop flags skipped")
        end
    end
    local raw_custom_queue, skipped_invalid = self:BuildCustomInjectQueue()

    if self.System.LastCustomInjectJobId ~= game.JobId then
        self.System.LastCustomInjectJobId = game.JobId
        self.System.LastCustomInjectValues = {}
        self.System.LastCustomInjectStates = {}
    end
    local custom_value_cache = self.System.LastCustomInjectValues or {}
    local custom_state_cache = self.System.LastCustomInjectStates or {}
    self.System.LastCustomInjectValues = custom_value_cache
    self.System.LastCustomInjectStates = custom_state_cache

    -- Inject 100% of custom flags every time InjectAll is executed
    local custom_queue = raw_custom_queue
    local skipped_unchanged = 0

    local total = #ui_queue + #custom_queue
    local pacing = masterstrap_compute_inject_pacing(total)
    local safe_batch = #raw_custom_queue >= MASTERSTRAP_SAFE_BATCH_THRESHOLD

    local no_readback = total >= MASTERSTRAP_INJECT_NO_READBACK_THRESHOLD
    local inject_opts = {
        skip_verify = pacing.skip_verify or no_readback,
        no_readback = no_readback,
        smart_variants = (total >= 100) and not no_readback,
        max_attempts = (pacing.drip_max_attempts > 0) and pacing.drip_max_attempts or nil,
    }
    if no_readback then
        inject_opts.smart_variants = (total >= 100)
        inject_opts.skip_verify = true
    end

    -- Step 3: two-phase drip — Phase 1 Custom textbox, Phase 2 Forced UI (UI wins on duplicate names)
    local inject_phases = {
        { label = "Custom", queue = custom_queue },
        { label = "UI", queue = ui_queue },
    }

    task.spawn(function()
        if self.System.CurrentInjectId ~= inject_id then return end

        local count = 0
        local apply_ok = 0
        local apply_fail = 0
        local confirmed_count = 0
        local accepted_count = 0
        local submitted_count = 0
        local native_latency_ema = 0
        local slow_native_streak = 0
        local drip_failed = {}
        local combined_queue = {}
        for _, q in ipairs(ui_queue) do combined_queue[#combined_queue + 1] = q end
        for _, q in ipairs(custom_queue) do combined_queue[#combined_queue + 1] = q end

        self:Log("[Inject Start] Total Flags: " .. total .. " (Custom: " .. #custom_queue .. ", UI Forced: " .. #ui_queue .. ")")
        if safe_batch then
            self:SetInjectProgressLine("Safe batch · 0 / " .. total)
        else
            self:SetInjectProgressLine("Starting · 0 / " .. total)
        end

        for _, phase in ipairs(inject_phases) do
            if self.System.CurrentInjectId ~= inject_id then
                self:Log("[System] Inject cancelled.")
                return
            end
            local phase_queue = phase.queue
            local phase_total = #phase_queue
            if phase_total > 0 then
                self:SetInjectProgressLine(phase.label .. " · 0 / " .. phase_total)
                local phase_count = 0

                for _, data in ipairs(phase_queue) do
                    if self.System.CurrentInjectId ~= inject_id then
                        self:Log("[System] Inject cancelled.")
                        return
                    end

                    local clean, val, orig, is_custom = data[1], data[2], data[3], data[4]
                    count = count + 1
                    phase_count = phase_count + 1

                    if cap.setfflag then
                        local flag_opts = {
                            skip_verify = true,
                            no_readback = true,
                            -- UI forced flags always get full variant attempts; custom batch may cap
                            max_attempts = (not is_custom) and 3 or ((total >= 100) and 1 or 3),
                        }
                        local native_started = os.clock()
                        local ok_applied, _, apply_state =
                            masterstrap_apply_flag_full(clean, val, orig, 0, flag_opts)
                        local native_elapsed = math.max(0, os.clock() - native_started)
                        if native_latency_ema == 0 then
                            native_latency_ema = native_elapsed
                        else
                            native_latency_ema = native_latency_ema * 0.82 + native_elapsed * 0.18
                        end
                        if native_elapsed >= 0.03 or native_latency_ema >= 0.018 then
                            slow_native_streak = slow_native_streak + 1
                        else
                            slow_native_streak = math.max(0, slow_native_streak - 1)
                        end

                        if ok_applied then
                            apply_ok = apply_ok + 1
                            if not is_custom then
                                self.NativeFlags[clean] = tostring(val)
                                if not self.UIForcedFlags then self.UIForcedFlags = {} end
                                self.UIForcedFlags[clean] = tostring(val)
                            end
                            if apply_state == "confirmed" then
                                confirmed_count = confirmed_count + 1
                            elseif apply_state == "accepted" then
                                accepted_count = accepted_count + 1
                            else
                                submitted_count = submitted_count + 1
                            end
                            if is_custom then
                                local cache_key = (orig and orig ~= "") and orig or clean
                                custom_state_cache[cache_key] = apply_state
                                if apply_state == "confirmed" or apply_state == "accepted" then
                                    custom_value_cache[cache_key] = val
                                else
                                    custom_value_cache[cache_key] = nil
                                end
                            end
                        else
                            apply_fail = apply_fail + 1
                            if is_custom then
                                local cache_key = (orig and orig ~= "") and orig or clean
                                custom_state_cache[cache_key] = apply_state or "rejected"
                                custom_value_cache[cache_key] = nil
                            end
                            drip_failed[#drip_failed + 1] = data
                        end
                    end

                    -- Log every UI flag and every Custom flag to diagnostic console without FAILED suffix
                    local flag_label = (orig and orig ~= "") and orig or clean
                    if not is_custom then
                        self:Log("[UI Inject " .. phase_count .. "/" .. phase_total .. "] " .. flag_label .. " = " .. tostring(val))
                    else
                        self:Log("[Custom #" .. phase_count .. "/" .. phase_total .. "] " .. flag_label .. " = " .. tostring(val))
                    end

                    local report_stride = math.max(1, pacing.log_stride or 1)
                    local should_report = phase_count == 1
                        or phase_count == phase_total
                        or phase_count % report_stride == 0
                    if should_report then
                        self:SetInjectProgressLine(phase.label .. " " .. phase_count .. "/" .. phase_total .. " · " .. flag_label .. "=" .. tostring(val))
                    end

                    task.wait(pacing.drip_wait)

                    -- Missing offsets are expected and often return false
                    -- immediately; only throttle when the native call itself
                    -- becomes slow, which indicates executor queue pressure.
                    if slow_native_streak >= 4 then
                        self:SetInjectProgressLine("Executor busy · " .. count .. "/" .. total)
                        masterstrap_inject_yield_frames(3)
                        task.wait(safe_batch and 0.18 or 0.1)
                        slow_native_streak = 0
                    end

                    if count % 6 == 0 then
                        masterstrap_inject_yield_frames(1)
                    end

                    if pacing.batch_every > 0 and count % pacing.batch_every == 0 then
                        task.wait(pacing.batch_pause)
                        if pacing.batch_frames > 0 then
                            masterstrap_inject_yield_frames(pacing.batch_frames)
                        end
                    end

                    if pacing.chunk_every > 0 and count % pacing.chunk_every == 0 then
                        self:SetInjectProgressLine("Pause " .. count .. "/" .. total)
                        masterstrap_inject_yield_frames(4)
                        task.wait(pacing.chunk_pause)
                        pcall(function() collectgarbage("step", 96) end)
                    end
                end

                if phase.label == "UI" then
                    if #ui_queue > 0 then
                        local recap_stride = safe_batch and math.max(4, pacing.log_stride or 1) or 1
                        for i, ui_data in ipairs(ui_queue) do
                            if i == 1 or i == #ui_queue or i % recap_stride == 0 then
                                self:LogInjectFlagLine(ui_data[1], ui_data[2], ui_data[3])
                            end
                        end
                    end
                elseif phase.label == "Custom" and #ui_queue > 0 then
                    masterstrap_inject_yield_frames(2)
                    task.wait(0.15)
                end
            end
        end

        if self.System.CurrentInjectId ~= inject_id then return end

        -- Step 4: large batches never call getfflag (verify sweep crashes executor at 500+).
        if not no_readback and cap.setfflag and #drip_failed > 0 then
            self:SetInjectProgressLine("Finalizing...")
            masterstrap_inject_yield_frames(2)
            task.wait(0.15)
            local retry_opts = {
                skip_verify = true,
                no_readback = true,
                smart_variants = false,
                max_attempts = nil,
            }
            masterstrap_retry_inject_entries(drip_failed, pacing.variant_wait, retry_opts, 0.14)
            masterstrap_inject_yield_frames(2)
        elseif not no_readback and total < 50 and cap.getfflag then
            self:SetInjectProgressLine("Finalizing...")
            masterstrap_inject_yield_frames(1)
            task.wait(0.1)
            local _, sample_failed = masterstrap_audit_inject_queue(combined_queue, 8, 0.012, 20)
            if sample_failed and #sample_failed > 0 then
                local retry_opts = { skip_verify = true, no_readback = true, smart_variants = false, max_attempts = nil }
                masterstrap_retry_inject_entries(sample_failed, pacing.variant_wait, retry_opts, 0.1)
            end
        end

        if self.System.CurrentInjectId ~= inject_id then return end

        if no_readback then
            self.System.ReinforcerPausedUntil = os.time() + MASTERSTRAP_REINFORCE_POST_INJECT_PAUSE
        end

        pcall(function() self:ApplyUIForcedToNativeFlags() end)

        self:PurgeInjectBloat()
        self:MigrateLegacyActiveFlagsBloat()
        task.spawn(function()
            if self.System.CurrentInjectId ~= inject_id then return end
            masterstrap_inject_yield_frames(12)
            task.wait(1.25)
            pcall(function()
                self:SaveToDisk({
                    defer_cloud = no_readback,
                    migrate_custom_bloat = true,
                })
            end)
        end)

        -- Re-apply visual strip modifications and active UI callbacks
        pcall(function()
            self:SyncVisualStripFromFlags()
        end)
        for clean_name, _ in pairs(self.UIRegistry) do
            if self:IsFlagToggleOn(clean_name) and self.Callbacks[clean_name] then
                pcall(function()
                    self.Callbacks[clean_name](true)
                end)
            end
        end

        pcall(function()
            if getgenv and getgenv().MasterstrapAutoInjectSession then
                task.spawn(function()
                    task.wait(1.5)
                    pcall(function() self:ReapplyVisualStripAfterJoin() end)
                    task.wait(2)
                    pcall(function() self:SyncVisualStripFromFlags() end)
                end)
            end
        end)

        self.System.IsInjecting = false
        if self.UI.InjectBtn then 
            if self.UI.InjectBg then self.UI.InjectBg.BackgroundColor3 = self.Theme.Accent end
            self:RefreshInjectButtonText()
        end

        self.System.LastInjectStats = {
            injected_total = total,
            processed = count,
            setfflag_ok = apply_ok,
            setfflag_fail = apply_fail,
            setfflag_confirmed = confirmed_count,
            setfflag_accepted = accepted_count,
            setfflag_submitted = submitted_count,
            skipped_invalid = skipped_invalid,
            skipped_unchanged = skipped_unchanged,
            native_latency_ms = math.floor(native_latency_ema * 100000 + 0.5) / 100,
        }
        self.System.LastInjectFinish = os.time()

        pcall(function() self:InitializeHook(false) end)
        pcall(function() self:InstallPersistentDaemon() end)

        pcall(function()
            self:SaveRejoinSessionState()
            self:CaptureRunningScriptSource()
            self:QueueAutoInjectOnTeleport()
        end)

        if self.System.IsHooked then
            self:Log("[Engine] Native FFlag hook ON — flags persist at engine read layer.")
        end

        self:Log("[Inject Finished] Processed " .. count .. "/" .. total .. " flags")
        self:SetInjectProgressLine("Ready")
    end)
end

function Masterstrap:InitializeHook(force)
    if force then
        self.System.IsHooked = false
    end
    if self.System.IsHooked then return true end

    self:DetectCapabilities()
    if not self.System.Capabilities.hookfunction or not self.System.Capabilities.get_module_base then
        return false
    end

    local names = {"libroblox.so", "lib_roblox.so", "lib_roblox_vng.so", "librbx.so"}
    local lib
    for _, n in ipairs(names) do
        local ok, b = pcall(function() return get_module_base(n) end)
        if ok and b and b ~= 0 then lib = b break end
    end
    if not lib then return false end

    local hook_offsets = {
        0x26863DC, 0x26863D0, 0x2686400, 0x2686300,
        0x2686500, 0x2686200, 0x2686000,
    }

    for _, offset in ipairs(hook_offsets) do
        local addr = lib + offset
        local hooked_ok = false
        pcall(function()
            local old_get
            old_get = hookfunction(addr, function(name_ptr, def)
                local fname = ""
                pcall(function()
                    if type(name_ptr) == "string" then fname = name_ptr
                    elseif readstring then fname = readstring(name_ptr)
                    else fname = tostring(name_ptr) end
                end)
                if fname ~= "" then
                    local clean = normalize_flag(fname)
                    local override = Masterstrap:GetFlagOverride(clean)
                    if override ~= nil then
                        local s_v = tostring(override):lower()
                        if s_v == "true" then return true end
                        if s_v == "false" then return false end
                        local num = tonumber(override)
                        if num ~= nil then return num end
                    end
                end
                return old_get(name_ptr, def)
            end)
            hooked_ok = true
        end)
        if hooked_ok then
            self.System.IsHooked = true
            self.System.HookGeneration = (self.System.HookGeneration or 0) + 1
            self.System.HookOffset = offset
            return true
        end
    end
    return false
end

-- [4] UI SYSTEM
function Masterstrap:IsQuietLog(msg)
    local s = tostring(msg):lower()
    if s:find("skip verify", 1, true) then return true end
    if s:find("readback disabled", 1, true) then return true end
    if s:find("miss offset", 1, true) then return true end
    if s:find("missing offset", 1, true) then return true end
    if s:find("reverted flags", 1, true) then return true end
    if s:find("re%-enforcing", 1, true) then return true end
    if s:find("rejoin", 1, true) then return true end
    if s:find("settings saved to cloud", 1, true) then return true end
    if s:find("custom flags cleared", 1, true) then return true end
    if s:find("inject engine initialized", 1, true) then return true end
    if s:find("textbox saved", 1, true) then return true end
    if s:find("%[system%] injected", 1, true) then return true end
    if s:find("%[engine%]", 1, true) and self.System and self.System.IsInjecting then
        if s:find("warning", 1, true) then return false end
        return true
    end
    if s:find("%[system%] inject cancelled", 1, true) then return true end
    return false
end

function Masterstrap:SetInjectProgressLine(text)
    local s = tostring(text or "")
    if self.UI.ConsoleProgress then
        self.UI.ConsoleProgress.Text = (s == "Ready") and ">Ready" or ("> " .. s)
    end
end

function Masterstrap:ScrollConsoleToBottom()
    if self.UI.ConsoleRefresh then
        pcall(self.UI.ConsoleRefresh)
    end
end

function Masterstrap:Log(msg)
    if self:IsQuietLog(msg) then return end
    -- Logs render in Diagnostics Console only (no footer LogLabel duplicate).
    self:ScrollConsoleToBottom()
end

-- Mobile layout v4: one logical design size, uniformly fitted to the usable viewport.
local PANEL_DESIGN_W = 620
local PANEL_DESIGN_H = 360
local MASTERSTRAP_TAB_ORDER = {
    "Dashboard",
    "Integrations",
    "Mods",
    "Optimizer",
    "Engine Settings",
    "Appearance",
    "About",
}

local function Masterstrap_GetViewport()
    local guiService = game:GetService("GuiService")
    local inset_ok, inset_rect = pcall(function()
        return guiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
    end)
    if inset_ok and inset_rect then
        local inset_size = inset_rect.Max - inset_rect.Min
        if inset_size.X > 0 and inset_size.Y > 0 then
            return inset_size
        end
    end

    local cam = workspace.CurrentCamera
    if cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0 then
        return cam.ViewportSize
    end
    return Vector2.new(800, 450)
end

local function Masterstrap_ComputeMobileUILayout()
    local vp = Masterstrap_GetViewport()
    local safeWidth = math.max(300, vp.X - 32)
    local safeHeight = math.max(210, vp.Y - 32)
    -- Keep the v4 panel at one 620:360 design size on Android and iOS.
    -- A short safe area scales both axes equally instead of squeezing height.
    local fitScale = math.min(
        1,
        safeWidth / PANEL_DESIGN_W,
        safeHeight / PANEL_DESIGN_H
    )

    local layout = {
        viewport = vp,
        mainPixelW = PANEL_DESIGN_W,
        mainPixelH = PANEL_DESIGN_H,
        maxSize = Vector2.new(PANEL_DESIGN_W, PANEL_DESIGN_H),
        minSize = Vector2.new(360, 230),
        uiScale = fitScale,
        miniBarPx = 42,
        sidebarW = 138,
        collapsedSidebarW = 46,
        contentTop = 46,
        contentBottom = 52,
        logBottom = 22,
        customCardH = 124,
        flagCardH = 36,
        bodyText = 10,
        btnH = 26,
        headerH = 44,
        logoH = 48,
        searchTop = 50,
        searchH = 24,
        tabTop = 78,
        tabBottom = 34,
        tabCount = #MASTERSTRAP_TAB_ORDER,
        tabPadding = 2,
        actionButtonH = 24,
    }

    return layout
end

function Masterstrap:ApplyMobileUILayout(layout)
    if not self.UI or not self.UI.Main then return end
    layout = layout or Masterstrap_ComputeMobileUILayout()
    self.MobileLayout = layout
    Masterstrap.MobileLayout = layout
    
    if self.UserResizedSize then
        local maxWidth = math.min(self.UserResizedSize.X, layout.maxSize.X)
        local maxHeight = math.min(self.UserResizedSize.Y, layout.maxSize.Y)
        self.UI.Main.Size = UDim2.new(0, maxWidth, 0, maxHeight)
    else
        self.UI.Main.Size = UDim2.new(0, layout.mainPixelW, 0, layout.mainPixelH)
    end
    
    if self.UI.SizeConstraint then
        self.UI.SizeConstraint.MaxSize = layout.maxSize
        self.UI.SizeConstraint.MinSize = layout.minSize
    end
    if self.UI.RootUIScale then
        self.UI.RootUIScale.Scale = layout.uiScale
    end
    if self.UI.MiniBar then
        local px = layout.miniBarPx
        self.UI.MiniBar.Size = UDim2.new(0, px, 0, px)
        self.UI.MiniBar.Position = UDim2.new(0.5, -math.floor(px / 2), 0.05, 0)
    end

    local sw = self.UI.SidebarCollapsed and (layout.collapsedSidebarW or 46) or (layout.sidebarW or 138)
    local cx = sw + 8
    local cwo = -(sw + 15)
    if self.UI.Sidebar then
        self.UI.Sidebar.Size = UDim2.new(0, sw, 1, 0)
    end
    if self.UI.Content then
        local cb = layout.contentBottom or 85
        self.UI.Content.Size = UDim2.new(1, cwo, 1, -cb)
        self.UI.Content.Position = UDim2.new(0, cx, 0, layout.contentTop or 58)
    end
    if self.UI.Header then
        local hh = layout.headerH or 54
        self.UI.Header.Size = UDim2.new(1, -sw, 0, hh)
        self.UI.Header.Position = UDim2.new(0, sw, 0, 0)
    end
    if self.UI.LogBg then
        self.UI.LogBg.Size = UDim2.new(1, cwo + 3, 0, layout.logBottom or 28)
        self.UI.LogBg.Position = UDim2.new(0, sw + 5, 1, -(layout.logBottom or 28) - 2)
    end
    if self.UI.CustomCard then
        self.UI.CustomCard.Size = UDim2.new(0.98, 0, 0, layout.customCardH or 160)
    end
    if self.UI.CustomInput then
        local btnH = layout.btnH or 30
        self.UI.CustomInput.Size = UDim2.new(1, -16, 1, -(btnH + 18))
        self.UI.CustomInput.TextSize = layout.bodyText or 11
    end
    if self.UI.LogLabel then
        self.UI.LogLabel.TextSize = layout.bodyText or 10
    end
    if self.UI.TabScroll then
        local tsTop = (layout.tabTop or 78) - (self.UI.SidebarCollapsed and 6 or 0)
        local tsBottom = self.UI.SidebarCollapsed and 58 or (layout.tabBottom or 34)
        local x = self.UI.SidebarCollapsed and 7 or 6
        self.UI.TabScroll.Size = self.UI.SidebarCollapsed
            and UDim2.new(0, 32, 1, -(tsTop + tsBottom))
            or UDim2.new(1, -12, 1, -(tsTop + tsBottom))
        self.UI.TabScroll.Position = UDim2.new(0, x, 0, tsTop)
    end
end

function Masterstrap:BuildUI()
    local mobileLayout = Masterstrap_ComputeMobileUILayout()

    local MakeResizable = function(Frame, Handle)
        local UserInputService = game:GetService("UserInputService")
        local resizing, resizeInput, dragStart, startSize
        Handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                resizing = true
                dragStart = input.Position
                startSize = Frame.AbsoluteSize
                
                local aspect = Frame:FindFirstChildOfClass("UIAspectRatioConstraint")
                if aspect then
                    aspect.Enabled = false
                end
                
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then 
                        resizing = false 
                    end
                end)
            end
        end)
        Handle.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then 
                resizeInput = input 
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if input == resizeInput and resizing then
                local delta = input.Position - dragStart
                local currentScale = 1
                local uiscale = Frame:FindFirstAncestorWhichIsA("ScreenGui") and Frame:FindFirstAncestorWhichIsA("ScreenGui"):FindFirstChildOfClass("UIScale")
                if uiscale then
                    currentScale = uiscale.Scale
                end
                
                local activeLayout = self.MobileLayout or mobileLayout
                local newWidth = math.clamp((startSize.X + delta.X) / currentScale, activeLayout.minSize.X, activeLayout.maxSize.X)
                local newHeight = math.clamp((startSize.Y + delta.Y) / currentScale, activeLayout.minSize.Y, activeLayout.maxSize.Y)
                
                Frame.Size = UDim2.new(0, newWidth, 0, newHeight)
                self.UserResizedSize = Vector2.new(newWidth, newHeight)
            end
        end)
    end

    local sg = Instance.new("ScreenGui")
    sg.Name = game:GetService("HttpService"):GenerateGUID(false)
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset = false
    pcall(function()
        sg.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
        sg.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
    end)
    pcall(function() sg.Parent = game:GetService("CoreGui") end)
    if not sg.Parent then sg.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui") end

    local RootUIScale = Instance.new("UIScale", sg)
    RootUIScale.Name = "MasterstrapUIScale"
    RootUIScale.Scale = mobileLayout.uiScale

    -- (DropShadow removed to avoid double-background on some executors)

    local Main = Instance.new("Frame", sg)
    Main.Size = UDim2.new(0, mobileLayout.mainPixelW, 0, mobileLayout.mainPixelH)
    Main.AnchorPoint = Vector2.new(0.5, 0.5)
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    Main.BackgroundColor3 = self.Theme.MainBg
    Main.BorderSizePixel = 0
    Main.ClipsDescendants = true
    local SizeConstraint = Instance.new("UISizeConstraint", Main)
    SizeConstraint.MaxSize = mobileLayout.maxSize
    SizeConstraint.MinSize = mobileLayout.minSize
    local MainStroke = Instance.new("UIStroke", Main)
    MainStroke.Color = self.Theme.CardBorder
    MainStroke.Thickness = 1
    MainStroke.Transparency = 0.4

    -- Resize handle for resizing (added to allow custom window resizing)
    local ResizeHandle = Instance.new("ImageButton", Main)
    ResizeHandle.Name = "ResizeHandle"
    ResizeHandle.Size = UDim2.new(0, 18, 0, 18)
    ResizeHandle.Position = UDim2.new(1, -18, 1, -18)
    ResizeHandle.BackgroundTransparency = 1
    ResizeHandle.Image = "rbxassetid://9712792823" -- Diagonal resize handle grip icon
    ResizeHandle.ImageColor3 = self.Theme.Muted
    ResizeHandle.ZIndex = 100
    MakeResizable(Main, ResizeHandle)

      -- Subtle gray sheen (Masterstrap shell — no purple Orca tint)
    local GradOverlay = Instance.new("Frame", Main)
    GradOverlay.Size = UDim2.new(1, 0, 1, 0)
    GradOverlay.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    GradOverlay.BackgroundTransparency = 0.96
    GradOverlay.ZIndex = 0
    GradOverlay.BorderSizePixel = 0
    local GradFx = Instance.new("UIGradient", GradOverlay)
    GradFx.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(58, 58, 58)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(44, 44, 44)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(38, 38, 38))
    })
    GradFx.Rotation = 135
    GradFx.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.85),
        NumberSequenceKeypoint.new(0.5, 0.97),
        NumberSequenceKeypoint.new(1, 0.9)
    })

    -- MiniBar (minimized state) - Masterstrap Bubble Icon (Fully transparent background behind logo)
    local MiniBar = Instance.new("Frame", sg)
    local miniPx = mobileLayout.miniBarPx
    MiniBar.Size = UDim2.new(0, miniPx, 0, miniPx)
    MiniBar.Position = UDim2.new(0.5, -math.floor(miniPx / 2), 0.05, 0)
    MiniBar.BackgroundTransparency = 1
    MiniBar.Visible = false
    Instance.new("UICorner", MiniBar).CornerRadius = UDim.new(1, 0)
    
    local MiniLogo = Instance.new("ImageLabel", MiniBar)
    MiniLogo.Size = UDim2.new(1, 0, 1, 0)
    MiniLogo.Position = UDim2.new(0, 0, 0, 0)
    MiniLogo.BackgroundTransparency = 1
    MiniLogo.ScaleType = Enum.ScaleType.Fit
    Instance.new("UICorner", MiniLogo).CornerRadius = UDim.new(1, 0)
    
    local MiniPlaceholder = Instance.new("TextLabel", MiniLogo)
    MiniPlaceholder.Size = UDim2.new(1, 0, 1, 0)
    MiniPlaceholder.BackgroundTransparency = 1
    MiniPlaceholder.Text = "M"
    MiniPlaceholder.TextColor3 = Color3.new(1, 1, 1)
    MiniPlaceholder.Font = Enum.Font.GothamBold
    MiniPlaceholder.TextSize = 16
    MiniPlaceholder.ZIndex = 2

    local MiniBtn = Instance.new("TextButton", MiniBar)
    MiniBtn.Size = UDim2.new(1, 0, 1, 0)
    MiniBtn.BackgroundTransparency = 1
    MiniBtn.Text = ""
    MiniBtn.ZIndex = 10
    MakeDraggable = function(Frame, Handle, ClickCallback)
        local UserInputService = game:GetService("UserInputService")
        local dragging, dragInput, dragStart, startPos
        local dragDistance = 0
        Handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = Frame.Position
                dragDistance = 0
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then 
                        dragging = false 
                        if dragDistance < 5 and ClickCallback then ClickCallback() end
                    end
                end)
            end
        end)
        Handle.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if input == dragInput and dragging then
                local delta = input.Position - dragStart
                dragDistance = dragDistance + delta.Magnitude
                Frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
    end
    MakeDraggable(MiniBar, MiniBtn, function()
        Main.Visible = true
        MiniBar.Visible = false
        self:SetTopHUDVisible(true)
    end)

    local Sidebar = Instance.new("Frame", Main)
    Sidebar.Size = UDim2.new(0, mobileLayout.sidebarW, 1, 0)
    self.UI.Sidebar = Sidebar
    Sidebar.BackgroundColor3 = self.Theme.SidebarBg
    Sidebar.BackgroundTransparency = 0
    Sidebar.BorderSizePixel = 0
    -- Sidebar right filler (square window — no outer corner radius)
    local SideFiller = Instance.new("Frame", Sidebar)
    SideFiller.Size = UDim2.new(0, 20, 1, 0)
    SideFiller.Position = UDim2.new(1, -20, 0, 0)
    SideFiller.BackgroundColor3 = self.Theme.SidebarBg
    SideFiller.BorderSizePixel = 0
    -- Sidebar separator line
    local SideLine = Instance.new("Frame", Sidebar)
    SideLine.Size = UDim2.new(0, 1, 0.75, 0)
    SideLine.Position = UDim2.new(1, 0, 0.125, 0)
    SideLine.BackgroundColor3 = self.Theme.CardBorder
    SideLine.BackgroundTransparency = 0.4
    SideLine.BorderSizePixel = 0
    -- Logo area
    local LogoFrame = Instance.new("Frame", Sidebar)
    LogoFrame.Size = UDim2.new(1, 0, 0, mobileLayout.logoH)
    LogoFrame.BackgroundTransparency = 1
    -- Logo image
    local LogoImg = Instance.new("ImageLabel", LogoFrame)
    LogoImg.Size = UDim2.new(0, 26, 0, 26)
    LogoImg.Position = UDim2.new(0, 10, 0, 9)
    LogoImg.BackgroundColor3 = self.Theme.Accent
    LogoImg.BackgroundTransparency = 0.5
    LogoImg.ScaleType = Enum.ScaleType.Fit
    Instance.new("UICorner", LogoImg).CornerRadius = UDim.new(0, 6)
    
    -- Add placeholder text in case image loading takes time or fails
    local LogoPlaceholder = Instance.new("TextLabel", LogoImg)
    LogoPlaceholder.Size = UDim2.new(1, 0, 1, 0)
    LogoPlaceholder.BackgroundTransparency = 1
    LogoPlaceholder.Text = "M"
    LogoPlaceholder.TextColor3 = Color3.new(1, 1, 1)
    LogoPlaceholder.Font = Enum.Font.GothamBold
    LogoPlaceholder.TextSize = 12
    LogoPlaceholder.ZIndex = 2

    -- Try multiple methods to load logo
    task.spawn(function()
        local logoUrl = "https://media.discordapp.net/attachments/1465013576682180822/1489437156727324852/Untitled_image.png?ex=6a0d0ef2&is=6a0bbd72&hm=3026d8f0925c3c97d405d780bbc89630d6eabf3f16095967bf7c7ce7d19f1035&=&format=webp&quality=lossless&width=885&height=885"
        local loaded = false
        -- Method 1: getcustomasset (most executors)
        pcall(function()
            if not loaded and isfile and writefile and getcustomasset then
                if not isfile("masterstrap_logo.png") then
                    local img = game:HttpGet(logoUrl)
                    if img and #img > 100 then
                        writefile("masterstrap_logo.png", img)
                    end
                end
                if isfile("masterstrap_logo.png") then
                    LogoImg.Image = getcustomasset("masterstrap_logo.png")
                    LogoImg.BackgroundTransparency = 1
                    if LogoPlaceholder then LogoPlaceholder:Destroy() end
                    
                    MiniLogo.Image = getcustomasset("masterstrap_logo.png")
                    MiniLogo.BackgroundTransparency = 1
                    if MiniPlaceholder then MiniPlaceholder:Destroy() end
                    loaded = true
                end
            end
        end)
        -- Method 2: getsynasset (Synapse)
        pcall(function()
            if not loaded and isfile and writefile and getsynasset then
                if isfile("masterstrap_logo.png") then
                    LogoImg.Image = getsynasset("masterstrap_logo.png")
                    LogoImg.BackgroundTransparency = 1
                    if LogoPlaceholder then LogoPlaceholder:Destroy() end
                    
                    MiniLogo.Image = getsynasset("masterstrap_logo.png")
                    MiniLogo.BackgroundTransparency = 1
                    if MiniPlaceholder then MiniPlaceholder:Destroy() end
                    loaded = true
                end
            end
        end)
        -- Method 3: rbxthumb fallback (resolves decals instantly)
        if not loaded then
            pcall(function()
                LogoImg.Image = "rbxthumb://type=Asset&id=103107746630945&w=150&h=150"
                LogoImg.BackgroundTransparency = 1
                if LogoPlaceholder then LogoPlaceholder:Destroy() end
                
                MiniLogo.Image = "rbxthumb://type=Asset&id=103107746630945&w=150&h=150"
                MiniLogo.BackgroundTransparency = 1
                if MiniPlaceholder then MiniPlaceholder:Destroy() end
                loaded = true
            end)
        end
        -- Method 4: rbxassetid fallback
        if not loaded then
            pcall(function()
                LogoImg.Image = "rbxassetid://103107746630945"
                LogoImg.BackgroundTransparency = 1
                if LogoPlaceholder then LogoPlaceholder:Destroy() end
                
                MiniLogo.Image = "rbxassetid://103107746630945"
                MiniLogo.BackgroundTransparency = 1
                if MiniPlaceholder then MiniPlaceholder:Destroy() end
                loaded = true
            end)
        end
    end)
    local LogoLabel = Instance.new("TextLabel", LogoFrame)
    LogoLabel.Size = UDim2.new(1, -46, 0, 18)
    LogoLabel.Position = UDim2.new(0, 42, 0, 8)
    LogoLabel.Text = "Masterstrap v4.0"
    LogoLabel.TextColor3 = self.Theme.Text
    LogoLabel.Font = Enum.Font.GothamBlack
    LogoLabel.TextSize = 10
    LogoLabel.BackgroundTransparency = 1
    LogoLabel.TextXAlignment = Enum.TextXAlignment.Left
    local VersionTag = Instance.new("TextLabel", LogoFrame)
    VersionTag.Size = UDim2.new(1, -42, 0, 12)
    VersionTag.Position = UDim2.new(0, 42, 0, 27)
    VersionTag.Text = "discord.gg/masterstrap"
    VersionTag.TextColor3 = self.Theme.Muted
    VersionTag.Font = Enum.Font.Gotham
    VersionTag.TextSize = 8
    VersionTag.BackgroundTransparency = 1
    VersionTag.TextXAlignment = Enum.TextXAlignment.Left
    local DiscordTag = Instance.new("TextLabel", LogoFrame)
    DiscordTag.Size = UDim2.new(1, -54, 0, 14)
    DiscordTag.Position = UDim2.new(0, 48, 0, 50)
    DiscordTag.Text = "discord.gg/masterstrap"
    DiscordTag.TextColor3 = self.Theme.Muted
    DiscordTag.Font = Enum.Font.Gotham
    DiscordTag.TextSize = 10
    DiscordTag.BackgroundTransparency = 1
    DiscordTag.TextXAlignment = Enum.TextXAlignment.Left
    DiscordTag.Visible = false
    -- Compact tab list: all eight entries fit without sidebar scrolling.
    local TabScroll = Instance.new("Frame", Sidebar)
    TabScroll.Name = "TabMenuScroll"
    TabScroll.Size = UDim2.new(1, -12, 1, -(mobileLayout.tabTop + mobileLayout.tabBottom))
    TabScroll.Position = UDim2.new(0, 6, 0, mobileLayout.tabTop)
    TabScroll.BackgroundTransparency = 1
    TabScroll.BorderSizePixel = 0
    TabScroll.ClipsDescendants = true
    self.UI.TabScroll = TabScroll

    local TabContainer = Instance.new("Frame", TabScroll)
    TabContainer.Name = "TabListInner"
    TabContainer.Size = UDim2.new(1, 0, 1, 0)
    TabContainer.BackgroundTransparency = 1
    -- Roblox/creator-docs: UIListLayout preserves each sibling's defined Size.
    -- Giving every tab 1 / tabCount of the parent height guarantees a full list.
    local TabList = Instance.new("UIListLayout", TabContainer)
    TabList.Padding = UDim.new(0, mobileLayout.tabPadding)
    TabList.SortOrder = Enum.SortOrder.LayoutOrder
    -- Inject Button (Gradient Background)
    local InjectBtn = Instance.new("TextButton", Sidebar)
    InjectBtn.Size = UDim2.new(0.5, -9, 0, mobileLayout.actionButtonH)
    InjectBtn.Position = UDim2.new(0, 6, 1, -(mobileLayout.actionButtonH + 4))
    InjectBtn.BackgroundColor3 = self.Theme.Accent
    InjectBtn.Text = "" -- Empty text so gradient doesn't affect it
    Instance.new("UICorner", InjectBtn).CornerRadius = UDim.new(0, 8)
    local InjectGrad = Instance.new("UIGradient", InjectBtn)
    InjectGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, self.Theme.Accent),
        ColorSequenceKeypoint.new(1, self.Theme.AccentAlt)
    })
    InjectGrad.Rotation = 90
    
    -- Text label strictly for rendering pure white text
    local InjectText = Instance.new("TextLabel", InjectBtn)
    InjectText.Size = UDim2.new(1, 0, 1, 0)
    InjectText.BackgroundTransparency = 1
    InjectText.Text = "INJECT"
    InjectText.TextColor3 = Color3.new(1, 1, 1)
    InjectText.Font = Enum.Font.GothamBold
    InjectText.TextSize = 9
    InjectText.Interactable = false
    
    self.UI.InjectBtn = InjectBtn
    self.UI.InjectBg = InjectBtn -- the button itself is the background now
    self.UI.InjectText = InjectText
    -- Rejoin Button
    local RejoinBtn = Instance.new("TextButton", Sidebar)
    RejoinBtn.Size = UDim2.new(0.5, -9, 0, mobileLayout.actionButtonH)
    RejoinBtn.Position = UDim2.new(0.5, 3, 1, -(mobileLayout.actionButtonH + 4))
    RejoinBtn.BackgroundColor3 = self.Theme.ToggleOff
    RejoinBtn.Text = "REJOIN"
    RejoinBtn.TextColor3 = self.Theme.Text
    RejoinBtn.Font = Enum.Font.GothamBold
    RejoinBtn.TextSize = 9
    Instance.new("UICorner", RejoinBtn).CornerRadius = UDim.new(0, 8)
    local RejoinStroke = Instance.new("UIStroke", RejoinBtn)
    RejoinStroke.Color = self.Theme.CardBorder
    RejoinStroke.Thickness = 1
    RejoinStroke.Transparency = 0.2
    self.UI.RejoinBtn = RejoinBtn

    RejoinBtn.MouseButton1Click:Connect(function()
        self:RejoinSameServer()
    end)
    local Content = Instance.new("Frame", Main)
    local _sw = mobileLayout.sidebarW
    local _ct = mobileLayout.contentTop
    local _cb = mobileLayout.contentBottom
    local _hh = mobileLayout.headerH
    Content.Size = UDim2.new(1, -(_sw + 15), 1, -_cb)
    Content.Position = UDim2.new(0, _sw + 8, 0, _ct)
    Content.BackgroundTransparency = 1
    self.UI.Content = Content
    -- Header
    local Header = Instance.new("Frame", Main)
    Header.Size = UDim2.new(1, -_sw, 0, _hh)
    Header.Position = UDim2.new(0, _sw, 0, 0)
    self.UI.Header = Header
    Header.BackgroundTransparency = 1
    Header.Active = true
    MakeDraggable(Main, Header)
    -- Header bottom separator
    local HeaderLine = Instance.new("Frame", Header)
    HeaderLine.Size = UDim2.new(1, -20, 0, 1)
    HeaderLine.Position = UDim2.new(0, 10, 1, -1)
    HeaderLine.BackgroundColor3 = self.Theme.CardBorder
    HeaderLine.BackgroundTransparency = 0.5
    HeaderLine.BorderSizePixel = 0
    local TabTitle = Instance.new("TextLabel", Header)
    TabTitle.Size = UDim2.new(1, -92, 1, 0)
    TabTitle.Position = UDim2.new(0, 14, 0, 0)
    TabTitle.Text = "Dashboard"
    TabTitle.TextColor3 = self.Theme.Text
    TabTitle.Font = Enum.Font.GothamBold
    TabTitle.TextSize = 15
    TabTitle.TextXAlignment = Enum.TextXAlignment.Left
    TabTitle.BackgroundTransparency = 1

    -- Search & Filter Data Registries
    self.PageSearchQuery = {}
    self.PageFilterActive = {}
    self.PageUIElements = {}

    -- Sidebar tab icons (Orca icon pack — same CDN family, loads reliably)
    local MASTERSTRAP_TAB_ICONS = {
        ["Dashboard"] = "rbxassetid://8992031167",
        ["Integrations"] = "rbxassetid://8992031246",
        ["Mods"] = "rbxassetid://8992030918",
        ["Optimizer"] = "rbxassetid://8992253678",
        ["Engine Settings"] = "rbxassetid://8992031056",
        ["Appearance"] = "rbxassetid://8992253933",
        ["About"] = "rbxassetid://8992238178",
    }

    local function set_tab_icon_visual(icon, active)
        if not icon then return end
        icon.ImageColor3 = active and self.Theme.Text or self.Theme.Muted
        icon.ImageTransparency = active and 0 or 0.2
    end

    local function layout_tab_icon(icon, collapsed)
        if not icon then return end
        if collapsed then
            icon.AnchorPoint = Vector2.new(0.5, 0.5)
            icon.Position = UDim2.new(0.5, 0, 0.5, 0)
            icon.Size = UDim2.new(0, 16, 0, 16)
        else
            icon.AnchorPoint = Vector2.new(0, 0.5)
            icon.Position = UDim2.new(0, 9, 0.5, 0)
            icon.Size = UDim2.new(0, 14, 0, 14)
        end
    end

    local function layout_tab_label(label, collapsed)
        if not label then return end
        label.Visible = not collapsed
        if collapsed then return end
        label.AnchorPoint = Vector2.new(0, 0.5)
        label.Position = UDim2.new(0, 28, 0.5, 0)
        label.Size = UDim2.new(1, -34, 0, 14)
        label.TextYAlignment = Enum.TextYAlignment.Center
    end

    -- Orca-style tab buttons with icons; labels hidden when sidebar collapsed
    local isCollapsed = false

    local function set_tab_active_state(tabData, active)
        if not tabData then return end
        if active then
            tabData.BtnLabel.TextColor3 = self.Theme.Text
            set_tab_icon_visual(tabData.BtnIcon, true)
            tabData.Btn.BackgroundColor3 = self.Theme.TabActiveBg
            tabData.Btn.BackgroundTransparency = 0.08
            tabData.Bar.Visible = true
        else
            tabData.BtnLabel.TextColor3 = self.Theme.Muted
            set_tab_icon_visual(tabData.BtnIcon, false)
            tabData.Btn.BackgroundTransparency = 1
            tabData.Bar.Visible = false
        end
    end

    local function create_tab_btn(name)
        local btn = Instance.new("TextButton", TabContainer)
        local tabScale = 1 / mobileLayout.tabCount
        btn.Size = UDim2.new(1, 0, tabScale, -mobileLayout.tabPadding)
        btn.BackgroundColor3 = self.Theme.TabActiveBg
        btn.BackgroundTransparency = 1
        btn.Text = ""
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

        local BtnIcon = Instance.new("ImageLabel", btn)
        BtnIcon.Name = "TabIcon"
        BtnIcon.BackgroundTransparency = 1
        BtnIcon.Image = MASTERSTRAP_TAB_ICONS[name] or ""
        BtnIcon.ScaleType = Enum.ScaleType.Fit
        layout_tab_icon(BtnIcon, false)
        set_tab_icon_visual(BtnIcon, false)

        local BtnLabel = Instance.new("TextLabel", btn)
        BtnLabel.Text = name
        BtnLabel.TextColor3 = self.Theme.Muted
        BtnLabel.Font = Enum.Font.Gotham
        BtnLabel.TextSize = 10
        BtnLabel.BackgroundTransparency = 1
        BtnLabel.TextXAlignment = Enum.TextXAlignment.Left
        BtnLabel.TextTruncate = Enum.TextTruncate.AtEnd
        layout_tab_label(BtnLabel, false)

        local active_bar = Instance.new("Frame", btn)
        active_bar.Size = UDim2.new(0, 3, 0.5, 0)
        active_bar.Position = UDim2.new(0, 0, 0.25, 0)
        active_bar.BackgroundColor3 = self.Theme.TabActiveBar
        active_bar.Visible = false
        active_bar.BorderSizePixel = 0
        Instance.new("UICorner", active_bar).CornerRadius = UDim.new(1, 0)

        btn.MouseButton1Click:Connect(function()
            for _, t in pairs(self.UI.Tabs) do
                t.Page.Visible = false
                set_tab_active_state(t, false)
            end
            self.UI.Tabs[name].Page.Visible = true
            set_tab_active_state(self.UI.Tabs[name], true)
            TabTitle.Text = name
        end)

        local Page = Instance.new("ScrollingFrame", Content)
        Page.Size = UDim2.new(1, 0, 1, 0)
        Page.BackgroundTransparency = 1
        Page.Visible = false
        self:ApplyScrollBarStyle(Page, 3)
        Page.ClipsDescendants = true
        Page.BorderSizePixel = 0
        local p_list = Instance.new("UIListLayout", Page)
        p_list.Padding = UDim.new(0, 5)
        p_list.SortOrder = Enum.SortOrder.LayoutOrder
        p_list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            local total_offset = 0
            local child_count = 0
            for _, child in ipairs(Page:GetChildren()) do
                if child:IsA("GuiObject") and child.Visible then
                    child_count = child_count + 1
                    total_offset = total_offset + child.Size.Y.Offset
                end
            end
            local padding = p_list.Padding.Offset
            local final_h = total_offset + math.max(0, child_count - 1) * padding + 20
            Page.CanvasSize = UDim2.new(0, 0, 0, final_h)
        end)

        self.UI.Tabs[name] = {Btn = btn, Page = Page, Bar = active_bar, BtnLabel = BtnLabel, BtnIcon = BtnIcon}
    end

    for _, tabName in ipairs(MASTERSTRAP_TAB_ORDER) do
        create_tab_btn(tabName)
    end

    -- Footer log bar removed — Diagnostics Console + progress bar are the only log surface.
    local LogBg = Instance.new("Frame", Main)
    LogBg.Visible = false
    LogBg.Size = UDim2.new(0, 0, 0, 0)
    self.UI.LogBg = LogBg
    self.UI.LogLabel = nil

    -- Merged Sidebar Search Box (Centered above tabs)
    local SearchCard = Instance.new("Frame", Sidebar)
    SearchCard.Size = UDim2.new(1, -12, 0, mobileLayout.searchH)
    SearchCard.Position = UDim2.new(0, 6, 0, mobileLayout.searchTop)
    SearchCard.BackgroundColor3 = self.Theme.Card
    SearchCard.BorderSizePixel = 0
    Instance.new("UICorner", SearchCard).CornerRadius = UDim.new(0, 6)
    local SCStroke = Instance.new("UIStroke", SearchCard)
    SCStroke.Color = self.Theme.CardBorder
    SCStroke.Thickness = 1
    SCStroke.Transparency = 0.5
    
    local SidebarSearch = Instance.new("TextBox", SearchCard)
    SidebarSearch.Size = UDim2.new(1, -10, 1, 0)
    SidebarSearch.Position = UDim2.new(0, 5, 0, 0)
    SidebarSearch.BackgroundColor3 = Color3.new(0, 0, 0)
    SidebarSearch.BackgroundTransparency = 1
    SidebarSearch.Text = ""
    SidebarSearch.PlaceholderText = "Search flags..."
    SidebarSearch.PlaceholderColor3 = self.Theme.Muted
    SidebarSearch.TextColor3 = self.Theme.Text
    SidebarSearch.Font = Enum.Font.Gotham
    SidebarSearch.TextSize = 9
    SidebarSearch.ClearTextOnFocus = false

    -- Collapse / Expand Sidebar Toggle Button
    local CollapseBtn = Instance.new("TextButton", Sidebar)
    CollapseBtn.Size = UDim2.new(0, 18, 0, 18)
    CollapseBtn.Position = UDim2.new(1, -22, 0, 12)
    CollapseBtn.BackgroundColor3 = self.Theme.Card
    CollapseBtn.BackgroundTransparency = 0.2
    CollapseBtn.Text = "<"
    CollapseBtn.TextColor3 = self.Theme.Text
    CollapseBtn.Font = Enum.Font.GothamBold
    CollapseBtn.TextSize = 10
    Instance.new("UICorner", CollapseBtn).CornerRadius = UDim.new(1, 0)
    local CBStroke = Instance.new("UIStroke", CollapseBtn)
    CBStroke.Color = self.Theme.CardBorder
    CBStroke.Thickness = 1
    CBStroke.Transparency = 0.4

    local function set_collapsed(collapsed)
        isCollapsed = collapsed
        local duration = 0.25
        local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        
        local activeLayout = self.MobileLayout or mobileLayout
        local targetSidebarWidth = collapsed and activeLayout.collapsedSidebarW or activeLayout.sidebarW
        local targetContentWidthOffset = -(targetSidebarWidth + 15)
        local targetContentX = targetSidebarWidth + 8
        local targetHeaderX = targetSidebarWidth
        local targetHeaderWidthOffset = -targetSidebarWidth
        local targetLogBgX = targetSidebarWidth + 5
        local targetLogBgWidthOffset = -(targetSidebarWidth + 12)
        self.UI.SidebarCollapsed = collapsed
        
        game:GetService("TweenService"):Create(Sidebar, tweenInfo, {Size = UDim2.new(0, targetSidebarWidth, 1, 0)}):Play()
        game:GetService("TweenService"):Create(SideFiller, tweenInfo, {
            Size = collapsed and UDim2.new(0, 0, 1, 0) or UDim2.new(0, 20, 1, 0),
            Position = collapsed and UDim2.new(1, 0, 0, 0) or UDim2.new(1, -20, 0, 0)
        }):Play()
        game:GetService("TweenService"):Create(SideLine, tweenInfo, {Position = UDim2.new(1, collapsed and -1 or 0, 0.125, 0)}):Play()
        game:GetService("TweenService"):Create(Content, tweenInfo, {
            Size = UDim2.new(1, targetContentWidthOffset, 1, -activeLayout.contentBottom),
            Position = UDim2.new(0, targetContentX, 0, activeLayout.contentTop)
        }):Play()
        game:GetService("TweenService"):Create(Header, tweenInfo, {
            Size = UDim2.new(1, targetHeaderWidthOffset, 0, activeLayout.headerH),
            Position = UDim2.new(0, targetHeaderX, 0, 0)
        }):Play()
        game:GetService("TweenService"):Create(LogBg, tweenInfo, {
            Size = UDim2.new(1, targetLogBgWidthOffset, 0, activeLayout.logBottom),
            Position = UDim2.new(0, targetLogBgX, 1, -(activeLayout.logBottom + 2))
        }):Play()
        
        game:GetService("TweenService"):Create(LogoLabel, tweenInfo, {TextTransparency = collapsed and 1 or 0}):Play()
        game:GetService("TweenService"):Create(VersionTag, tweenInfo, {TextTransparency = collapsed and 1 or 0}):Play()
        game:GetService("TweenService"):Create(DiscordTag, tweenInfo, {TextTransparency = collapsed and 1 or 0}):Play()
        
        CollapseBtn.Text = collapsed and ">" or "<"
        game:GetService("TweenService"):Create(CollapseBtn, tweenInfo, {Position = collapsed and UDim2.new(0.5, -9, 0, 12) or UDim2.new(1, -22, 0, 12)}):Play()
        
        -- Tween SearchCard size and visibility
        game:GetService("TweenService"):Create(SearchCard, tweenInfo, {
            Size = collapsed and UDim2.new(0, 0, 0, 0) or UDim2.new(1, -12, 0, activeLayout.searchH),
            Position = collapsed and UDim2.new(0, 23, 0, activeLayout.searchTop) or UDim2.new(0, 6, 0, activeLayout.searchTop)
        }):Play()
        SearchCard.Visible = not collapsed

        -- All eight tabs share the available height; scrolling is unnecessary.
        local collapsedTabBottom = 58
        game:GetService("TweenService"):Create(TabScroll, tweenInfo, {
            Size = collapsed and UDim2.new(0, 32, 1, -(activeLayout.tabTop - 6 + collapsedTabBottom)) or UDim2.new(1, -12, 1, -(activeLayout.tabTop + activeLayout.tabBottom)),
            Position = collapsed and UDim2.new(0, 7, 0, activeLayout.tabTop - 6) or UDim2.new(0, 6, 0, activeLayout.tabTop)
        }):Play()
        
        for _, t in pairs(self.UI.Tabs) do
            local tabScale = 1 / activeLayout.tabCount
            game:GetService("TweenService"):Create(t.Btn, tweenInfo, {
                Size = collapsed and UDim2.new(0, 32, tabScale, -activeLayout.tabPadding) or UDim2.new(1, 0, tabScale, -activeLayout.tabPadding)
            }):Play()
            layout_tab_label(t.BtnLabel, collapsed)
            layout_tab_icon(t.BtnIcon, collapsed)
        end
        
        game:GetService("TweenService"):Create(InjectBtn, tweenInfo, {
            Size = collapsed and UDim2.new(0, 32, 0, activeLayout.actionButtonH) or UDim2.new(0.5, -9, 0, activeLayout.actionButtonH),
            Position = collapsed and UDim2.new(0, 7, 1, -55) or UDim2.new(0, 6, 1, -(activeLayout.actionButtonH + 4))
        }):Play()
        self:RefreshInjectButtonText()
        InjectText.TextSize = collapsed and 8 or 9
        
        game:GetService("TweenService"):Create(RejoinBtn, tweenInfo, {
            Size = collapsed and UDim2.new(0, 32, 0, activeLayout.actionButtonH) or UDim2.new(0.5, -9, 0, activeLayout.actionButtonH),
            Position = collapsed and UDim2.new(0, 7, 1, -28) or UDim2.new(0.5, 3, 1, -(activeLayout.actionButtonH + 4))
        }):Play()
        RejoinBtn.Text = collapsed and "RE" or "REJOIN"
        RejoinBtn.TextSize = collapsed and 8 or 9
    end
    
    CollapseBtn.MouseButton1Click:Connect(function()
        set_collapsed(not isCollapsed)
    end)

    -- Window control buttons
    local CloseBtn = Instance.new("TextButton", Header)
    CloseBtn.Size = UDim2.new(0, 24, 0, 24)
    CloseBtn.Position = UDim2.new(1, -34, 0, 15)
    CloseBtn.BackgroundColor3 = self.Theme.Red
    CloseBtn.BackgroundTransparency = 0.15
    CloseBtn.Text = "X"
    CloseBtn.TextColor3 = Color3.new(1, 1, 1)
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.TextSize = 10
    Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(1, 0)
    local MinBtn = Instance.new("TextButton", Header)
    MinBtn.Size = UDim2.new(0, 24, 0, 24)
    MinBtn.Position = UDim2.new(1, -64, 0, 15)
    MinBtn.BackgroundColor3 = self.Theme.CardBorder
    MinBtn.BackgroundTransparency = 0.3
    MinBtn.Text = "-"
    MinBtn.TextColor3 = self.Theme.Muted
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.TextSize = 14
    Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(1, 0)
    MinBtn.MouseButton1Click:Connect(function()
        Main.Visible = false
        MiniBar.Visible = true
        self:SetTopHUDVisible(false)
    end)
    CloseBtn.MouseButton1Click:Connect(function()
        Masterstrap:CloseUI()
    end)
    InjectBtn.MouseButton1Click:Connect(function() self:InjectAll() end)

    -- [4.1] DASHBOARD PAGE IMPLEMENTATION
    local DashPage = self.UI.Tabs["Dashboard"].Page
    DashPage.ScrollingEnabled = true
    
    local GridFrame = Instance.new("Frame", DashPage)
    GridFrame.Size = UDim2.new(0.98, 0, 0, 100)
    GridFrame.BackgroundTransparency = 1
    local UIGrid = Instance.new("UIGridLayout", GridFrame)
    UIGrid.CellSize = UDim2.new(0.485, 0, 0, 44)
    UIGrid.CellPadding = UDim2.new(0.03, 0, 0.12, 0)
    
    local function create_grid_card(title, value_text, is_led)
        local Card = Instance.new("Frame", GridFrame)
        Card.BackgroundColor3 = self.Theme.Card
        Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)
        local CStroke = Instance.new("UIStroke", Card)
        CStroke.Color = self.Theme.CardBorder
        CStroke.Thickness = 1
        CStroke.Transparency = 0.6
        
        local Lbl = Instance.new("TextLabel", Card)
        Lbl.Size = UDim2.new(1, -20, 0.45, 0)
        Lbl.Position = UDim2.new(0, 10, 0, 4)
        Lbl.Text = title
        Lbl.TextColor3 = self.Theme.Muted
        Lbl.Font = Enum.Font.Gotham
        Lbl.TextSize = 10
        Lbl.BackgroundTransparency = 1
        Lbl.TextXAlignment = Enum.TextXAlignment.Left
        
        local Val = Instance.new("TextLabel", Card)
        Val.Size = UDim2.new(1, -20, 0.55, 0)
        Val.Position = UDim2.new(0, 10, 0.4, 0)
        Val.Text = value_text
        Val.TextColor3 = self.Theme.Text
        Val.Font = Enum.Font.GothamBold
        Val.TextSize = 12
        Val.BackgroundTransparency = 1
        Val.TextXAlignment = Enum.TextXAlignment.Left
        
        local Led = nil
        if is_led then
            Val.Position = UDim2.new(0, 24, 0.4, 0)
            Led = Instance.new("Frame", Card)
            Led.Size = UDim2.new(0, 8, 0, 8)
            Led.Position = UDim2.new(0, 10, 0.4, 4)
            Led.BackgroundColor3 = self.Theme.Red
            Instance.new("UICorner", Led).CornerRadius = UDim.new(1, 0)
        end
        
        return Val, Led
    end
    
    local RamVal = create_grid_card("MEMORY USAGE", "0.00 MB")
    local PingVal = create_grid_card("CURRENT PING", "0 ms")
    local FlagsVal = create_grid_card("ACTIVE FLAGS", "0")
    local FpsVal, FpsLed = create_grid_card("REAL-TIME FPS", "0.0 FPS", true)

    local ConsoleCard = Instance.new("Frame", DashPage)
    ConsoleCard.Size = UDim2.new(0.98, 0, 0, 200)
    ConsoleCard.Position = UDim2.new(0.01, 0, 0, 108)
    ConsoleCard.BackgroundColor3 = self.Theme.Card
    Instance.new("UICorner", ConsoleCard).CornerRadius = UDim.new(0, 8)
    local CCStroke = Instance.new("UIStroke", ConsoleCard)
    CCStroke.Color = self.Theme.CardBorder
    CCStroke.Thickness = 1
    CCStroke.Transparency = 0.5
    
    local ConsoleTitle = Instance.new("TextLabel", ConsoleCard)
    ConsoleTitle.Size = UDim2.new(1, -20, 0, 24)
    ConsoleTitle.Position = UDim2.new(0, 10, 0, 4)
    ConsoleTitle.Text = "DIAGNOSTICS CONSOLE"
    ConsoleTitle.TextColor3 = self.Theme.Muted
    ConsoleTitle.Font = Enum.Font.GothamBold
    ConsoleTitle.TextSize = 10
    ConsoleTitle.BackgroundTransparency = 1
    ConsoleTitle.TextXAlignment = Enum.TextXAlignment.Left
    
    local ConsoleScroll = Instance.new("ScrollingFrame", ConsoleCard)
    ConsoleScroll.Size = UDim2.new(1, -12, 1, -32)
    ConsoleScroll.Position = UDim2.new(0, 6, 0, 26)
    ConsoleScroll.BackgroundColor3 = self.Theme.SidebarBg
    ConsoleScroll.BackgroundTransparency = 0.5
    ConsoleScroll.ScrollBarThickness = 6
    ConsoleScroll.ScrollingDirection = Enum.ScrollingDirection.Y
    ConsoleScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    ConsoleScroll.CanvasPosition = Vector2.new(0, 0)
    ConsoleScroll.ScrollingEnabled = false
    self:ApplyScrollBarStyle(ConsoleScroll, 3)
    Instance.new("UICorner", ConsoleScroll).CornerRadius = UDim.new(0, 6)
    self.UI.ConsoleScroll = ConsoleScroll

    local MASTERSTRAP_CONSOLE_VISIBLE_LINES = 20
    self.UI.ConsoleProgress = nil

    local oldLog = self.Log
    local console_lines = {}
    local ConsoleBody = Instance.new("TextLabel", ConsoleScroll)
    ConsoleBody.Size = UDim2.new(1, -8, 1, 0)
    ConsoleBody.Position = UDim2.new(0, 4, 0, 0)
    ConsoleBody.BackgroundTransparency = 1
    ConsoleBody.Text = " > System Status: Ready"
    ConsoleBody.TextColor3 = self.Theme.Terminal
    ConsoleBody.Font = Enum.Font.RobotoMono
    ConsoleBody.TextSize = 9
    ConsoleBody.TextXAlignment = Enum.TextXAlignment.Left
    ConsoleBody.TextYAlignment = Enum.TextYAlignment.Bottom
    ConsoleBody.TextWrapped = false
    self.UI.ConsoleBody = ConsoleBody

    local function refresh_console_canvas()
        local n = #console_lines
        local start_i = math.max(1, n - MASTERSTRAP_CONSOLE_VISIBLE_LINES + 1)
        local visible = {}
        for i = start_i, n do
            visible[#visible + 1] = console_lines[i]
        end
        ConsoleBody.Text = #visible > 0 and (" " .. table.concat(visible, "\n")) or " "
    end

    self.UI.ConsoleRefresh = refresh_console_canvas
    self.UI.ConsolePendingFlush = false
    self.UI.ConsoleClear = function()
        for i = #console_lines, 1, -1 do
            console_lines[i] = nil
        end
        pcall(refresh_console_canvas)
    end

    local function schedule_console_flush()
        if self.UI.ConsolePendingFlush then return end
        self.UI.ConsolePendingFlush = true
        task.defer(function()
            self.UI.ConsolePendingFlush = false
            pcall(refresh_console_canvas)
        end)
    end

    local function add_console_log(msg)
        if not ConsoleBody then return end
        for line_str in tostring(msg):gmatch("[^\r\n]+") do
            console_lines[#console_lines + 1] = line_str
            -- The console only renders 14 lines; retaining hundreds during a
            -- bulk inject wastes memory and makes every refresh more expensive.
            local cap = (self.System and self.System.IsInjecting) and 96 or 120
            while #console_lines > cap do
                table.remove(console_lines, 1)
            end
        end
        schedule_console_flush()
    end
    
    self.Log = function(obj, msg)
        if obj.IsQuietLog and obj:IsQuietLog(msg) then return end
        oldLog(obj, msg)
        pcall(function() add_console_log(msg) end)
    end

    -- Real-time Render FPS Tracker
    local current_fps = 60.0
    local frame_count = 0
    local last_time = os.clock()
    pcall(function()
        self:TrackConnection(game:GetService("RunService").RenderStepped:Connect(function()
            frame_count = frame_count + 1
            local now = os.clock()
            if now - last_time >= 1 then
                current_fps = frame_count / (now - last_time)
                frame_count = 0
                last_time = now
            end
        end))
    end)

    -- Enhanced background detection task for Ping and System Stats
    task.spawn(function()
        while self.System.IsRunning and task.wait(1) do
            pcall(function()
                local ram = gcinfo()
                RamVal.Text = string.format("%.2f MB", ram / 1024)
                
                -- Dynamic Ping Detection (Try multiple methods)
                local stats = game:GetService("Stats")
                local network = stats:FindFirstChild("Network")
                local detected_ping = nil
                
                if network then
                    local ping = network:FindFirstChild("ServerStatsItem") and network.ServerStatsItem:FindFirstChild("Ping")
                    if ping then
                        detected_ping = ping:GetValue()
                    end
                end
                
                -- Fallback method if primary fails
                if not detected_ping then
                    local success, res = pcall(function() return game:GetService("Players").LocalPlayer:GetNetworkPing() * 1000 end)
                    if success and res then
                        detected_ping = res
                    end
                end
                
                if detected_ping then
                    PingVal.Text = string.format("%.1f ms", detected_ping)
                else
                    PingVal.Text = "Detecting..."
                end
                
                local flags_count = 0
                for _ in pairs(self.ActiveFlags) do flags_count = flags_count + 1 end
                FlagsVal.Text = tostring(flags_count)
                
                -- Update Real-time FPS Value & LED State
                local display_fps = current_fps > 0 and current_fps or 60.0
                FpsVal.Text = string.format("%.1f FPS", display_fps)
                if display_fps >= 60 then
                    FpsLed.BackgroundColor3 = self.Theme.Green
                elseif display_fps >= 30 then
                    FpsLed.BackgroundColor3 = Color3.fromRGB(241, 196, 15) -- Smooth Yellow
                else
                    FpsLed.BackgroundColor3 = self.Theme.Red
                end
            end)
        end
    end)

    -- [4.2] MULTI-TAB GLOBAL SIDEBAR SEARCH INITIALIZATION
    local page_flags_list = {"Integrations", "Mods", "Optimizer", "Engine Settings", "Appearance"}
    for _, tab_name in ipairs(page_flags_list) do
        self.PageUIElements[tab_name] = {}
        self.PageSearchQuery[tab_name] = ""
        self.PageFilterActive[tab_name] = false
    end

    local function apply_sidebar_search(query)
        query = query:lower()
        local matches_per_tab = {}
        local has_any_query = (query ~= "")
        
        for _, name in ipairs(page_flags_list) do
            matches_per_tab[name] = 0
        end
        
        for _, tab_name in ipairs(page_flags_list) do
            if self.PageUIElements[tab_name] then
                for _, item in ipairs(self.PageUIElements[tab_name]) do
                    local matches_query = (item.name:lower():find(query) or item.flag:lower():find(query)) ~= nil
                    item.Card.Visible = matches_query
                    if matches_query then
                        matches_per_tab[tab_name] = matches_per_tab[tab_name] + 1
                    end
                end
            end
        end
        
        for _, tab_name in ipairs(page_flags_list) do
            local t = self.UI.Tabs[tab_name]
            if t then
                local should_be_visible = true
                if has_any_query then
                    should_be_visible = (matches_per_tab[tab_name] > 0)
                end
                t.Btn.Visible = should_be_visible
            end
        end
        
        local current_active_tab_name = nil
        for name, t in pairs(self.UI.Tabs) do
            if t.Page.Visible then
                current_active_tab_name = name
                break
            end
        end
        
        if current_active_tab_name and self.UI.Tabs[current_active_tab_name] and not self.UI.Tabs[current_active_tab_name].Btn.Visible then
            local first_visible = "Dashboard"
            for _, name in ipairs({"Dashboard", "Integrations", "Mods", "Optimizer", "Engine Settings", "Appearance", "About"}) do
                if self.UI.Tabs[name] and self.UI.Tabs[name].Btn.Visible then
                    first_visible = name
                    break
                end
            end
            
            pcall(function()
                local target_tab = self.UI.Tabs[first_visible]
                if target_tab then
                    for _, t in pairs(self.UI.Tabs) do
                        t.Page.Visible = false
                        set_tab_active_state(t, false)
                    end
                    target_tab.Page.Visible = true
                    set_tab_active_state(target_tab, true)
                    TabTitle.Text = first_visible
                end
            end)
        end
    end

    SidebarSearch:GetPropertyChangedSignal("Text"):Connect(function()
        apply_sidebar_search(SidebarSearch.Text)
    end)

    -- Set default active tab
    set_tab_active_state(self.UI.Tabs["Dashboard"], true)
    self.UI.Tabs["Dashboard"].Page.Visible = true

    self.UI.ScreenGui = sg
    self.UI.Main = Main
    self.UI.MiniBar = MiniBar
    self.UI.SizeConstraint = SizeConstraint
    self.UI.RootUIScale = RootUIScale

    local viewportConnection
    local function bindViewportCamera()
        if viewportConnection then
            viewportConnection:Disconnect()
            viewportConnection = nil
        end
        local cam = workspace.CurrentCamera
        if cam then
            viewportConnection = self:TrackConnection(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                self:ApplyMobileUILayout()
            end))
        end
    end
    bindViewportCamera()
    self:TrackConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        bindViewportCamera()
        self:ApplyMobileUILayout()
    end))
end

function Masterstrap:BuildTopHUD()
    local sg = Instance.new("ScreenGui")
    sg.Name = game:GetService("HttpService"):GenerateGUID(false)
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 100
    sg.IgnoreGuiInset = false
    pcall(function()
        -- Keep the compact HUD at the physical device-safe top-right corner
        -- instead of pushing it below Roblox's full core UI inset.
        sg.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
        sg.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
    end)
    pcall(function() sg.Parent = game:GetService("CoreGui") end)
    if not sg.Parent then sg.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui") end

    self.UI.TopHUD = sg

    local TopBar = Instance.new("Frame", sg)
    TopBar.Size = UDim2.new(0, 210, 0, 28)
    TopBar.Position = UDim2.new(1, -220, 0, 4)
    TopBar.BackgroundColor3 = self.Theme.SidebarBg
    TopBar.BackgroundTransparency = 0.2
    Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 8)
    local TBStroke = Instance.new("UIStroke", TopBar)
    TBStroke.Color = self.Theme.CardBorder
    TBStroke.Thickness = 1
    TBStroke.Transparency = 0.4

    local FpsLabel = Instance.new("TextLabel", TopBar)
    FpsLabel.Size = UDim2.new(0, 45, 1, 0)
    FpsLabel.Position = UDim2.new(0, 8, 0, 0)
    FpsLabel.BackgroundTransparency = 1
    FpsLabel.Text = "FPS: --"
    FpsLabel.TextColor3 = self.Theme.Green
    FpsLabel.Font = Enum.Font.GothamBold
    FpsLabel.TextSize = 10
    FpsLabel.TextXAlignment = Enum.TextXAlignment.Left

    local PingLabel = Instance.new("TextLabel", TopBar)
    PingLabel.Size = UDim2.new(0, 52, 1, 0)
    PingLabel.Position = UDim2.new(0, 56, 0, 0)
    PingLabel.BackgroundTransparency = 1
    PingLabel.Text = "Ping: --"
    PingLabel.TextColor3 = self.Theme.Text
    PingLabel.Font = Enum.Font.GothamBold
    PingLabel.TextSize = 10
    PingLabel.TextXAlignment = Enum.TextXAlignment.Left

    local PlayersLabel = Instance.new("TextLabel", TopBar)
    PlayersLabel.Size = UDim2.new(0, 48, 1, 0)
    PlayersLabel.Position = UDim2.new(0, 112, 0, 0)
    PlayersLabel.BackgroundTransparency = 1
    PlayersLabel.Text = "👤 --/--"
    PlayersLabel.TextColor3 = self.Theme.Text
    PlayersLabel.Font = Enum.Font.GothamBold
    PlayersLabel.TextSize = 10
    PlayersLabel.TextXAlignment = Enum.TextXAlignment.Left

    local ServerBtn = Instance.new("TextButton", TopBar)
    ServerBtn.Size = UDim2.new(0, 44, 1, 0)
    ServerBtn.Position = UDim2.new(1, -50, 0, 0)
    ServerBtn.BackgroundTransparency = 1
    ServerBtn.Text = "Detecting"
    ServerBtn.TextColor3 = self.Theme.Terminal
    ServerBtn.Font = Enum.Font.GothamBold
    ServerBtn.TextSize = 10
    ServerBtn.TextXAlignment = Enum.TextXAlignment.Right

    -- Dropdown panel for Server Browser
    local DropPanel = Instance.new("Frame", sg)
    DropPanel.Size = UDim2.new(0, 210, 0, 200)
    DropPanel.Position = UDim2.new(1, -220, 0, 34)
    DropPanel.BackgroundColor3 = self.Theme.MainBg
    DropPanel.BackgroundTransparency = 0.05
    DropPanel.Visible = false
    Instance.new("UICorner", DropPanel).CornerRadius = UDim.new(0, 8)
    local DStroke = Instance.new("UIStroke", DropPanel)
    DStroke.Color = self.Theme.CardBorder
    DStroke.Thickness = 1
    DStroke.Transparency = 0.3

    local Scroll = Instance.new("ScrollingFrame", DropPanel)
    Scroll.Size = UDim2.new(1, -10, 1, -10)
    Scroll.Position = UDim2.new(0, 5, 0, 5)
    Scroll.BackgroundTransparency = 1
    self:ApplyScrollBarStyle(Scroll, 3)
    local SList = Instance.new("UIListLayout", Scroll)
    SList.Padding = UDim.new(0, 4)

    local isFetching = false
    self:TrackConnection(ServerBtn.MouseButton1Click:Connect(function()
        DropPanel.Visible = not DropPanel.Visible
        if DropPanel.Visible and not isFetching then
            isFetching = true
            for _, v in ipairs(Scroll:GetChildren()) do if v:IsA("Frame") then v:Destroy() end end
            local loading = Instance.new("TextLabel", Scroll)
            loading.Size = UDim2.new(1, 0, 0, 30)
            loading.BackgroundTransparency = 1
            loading.Text = "Fetching servers..."
            loading.TextColor3 = Color3.new(1, 1, 1)
            loading.Font = Enum.Font.Gotham
            loading.TextSize = 12
            
            task.spawn(function()
                pcall(function()
                    local HttpService = game:GetService("HttpService")
                    local res = game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?limit=100")
                    local data = HttpService:JSONDecode(res)
                    loading:Destroy()
                    if data and data.data then
                        for _, srv in ipairs(data.data) do
                            if srv.playing and srv.maxPlayers and srv.playing < srv.maxPlayers then
                                local row = Instance.new("Frame", Scroll)
                                row.Size = UDim2.new(1, -5, 0, 32)
                                row.BackgroundColor3 = self.Theme.Card
                                Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
                                local RowStroke = Instance.new("UIStroke", row)
                                RowStroke.Color = self.Theme.CardBorder
                                RowStroke.Thickness = 1
                                RowStroke.Transparency = 0.5
                                
                                local info = Instance.new("TextLabel", row)
                                info.Size = UDim2.new(0.68, 0, 1, 0)
                                info.Position = UDim2.new(0, 10, 0, 0)
                                info.BackgroundTransparency = 1
                                local pingVal = tonumber(srv.ping) or 999
                                info.Text = tostring(srv.playing) .. "/" .. tostring(srv.maxPlayers) .. " · " .. tostring(pingVal) .. "ms"
                                info.TextColor3 = self.Theme.Text
                                info.Font = Enum.Font.Gotham
                                info.TextSize = 10
                                info.TextXAlignment = Enum.TextXAlignment.Left

                                local joinBtn = Instance.new("TextButton", row)
                                joinBtn.Size = UDim2.new(0, 55, 0, 22)
                                joinBtn.Position = UDim2.new(1, -60, 0.5, -11)
                                joinBtn.BackgroundColor3 = self.Theme.Green
                                joinBtn.Text = "JOIN"
                                joinBtn.TextColor3 = Color3.new(1, 1, 1)
                                joinBtn.Font = Enum.Font.GothamBold
                                joinBtn.TextSize = 10
                                Instance.new("UICorner", joinBtn).CornerRadius = UDim.new(0, 5)

                                joinBtn.MouseButton1Click:Connect(function()
                                    joinBtn.Text = "..."
                                    self:PersistRejoinSession()
                                    pcall(function()
                                        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, srv.id, game.Players.LocalPlayer)
                                    end)
                                end)
                            end
                        end
                        Scroll.CanvasSize = UDim2.new(0, 0, 0, SList.AbsoluteContentSize.Y + 10)
                    end
                end)
                isFetching = false
            end)
        end
    end))

    -- Dynamic Updaters
    local frames = 0
    local rs = game:GetService("RunService")
    self:TrackConnection(rs.RenderStepped:Connect(function() frames = frames + 1 end))

    task.spawn(function()
        local stats = game:GetService("Stats")
        local players = game:GetService("Players")
        while self.System.IsRunning and task.wait(1) do
            pcall(function()
                FpsLabel.Text = "FPS: " .. tostring(frames)
                frames = 0
            end)
            pcall(function()
                local ping = math.round(stats.Network.ServerStatsItem["Data Ping"]:GetValue())
                PingLabel.Text = "Ping: " .. tostring(ping) .. "ms"
            end)
            pcall(function()
                local current = #players:GetPlayers()
                local maxPlayers = players.MaxPlayers or 0
                PlayersLabel.Text = "👤 " .. current .. "/" .. maxPlayers
            end)
        end
    end)

    -- Fetch Region
    task.spawn(function()
        local success = false
        pcall(function()
            local ip = ""
            pcall(function()
                local nc = game:GetService("NetworkClient")
                local conn = nc.MultiplayerConnection
                ip = conn.Address:split(":")[1]
            end)
            if ip ~= "" then
                local res = game:HttpGet("https://ipwho.is/" .. ip)
                local data = game:GetService("HttpService"):JSONDecode(res)
                local cc = data and (data.country_code or data.countryCode)
                if cc and cc ~= "" then
                    local flag = "🌐"
                    if cc == "US" then flag = "🇺🇸"
                    elseif cc == "SG" then flag = "🇸🇬"
                    elseif cc == "JP" then flag = "🇯🇵"
                    elseif cc == "VN" then flag = "🇻🇳"
                    end
                    ServerBtn.Text = cc .. " " .. flag
                    success = true
                end
            end
        end)
        
        -- Fallback: If IP lookup failed or was blocked, estimate the region using live Ping dynamically
        if not success then
            local stats = game:GetService("Stats")
            while self.System.IsRunning and task.wait(1) do
                pcall(function()
                    local ping = math.round(stats.Network.ServerStatsItem["Data Ping"]:GetValue())
                    local cc = "US"
                    local flag = "🇺🇸"
                    if ping < 60 then
                        cc = "SG"
                        flag = "🇸🇬"
                    elseif ping >= 60 and ping < 140 then
                        cc = "JP"
                        flag = "🇯🇵"
                    end
                    ServerBtn.Text = cc .. " " .. flag
                end)
            end
        end
    end)
end

function Masterstrap:SetTopHUDVisible(visible)
    if self.UI and self.UI.TopHUD then
        pcall(function() self.UI.TopHUD.Enabled = visible end)
    end
end

function Masterstrap:NextOptimizerLayoutOrder()
    local sys = self.System
    sys.optimizerLayoutSeq = (sys.optimizerLayoutSeq or 0) + 1
    return sys.optimizerLayoutSeq
end

function Masterstrap:AddOptimizerSectionHeader(tab, title)
    local Page = self.UI.Tabs[tab] and self.UI.Tabs[tab].Page
    if not Page then return end
    local bodySz = (self.MobileLayout and self.MobileLayout.bodyText) or 11
    local labelText = title or "Mode Presets"
    local Header = Instance.new("Frame", Page)
    Header.Size = UDim2.new(0.98, 0, 0, 22)
    Header.BackgroundTransparency = 1
    Header.Name = "OptimizerPresetSectionHeader"
    Header.LayoutOrder = self:NextOptimizerLayoutOrder()

    local Title = Instance.new("TextLabel", Header)
    Title.Size = UDim2.new(1, -8, 1, 0)
    Title.Position = UDim2.new(0, 6, 0, 0)
    Title.BackgroundTransparency = 1
    Title.Text = labelText
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = bodySz
    Title.TextColor3 = Color3.new(1, 1, 1)
    Title.TextXAlignment = Enum.TextXAlignment.Left

    if self.PageUIElements and self.PageUIElements[tab] then
        table.insert(self.PageUIElements[tab], {
            Card = Header,
            name = labelText,
            flag = labelText,
            clean_name = labelText,
            isSection = true,
        })
    end
    return Header
end

function Masterstrap:AddFlagUI(tab, name, val, real_flag, callback)
    local clean_name = normalize_flag(real_flag or name)
    if callback then self.Callbacks[clean_name] = callback end
    
    -- Default / disk value only — callbacks run from SyncVisualStrip or user toggle (ms-build-005)
    if self.ActiveFlags[clean_name] == nil then
        self:SetFlagInternal(real_flag or name, val, true)
    end
    
    local active_val = self.ActiveFlags[clean_name]
    local s_active = tostring(active_val or "")
    
    local Page = self.UI.Tabs[tab].Page
    local Card = Instance.new("Frame", Page)
    local flagH = (self.MobileLayout and self.MobileLayout.flagCardH) or 44
    Card.Size = UDim2.new(0.98, 0, 0, flagH)
    Card.BackgroundColor3 = self.Theme.Card
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)
    local CardStroke = Instance.new("UIStroke", Card)
    CardStroke.Color = self.Theme.CardBorder
    CardStroke.Thickness = 1
    CardStroke.Transparency = 0.6
    if tab == "Optimizer" then
        Card.LayoutOrder = self:NextOptimizerLayoutOrder()
    end
    local Label = Instance.new("TextLabel", Card)
    Label.Size = UDim2.new(0.62, 0, 1, 0)
    Label.Position = UDim2.new(0, 14, 0, 0)
    Label.Text = name
    Label.TextColor3 = self.Theme.Text
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Font = Enum.Font.Gotham
    Label.TextSize = (self.MobileLayout and self.MobileLayout.bodyText) or 11
    Label.BackgroundTransparency = 1
    
    if not self.UIRegistry[clean_name] then self.UIRegistry[clean_name] = {} end
    local is_force_toggle = (clean_name == "TextureCompositorActiveJobs")
    local is_toggle = is_force_toggle or (s_active == "True" or s_active == "False" or s_active == "true" or s_active == "false") or (tostring(val or ""):lower() == "true" or tostring(val or ""):lower() == "false")
    
    if is_toggle then
        local T_Bg = Instance.new("TextButton", Card)
        T_Bg.Size = UDim2.new(0, 44, 0, 22)
        T_Bg.Position = UDim2.new(1, -58, 0.5, -11)
        local initial_on = false
        if is_force_toggle then initial_on = (active_val == 0 or active_val == "0") else initial_on = (s_active:lower() == "true") end
        T_Bg.BackgroundColor3 = initial_on and self.Theme.ToggleOn or self.Theme.ToggleOff
        T_Bg.Text = ""
        Instance.new("UICorner", T_Bg).CornerRadius = UDim.new(1, 0)
        local Knob = Instance.new("Frame", T_Bg)
        Knob.Size = UDim2.new(0, 18, 0, 18)
        Knob.Position = initial_on and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
        Knob.BackgroundColor3 = Color3.new(1, 1, 1)
        Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)
        table.insert(self.UIRegistry[clean_name], {Type = "Toggle", Bg = T_Bg, Knob = Knob})
        T_Bg.MouseButton1Click:Connect(function()
            local current = self.ActiveFlags[clean_name]
            local new_val
            if is_force_toggle then new_val = (current == 0 or current == "0") and 3 or 0
            else new_val = (tostring(current):lower() == "true") and "False" or "True" end
            self:SetFlag(real_flag or name, new_val)

            local is_now_on = (new_val == "True" or new_val == 0)
            local status_text = name .. (is_now_on and " enabled" or " disabled")
            self:ShowOptimizerToast("Masterstrap", status_text, 0)
        end)
    else
        local Input = Instance.new("TextBox", Card)
        Input.Size = UDim2.new(0, 90, 0, 28)
        Input.Position = UDim2.new(1, -104, 0.5, -14)
        Input.BackgroundColor3 = self.Theme.ToggleOff
        Input.Text = tostring(active_val or "")
        Input.TextColor3 = self.Theme.Accent
        Input.Font = Enum.Font.Gotham
        Input.TextSize = 11
        Instance.new("UICorner", Input).CornerRadius = UDim.new(0, 6)
        local InputStroke = Instance.new("UIStroke", Input)
        InputStroke.Color = self.Theme.CardBorder
        InputStroke.Thickness = 1
        InputStroke.Transparency = 0.4
        table.insert(self.UIRegistry[clean_name], {Type = "Input", TextBox = Input})
        Input:GetPropertyChangedSignal("Text"):Connect(function()
            self:SetFlag(real_flag or name, Input.Text, true)
        end)
    end

    if self.PageUIElements and self.PageUIElements[tab] then
        table.insert(self.PageUIElements[tab], {
            Card = Card,
            name = name,
            flag = real_flag or name,
            clean_name = clean_name,
            default_val = val
        })
    end
end

function Masterstrap:AddSliderUI(tab, name, val, min_val, max_val, real_flag, callback)
    local clean_name = normalize_flag(real_flag or name)
    if callback then self.Callbacks[clean_name] = callback end
    
    if self.ActiveFlags[clean_name] == nil then
        self:SetFlagInternal(real_flag or name, val, true)
    end
    
    local active_val = tonumber(self.ActiveFlags[clean_name]) or val
    
    local Page = self.UI.Tabs[tab].Page
    local Card = Instance.new("Frame", Page)
    local flagH = (self.MobileLayout and self.MobileLayout.flagCardH) or 44
    Card.Size = UDim2.new(0.98, 0, 0, flagH)
    Card.BackgroundColor3 = self.Theme.Card
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)
    local CardStroke = Instance.new("UIStroke", Card)
    CardStroke.Color = self.Theme.CardBorder
    CardStroke.Thickness = 1
    CardStroke.Transparency = 0.6
    
    local Label = Instance.new("TextLabel", Card)
    Label.Size = UDim2.new(0.48, 0, 1, 0)
    Label.Position = UDim2.new(0, 14, 0, 0)
    Label.Text = name
    Label.TextColor3 = self.Theme.Text
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Font = Enum.Font.Gotham
    Label.TextSize = (self.MobileLayout and self.MobileLayout.bodyText) or 11
    Label.BackgroundTransparency = 1
    
    if not self.UIRegistry[clean_name] then self.UIRegistry[clean_name] = {} end
    
    local SliderBg = Instance.new("TextButton", Card)
    SliderBg.Size = UDim2.new(0, 110, 0, 6)
    SliderBg.Position = UDim2.new(1, -164, 0.5, -3)
    SliderBg.BackgroundColor3 = self.Theme.ToggleOff
    SliderBg.Text = ""
    Instance.new("UICorner", SliderBg).CornerRadius = UDim.new(1, 0)

    local SliderFill = Instance.new("Frame", SliderBg)
    SliderFill.BackgroundColor3 = self.Theme.Accent
    Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(1, 0)
    
    local SliderGrad = Instance.new("UIGradient", SliderFill)
    SliderGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(226, 228, 233)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(112, 116, 124))
    })

    local SliderHandle = Instance.new("Frame", SliderBg)
    SliderHandle.Size = UDim2.new(0, 12, 0, 12)
    SliderHandle.AnchorPoint = Vector2.new(0.5, 0.5)
    SliderHandle.BackgroundColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", SliderHandle).CornerRadius = UDim.new(1, 0)
    local SHStroke = Instance.new("UIStroke", SliderHandle)
    SHStroke.Color = self.Theme.CardBorder
    SHStroke.Thickness = 1

    local ValLabel = Instance.new("TextLabel", Card)
    ValLabel.Size = UDim2.new(0, 42, 1, 0)
    ValLabel.Position = UDim2.new(1, -48, 0, 0)
    ValLabel.BackgroundTransparency = 1
    ValLabel.TextColor3 = self.Theme.Accent
    ValLabel.Font = Enum.Font.GothamBold
    ValLabel.TextSize = 10
    ValLabel.TextXAlignment = Enum.TextXAlignment.Right

    local function update_slider_visuals(percentage)
        SliderFill.Size = UDim2.new(percentage, 0, 1, 0)
        SliderHandle.Position = UDim2.new(percentage, 0, 0.5, 0)
        local display_val = math.round(min_val + (percentage * (max_val - min_val)))
        if display_val == 100 and name:lower():find("stretch") then
            ValLabel.Text = "100%"
        else
            ValLabel.Text = tostring(display_val) .. "%"
        end
    end

    local slider_ui = {
        Type = "Slider",
        LastValue = active_val,
    }

    local dragging = false
    local function update_from_input(input)
        local absolute_pos = SliderBg.AbsolutePosition.X
        local absolute_size = SliderBg.AbsoluteSize.X
        if absolute_size == 0 then return end
        
        local input_x = input.Position.X
        local percentage = math.clamp((input_x - absolute_pos) / absolute_size, 0, 1)
        percentage = math.round(percentage * 100) / 100
        
        update_slider_visuals(percentage)
        
        local final_val = math.round(min_val + (percentage * (max_val - min_val)))
        slider_ui.LastValue = final_val
        self:SetFlag(real_flag or name, final_val)
    end

    SliderBg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update_from_input(input)
        end
    end)

    game:GetService("UserInputService").InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update_from_input(input)
        end
    end)

    game:GetService("UserInputService").InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    local initial_pct = math.clamp((active_val - min_val) / (max_val - min_val), 0, 1)
    update_slider_visuals(initial_pct)

    slider_ui.UpdateVisuals = function(pct)
        update_slider_visuals(pct)
    end
    table.insert(self.UIRegistry[clean_name], slider_ui)

    if self.PageUIElements and self.PageUIElements[tab] then
        table.insert(self.PageUIElements[tab], {
            Card = Card,
            name = name,
            flag = real_flag or name,
            clean_name = clean_name,
            default_val = val
        })
    end
end

-- [5] DATA & STARTUP
task.spawn(function()
    local env = getgenv and getgenv()
    if env and type(env.MasterstrapInstance) == "table" and env.MasterstrapInstance ~= Masterstrap then
        local preserve = env.MasterstrapBackgroundActive == true
        pcall(function()
            if preserve then
                env.MasterstrapInstance:Shutdown({ preserve_effects = true })
            else
                env.MasterstrapInstance:Shutdown()
            end
        end)
    end
    if env then env.MasterstrapInstance = Masterstrap end

    Masterstrap:StopStretchResolution()
    Masterstrap:LoadSettings()

    -- Session Persistence across Rejoin (Delta queue_on_teleport + file fallback)
    local is_rejoin_auto_inject = MASTERSTRAP_TELEPORT_BOOT == true
    local file_sess = nil
    pcall(function()
        file_sess = Masterstrap:ReadRejoinSessionFile()
    end)
    pcall(function()
        local g = getgenv and getgenv()
        local session_flags, session_custom, session_native, session_ui_forced = nil, nil, nil, nil

        if file_sess and type(file_sess.ActiveFlags) == "table" then
            for k, v in pairs(file_sess.ActiveFlags) do
                Masterstrap.ActiveFlags[k] = v
            end
            if file_sess.CustomBox then
                Masterstrap.ActiveFlags["_CustomBox"] = file_sess.CustomBox
                Masterstrap.CustomBoxData = file_sess.CustomBox
            end
            if type(file_sess.UIForcedFlags) == "table" then
                Masterstrap.UIForcedFlags = {}
                for k, v in pairs(file_sess.UIForcedFlags) do
                    Masterstrap.UIForcedFlags[k] = v
                end
            end
            if type(file_sess.NativeFlags) == "table" then
                -- session NativeFlags applied only when user presses INJECT
            end
            if file_sess.HasInjected == true and (file_sess.PendingExecute == true or MASTERSTRAP_TELEPORT_BOOT) then
                session_flags = file_sess.ActiveFlags
                session_custom = file_sess.CustomBox
                session_native = file_sess.NativeFlags
                session_ui_forced = file_sess.UIForcedFlags
            end
        end

        if not session_flags and g and g.MasterstrapAutoInjectOnRejoin and type(g.MasterstrapSessionInjectedFlags) == "table" then
            session_flags = g.MasterstrapSessionInjectedFlags
            session_custom = g.MasterstrapSessionCustomBox
            session_native = g.MasterstrapNativeFlagsSnapshot
            session_ui_forced = g.MasterstrapUIForcedFlagsSnapshot
        elseif not session_flags and _G.MasterstrapAutoInjectOnRejoin and type(_G.MasterstrapSessionInjectedFlags) == "table" then
            session_flags = _G.MasterstrapSessionInjectedFlags
            session_custom = _G.MasterstrapSessionCustomBox
            session_native = _G.MasterstrapNativeFlagsSnapshot
            session_ui_forced = _G.MasterstrapUIForcedFlagsSnapshot
        elseif not session_flags and shared.MasterstrapAutoInjectOnRejoin and type(shared.MasterstrapSessionInjectedFlags) == "table" then
            session_flags = shared.MasterstrapSessionInjectedFlags
            session_custom = shared.MasterstrapSessionCustomBox
            session_native = shared.MasterstrapNativeFlagsSnapshot
            session_ui_forced = shared.MasterstrapUIForcedFlagsSnapshot
        end

        if type(session_flags) == "table" then
            is_rejoin_auto_inject = true
            if g then
                g.MasterstrapAutoInjectSession = true
                g.MasterstrapAutoInjectOnRejoin = true
            end
            Masterstrap.System.AccessGranted = true
            for k, v in pairs(session_flags) do
                Masterstrap.ActiveFlags[k] = v
            end
            if session_custom then
                Masterstrap.ActiveFlags["_CustomBox"] = session_custom
                Masterstrap.CustomBoxData = session_custom
            end
            if type(session_ui_forced) == "table" then
                Masterstrap.UIForcedFlags = {}
                for k, v in pairs(session_ui_forced) do
                    Masterstrap.UIForcedFlags[k] = v
                end
            end
        elseif env and env.MasterstrapBackgroundActive and type(env.MasterstrapBackgroundFlags) == "table" then
            Masterstrap:RestoreBackgroundStateFromEnv()
        end
        Masterstrap.NativeFlags = {}
        Masterstrap.UIForcedFlags = {}
    end)

    Masterstrap:BuildUI()
    Masterstrap:ApplyMobileUILayout()
    Masterstrap:BuildTopHUD()
    task.defer(function()
    if not Masterstrap.System.IsRunning then return end

    Masterstrap:DetectCapabilities()
    Masterstrap:SetupInjectLifecycle()
    Masterstrap:InitializeHook(false)
    Masterstrap:Log("[Engine] Inject engine initialized.")

    -- ABOUT TAB
    local GITHUB_URL = "https://github.com/Masterstrap/Mobilestrap"
    local WEBSITE_URL = "https://masterstrap.org"
    local DISCORD_URL = "https://discord.com/invite/masterstrap"
    local function about_copy(text, log_msg)
        if setclipboard then setclipboard(text)
        elseif toclipboard then toclipboard(text) end
        Masterstrap:Log(log_msg)
    end

    local AboutPage = Masterstrap.UI.Tabs["About"].Page
    AboutPage.ScrollingEnabled = false
    local Container = Instance.new("Frame", AboutPage)
    Container.Size = UDim2.new(0.96, 0, 0, 336)
    Container.Position = UDim2.new(0.02, 0, 0, 10)
    Container.BackgroundColor3 = Masterstrap.Theme.Card
    Instance.new("UICorner", Container).CornerRadius = UDim.new(0, 10)
    local ContStroke = Instance.new("UIStroke", Container)
    ContStroke.Color = Masterstrap.Theme.CardBorder
    ContStroke.Thickness = 1
    ContStroke.Transparency = 0.4
    local AsciiLabel = Instance.new("TextLabel", Container)
    AsciiLabel.Size = UDim2.new(1, -20, 0, 112)
    AsciiLabel.Position = UDim2.new(0, 10, 0, 12)
    AsciiLabel.Text = [[
  __  __           _                 _                 
 |  \/  |         | |               | |                
 | \  / | __ _ ___| |_ ___ _ __ ___ | |_ _ __ __ _ _ __ 
 | |\/| |/ _` / __| __/ _ \ '__/ __|| __| '__/ _` | '_ \
 | |  | | (_| \__ \ ||  __/ |  \__ \| |_| | | (_| | |_) |
 |_|  |_|\__,_|___/\__\___|_|  |___/ \__|_|  \__,_| .__/
                                                  | |   
                                                  |_|   ]]
    AsciiLabel.TextColor3 = Masterstrap.Theme.Accent
    AsciiLabel.Font = Enum.Font.RobotoMono
    AsciiLabel.TextSize = 10
    AsciiLabel.BackgroundTransparency = 1
    AsciiLabel.TextXAlignment = Enum.TextXAlignment.Left
    AsciiLabel.TextYAlignment = Enum.TextYAlignment.Top
    local DevLabel = Instance.new("TextLabel", Container)
    DevLabel.Size = UDim2.new(1, -20, 0, 20)
    DevLabel.Position = UDim2.new(0, 10, 0, 128)
    DevLabel.Text = "Developed by: Dank1ngs"
    DevLabel.TextColor3 = Masterstrap.Theme.Muted
    DevLabel.Font = Enum.Font.Gotham
    DevLabel.TextSize = 11
    DevLabel.BackgroundTransparency = 1
    DevLabel.TextXAlignment = Enum.TextXAlignment.Left
    local WebLabel = Instance.new("TextLabel", Container)
    WebLabel.Size = UDim2.new(1, -20, 0, 20)
    WebLabel.Position = UDim2.new(0, 10, 0, 150)
    WebLabel.Text = "Website: masterstrap.org"
    WebLabel.TextColor3 = Masterstrap.Theme.Terminal
    WebLabel.Font = Enum.Font.Gotham
    WebLabel.TextSize = 11
    WebLabel.BackgroundTransparency = 1
    WebLabel.TextXAlignment = Enum.TextXAlignment.Left
    local GitHubLabel = Instance.new("TextLabel", Container)
    GitHubLabel.Size = UDim2.new(1, -20, 0, 20)
    GitHubLabel.Position = UDim2.new(0, 10, 0, 172)
    GitHubLabel.Text = "GitHub: https://github.com/Masterstrap/Mobilestrap"
    GitHubLabel.TextColor3 = Masterstrap.Theme.Terminal
    GitHubLabel.Font = Enum.Font.Gotham
    GitHubLabel.TextSize = 10
    GitHubLabel.BackgroundTransparency = 1
    GitHubLabel.TextXAlignment = Enum.TextXAlignment.Left
    GitHubLabel.TextWrapped = true
    local DiscordLabel = Instance.new("TextLabel", Container)
    DiscordLabel.Size = UDim2.new(1, -20, 0, 20)
    DiscordLabel.Position = UDim2.new(0, 10, 0, 194)
    DiscordLabel.Text = "Discord: " .. DISCORD_URL
    DiscordLabel.TextColor3 = Masterstrap.Theme.Terminal
    DiscordLabel.Font = Enum.Font.Gotham
    DiscordLabel.TextSize = 10
    DiscordLabel.BackgroundTransparency = 1
    DiscordLabel.TextXAlignment = Enum.TextXAlignment.Left
    DiscordLabel.TextWrapped = true
    local DiscordHint = Instance.new("TextLabel", Container)
    DiscordHint.Size = UDim2.new(1, -20, 0, 22)
    DiscordHint.Position = UDim2.new(0, 10, 0, 216)
    DiscordHint.Text = "Join the Discord server to get free flags."
    DiscordHint.TextColor3 = Masterstrap.Theme.Muted
    DiscordHint.Font = Enum.Font.Gotham
    DiscordHint.TextSize = 10
    DiscordHint.BackgroundTransparency = 1
    DiscordHint.TextXAlignment = Enum.TextXAlignment.Left
    DiscordHint.TextWrapped = true
    local SupportLabel = Instance.new("TextLabel", Container)
    SupportLabel.Size = UDim2.new(1, -20, 0, 48)
    SupportLabel.Position = UDim2.new(0, 10, 0, 242)
    SupportLabel.Text = "Please continue to support me by following and starring this project so it stays free."
    SupportLabel.TextColor3 = Masterstrap.Theme.Muted
    SupportLabel.Font = Enum.Font.Gotham
    SupportLabel.TextSize = 10
    SupportLabel.TextWrapped = true
    SupportLabel.BackgroundTransparency = 1
    SupportLabel.TextXAlignment = Enum.TextXAlignment.Left
    SupportLabel.TextYAlignment = Enum.TextYAlignment.Top

    local CopyWebBtn = Instance.new("TextButton", Container)
    CopyWebBtn.Size = UDim2.new(0.46, 0, 0, 32)
    CopyWebBtn.Position = UDim2.new(0.04, 0, 0, 294)
    CopyWebBtn.BackgroundColor3 = Masterstrap.Theme.Accent
    CopyWebBtn.Text = "Copy Masterstrap"
    CopyWebBtn.TextColor3 = Color3.new(1, 1, 1)
    CopyWebBtn.Font = Enum.Font.GothamBold
    CopyWebBtn.TextSize = 10
    Instance.new("UICorner", CopyWebBtn).CornerRadius = UDim.new(0, 8)
    CopyWebBtn.MouseButton1Click:Connect(function()
        about_copy(WEBSITE_URL, "Masterstrap website copied!")
    end)

    local CopyGitBtn = Instance.new("TextButton", Container)
    CopyGitBtn.Size = UDim2.new(0.46, 0, 0, 32)
    CopyGitBtn.Position = UDim2.new(0.50, 0, 0, 294)
    CopyGitBtn.BackgroundColor3 = Masterstrap.Theme.ToggleOff
    CopyGitBtn.Text = "Copy Github"
    CopyGitBtn.TextColor3 = Masterstrap.Theme.Text
    CopyGitBtn.Font = Enum.Font.GothamBold
    CopyGitBtn.TextSize = 10
    Instance.new("UICorner", CopyGitBtn).CornerRadius = UDim.new(0, 8)
    local CopyGitStroke = Instance.new("UIStroke", CopyGitBtn)
    CopyGitStroke.Color = Masterstrap.Theme.CardBorder
    CopyGitStroke.Thickness = 1
    CopyGitStroke.Transparency = 0.3
    CopyGitBtn.MouseButton1Click:Connect(function()
        about_copy(GITHUB_URL, "GitHub link copied!")
    end)

    -- INTEGRATIONS TAB (custom FFlag JSON box)
    local IntPage = Masterstrap.UI.Tabs["Integrations"].Page
    local intLayout = Masterstrap.MobileLayout or Masterstrap_ComputeMobileUILayout()
    local customCardH = intLayout.customCardH or 160
    local btnH = intLayout.btnH or 30
    local btnText = intLayout.bodyText or 11

    local CustomCard = Instance.new("Frame", IntPage)
    CustomCard.Size = UDim2.new(0.98, 0, 0, customCardH)
    CustomCard.BackgroundColor3 = Masterstrap.Theme.Card
    CustomCard.ClipsDescendants = true
    Instance.new("UICorner", CustomCard).CornerRadius = UDim.new(0, 8)
    local CCStroke = Instance.new("UIStroke", CustomCard)
    CCStroke.Color = Masterstrap.Theme.CardBorder
    CCStroke.Thickness = 1
    CCStroke.Transparency = 0.5
    Masterstrap.UI.CustomCard = CustomCard

    local CustomInput = Instance.new("TextBox", CustomCard)
    CustomInput.Size = UDim2.new(1, -16, 1, -(btnH + 18))
    CustomInput.Position = UDim2.new(0, 8, 0, 6)
    CustomInput.BackgroundColor3 = Masterstrap.Theme.ToggleOff
    CustomInput.Text = Masterstrap:ApplyCustomBoxToUI()
    CustomInput.PlaceholderText = '{"FFlagExample":"True","DFIntExample":999} — paste any mobile JSON'
    CustomInput.PlaceholderColor3 = Masterstrap.Theme.Muted
    CustomInput.TextColor3 = Masterstrap.Theme.Terminal
    CustomInput.Font = Enum.Font.RobotoMono
    CustomInput.TextSize = btnText
    CustomInput.ClearTextOnFocus = false
    CustomInput.MultiLine = true
    CustomInput.TextWrapped = true
    CustomInput.TextXAlignment = Enum.TextXAlignment.Left
    CustomInput.TextYAlignment = Enum.TextYAlignment.Top
    Instance.new("UICorner", CustomInput).CornerRadius = UDim.new(0, 6)
    local CIStroke = Instance.new("UIStroke", CustomInput)
    CIStroke.Color = Masterstrap.Theme.CardBorder
    CIStroke.Thickness = 1
    CIStroke.Transparency = 0.4
    Masterstrap.UI.CustomInput = CustomInput

    CustomInput.FocusLost:Connect(function()
        local text = CustomInput.Text or ""
        Masterstrap.ActiveFlags["_CustomBox"] = text
        Masterstrap.CustomBoxData = text
    end)

    local CustomHint = Instance.new("TextLabel", IntPage)
    CustomHint.Size = UDim2.new(0.98, 0, 0, 28)
    CustomHint.Position = UDim2.new(0.01, 0, 0, customCardH + 4)
    CustomHint.BackgroundTransparency = 1
    CustomHint.Text = "Unlimited mobile flags via JSON · Windows/Mac auto-filtered · Built-in toggles inject separately"
    CustomHint.TextColor3 = Masterstrap.Theme.Muted
    CustomHint.Font = Enum.Font.Gotham
    CustomHint.TextSize = math.max(9, (btnText or 11) - 1)
    CustomHint.TextXAlignment = Enum.TextXAlignment.Left
    CustomHint.TextWrapped = true

    local ResetBtn = Instance.new("TextButton", CustomCard)
    ResetBtn.Size = UDim2.new(0.46, 0, 0, btnH)
    ResetBtn.Position = UDim2.new(0.04, 0, 1, -(btnH + 6))
    ResetBtn.BackgroundColor3 = Masterstrap.Theme.ToggleOff
    ResetBtn.Text = "RESET FFLAG"
    ResetBtn.TextColor3 = Masterstrap.Theme.Text
    ResetBtn.Font = Enum.Font.GothamBold
    ResetBtn.TextSize = btnText
    Instance.new("UICorner", ResetBtn).CornerRadius = UDim.new(0, 6)
    local RBStroke = Instance.new("UIStroke", ResetBtn)
    RBStroke.Color = Masterstrap.Theme.Red
    RBStroke.Thickness = 1
    RBStroke.Transparency = 0.35
    ResetBtn.MouseButton1Click:Connect(function()
        CustomInput.Text = ""
        Masterstrap.ActiveFlags["_CustomBox"] = ""
        Masterstrap.CustomBoxData = ""
        Masterstrap.InjectCatalog = {}
        Masterstrap.System.LastCustomInjectValues = {}
        Masterstrap.System.LastCustomInjectStates = {}
        Masterstrap.System.LastCustomInjectJobId = game.JobId
        Masterstrap:PurgeInjectBloat()
        Masterstrap:SaveToDisk()
        Masterstrap:Log("Custom flags cleared.")
    end)

    local ParseBtn = Instance.new("TextButton", CustomCard)
    ParseBtn.Size = UDim2.new(0.46, 0, 0, btnH)
    ParseBtn.Position = UDim2.new(0.50, 0, 1, -(btnH + 6))
    ParseBtn.BackgroundColor3 = Masterstrap.Theme.Accent
    ParseBtn.Text = "APPLY CUSTOM"
    ParseBtn.TextColor3 = Color3.new(1, 1, 1)
    ParseBtn.Font = Enum.Font.GothamBold
    ParseBtn.TextSize = btnText
    Instance.new("UICorner", ParseBtn).CornerRadius = UDim.new(0, 6)
    ParseBtn.MouseButton1Click:Connect(function()
        local text = CustomInput.Text or ""
        Masterstrap.ActiveFlags["_CustomBox"] = text
        Masterstrap.CustomBoxData = text
        local parsed, stats = Masterstrap:PrepareCustomCatalogFromTextbox({ raw = true, merge_ui = false })
        local toast = parsed .. " mobile flags parsed"
        local log_msg = "[Custom] " .. parsed .. " mobile flags ready · press INJECT to apply"
        if stats and stats.blocked > 0 then
            toast = toast .. " · " .. stats.blocked .. " desktop blocked"
            log_msg = log_msg .. " · " .. stats.blocked .. " desktop/Mac/Windows flags filtered"
        end
        if stats and stats.rejected > 0 then
            log_msg = log_msg .. " · " .. stats.rejected .. " invalid entries skipped"
        end
        Masterstrap:Log(log_msg)
        Masterstrap:ShowOptimizerToast("Masterstrap", toast, 0)
        task.spawn(function()
            local sync_count = 0
            Masterstrap:Log("Registry Syncing...")
            -- Helper: if toggle is ON in UIRegistry -> JSON must NOT overwrite it
            local function is_ui_toggle_protected(clean)
                return Masterstrap:IsUIFlagToggle(clean) and Masterstrap:IsFlagToggleOn(clean)
            end
            for key, val in text:gmatch('"(.-)"[%s]*:[%s]*"(.-)"') do
                local clean = normalize_flag(key)
                if Masterstrap.UIRegistry[clean] then
                    if not is_ui_toggle_protected(clean) then
                        Masterstrap:SetFlagInternal(key, val)
                        Masterstrap:RefreshUIVisuals(clean)
                        sync_count = sync_count + 1
                    end
                end
            end
            for key, val in text:gmatch('"(.-)"[%s]*:[%s]*(%-?%d+)') do
                local clean = normalize_flag(key)
                local num_val = tonumber(val)
                if Masterstrap.UIRegistry[clean] then
                    if not is_ui_toggle_protected(clean) then
                        Masterstrap:SetFlagInternal(key, num_val)
                        Masterstrap:RefreshUIVisuals(clean)
                        sync_count = sync_count + 1
                    end
                end
            end
            Masterstrap:Log("UI Sync Complete: " .. sync_count .. " Flags Matched")
        end)
    end)

    -- OPTIMIZER TAB (Luau strip — survives rejoin; no init callbacks on False — ms-build-005)
    Masterstrap:MigrateOptimizerFlags()
    Masterstrap.System.optimizerLayoutSeq = 0

    Masterstrap:AddFlagUI("Optimizer", "NO TEXTURE", "False", "NoTexturesEnable", function(call)
        if call then
            Masterstrap:EnableNoTextures(false)
            Masterstrap:Log("NO TEXTURE enabled (SmoothPlastic).")
        else
            Masterstrap:DisableNoTextures()
            Masterstrap:Log("NO TEXTURE disabled (materials restored).")
        end
    end)

    Masterstrap:AddFlagUI("Optimizer", "No Meshes", "False", "NoMeshesEnable", function(call)
        if call then Masterstrap:EnableNoMeshes(false) Masterstrap:Log("No Meshes enabled.")
        else Masterstrap:DisableNoMeshes() Masterstrap:Log("No Meshes disabled.") end
    end)

    Masterstrap:AddFlagUI("Optimizer", "Vulkan Renderer", "False", "OptimizerVulkanEnable", function(call)
        if call then
            Masterstrap:EnableVulkanRenderer(false)
            Masterstrap:Log("Vulkan renderer (Luau) enabled.")
        else
            Masterstrap:DisableVulkanRenderer()
            Masterstrap:Log("Vulkan renderer (Luau) disabled.")
        end
    end)

    Masterstrap:AddFlagUI("Optimizer", "Prefer Vulkan (FFlag)", "False", "FFlagDebugGraphicsPreferVulkan", function(call)
        -- Keep in Optimizer so users can find it next to Vulkan Renderer.
        Masterstrap:SetFlagInternal("FFlagDebugGraphicsPreferVulkan", call and "True" or "False", true)
        Masterstrap:Log(call and "Prefer Vulkan (FFlag) enabled." or "Prefer Vulkan (FFlag) disabled.")
    end)


    Masterstrap:AddFlagUI("Optimizer", "Low-Texture Sky", "False", "OptimizerLowSkyEnable", function(call)
        if call then
            Masterstrap:EnableLowTextureSky(false)
            Masterstrap:Log("No-Texture Sky enabled.")
        else
            Masterstrap:DisableLowTextureSky()
            Masterstrap:Log("No-Texture Sky disabled.")
        end
    end)

    Masterstrap:AddFlagUI("Optimizer", "Gray Sky (No Effects)", "False", "OptimizerGraySkyEnable", function(call)
        if call then
            Masterstrap:EnableGraySky(false)
            Masterstrap:Log("Gray Sky: FULL FOG OFF + fast sky strip.")
        else
            Masterstrap:DisableGraySky()
            Masterstrap:Log("Gray Sky disabled.")
        end
    end)

    Masterstrap:AddFlagUI("Optimizer", "Remove Lights & Particles", "False", "OptimizerNoLightsParticlesEnable", function(call)
        if call then Masterstrap:EnableNoLightsParticles(false) Masterstrap:Log("Lights & particles off (batched, low lag).")
        else Masterstrap:DisableNoLightsParticles() Masterstrap:Log("Strip stopped (effects not restored).") end
    end)

    Masterstrap:AddFlagUI("Optimizer", "Optimize Terrain & Water", "False", "OptimizerTerrainWaterEnable", function(call)
        if call then Masterstrap:EnableTerrainWaterOptimize(false) Masterstrap:Log("Terrain & water on (FFlag + batched).")
        else Masterstrap:DisableTerrainWaterOptimize() Masterstrap:Log("Terrain & water off (terrain restored).") end
    end)

    Masterstrap:AddOptimizerSectionHeader("Optimizer", "Boost FPS")

    Masterstrap:AddFlagUI("Optimizer", "FPS BOOST", "False", "OptimizerMegaFpsBoost", function(call)
        Masterstrap:ApplyOptimizerMegaFpsBoost(call)
        Masterstrap:Log(call and "FPS BOOST on (L1, shadow off, post-fx off)." or "FPS BOOST off.")
    end)

    Masterstrap:AddFlagUI("Optimizer", "ANTI LAG", "False", "OptimizerMegaAntiLag", function(call)
        Masterstrap:ApplyOptimizerMegaAntiLag(call)
        Masterstrap:Log(call and "ANTI LAG on (particles auto-catch)." or "ANTI LAG off.")
    end)

    Masterstrap:AddFlagUI("Optimizer", "ANTI FREEZE", "False", "OptimizerMegaAntiFreeze", function(call)
        Masterstrap:ApplyOptimizerMegaAntiFreeze(call)
        Masterstrap:Log(call and "ANTI FREEZE on (GC + streaming)." or "ANTI FREEZE off.")
    end)

    Masterstrap:AddOptimizerSectionHeader("Optimizer", "Mode Shader")

    if Masterstrap.ActiveFlags["OptimizerRealisticGraphics"] == nil then
        Masterstrap:SetFlagInternal("OptimizerRealisticGraphics", "False")
    end
    Masterstrap:AddFlagUI("Optimizer", "Realistic Graphics", "False", "OptimizerRealisticGraphics", function(call)
        if call then
            Masterstrap:EnableRealisticGraphics()
            Masterstrap:Log("Realistic Graphics enabled.")
        else
            Masterstrap:DisableRealisticGraphics()
            Masterstrap:Log("Realistic Graphics disabled.")
        end
    end)

    Masterstrap:AddOptimizerSectionHeader("Optimizer", "Mode Presets")

    Masterstrap:AddFlagUI("Optimizer", "Ultra Mode", "False", "OptimizerUltraMode", function(call)
        Masterstrap:ApplyOptimizerPresetUltra(call)
        Masterstrap:Log(call and "Ultra Mode enabled." or "Ultra Mode disabled.")
    end)

    Masterstrap:AddFlagUI("Optimizer", "Mega Boost", "False", "OptimizerMegaBoost", function(call)
        Masterstrap:ApplyOptimizerPresetMega(call)
        Masterstrap:Log(call and "Mega Boost enabled." or "Mega Boost disabled.")
    end)

    Masterstrap:AddFlagUI("Optimizer", "Potato Mode", "False", "OptimizerPotatoMode", function(call)
        Masterstrap:ApplyOptimizerPresetPotato(call)
        Masterstrap:Log(call and "Potato Mode enabled." or "Potato Mode disabled.")
    end)

    Masterstrap:FinalizeOptimizerTab()
    Masterstrap:SetupVisualStripLifecycle()

    -- MODS DEFINITIONS (Gray Sky OFF until user enables + INJECT; Display FPS default ON)
    local core_mods = {
        {"Gray Sky", "False", "FFlagDebugSkyGray"},
        {"Old Oof Sound", "False", "FFlagEnableOldDeathSound"},
        {"Display FPS", "True", "FFlagDebugDisplayFPS"}
    }
    for _, item in ipairs(core_mods) do 
        Masterstrap:AddFlagUI("Mods", item[1], item[2], item[3]) 
    end

    -- Target FPS Box right below Display FPS in Mods tab
    if Masterstrap.ActiveFlags["DFIntTaskSchedulerTargetFps"] == nil then Masterstrap:SetFlagInternal("DFIntTaskSchedulerTargetFps", 999) end
    Masterstrap:AddFlagUI("Mods", "Target FPS", "999", "DFIntTaskSchedulerTargetFps", function(val)
        local fps_val
        if type(val) == "boolean" then
            fps_val = tonumber(Masterstrap.ActiveFlags[normalize_flag("DFIntTaskSchedulerTargetFps")]) or 999
        else
            fps_val = tonumber(val)
        end
        if fps_val then
            if fps_val > 60 then
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen", "False")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen2", "False")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen3", "False")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen4", "False")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen5", "False")
                Masterstrap:SetFlagInternal("FIntFRMMaxFPS", fps_val)
                Masterstrap:SetFlagInternal("FFlagFrameRateManagerActive", "False")
                Masterstrap:SetFlagInternal("FFlagFrameRateManager", "False")
                Masterstrap:SetFlagInternal("FFlagFrameRateManager2", "False")
                Masterstrap:SetFlagInternal("FFlagFrameRateManager3", "False")
            else
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen", "True")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen2", "True")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen3", "True")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen4", "True")
                Masterstrap:SetFlagInternal("FFlagTaskSchedulerLimitTargetFpsToScreen5", "True")
                Masterstrap:SetFlagInternal("FIntFRMMaxFPS", fps_val)
                Masterstrap:SetFlagInternal("FFlagFrameRateManagerActive", "True")
                Masterstrap:SetFlagInternal("FFlagFrameRateManager", "True")
                Masterstrap:SetFlagInternal("FFlagFrameRateManager2", "True")
                Masterstrap:SetFlagInternal("FFlagFrameRateManager3", "True")
            end
            if setfpscap then pcall(function() setfpscap(fps_val) end) end
        end
    end)

    -- Desync toggle (OFF until user enables + INJECT)
    Masterstrap:AddFlagUI("Mods", "Desync", "False", "DesyncToggle", function(call)
        if call then
            Masterstrap:SetFlagInternal("DFIntDataSenderRate", 37860)
            Masterstrap:SetFlagInternal("DFIntS2PhysicsSenderRate", 38760)
            Masterstrap:SetFlagInternal("DFIntDataSenderMaxBandwidthBps", 100000000)
        else
            Masterstrap:SetFlagInternal("DFIntDataSenderRate", nil)
            Masterstrap:SetFlagInternal("DFIntS2PhysicsSenderRate", 15)
            Masterstrap:SetFlagInternal("DFIntDataSenderMaxBandwidthBps", nil)
        end
    end)

    -- Engine Settings (OFF by default — applied only when user enables + INJECT)
    local v53_engine = {
        {"Graphic 10 Bypass", 10, "DFIntDebugFRMQualityLevelOverride"},
        {"Shadow Intensity", 1, "FIntRenderShadowIntensity"},
        {"Disable Shadows", "False", "FFlagDebugForceDisableShadows"},
        {"Disable Particles", "False", "FFlagDebugDisableParticles"},
        {"Disable Grass", 1, "FintRenderGrassHeightScaler"},
        {"Force Voxel", "False", "DFFlagDebugRenderForceTechnologyVoxel"},
        {"SkipMips (Manager)", 0, "FIntDebugTextureManagerSkipMips"},
        {"SkipMips (Legacy)", 0, "DebugTextureManagerSkipMips"},
        {"SkipMips Resolution Limit", 0, "DebugLimitMinTextureResolutionWhenSkipMips"},
        {"Disable Player Skins", 0, "DFIntTextureCompositorActiveJobs"}
    }
    for _, item in ipairs(v53_engine) do 
        Masterstrap:AddFlagUI("Engine Settings", item[1], item[2], item[3]) 
    end

    local updatedfonts = {}
    local customfonttoggle = false
    local targetFontName = "Arcade"
    local fontDescendantCon = nil

    if Masterstrap.ActiveFlags["CustomFontEnable"] == nil then Masterstrap:SetFlagInternal("CustomFontEnable", "False") end
    if Masterstrap.ActiveFlags["CustomFontName"] == nil then Masterstrap:SetFlagInternal("CustomFontName", "Arcade") end

    Masterstrap:AddFlagUI("Appearance", "Change Game Fonts", "False", "CustomFontEnable", function(call)
        if call == customfonttoggle then return end
        customfonttoggle = call
        if call then
            fontDescendantCon = game.DescendantAdded:Connect(function(v)
                if (v:IsA('TextLabel') or v:IsA('TextButton') or v:IsA('TextBox')) and customfonttoggle then
                    pcall(function()
                        local currfont = targetFontName
                        table.insert(updatedfonts, {inst = v, font = tostring(v.Font):split('.')[3], connection = v:GetPropertyChangedSignal('Font'):Connect(function()
                            pcall(function() v.Font = Enum.Font[currfont] end)
                        end)})
                        pcall(function() v.Font = Enum.Font[currfont] end)
                    end)
                end
            end)
            local function applyToGUI(parent)
                for _, v in ipairs(parent:GetDescendants()) do
                    if (v:IsA('TextLabel') or v:IsA('TextButton') or v:IsA('TextBox')) and customfonttoggle then
                        pcall(function()
                            local currfont = targetFontName
                            table.insert(updatedfonts, {inst = v, font = tostring(v.Font):split('.')[3], connection = v:GetPropertyChangedSignal('Font'):Connect(function()
                                pcall(function() v.Font = Enum.Font[currfont] end)
                            end)})
                            pcall(function() v.Font = Enum.Font[currfont] end)
                        end)
                    end
                end
            end
            pcall(applyToGUI, game:GetService("CoreGui"))
            pcall(applyToGUI, game:GetService("Players").LocalPlayer.PlayerGui)
        else
            if fontDescendantCon then pcall(function() fontDescendantCon:Disconnect() end) fontDescendantCon = nil end
            for _, v in ipairs(updatedfonts) do
                pcall(function()
                    v.connection:Disconnect()
                    v.inst.Font = Enum.Font[v.font]
                end)
            end
            table.clear(updatedfonts)
        end
    end)
    
    Masterstrap:AddFlagUI("Appearance", "Font Name (e.g. Arial)", "Arcade", "CustomFontName", function(val)
        local target_enum = nil
        local search_str = tostring(val):lower()
        for _, e in ipairs(Enum.Font:GetEnumItems()) do
            if e.Name:lower() == search_str then
                target_enum = e.Name
                break
            end
        end
        if target_enum then 
            targetFontName = target_enum
            if customfonttoggle and Masterstrap.Callbacks["CustomFontEnable"] then
                Masterstrap.Callbacks["CustomFontEnable"](false)
                Masterstrap.Callbacks["CustomFontEnable"](true)
            end
        else
            Masterstrap:Log("Error: Invalid Font Name")
        end
    end)

    local appearance_features = {
        {"Disable Terrain", "True", "FFlagDisableTerrainTextures"},
        {"Disable PostFX", "True", "FFlagDisablePostFx"},
        {"Dynamic Res", "True", "FFlagRenderDynamicResolutionScale11"},
        {"Player Network Update Rate", 60, "DFIntPlayerNetworkUpdateRate"},
        {"Server Physics Update Rate", 60, "DFIntServerPhysicsUpdateRate"},
        {"Optimize Ping Threshold", 50, "DFIntOptimizePingThreshold"},
        {"Network Latency Tolerance", 1, "DFIntNetworkLatencyTolerance"},
        {"S2 Physics Sender Rate", 250, "DFIntS2PhysicsSenderRate"},
        {"RakNet RTT Multiple", 1, "DFIntRakNetResendRttMultiple"}
    }
    for _, item in ipairs(appearance_features) do 
        local clean = normalize_flag(item[3])
        if Masterstrap.ActiveFlags[clean] == nil then Masterstrap:SetFlagInternal(item[3], item[2]) end
        Masterstrap:AddFlagUI("Appearance", item[1], item[2], item[3]) 
    end



    -- ==========================================
    -- NEW FEATURES INTEGRATION (FROM BLOXSTRAP)
    -- ==========================================
    -- 1. Appearance: GUIScaler
    local guisets = {}
    local guiScaled = false
    Masterstrap:AddFlagUI("Appearance", "Shrink Roblox GUI", "False", "GUIScalerEnable", function(call)
        if call == guiScaled then return end
        guiScaled = call
        if call then
            local function scaleGui(guiParent)
                for _, v in ipairs(guiParent:GetChildren()) do
                    if v.Name == 'TouchGui' or not v:IsA("ScreenGui") then continue end
                    local oldui = v:FindFirstChildWhichIsA('UIScale')
                    if oldui then table.insert(guisets, {oldscale = oldui.Scale, scaler = oldui}); oldui.Scale = oldui.Scale - 0.3
                    else local uiscale = Instance.new('UIScale', v); uiscale.Scale = 0.7; table.insert(guisets, {oldscale = 9e9, scaler = uiscale}) end
                end
            end
            pcall(scaleGui, game:GetService("CoreGui"))
            pcall(scaleGui, game.Players.LocalPlayer.PlayerGui)
        else
            for _, v in ipairs(guisets) do
                if v.oldscale == 9e9 then pcall(function() v.scaler:Destroy() end)
                else pcall(function() v.scaler.Scale = v.oldscale end) end
            end
            table.clear(guisets)
        end
    end)

    -- 2. Appearance: TouchGui Size
    local touchuiscale = nil
    local touchGuiScaled = false
    Masterstrap:AddFlagUI("Appearance", "Increase Touch Control Size", "False", "TouchGuiSizeEn", function(call)
        if call == touchGuiScaled then return end
        touchGuiScaled = call
        pcall(function()
            local touchGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
            if call and touchGui then
                if not touchuiscale then touchuiscale = Instance.new('UIScale', touchGui) end
                touchuiscale.Scale = 1.3
            else
                if touchuiscale then touchuiscale:Destroy(); touchuiscale = nil end
            end
        end)
    end)

    -- 3. Appearance: Custom Crosshair
    local crosshairImg = nil
    local crosshairUrl = "rbxassetid://13164402636"
    local chConnection = nil
    if Masterstrap.ActiveFlags["CrosshairUrl"] == nil then Masterstrap:SetFlagInternal("CrosshairUrl", "rbxassetid://13164402636") end
    
    local chActive = false
    Masterstrap:AddFlagUI("Appearance", "Custom Crosshair", "False", "CrosshairEnable", function(call)
        if call == chActive then return end
        chActive = call
        if call then
            pcall(function()
                if not crosshairImg then
                    local sg = Instance.new("ScreenGui", game:GetService("CoreGui"))
                    sg.Name = game:GetService("HttpService"):GenerateGUID(false)
                    sg.IgnoreGuiInset = true
                    crosshairImg = Instance.new("ImageLabel", sg)
                    crosshairImg.Size = UDim2.new(0, 20, 0, 20)
                    crosshairImg.AnchorPoint = Vector2.new(0.5, 0.5)
                    crosshairImg.Position = UDim2.new(0.5, 0, 0.5, 0)
                    crosshairImg.BackgroundTransparency = 1
                    crosshairImg.Image = crosshairUrl
                end
                if chConnection then chConnection:Disconnect() end
                chConnection = game:GetService("RunService").RenderStepped:Connect(function()
                    pcall(function()
                        local char = game.Players.LocalPlayer.Character
                        if char and char:FindFirstChild("Head") and workspace.CurrentCamera then
                            local mag = (char.Head.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
                            crosshairImg.Visible = (mag <= 3)
                        end
                    end)
                end)
            end)
        else
            if chConnection then chConnection:Disconnect(); chConnection = nil end
            if crosshairImg then pcall(function() crosshairImg.Parent:Destroy() end); crosshairImg = nil end
        end
    end)
    Masterstrap:AddFlagUI("Appearance", "Crosshair ID (rbxassetid)", "rbxassetid://13164402636", "CrosshairUrl", function(val)
        crosshairUrl = tostring(val)
        if crosshairImg then crosshairImg.Image = crosshairUrl end
    end)

    -- 4. Engine Settings: MSAA 4x & Future Lighting
    Masterstrap:AddFlagUI("Engine Settings", "Force MSAA 4x", "False", "ForceMSAA4x", function(call)
        Masterstrap:SetFlagInternal("FIntDebugForceMSAASamples", call and 4 or 0)
    end)
    Masterstrap:AddFlagUI("Engine Settings", "Force Future Lighting", "False", "ForceFutureLight", function(call)
        Masterstrap:SetFlagInternal("DFFlagDebugRenderForceTechnologyVoxel", "False")
        Masterstrap:SetFlagInternal("DFFlagDebugRenderForceFutureIsBrightPhase2", "False")
        Masterstrap:SetFlagInternal("DFFlagDebugRenderForceFutureIsBrightPhase3", call and "True" or "False")
        if call then pcall(function() sethiddenproperty(game.Lighting, "Technology", "Future") end) end
    end)

    -- 5. Mods: De-Rendering
    local derenderActive = false
    Masterstrap:AddFlagUI("Mods", "De-Rendering (Anti-Lag)", "False", "DeRenderingEnable", function(call)
        if call == derenderActive then return end
        derenderActive = call
        if call then
            task.spawn(function()
                while derenderActive do
                    pcall(function()
                        local lplr = game.Players.LocalPlayer
                        local char = lplr.Character
                        if char and char:FindFirstChild("HumanoidRootPart") then
                            for _, v in ipairs(game.Players:GetPlayers()) do
                                if v ~= lplr and v.Character and v.Character:FindFirstChild("HumanoidRootPart") and v.Character:FindFirstChild("Humanoid") then
                                    local mag = (char.HumanoidRootPart.Position - v.Character.HumanoidRootPart.Position).Magnitude
                                    for _, track in ipairs(v.Character.Humanoid:GetPlayingAnimationTracks()) do
                                        track:AdjustSpeed(mag <= 100 and 1 or 0)
                                    end
                                end
                            end
                        end
                    end)
                    task.wait(1)
                end
            end)
        end
    end)

    -- 6. Mods: Camera Sensitivity
    local oldGetRotation = nil
    if Masterstrap.ActiveFlags["CamSensitivity"] == nil then Masterstrap:SetFlagInternal("CamSensitivity", "1") end
    Masterstrap:AddFlagUI("Mods", "Camera Sensitivity (1 to 7)", "1", "CamSensitivity", function(val)
        local num = tonumber(val)
        if num and num > 0 then
            pcall(function()
                local camScript = require(game.Players.LocalPlayer.PlayerScripts.PlayerModule.CameraModule.CameraInput)
                if not oldGetRotation then oldGetRotation = camScript.getRotation end
                camScript.getRotation = function(...) return oldGetRotation(...) * num end
            end)
        end
    end)

    -- 7. Mods: Advanced Hitreg Fix
    Masterstrap:AddFlagUI("Mods", "Advanced Hitreg Fix", "False", "AdvHitregFix", function(call)
        if call then
            local hitreg_flags = {
                ["DFIntCodecMaxIncomingPackets"] = 100, ["DFIntCodecMaxOutgoingFrames"] = 10000,
                ["DFIntLargePacketQueueSizeCutoffMB"] = 1000, ["DFIntMaxProcessPacketsJobScaling"] = 10000,
                ["DFIntMaxProcessPacketsStepsAccumulated"] = 0, ["DFIntMaxProcessPacketsStepsPerCyclic"] = 5000,
                ["DFIntMegaReplicatorNetworkQualityProcessorUnit"] = 10, ["DFIntNetworkPrediction"] = 120,
                ["DFIntPlayerNetworkUpdateQueueSize"] = 20, ["DFIntRaknetBandwidthInfluxHundredthsPercentageV2"] = 10000,
                ["DFIntRaknetBandwidthPingSendEveryXSeconds"] = 1, ["DFIntRakNetLoopMs"] = 1,
                ["DFIntServerTickRate"] = 60, ["DFIntWaitOnRecvFromLoopEndedMS"] = 100,
                ["DFIntWaitOnUpdateNetworkLoopEndedMS"] = 100, ["FFlagOptimizeNetwork"] = "True",
                ["FFlagOptimizeNetworkRouting"] = "True", ["FFlagOptimizeNetworkTransport"] = "True",
                ["FFlagOptimizeServerTickRate"] = "True", ["FIntRakNetResendBufferArrayLength"] = 128
            }
            for k, v in pairs(hitreg_flags) do Masterstrap:SetFlagInternal(k, v) end
        end
    end)

    -- 8. Mods: Stretch Resolution Slider (1% to 100%)
    if Masterstrap.ActiveFlags["StretchResolution"] == nil then Masterstrap:SetFlagInternal("StretchResolution", 100) end
    Masterstrap:AddSliderUI("Mods", "Stretch Resolution", 100, 1, 100, "StretchResolution", function(val)
        local pct = tonumber(val) or 100
        if pct >= 100 then
            Masterstrap:StopStretchResolution()
        else
            Masterstrap:StartStretchResolution()
        end
    end)



    local f_json = {
        ["DFFlagVariableMaxFpsEnabled"] = "True",
        ["FFlagAdaptiveMeshCacheSizeForAndroid"] = "True",
        ["FIntGraphicsVulkanMinAndroidVersion"] = 25,
        ["DFIntAndroidActivityLifecycleHistoryMaxCount"] = 30
    }
    for k, v in pairs(f_json) do
        local clean = normalize_flag(k)
        if Masterstrap.ActiveFlags[clean] == nil then Masterstrap:SetFlagInternal(k, v) end
        Masterstrap:AddFlagUI("Integrations", k, v, k)
    end

    -- Do NOT auto-execute callbacks or visual modifications on startup.
    -- Optimizer / Engine Settings / Gray Sky apply only after INJECT.
    Masterstrap.NativeFlags = {}
    Masterstrap.UIForcedFlags = {}
    Masterstrap:PurgeInjectBloat()
    Masterstrap:ApplyMobileUILayout()
    Masterstrap:CaptureRejoinTarget()

    -- INJECT chỉ chạy khi user bấm nút INJECT (không auto khi mở script / rejoin)

    -- INJECT chỉ chạy khi user bấm nút INJECT (không auto khi mở script / rejoin)

    -- Startup Notification Toast (Modern Glassmorphic banner as in screenshot)
    task.spawn(function()
        task.wait(0.5)
        Masterstrap:ShowOptimizerToast("Masterstrap", "discord.gg/masterstrap", 0)
    end)

    end)
end)
