import {
  Log,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import util from '@ohos.util'
import { SJNetworkBridge, SJNetworkDelegate } from './bridge/SJNetworkBridge'
import { SJNetworkRequest } from './bridge/SJNetworkRequest'
import { SJNetworkResponse } from './bridge/SJNetworkResponse'
import { SJNetworkUtils } from './SJNetworkUtils'
import { SJMethodParser, SJStringUtils } from '../../utils/SJUniqueKey'

const TAG: string = 'HarmonyNetwork'

/** SJNetworkPlugin **/
export class SJNetworkPlugin implements MethodCallHandler {
  private channel: MethodChannel | null = null
  private readonly pluginId: string = util.generateRandomUUID()
  private pendingRequests: SJPendingNetworkRequest[] = []

  constructor() {
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.detach()
    this.channel = new MethodChannel(binding.getBinaryMessenger(), 'com.sijia.flutter/NetworkMethodChannel')
    this.channel.setMethodCallHandler(this)
    SJNetworkUtils.addPlugin(this)
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    this.detach()
  }

  private detach(): void {
    SJNetworkUtils.removePlugin(this)
    if (this.channel != null) {
      this.channel.setMethodCallHandler(null)
      this.channel = null
    }
    const pending = this.pendingRequests.slice()
    this.pendingRequests = []
    for (const request of pending) {
      request.active = false
      try {
        request.result.success(SJNetworkResponse.error('SJNetworkPlugin detached').toMap())
      } catch (_) {
        // The engine may already have closed its messenger.
      }
      try {
        request.delegate.cancelRequestId(request.requestId)
      } catch (_) {
        Log.e(TAG, 'Cancelling a detached request failed')
      }
    }
  }

  /** Flutter方法调用 **/
  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'request') {
      const delegate = SJNetworkBridge.delegate
      if (delegate === null) {
        result.success(SJNetworkResponse.error('SJNetworkBridge.delegate is null').toMap())
        return
      }

      const requestId = SJMethodParser.getString(call, 'requestId')
      const method = SJMethodParser.getString(call, 'method')
      const url = SJMethodParser.getString(call, 'url')
      const body = SJMethodParser.getMap(call, 'body')
      const headers = SJMethodParser.getMap(call, 'headers')
      const config = SJMethodParser.getMap(call, 'config')
      if (SJStringUtils.isEmpty(requestId)) {
        result.success(SJNetworkResponse.error('requestId is null').toMap())
        return
      }
      if (SJStringUtils.isEmpty(method)) {
        result.success(SJNetworkResponse.error('method is null').toMap())
        return
      }
      if (SJStringUtils.isEmpty(url)) {
        result.success(SJNetworkResponse.error('url is null').toMap())
        return
      }

      const requestDO: SJNetworkRequest = new SJNetworkRequest()
      requestDO.requestId = this.pluginId + '_' + requestId!
      requestDO.method = method!
      requestDO.url = url!
      requestDO.body = body
      requestDO.headers = headers
      requestDO.config = config
      const pending = new SJPendingNetworkRequest(requestDO.requestId, delegate, result)
      this.pendingRequests.push(pending)
      try {
        delegate.request(requestDO, (response) => {
          this.finishRequest(pending, response)
        })
      } catch (_) {
        this.finishRequest(pending, SJNetworkResponse.error('Network delegate request failed'))
      }
    } else if (call.method === 'cancelRequestId') {
      if (SJNetworkBridge.delegate === null) {
        result.success(true)
        return
      }

      const requestId = SJMethodParser.getString(call, 'requestId') ?? ''
      if (SJStringUtils.isNotEmpty(requestId)) {
        SJNetworkBridge.delegate.cancelRequestId(this.pluginId + '_' + requestId)
      }
      result.success(true)
    } else if (call.method === 'isAvailable') {
      if (SJNetworkBridge.delegate === null) {
        result.success(true)
        return
      }

      const isAvailable = SJNetworkBridge.delegate.isAvailable()
      result.success(isAvailable)
    } else if (call.method === 'networkState') {
      if (SJNetworkBridge.delegate === null) {
        result.success(1)
        return
      }

      const networkState = SJNetworkBridge.delegate.networkState()
      result.success(networkState)
    } else {
      Log.e(TAG, 'notImplemented(), method=' + call.method)
      result.notImplemented()
    }
  }

  private finishRequest(request: SJPendingNetworkRequest, response: SJNetworkResponse): void {
    if (!request.active) {
      return
    }
    request.active = false
    const index = this.pendingRequests.indexOf(request)
    if (index >= 0) {
      this.pendingRequests.splice(index, 1)
    }
    resultResponse(request.result, response)
  }

  /**
   * 网络发生变化
   *
   * @param isAvailable  当前网络是否可用
   * @param networkState 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
   */
  onNetworkChanged(isAvailable: boolean, networkState: number): void {
    const args: Map<Object, Object> = new Map()
    args.set('isAvailable', isAvailable)
    args.set('networkState', networkState)
    this.channel?.invokeMethod('onNetworkChanged', args)
  }
}

class SJPendingNetworkRequest {
  active: boolean = true
  requestId: string
  delegate: SJNetworkDelegate
  result: MethodResult

  constructor(requestId: string, delegate: SJNetworkDelegate, result: MethodResult) {
    this.requestId = requestId
    this.delegate = delegate
    this.result = result
  }
}

function resultResponse(result: MethodResult, response: SJNetworkResponse): void {
  if (response === null || response === undefined) {
    result.success(SJNetworkResponse.error('Network response is null').toMap())
    return
  }
  result.success(response.toMap())
}
