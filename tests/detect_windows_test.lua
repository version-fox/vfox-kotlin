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

local test = require("vfox.test")
local plugin = test.load({
    os = "windows",
    arch = "amd64",
    env = {
        USERPROFILE = "C:\\Users\\John Doe",
        ProgramFiles = "C:\\Program Files",
        LOCALAPPDATA = "D:\\Local Data",
        KOTLIN_HOME = "d:/local data/MiSe/installs/kotlin/2.4.20-RC/kotlinc/./bin/..",
    },
})
local detect = require("detect_kotlin")

assert(RUNTIME.osType == "windows")
assert(detect.join("C:\\Kotlin", "bin") == "C:\\Kotlin\\bin")

local files = {}
local dirs = {}

local function norm(path)
    local normalized = (path or ""):gsub("\\", "/"):gsub("/+", "/"):lower()
    local drive = normalized:match("^(%a:)") or ""
    if drive ~= "" then
        normalized = normalized:sub(3)
    end
    local absolute = normalized:sub(1, 1) == "/"
    local segments = {}
    for segment in normalized:gmatch("[^/]+") do
        if segment == ".." then
            if #segments > 0 and segments[#segments] ~= ".." then
                table.remove(segments)
            elseif not absolute then
                table.insert(segments, segment)
            end
        elseif segment ~= "." then
            table.insert(segments, segment)
        end
    end
    local result = table.concat(segments, "/")
    if absolute then
        result = "/" .. result
    end
    return drive .. result
end

io.open = function(path, mode)
    if (mode or "r") ~= "r" then
        return nil
    end
    local content = files[norm(path)]
    if content == nil then
        return nil
    end
    return {
        read = function(_, pattern)
            return pattern == "*a" and content or nil
        end,
        close = function()
            return true
        end,
    }
end

-- vfox's Windows popen handle has no `lines` method: expose only read/close
-- so the implementation's fallback is exercised here too.
io.popen = function(cmd)
    local dir = cmd:match('"([^"]+)"') or cmd:match("'([^']+)'")
    local children = (dir and dirs[norm(dir)]) or {}
    local index = 0
    return {
        read = function(_, pattern)
            if pattern ~= "*l" then
                return nil
            end
            index = index + 1
            return children[index]
        end,
        close = function()
            return true
        end,
    }
end

local function add_compiler(home, version)
    files[norm(home .. "\\build.txt")] = version .. "-release-1"
    files[norm(home .. "\\bin\\kotlinc.bat")] = "@echo off\n"
    local parent, name = home:match("^(.*)\\([^\\]+)$")
    if parent then
        local key = norm(parent)
        dirs[key] = dirs[key] or {}
        table.insert(dirs[key], name)
    end
end

-- A home with spaces in its path is a normal case on Windows.
local sdkman = "C:\\Users\\John Doe\\.sdkman\\candidates\\kotlin\\2.0.0"
local system = "C:\\Program Files\\Kotlin\\1.9.24"
add_compiler(sdkman, "2.0.0")
add_compiler(system, "1.9.24")

local mise = assert(os.getenv("LOCALAPPDATA")) .. "\\mise\\installs\\kotlin"
local nested = mise .. "\\2.4.20\\kotlinc"
local mise_rc = mise .. "\\2.4.20-RC\\kotlinc"
dirs[norm(mise)] = { "2.4.20", "2.4.20-RC", "latest" }
add_compiler(nested, "2.4.20")
add_compiler(mise_rc, "2.4.20-RC")
add_compiler(mise .. "\\latest\\kotlinc", "2.4.20")

-- Keep finding flat installs in the original profile-relative location.
local flat = assert(os.getenv("USERPROFILE")) .. "\\.local\\share\\mise\\installs\\kotlin\\2.1.0"
add_compiler(flat, "2.1.0")
add_compiler(flat .. "\\kotlinc", "2.1.0")

assert(detect.kotlin_home(sdkman), "a .bat launcher must be accepted on Windows")
local found = plugin:Detect({})
local versions = {}
for _, entry in ipairs(found) do
    versions[entry.version] = entry.path
end
assert(versions["2.0.0"] == sdkman, "SDKMAN compiler under a spaced path was not found")
assert(versions["1.9.24"] == system, "system compiler in Program Files was not found")
assert(versions["2.4.20"] == nested, "mise's version\\kotlinc under LOCALAPPDATA was not detected")
assert(versions["2.4.20-RC"] == mise_rc, "KOTLIN_HOME with dot segments or different casing lost the mise pre-release")
assert(versions["2.1.0"] == flat, "the flat compiler home takes precedence")
assert(#found == 5, "a mise alias or a second home for the same install was included")

print("PASS: Detect finds compilers on Windows, including spaced paths")
