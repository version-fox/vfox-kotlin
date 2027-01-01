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
test.load()

-- vfox compares the path as written and prints every matching hint.
local function check(path, command)
    local count = 0
    for _, hint in ipairs(PLUGIN.shadowHints) do
        if hint.match ~= "" and path:lower():find(hint.match:lower(), 1, true) then
            count = count + 1
            assert(command and hint.message:find(command, 1, true), "unexpected hint for " .. path)
            assert(hint.url:find("docs/troubleshooting.md#kotlin-on-path", 1, true), "missing help link for " .. path)
        end
    end
    assert(count == (command and 1 or 0), "matched " .. count .. " hints for " .. path)
end

check("/home/dev/.sdkman/candidates/kotlin/current/bin/kotlin", "sdk uninstall kotlin <version>")
check("/home/dev/.asdf/shims/kotlinc", "asdf uninstall kotlin <version>")
local mise = "mise uninstall kotlin@<version>"
check("/home/dev/.local/share/mise/shims/kotlin", mise)
check("/opt/mise/installs/kotlin/2.1.0/bin/kotlinc", mise)
check([[C:\Tools\Mise\shims\kotlinc.bat]], mise)
check([[D:\mise\installs\kotlin\2.1.0\bin\kotlin.bat]], mise)
check("/opt/promise/shims/kotlin")
check("/usr/local/bin/kotlinc")
