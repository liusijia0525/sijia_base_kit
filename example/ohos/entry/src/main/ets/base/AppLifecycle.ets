import { ApplicationStateChangeCallback, appManager, common } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import process from '@ohos.process'

const TAG: string = 'AppLifecycle'

/** 宿主 App 的前后台监听，通过回调向调用方同步状态。 */
export class AppLifecycle {
  // App 生命周期内只注册一次，不随单个 Flutter 引擎解绑。
  private static appStateObserver: ApplicationStateChangeCallback | null = null
  // 系统回调到达后，忽略尚未返回的初始状态查询。
  private static appStateChanged: boolean = false

  /**
   * 首次调用注册 App 级监听，并查询当前进程的初始状态。
   * 重复调用沿用首次传入的回调，不重复注册或查询。
   * onStateChanged 中 true 表示后台，false 表示前台；未知状态等待系统回调。
   */
  static setup(context: common.Context, onStateChanged: (inBackground: boolean) => void): void {
    // 由宿主观察整个 App，单个 Ability 的前后台变化不代表 App 状态。
    if (AppLifecycle.appStateObserver !== null) {
      return
    }
    const observer: ApplicationStateChangeCallback = {
      onApplicationForeground: (): void => {
        if (AppLifecycle.appStateObserver !== observer) {
          return
        }
        AppLifecycle.appStateChanged = true
        onStateChanged(false)
      },
      onApplicationBackground: (): void => {
        if (AppLifecycle.appStateObserver !== observer) {
          return
        }
        AppLifecycle.appStateChanged = true
        onStateChanged(true)
      },
    }
    const applicationContext = context.getApplicationContext()
    AppLifecycle.appStateObserver = observer
    AppLifecycle.appStateChanged = false
    try {
      applicationContext.on('applicationStateChange', observer)
    } catch (error) {
      AppLifecycle.appStateObserver = null
      hilog.error(0x0000, TAG, 'Observing App state failed: %{public}s', String(error))
      return
    }

    // 宿主可能在 App 已进入后台时才初始化；状态未知或查询失败时不假定前台。
    try {
      applicationContext.getRunningProcessInformation().then((processes) => {
        if (AppLifecycle.appStateObserver !== observer || AppLifecycle.appStateChanged) {
          return
        }
        for (const information of processes) {
          if (information.pid !== process.pid) {
            continue
          }
          if (information.state === appManager.ProcessState.STATE_BACKGROUND) {
            onStateChanged(true)
          } else if (information.state === appManager.ProcessState.STATE_FOREGROUND ||
            information.state === appManager.ProcessState.STATE_ACTIVE) {
            onStateChanged(false)
          }
          return
        }
      }).catch((error: Error) => {
        if (AppLifecycle.appStateObserver === observer) {
          hilog.error(0x0000, TAG, 'Reading initial App state failed: %{public}s', String(error))
        }
      })
    } catch (error) {
      hilog.error(0x0000, TAG, 'Reading initial App state failed: %{public}s', String(error))
    }
  }
}
