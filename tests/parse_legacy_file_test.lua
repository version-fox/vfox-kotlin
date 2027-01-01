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
local plugin = test.load()

local function parse(content)
    local path = os.tmpname()
    local file = assert(io.open(path, "wb"))
    assert(file:write(content))
    assert(file:close())
    local ok, result = pcall(function()
        return plugin:ParseLegacyFile({ filename = ".sdkmanrc", filepath = path })
    end)
    os.remove(path)
    assert(ok, result)
    return result.version
end

assert(parse("java=21.0.4-tem\nkotlin=2.1.0\n") == "2.1.0", "read Kotlin alongside other candidates")
assert(parse("  kotlin \t= 2.0.0-RC1  # preview\r\n") == "2.0.0-RC1", "strip comments and whitespace")
assert(parse("kotlin=1.9.0\nkotlin=2.0.0\nkotlin=  # empty") == "2.0.0", "last nonempty Kotlin entry wins")
assert(parse("kotlin=1.9.0\nkotlin=2.1.0") == "2.1.0", "read the last line without a trailing newline")

for _, input in ipairs({ "java=21.0.4-tem\ngradle=8.8\n", "# kotlin=1.9.0\nother-kotlin=2.0.0\nkotlin=\n", "" }) do
    local missing = parse(input)
    assert(not missing or missing == "", "ignore other candidates, comments and empty entries")
end

print("PASS: ParseLegacyFile reads the Kotlin entry from .sdkmanrc")
