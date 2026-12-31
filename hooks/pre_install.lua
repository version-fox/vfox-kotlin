-- Copyright 2026 Han Li and contributors
--
-- Licensed under the Apache License, Version 2.0 (the "License");
-- you may not use this file except in compliance with the License.
-- You may obtain a copy of the License at
--
--   http://www.apache.org/licenses/LICENSE-2.0
--
-- Unless required by applicable law or agreed to in writing, software
-- distributed under the License is distributed on an "AS IS" BASIS,
-- WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
-- See the License for the specific language governing permissions and
-- limitations under the License.

local util = require("util")
local http = require("http")

-- JetBrains publishes both bare hashes and sha256sum lines with the archive name.
local function parseChecksum(body, url)
    local line = body:match("^%s*(.-)%s*$")
    local digest, filename = line:match("^(%x+)[ \t]+%*?(%S+)$")
    digest = digest or line
    if #digest ~= 64 or digest:find("%X") or (filename and filename ~= url:match("[^/]+$")) then
        error("Invalid checksum for " .. url)
    end
    return digest:lower()
end

-- Only a 404 means an optional Kotlin/Native asset is absent. A failed
-- request must not silently drop the compiler or skip verification.
local function nativeAsset(request, url)
    local resp, err = request({ url = url })
    if err ~= nil then
        error("Kotlin/Native request failed for " .. url .. ": " .. tostring(err))
    end
    if resp.status_code == 404 then
        return nil
    end
    if resp.status_code ~= 200 then
        error("Kotlin/Native request failed for " .. url .. ": HTTP " .. tostring(resp.status_code))
    end
    return resp
end

--- Build the additional package holding Kotlin/Native, when JetBrains
--- publishes a prebuilt compiler for this host. vfox downloads and extracts
--- it into `add-native-<version>` beside the main SDK, and EnvKeys puts its
--- bin directory on PATH so `kotlinc-native` is available too. A missing
--- asset is not fatal: the compiler-only install still succeeds.
--- @param version string Kotlin release
--- @return table|nil addition
local function nativeAddition(version)
    local url = util:NativeDownloadURL(version, RUNTIME.osType, RUNTIME.archType)
    if url == nil or not nativeAsset(http.head, url) then
        return nil
    end
    local addition = {
        name = "native",
        version = version,
        url = url,
    }
    -- Older releases have no native .sha256; verify when one is published.
    local checksum = nativeAsset(http.get, url .. ".sha256")
    if checksum and checksum.body ~= "" then
        addition.sha256 = parseChecksum(checksum.body, url)
    end
    return addition
end

--- Returns some pre-installed information, such as version number, download address, local files, etc.
--- If checksum is provided, vfox will automatically check it for you.
--- @param ctx table Context information; ctx.version is the requested version
--- @return table Version information
function PLUGIN:PreInstall(ctx)
    local version = ctx.version

    -- install and use resolve latest before PreInstall; only exec and
    -- install --all pass it through.
    if version == "latest" then
        version = self:Available({})[1].version
    end
    local url = util.DownloadURL:format(version, version)
    local resp, err = http.head({
        url = url,
    })
    if err ~= nil or resp.status_code ~= 200 then
        error("Current version information not detected.")
    end
    local result = {
        version = version,
        url = url,
    }
    -- JetBrains publishes a .sha256 from 1.9.0-RC on; 1.9.0-Beta has none.
    if util:at_least(version, "1.9.0-RC") then
        resp, err = http.get({
            url = url .. ".sha256",
        })
        if err ~= nil or resp.status_code ~= 200 then
            error("Current version checksum not detected.")
        end
        result.sha256 = parseChecksum(resp.body, url)
    end
    local native = nativeAddition(version)
    if native ~= nil then
        result.addition = { native }
    end
    return result
end
