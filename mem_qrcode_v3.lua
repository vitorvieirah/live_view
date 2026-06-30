-- MEM LIVE VIEW - QR WINDOW CLEAN

local function get_ip()
    local os = reaper.GetOS()

    if os:match("Win") then
        local h = io.popen("ipconfig")
        local r = h and h:read("*a") or ""
        if h then h:close() end
        return r:match("IPv4.-: ([%d%.]+)") or "127.0.0.1"
    else
        local h = io.popen("ifconfig")
        local r = h and h:read("*a") or ""
        if h then h:close() end
        return r:match("inet (%d+%.%d+%.%d+%.%d+)") or "127.0.0.1"
    end
end

local function get_port()
    local port = "8080"
    local ini = reaper.get_ini_file()

    for line in io.lines(ini) do
        local p = line:match("csurf_ws_port=(%d+)")
        if p then port = p break end
    end

    return port
end

local ip = get_ip()
local port = get_port()

local url = "http://" .. ip .. ":" .. port .. "/qr.html"

-- abre em modo "app" (sem barra)
if reaper.GetOS():match("Win") then
    os.execute('start chrome --app="' .. url .. '"')
else
    os.execute('open -a "Google Chrome" --args --app="' .. url .. '"')
end