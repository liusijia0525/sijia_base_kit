import { common } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { SJLogInfo } from 'sijia_base_kit/src/main/ets/components/plugin/log/bridge/SJLogInfo'
import { SJLogBridge, SJLogDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/log/bridge/SJLogBridge'
import { SJCrashBridge, SJCrashDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/crash/bridge/SJCrashBridge'
import {
  SJNetworkBridge,
  SJNetworkDelegate,
} from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkBridge'
import { SJNetworkRequest } from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkRequest'
import {
  SJNetworkResponse,
  SJNetworkResponseCallback,
} from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkResponse'
import {
  SJNotificationBridge,
  SJNotificationDelegate
} from 'sijia_base_kit/src/main/ets/components/plugin/notification/bridge/SJNotificationBridge'
import {
  SJPlatformInfoBridge,
  SJPlatformInfoDelegate
} from 'sijia_base_kit/src/main/ets/components/plugin/platform_info/bridge/SJPlatformInfoBridge'
import { SJFileStorageManager } from 'sijia_base_kit/src/main/ets/components/plugin/file_storage/SJFileStorageManager'
import { PlatformInfo } from '../base/platform/PlatformInfo'
import { DeviceInfo } from '../base/device/DeviceInfo'
import { UserInfo } from '../base/user/UserInfo'
import { FlutterPluginHelper } from './FlutterPluginHelper'
import { AppLifecycle } from '../base/AppLifecycle'

const TAG: string = 'FlutterPlugin'

export class FlutterPluginSetup {
  /** 初始化 **/
  static setup(context: common.Context): void {
    FlutterPluginSetup.setupRouter()
    FlutterPluginSetup.setupLog()
    FlutterPluginSetup.setupCrash()
    FlutterPluginSetup.setupFileStorage(context)
    FlutterPluginSetup.setupNetwork()
    FlutterPluginSetup.setupNotification()
    FlutterPluginSetup.setupPlatformInfo(context)
    FlutterPluginSetup.setupImage()
    FlutterPluginSetup.setupMethodChannel()
    FlutterPluginSetup.setupInvokeChannel()
    FlutterPluginSetup.setupFluwxPlugin()
  }

  /** 页面路由 **/
  static setupRouter(): void {

  }

  /** 日志 & 埋点 **/
  static setupLog(): void {
    SJLogBridge.delegate = new FlutterLogDelegate()
  }

  /** 崩溃异常 **/
  static setupCrash(): void {
    SJCrashBridge.delegate = new FlutterCrashDelegate()
  }

  /** 文件存储 **/
  static setupFileStorage(context: common.Context): void {
    SJFileStorageManager.initModuleConfig(context)
  }

  /** 网络 **/
  static setupNetwork(): void {
    SJNetworkBridge.delegate = new FlutterNetworkDelegate()
  }

  /** 广播 **/
  static setupNotification(): void {
    SJNotificationBridge.delegate = new FlutterNotificationDelegate()
  }

  /** 平台信息 **/
  static setupPlatformInfo(context: common.Context): void {
    // 平台信息
    PlatformInfo.initialize(context)
    DeviceInfo.initialize(context)
    SJPlatformInfoBridge.delegate = new FlutterPlatformInfoDelegate()
    // 平台事件
    AppLifecycle.setup(context, (inBackground: boolean): void => {
      if (inBackground) {
        FlutterPluginHelper.appEnterBackground()
      } else {
        FlutterPluginHelper.appEnterForeground()
      }
    })
  }

  /** 图片 **/
  static setupImage(): void {

  }

  /** 方法调用 **/
  static setupMethodChannel(): void {

  }

  /** FFI调用 **/
  static setupInvokeChannel(): void {

  }

  /** 微信 **/
  static setupFluwxPlugin(): void {

  }
}

class FlutterLogDelegate implements SJLogDelegate {
  /**
   * Flutter 日志
   */
  log(logInfo: SJLogInfo): void {
    if (logInfo.level === 0) {
      hilog.debug(0x0000, TAG, 'SJLogUtils() %{public}s', logInfo.toString())
    } else if (logInfo.level === 1) {
      hilog.info(0x0000, TAG, 'SJLogUtils() %{public}s', logInfo.toString())
    } else if (logInfo.level === 2) {
      hilog.error(0x0000, TAG, 'SJLogUtils() %{public}s', logInfo.toString())
    } else {
      hilog.error(0x0000, TAG, 'SJLogUtils() level=%{public}s', logInfo.level.toString())
    }
  }

  /**
   * Flutter 埋点
   */
  ut(event: string, extra: Map<Object, Object> | null, config: Map<Object, Object> | null): void {
    hilog.info(0x0000, TAG, 'ut() %{public}s', event + ', ' + extra + ', ' + config)
  }
}

class FlutterCrashDelegate implements SJCrashDelegate {
  /**
   * Flutter 异常
   */
  crash(exception: string, stack: string): void {
    hilog.info(0x0000, TAG, 'crash() %{public}s', exception)
    hilog.info(0x0000, TAG, 'crash() %{public}s', stack)
  }
}

class FlutterNetworkDelegate implements SJNetworkDelegate {
  /**
   * 请求网络
   *
   * @param requestDO        请求参数
   * @param responseCallback 响应回调
   */
  request(requestDO: SJNetworkRequest, responseCallback: SJNetworkResponseCallback): void {
    hilog.info(0x0000, TAG, 'request() %{public}s', requestDO.toString())
    let data: Map<Object, Object> = new Map()
    data.set('a1', '123')
    data.set('b2', '456')
    let responseDO: SJNetworkResponse = SJNetworkResponse.data(data)
    responseCallback(responseDO)
  }

  /**
   * 请求网络
   *
   * @param requestId 请求ID
   */
  cancelRequestId(requestId: string): void {
    hilog.info(0x0000, TAG, 'cancelRequestId() %{public}s', requestId)
  }

  /**
   * 网络是否可用
   */
  isAvailable(): boolean {
    return true
  }

  /**
   * 网络状态
   *
   * @return 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
   */
  networkState(): number {
    return 1
  }
}

class FlutterNotificationDelegate implements SJNotificationDelegate {
  /**
   * 收到 Flutter 事件
   *
   * @param name 事件名词
   * @param info 事件内容
   */
  receiveEventFromFlutter(name: string, info: Map<Object, Object> | null): void {
    hilog.info(0x0000, TAG, 'receiveEventFromFlutter() %{public}s', name)
  }
}

class FlutterPlatformInfoDelegate implements SJPlatformInfoDelegate {
  getPlatformInfo(): Map<Object, Object> {
    const info = this.getDeviceInfo()
    info.set('isDebug', PlatformInfo.isDebug())
    info.set('sessionId', DeviceInfo.sessionId())
    info.set('deviceId', DeviceInfo.deviceId())
    info.set('appId', PlatformInfo.appId())
    info.set('appName', PlatformInfo.appName())
    info.set('appVersionName', PlatformInfo.appVersionName())
    info.set('appVersionCode', PlatformInfo.appVersionCode())
    info.set('flutterVersion', PlatformInfo.flutterVersion())
    info.set('channel', PlatformInfo.channel())
    info.set('serverEnv', PlatformInfo.serverEnv())
    info.set('appBuildUser', PlatformInfo.appBuildUser())
    info.set('appBuildBranch', PlatformInfo.appBuildBranch())
    info.set('appBuildTime', PlatformInfo.appBuildTime())
    return info
  }

  getDeviceInfo(): Map<Object, Object> {
    const info: Map<Object, Object> = new Map<Object, Object>()
    info.set('deviceBrand', DeviceInfo.deviceBrand())
    info.set('deviceModel', DeviceInfo.deviceModel())
    info.set('systemName', DeviceInfo.systemName())
    info.set('systemVersion', DeviceInfo.systemVersion())
    info.set('idfv', DeviceInfo.idfv() ?? '')
    return info
  }

  getUserInfo(): Map<Object, Object> {
    return UserInfo.shared().toMap()
  }

  updateUserInfo(info: Map<Object, Object> | null): void {
    if (!(info instanceof Map)) {
      return
    }
    const wrapper: Map<Object, Object> = new Map<Object, Object>()
    wrapper.set('userInfo', info)
    UserInfo.shared().update(wrapper)
  }
}
