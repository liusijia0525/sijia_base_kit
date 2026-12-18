/*
* Copyright (c) 2023 Hunan OpenValley Digital Industry Development Co., Ltd.
* Licensed under the Apache License, Version 2.0 (the "License");
* you may not use this file except in compliance with the License.
* You may obtain a copy of the License at
*
*     http://www.apache.org/licenses/LICENSE-2.0
*
* Unless required by applicable law or agreed to in writing, software
* distributed under the License is distributed on an "AS IS" BASIS,
* WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
* See the License for the specific language governing permissions and
* limitations under the License.
*/

import { getNode, hvigor } from '@ohos/hvigor';
import { hapTasks, OhosHapContext, OhosPluginId } from '@ohos/hvigor-ohos-plugin';

export default { system: hapTasks, plugins: [] };

const entry = getNode(__filename);
hvigor.nodesEvaluated(() => {
    const config = hvigor.getExtraConfig();
    const keys = ['app_build_branch', 'app_build_time', 'app_build_user', 'server_env'];
    const overrides = keys
        .map(name => ({ name, value: config.get(name) ?? process.env[name] ?? '' }))
        .filter(item => item.value.trim());
    const context: OhosHapContext = entry?.getContext(OhosPluginId.OHOS_HAP_PLUGIN);
    const manifest = context.getModuleJsonOpt();
    const metadata = manifest.module.metadata ?? [];
    manifest.module.metadata = [
        ...metadata.filter(item => !overrides.some(override => override.name === item.name)),
        ...overrides
    ];
    context.setModuleJsonOpt(manifest);
});
