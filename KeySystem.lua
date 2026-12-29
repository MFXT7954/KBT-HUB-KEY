local KeySystem = {}

local KEY_URL = "https://raw.githubusercontent.com/MFXT7954/KBT-HUB-KEY/refs/heads/main/keys.json"
local SAVE_PATH = "KBTHub/key.txt"
local WEBHOOK = "" -- để trống nếu không log

local HttpService = game:GetService("HttpService")

local function getHWID()
    local ok, id = pcall(function()
        return gethwid and gethwid() or (identifyexecutor and identifyexecutor()) or "unknown"
    end)
    return ok and tostring(id) or "unknown"
end

local function logWebhook(msg)
    if WEBHOOK == "" then return end
    pcall(function()
        request({
            Url = WEBHOOK,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode({ content = msg })
        })
    end)
end

local function fetchKeys()
    local ok, res = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(KEY_URL .. "?t=" .. tostring(os.time())))
    end)
    if ok then return res.keys end
    return nil
end

-- true, nil  | false, "reason"
function KeySystem.Verify(inputKey)
    local keys = fetchKeys()
    if not keys then
        return false, "Không tải được danh sách key (mạng hoặc link lỗi)."
    end

    local entry = keys[inputKey]
    if not entry then
        return false, "Key không tồn tại."
    end

    if entry.expires ~= 0 and os.time() > entry.expires then
        return false, "Key đã hết hạn."
    end

    local hwid = getHWID()
    if entry.hwid and entry.hwid ~= "" and entry.hwid ~= hwid then
        return false, "Key đã được dùng ở máy khác."
    end

    if not entry.hwid or entry.hwid == "" then
        logWebhook("🔑 Key **" .. inputKey .. "** vừa kích hoạt lần đầu trên HWID `" .. hwid .. "`")
        -- lưu ý: muốn auto-ghi hwid vào GitHub cần 1 API nhỏ (xem phần 4),
        -- không thì tick thủ công trong keys.json
    end

    return true, nil
end

function KeySystem.LoadSavedKey()
    if isfile and isfile(SAVE_PATH) then
        local ok, key = pcall(readfile, SAVE_PATH)
        if ok and key and key ~= "" then
            local valid, reason = KeySystem.Verify(key)
            if valid then return key end
        end
    end
    return nil
end

function KeySystem.SaveKey(key)
    pcall(function()
        if not isfolder("KBTHub") then makefolder("KBTHub") end
        writefile(SAVE_PATH, key)
    end)
end

return KeySystem
