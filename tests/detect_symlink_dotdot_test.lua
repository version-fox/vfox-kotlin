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
local kotlin_root = home .. "/.sdkman/candidates/kotlin"
local link = kotlin_root .. "/jump"
local target_parent = home .. "/srv/a/inner"
local target = home .. "/srv/a/x"
local text_target = kotlin_root .. "/x"
local kotlin_home = kotlin_root .. "/jump/../x"

local plugin = test.load({
    os = "linux",
    arch = "amd64",
    env = { HOME = home, KOTLIN_HOME = kotlin_home },
})
local detect = require("detect_kotlin")
local files = {}
local dirs = {}
local links = { [link] = target_parent }

local function norm(path)
    local normalized = (path or ""):gsub("\\", "/"):gsub("/+", "/")
    for source, destination in pairs(links) do
        if normalized == source or normalized:sub(1, #source + 1) == source .. "/" then
            normalized = destination .. normalized:sub(#source + 1)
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

local function add_compiler(path, version)
    files[norm(path .. "/build.txt")] = version .. "-release-1"
    files[norm(path .. "/bin/kotlinc")] = "#!/bin/sh\n"
    local parent, name = path:match("^(.*)/([^/]+)$")
    dirs[norm(parent)] = dirs[norm(parent)] or {}
    table.insert(dirs[norm(parent)], name)
end

-- These are distinct compilers: `jump/..` follows the symlink first, so its
-- physical target differs from the same spelling reduced as plain text.
add_compiler(target, "2.1.0")
add_compiler(text_target, "2.2.0")

local found = plugin:Detect({})
local by_version = {}
for _, entry in ipairs(found) do
    assert(not by_version[entry.version], "duplicate version: " .. entry.version)
    by_version[entry.version] = entry.path
end
assert(by_version["2.1.0"] == kotlin_home, "KOTLIN_HOME's physical symlink target was not detected")
assert(by_version["2.2.0"] == text_target, "the compiler at the text-folded path was lost")
assert(#found == 2, "both physically distinct compilers must be listed")

print("PASS: Unix dot-segment resolution preserves symlink semantics")
