-- ==============================================================================
--  MAXTTRI HUB (Blox Fruits) + CHAT LIVE
--  Chạy script gốc Maxttri Hub (đã có tiếng Việt sẵn), rồi nạp Chat Live (script riêng)
--  Thứ tự chạy: script gốc -> Chat Live (chat vẫn nạp nếu script gốc treo quá CHAT_TIMEOUT giây)
--  Đổi server: tự chạy lại toàn bộ (điền SELF_URL = link raw của file này, hoặc đặt file SELF_FILE trong workspace)
-- ==============================================================================

-- ==================== CẤU HÌNH ====================
local SCRIPT_URL   = "https://raw.githubusercontent.com/kairoblox230/blox-Fruit/refs/heads/main/KaiRoHub-obfuscated.lua"   -- script gốc
local CHAT_URL     = "https://id.tomroblox.com/raw/kairoblox/chat-live-blox-fruits"   -- script Chat Live
local AUTO_RERUN   = true    -- true = đổi server thì script tự chạy lại ở server mới; cần điền SELF_URL hoặc đặt file SELF_FILE
local SELF_URL     = ""      -- !!! ĐIỀN link raw của CHÍNH file này. Để trống thì dùng SELF_FILE
local SELF_FILE    = "MaxttriHub_Chat.lua"   -- dự phòng khi SELF_URL để trống: đặt file này trong thư mục workspace của executor
local LOAD_CHAT    = true    -- true = tự nạp Chat Live sau script gốc; false = không nạp
local CHAT_MENU    = "Maxttri Hub"   -- tên menu hiện trong chat (tối đa 16 ký tự)
local CHAT_LANG    = "VI"    -- ngôn ngữ Chat Live: "VI" hoặc "EN"
local CHAT_DELAY   = 1       -- số giây chờ sau khi script gốc chạy xong rồi mới nạp chat
local CHAT_TIMEOUT = 20      -- script gốc chưa xong sau ngần này giây thì vẫn nạp chat

-- ==================== CHỐNG CHẠY 2 LẦN ====================
-- Chạy lần 2 trong cùng phiên (autoexec + tự chạy lại...) thì bản sau thoát ngay, tránh nạp script gốc đôi.
-- Dấu là một Folder rỗng trong gethui/CoreGui: đổi server / vào lại server thì nó mất, script chạy bình thường.
local Players = game:GetService("Players")
local GENV    = (getgenv and getgenv()) or _G

local prevRun = GENV.__MaxttriLoaded
if prevRun == true or (typeof(prevRun) == "Instance" and prevRun.Parent) then return end
GENV.__MaxttriLoaded = true
GENV.__MaxttriAutoBoot = nil   -- xóa dấu "vừa tự chạy lại" để lần đổi server sau xếp hàng lại được

do
    local marker = Instance.new("Folder")
    marker.Name = "MaxttriHub_Loaded"
    pcall(function() marker.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not marker.Parent then marker.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
    GENV.__MaxttriLoaded = marker
end

-- ==================== TỰ CHẠY LẠI SAU KHI ĐỔI SERVER ====================
-- queue_on_teleport chỉ được gọi khi dịch chuyển thật sự bắt đầu (InProgress); hop lỗi thì không đụng gì.
-- Ở server mới: chờ game tải xong, tải lại script này tối đa 5 lần (lỗi thì ghi vào console).
local function installRerun()
    local useFile = false
    if SELF_URL == "" then
        pcall(function() useFile = isfile and readfile and isfile(SELF_FILE) and #readfile(SELF_FILE) > 1000 end)
        if not useFile then
            return warn("[Loader] Chưa điền SELF_URL (hoặc chưa có file " .. SELF_FILE .. "): đổi server sẽ KHÔNG tự chạy lại")
        end
    end

    local rq = (getgenv and (getgenv().queue_on_teleport or getgenv().queueonteleport)) or queue_on_teleport or queueonteleport
        or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if type(rq) ~= "function" then return warn("[Loader] Executor không có queue_on_teleport: không tự chạy lại được") end

    local fetch = useFile and ('pcall(readfile,%q)'):format(SELF_FILE) or ('pcall(game.HttpGet,game,%q)'):format(SELF_URL)
    local boot = 'local G=(getgenv and getgenv() or _G) if G.__MaxttriAutoBoot then return end G.__MaxttriAutoBoot=true task.spawn(function() '
        .. 'if not game:IsLoaded() then game.Loaded:Wait() end local P=game:GetService("Players") while not P.LocalPlayer do task.wait(0.1) end task.wait(1) local err '
        .. 'for i=1,5 do local ok,s=' .. fetch .. ' '
        .. 'if ok and type(s)=="string" and #s>1000 then local f,e=loadstring(s) if f then pcall(f) return end err=e else err=s end task.wait(2) end '
        .. 'warn("[Loader] Không tải lại được script: "..tostring(err)) end)'

    local queued = false
    Players.LocalPlayer.OnTeleport:Connect(function(st)
        if queued or st ~= Enum.TeleportState.InProgress then return end
        queued = true
        pcall(rq, boot)
        task.delay(5, function() queued = false end)
    end)
end
if AUTO_RERUN then pcall(installRerun) end

-- ==================== CHẠY SCRIPT GỐC -> CHAT LIVE ====================
local function runUrl(url, tag)
    local okGet, src = pcall(game.HttpGet, game, url)
    if not okGet or type(src) ~= "string" or src == "" then
        return warn(tag .. " Không tải được: " .. tostring(src))
    end
    local fn, compileErr = loadstring(src)
    if not fn then return warn(tag .. " Lỗi cú pháp: " .. tostring(compileErr)) end
    local okRun, runErr = pcall(fn)
    if not okRun then warn(tag .. " Lỗi khi chạy: " .. tostring(runErr)) end
end

local hubDone = false
task.spawn(function()
    runUrl(SCRIPT_URL, "[Loader] Script gốc:")
    hubDone = true
end)

if LOAD_CHAT then   -- chạy sau script gốc; lỗi chat không ảnh hưởng script gốc
    GENV.BananaLang = CHAT_LANG
    GENV.BananaMenu = CHAT_MENU
    task.spawn(function()
        local t = os.clock()
        while not hubDone and os.clock() - t < CHAT_TIMEOUT do task.wait(0.25) end
        task.wait(CHAT_DELAY)
        runUrl(CHAT_URL, "[Chat Live]")
    end)
end
