import { Log } from '@ohos/flutter_ohos'

/**
 * App 前后台事件的分发入口，状态由宿主通过 appEnterBackground / appEnterForeground 传入。
 * 仅维护弱代理及最近一次外部状态，不监听或查询 App、Ability 生命周期。
 * 所有引擎共享这份状态；插件绑定时同步已知状态，状态变化由宿主事件驱动。
 */
export class SJPlatformInfoUtils {
  // 长期只保存弱引用，避免工具类延长插件及其引擎的生命周期。
  private static delegates: WeakRef<SJPlatformInfoPluginDelegate>[] = []
  // null 表示尚未收到宿主状态；true 为后台，false 为前台。
  // 即使没有已注册的代理，也保留宿主最后一次传入的状态。
  private static inBackground: boolean | null = null

  /**
   * 注册插件代理，按对象身份去重，并清理已回收的弱引用。
   * 首次注册时立即同步最近一次宿主状态；重复注册直接返回，不重复同步。
   * 尚未收到宿主事件时保持未知，等待宿主传入真实状态。
   */
  static addPluginDelegate(delegate: SJPlatformInfoPluginDelegate): void {
    const delegates = SJPlatformInfoUtils.activeDelegates()
    if (delegates.indexOf(delegate) >= 0) {
      return
    }
    SJPlatformInfoUtils.delegates.push(new WeakRef(delegate))
    const background = SJPlatformInfoUtils.inBackground
    if (background !== null) {
      SJPlatformInfoUtils.notifyDelegate(delegate, background)
    }
  }

  /**
   * 引擎解绑时移除对应代理，同时清理已回收的弱引用。
   * 仅改变注册表，已进入当前分发快照的代理仍可能收到本次回调。
   * App 状态跨引擎绑定保留，无代理期间的外部更新供后续注册同步。
   */
  static removePluginDelegate(delegate: SJPlatformInfoPluginDelegate): void {
    SJPlatformInfoUtils.delegates = SJPlatformInfoUtils.delegates.filter((reference) => {
      const value = reference.deref()
      return value !== undefined && value !== delegate
    })
  }

  /**
   * 宿主在整个 App 进入后台时调用，以 App 生命周期作为判断依据。
   * 状态会先缓存，再同步通知当前有效代理；连续相同状态只通知一次。
   */
  static appEnterBackground(): void {
    SJPlatformInfoUtils.updateBackground(true)
  }

  /**
   * 宿主在整个 App 返回前台时调用，也可用于同步宿主确认的初始前台状态。
   * 新注册的引擎会独立同步缓存，不受全局状态去重影响。
   */
  static appEnterForeground(): void {
    SJPlatformInfoUtils.updateBackground(false)
  }

  /** 合并连续相同状态；即使没有代理，也先记录状态供后续注册使用。 */
  private static updateBackground(background: boolean): void {
    if (SJPlatformInfoUtils.inBackground === background) {
      return
    }
    SJPlatformInfoUtils.inBackground = background
    // 快照独立于注册表，回调内增删代理不会修改当前遍历的列表。
    const delegates = SJPlatformInfoUtils.activeDelegates()
    for (const delegate of delegates) {
      SJPlatformInfoUtils.notifyDelegate(delegate, background)
    }
  }

  /** 同步通知一个代理，隔离其同步抛出的异常，使后续代理继续收到通知。 */
  private static notifyDelegate(delegate: SJPlatformInfoPluginDelegate, background: boolean): void {
    try {
      if (background) {
        delegate.appEnterBackground()
      } else {
        delegate.appEnterForeground()
      }
    } catch (error) {
      // 一个已失效的 messenger 不能阻止其他活动引擎收到状态。
      Log.e('SJPlatformInfoUtils', 'Dispatching App state failed', error)
    }
  }

  /**
   * 清理失效的弱引用，并返回当前存活代理的强引用快照。
   * 快照在本次操作期间临时保持代理存活，静态注册表仍只保存弱引用。
   */
  private static activeDelegates(): SJPlatformInfoPluginDelegate[] {
    const active: SJPlatformInfoPluginDelegate[] = []
    SJPlatformInfoUtils.delegates = SJPlatformInfoUtils.delegates.filter((reference) => {
      const delegate = reference.deref()
      if (delegate === undefined) {
        return false
      }
      active.push(delegate)
      return true
    })
    return active
  }
}

/** 每个引擎的 SJPlatformInfoPlugin 实现此接口，将 App 状态转发到自身的 Dart 引擎。 */
export interface SJPlatformInfoPluginDelegate {
  appEnterBackground(): void

  appEnterForeground(): void
}