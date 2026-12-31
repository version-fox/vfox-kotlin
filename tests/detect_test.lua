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
    os = "linux",
    arch = "amd64",
    env = {
        HOME = "/home/test",
        KOTLIN_HOME = "/home/test/.local/share/mise/installs/kotlin//2.4.20-RC\\kotlinc/",
    },
})
local detect = require("detect_kotlin")

-- A minimal fake filesystem: files maps paths to contents, dirs maps a parent
-- directory to its immediate child names.
local files = {}
local dirs = {}
local realpaths = {}

local function norm(path)
    local normalized = (path or ""):gsub("\\", "/"):gsub("/+", "/")
    local segments = {}
    for segment in normalized:gmatch("[^/]+") do
        if segment == ".." then
            if #segments > 0 and segments[#segments] ~= ".." then
                table.remove(segments)
            else
                table.insert(segments, segment)
            end
        elseif segment ~= "." then
            table.insert(segments, segment)
        end
    end
    local result = table.concat(segments, "/")
    return normalized:sub(1, 1) == "/" and "/" .. result or result
end

local function resolve(path)
    local normalized = norm(path)
    for link, target in pairs(realpaths) do
        if normalized == link then
            return target
        elseif normalized:sub(1, #link + 1) == link .. "/" then
            return target .. normalized:sub(#link + 1)
        end
    end
    return normalized
end

io.open = function(path, mode)
    if (mode or "r") ~= "r" then
        return nil
    end
    local content = files[resolve(path)]
    if content == nil then
        return nil
    end
    return {
        read = function(_, pattern)
            if pattern == "*a" then
                return content
            end
            return nil
        end,
        close = function()
            return true
        end,
    }
end

io.popen = function(cmd)
    local realpath = cmd:match("^cd %-P '([^']+)' 2>/dev/null && pwd %-P$")
    if realpath then
        local normalized = resolve(realpath)
        local emitted = false
        return {
            lines = function()
                return function()
                    if emitted then
                        return nil
                    end
                    emitted = true
                    return normalized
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

local function add_compiler(home, version)
    files[norm(home .. "/build.txt")] = version .. "-release-358"
    files[norm(home .. "/bin/kotlinc")] = "#!/bin/sh\n"
    local parent, name = home:match("^(.*)/([^/]+)$")
    if parent then
        add_child(parent, name)
    end
end

local sdkman = "/home/test/.sdkman/candidates/kotlin/2.0.0"
local system = "/usr/share/kotlinc"
add_compiler(sdkman, "2.0.0")
-- System installs still use the numeric version parsed from build.txt.
add_compiler(system, "1.9.24-RC")

-- Homebrew puts wrappers in the keg's bin and the compiler under libexec.
local opt = "/home/test/.linuxbrew/opt"
local keg = opt .. "/kotlin"
add_child(opt, "kotlin")
files[keg .. "/bin/kotlinc"] = "#!/bin/sh\n"
add_compiler(keg .. "/libexec", "2.5.0")

-- A compiler private to a different formula is not a Kotlin installation.
add_child(opt, "other-tool")
add_compiler(opt .. "/other-tool/libexec", "2.4.0")

-- mise and asdf unpack kotlinc inside the version directory. The shorter
-- names in mise are moving aliases, even when they look like valid homes.
local home = assert(os.getenv("HOME"))
local sdkman_root = home .. "/.sdkman/candidates/kotlin"
local sdkman_current = sdkman_root .. "/current"
local sdkman_current_version = sdkman_root .. "/2.2.21"
add_compiler(sdkman_current_version, "2.2.21")
add_child(sdkman_root, "current")
realpaths[norm(sdkman_current)] = norm(sdkman_current_version)

local mise = home .. "/.local/share/mise/installs/kotlin"
local asdf = home .. "/.asdf/installs/kotlin"
local function add_nested(root, version)
    local path = root .. "/" .. version .. "/kotlinc"
    add_child(root, version)
    add_compiler(path, version)
    return path
end

-- Both the RC and its release have build.txt. vfox keeps only the first path for each version.
local mise_rc = add_nested(mise, "2.4.20-RC")
local mise_home = add_nested(mise, "2.4.20")
local asdf_home = add_nested(asdf, "2.3.10")
local rc = add_nested(asdf, "2.0.0-RC2")
local release = add_nested(asdf, "2.0.0")

-- With only a launcher and jar, the version comes from the parent of kotlinc.
local function add_without_build(root, version)
    local path = add_nested(root, version)
    files[path .. "/build.txt"] = nil
    files[path .. "/lib/kotlin-compiler.jar"] = "jar"
    return path
end
local no_build = add_without_build(asdf, "2.4.0-RC")
local beta = add_without_build(asdf, "2.0.0-Beta3")
local stable = add_without_build(asdf, "2.0.21")
local rc_no_build = add_without_build(mise, "2.0.0-RC2")
for _, alias in ipairs({ "2", "2.4", "latest" }) do
    add_child(mise, alias)
    add_compiler(mise .. "/" .. alias .. "/kotlinc", "2.4.20")
end
add_compiler(mise .. "/latest", "2.4.20")
add_child(mise, "2.4.21")
files[mise .. "/2.4.21/kotlinc/bin/kotlinc"] = "#!/bin/sh\n"

-- build.txt parsing: release, EAP and malformed values.
assert(detect.version_from_build("1.9.0-release-358") == "1.9.0")
assert(detect.version_from_build("2.1.0-Beta2") == "2.1.0")
assert(detect.version_from_build("2.0.0") == "2.0.0")
assert(detect.version_from_build("garbage") == nil)
assert(detect.version_from_build(nil) == nil)
-- A directory name is the fallback when build.txt is missing.
assert(detect.version_for("/home/test/.sdkman/candidates/kotlin/1.9.24") == "1.9.24")

-- A directory is a compiler home only with both a launcher and the jar/build.txt.
assert(detect.kotlin_home(sdkman))
assert(not detect.kotlin_home("/home/test/.sdkman/candidates/kotlin"))
assert(not detect.kotlin_home("/usr/share"))

local found = plugin:Detect({})
local by_path = {}
local first_by_version = {}
for _, entry in ipairs(found) do
    assert(not by_path[entry.path], "duplicate compiler path: " .. entry.path)
    by_path[entry.path] = entry
    first_by_version[entry.version] = first_by_version[entry.version] or entry.path
end
assert(by_path[sdkman] ~= nil, "SDKMAN compiler was not detected")
assert(by_path[sdkman].version == "2.0.0")
assert(by_path[sdkman].note == "installed by SDKMAN")
assert(by_path[system] ~= nil, "system compiler was not detected")
assert(by_path[system].version == "1.9.24")
assert(by_path[system].note == "system Kotlin compiler")
local brew = by_path[keg .. "/libexec"]
assert(brew ~= nil, "Linuxbrew compiler was not detected")
assert(brew.version == "2.5.0")
assert(brew.note == "installed by Linuxbrew")
assert(by_path[keg] == nil, "the wrapper directory is not a compiler home")
assert(by_path[opt .. "/other-tool/libexec"] == nil, "unrelated libexec was scanned")
assert(by_path[mise_home], "mise's version/kotlinc was not detected")
assert(by_path[mise_home].note == "installed by mise")
assert(by_path[asdf_home], "asdf's version/kotlinc was not detected")
assert(by_path[asdf_home].note == "installed by asdf")
assert(by_path[no_build] and by_path[no_build].version == "2.4.0-RC", "missing RC suffix in parent version")
assert(by_path[beta] and by_path[beta].version == "2.0.0-Beta3")
assert(by_path[stable] and by_path[stable].version == "2.0.21")
assert(by_path[rc_no_build] and by_path[rc_no_build].version == "2.0.0-RC2")

local function assert_link(version, path)
    assert(
        by_path[path] and by_path[path].version == version,
        "wrong version for " .. path .. ": " .. tostring(by_path[path] and by_path[path].version)
    )
    assert(first_by_version[version] == path, "wrong compiler retained for " .. version)
end
assert_link("2.0.0-RC2", rc)
assert_link("2.0.0", release)
-- mise exports the RC as KOTLIN_HOME. Its build.txt only yields the numeric
-- version, but finding it first must not hide the separate stable compiler.
assert(os.getenv("KOTLIN_HOME") == "/home/test/.local/share/mise/installs/kotlin//2.4.20-RC\\kotlinc/")
assert(detect.version_for(mise_rc) == "2.4.20")
assert_link("2.4.20-RC", mise_rc)
assert(by_path[mise_rc].note == "pointed to by KOTLIN_HOME")
assert_link("2.4.20", mise_home)

assert(#found == 13, "aliases and incomplete installs must not be offered")
assert(found[1].version == "1.9.24", "results must be sorted by version")
assert(found[#found].version == "2.5.0")

-- SDKMAN exports its moving current symlink as KOTLIN_HOME. The later scan
-- must replace that display path with the stable version directory.
local original_getenv = os.getenv
os.getenv = function(name)
    if name == "KOTLIN_HOME" then
        return sdkman_current
    end
    return original_getenv(name)
end
assert(os.getenv("KOTLIN_HOME") == sdkman_current)
local current_by_path = {}
for _, entry in ipairs(plugin:Detect({})) do
    current_by_path[entry.path] = entry
end
os.getenv = original_getenv
assert(current_by_path[sdkman_current] == nil, "SDKMAN current symlink must not be linked")
assert(current_by_path[sdkman_current_version], "SDKMAN version directory was not linked")
assert(current_by_path[sdkman_current_version].version == "2.2.21")
assert(current_by_path[sdkman_current_version].note == "pointed to by KOTLIN_HOME")

print("PASS: Detect finds and sorts compilers on Linux, including SDKMAN current")
