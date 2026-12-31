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
local home = "/home/kotlin-test"
local mise_link = home .. "/.local/share/mise"
local mise_real = home .. "/real/mise"
local mise = mise_link .. "/installs/kotlin"
local rc = mise .. "/2.4.20-RC/kotlinc"
local release = mise .. "/2.4.20/kotlinc"
local kotlin_home = mise .. "/2.4.20-RC/kotlinc/bin/.."

local plugin = test.load({
    os = "linux",
    arch = "amd64",
    env = { HOME = home, KOTLIN_HOME = kotlin_home },
})
local detect = require("detect_kotlin")
local files = {}
local dirs = {}
local links = { [mise_link] = mise_real }

local function norm(path)
    local normalized = (path or ""):gsub("\\", "/"):gsub("/+", "/")
    for source, target in pairs(links) do
        if normalized == source or normalized:sub(1, #source + 1) == source .. "/" then
            normalized = target .. normalized:sub(#source + 1)
            break
        end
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
    return absolute and "/" .. result or result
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

io.popen = function(cmd)
    local realpath = cmd:match("^cd %-P '([^']+)' 2>/dev/null && pwd %-P$")
    if realpath then
        local resolved = norm(realpath)
        local emitted = false
        return {
            lines = function()
                return function()
                    if emitted then
                        return nil
                    end
                    emitted = true
                    return resolved
                end
            end,
            close = function()
                return true
            end,
        }
    end
    local dir = cmd:match("'([^']+)'") or cmd:match('"([^"]+)"')
    local children = (dir and dirs[norm(dir)]) or {}
    local index = 0
    return {
        lines = function()
            return function()
                index = index + 1
                return children[index]
            end
        end,
        close = function()
            return true
        end,
    }
end

local function add_child(parent, name)
    local key = norm(parent)
    dirs[key] = dirs[key] or {}
    for _, child in ipairs(dirs[key]) do
        if child == name then
            return
        end
    end
    table.insert(dirs[key], name)
end

local function add_compiler(root, version)
    local path = root .. "/" .. version .. "/kotlinc"
    add_child(mise, version)
    add_child(root .. "/" .. version, "kotlinc")
    files[norm(path .. "/build.txt")] = version .. "-release-1"
    files[norm(path .. "/bin/kotlinc")] = "#!/bin/sh\n"
    return path
end

local mise_rc = add_compiler(mise, "2.4.20-RC")
local mise_release = add_compiler(mise, "2.4.20")
assert(detect.kotlin_home(os.getenv("KOTLIN_HOME")), "KOTLIN_HOME through linked mise parent was not recognized")

local found = plugin:Detect({})
local by_version = {}
for _, entry in ipairs(found) do
    assert(not by_version[entry.version], "duplicate version: " .. entry.version)
    by_version[entry.version] = entry
end
assert(#found == 2, "linked mise installs should be deduplicated")
assert(
    by_version["2.4.20-RC"] and by_version["2.4.20-RC"].path == mise_rc,
    "linked mise RC was not retained under its full name"
)
assert(by_version["2.4.20"] and by_version["2.4.20"].path == mise_release, "stable mise compiler was not retained")
assert(by_version["2.4.20-RC"].note == "pointed to by KOTLIN_HOME")

print("PASS: KOTLIN_HOME and mise scans deduplicate through a linked parent directory")
