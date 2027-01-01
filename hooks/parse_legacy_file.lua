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

function PLUGIN:ParseLegacyFile(ctx)
    local version
    for line in io.lines(ctx.filepath) do
        -- SDKMAN removes comments and whitespace before reading each candidate.
        local entry = line:gsub("#.*", ""):gsub("%s+", "")
        local kotlin = entry:match("^kotlin=(.+)$")
        if kotlin then
            version = kotlin
        end
    end

    if not version then
        return {}
    end
    return { version = version }
end
