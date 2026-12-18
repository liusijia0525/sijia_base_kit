/*
* Copyright (c) 2023 Hunan OpenValley Digital Industry Development Co., Ltd.
* Licensed under the Apache License, Version 2.0 (the "License").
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

import common from '@ohos.app.ability.common'
import { FlutterPage } from '@ohos/flutter_ohos'
import { Log } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey'
import { hilog } from '@kit.PerformanceAnalysisKit'

const EVENT_BACK_PRESS = 'EVENT_BACK_PRESS'

const TAG = 'MyApp'
const TAG1 = 'IndexPage'

@Entry(LocalStorage.getShared())
@Component
struct Index {
  private context = getContext(this) as common.UIAbilityContext
  @LocalStorageLink('viewId') viewId: string = ''

  aboutToAppear(): void {
    console.log('aboutToAppear')
    hilog.info(0x0000, TAG1, '%{public}s', 'aboutToAppear')

    const map: Map<string, Object> = new Map<string, Object>()
    map.set('abc', 123)
    Log.d('aboutToAppear(), map', map, TAG, TAG1)

    const record1: Record<string, Object> = { 'bcd': 456 }
    Log.d('aboutToAppear(), record1', record1, TAG, TAG1)

    const record2: Record<string, Object> = { 'efg': 789 }
    Log.d('aboutToAppear(), record2', record2, TAG, TAG1)
  }

  aboutToDisappear(): void {
    Log.d('aboutToDisappear()', null, TAG, TAG1)
  }

  onPageShow(): void {
    Log.d('onPageShow()', null, TAG, TAG1)
  }

  onPageHide(): void {
    Log.d('onPageHide()', null, TAG, TAG1)
  }

  build() {
    Column() {
      FlutterPage({ viewId: this.viewId })
    }
  }

  onBackPress(): boolean {
    this.context.eventHub.emit(EVENT_BACK_PRESS)
    return true
  }
}