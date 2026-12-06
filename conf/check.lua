local FAIL_PASS = ("__FAIL_MODE__" == "pass")

if ngx.is_subrequest then
    return
end

if ngx.req.get_method() ~= "GET" and ngx.req.get_method() ~= "HEAD" then
    return
end

-- We assume that requests coming from Unix sockets have already been checked (supports anubis_ynh)
local server_addr = ngx.var.server_addr
if server_addr and server_addr:sub(1, 5) == "unix:" then
    return
end

if ngx.var.iocaine_bypass == "1" then
    return
end

-- Workaround to support HTTP/2
local http = require "resty.http"
local httpc = http.new()

local res, err = httpc:request_uri("http://127.0.0.1:__PORT__", {
    method = ngx.req.get_method(),
    headers = ngx.req.get_headers()
})

if res == null then
    ngx.log(ngx.WARN, "Iocaine error: ", err)
end

-- Iocaine approved the request
if res ~= nil and res.status == 421 then
    return
end

-- Nginx couldn't reach Iocaine
if res == nil or res.status == 502 or res.status == 504 then
    if FAIL_PASS then
        if res == nil then
            ngx.log(ngx.WARN, "Iocaine unreachable, serving request unchecked")
        else
            ngx.log(ngx.WARN, "Iocaine unreachable (", res.status, "), serving request unchecked")
        end
        return
    end
    return ngx.exit(ngx.HTTP_SERVICE_UNAVAILABLE)
end

-- Forward Iocaine's response
local skip = {
    ["connection"] = true,
    ["content-length"] = true,
    ["keep-alive"] = true,
    ["transfer-encoding"] = true,
}
ngx.status = res.status
for name, value in pairs(res.get_headers()) do
    if not skip[name:lower()] then
        ngx.header[name] = value
    end
end
ngx.send_headers()
if res.body and #res.body > 0 then
    ngx.print(res.body)
end
return ngx.exit(ngx.HTTP_OK)
