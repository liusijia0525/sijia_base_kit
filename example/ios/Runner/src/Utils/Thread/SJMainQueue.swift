//
//  SJMainQueue.swift
//  App4iOS
//
//  Created by Sijia on 2024/3/17.
//

import Foundation

// 常见写法
// 1. Task { @MainActor in ... }：会调度到主 actor（异步）
// 2. await MainActor.run { ... }：会切到主 actor（可等待）
// 3. MainActor.assumeIsolated { ... }：不切换，只是假设“已经在主 actor”

// 主线程执行
@objc(SJExampleMainThread) public class SJMainThread: NSObject {

    // MARK: - Swift Concurrency (推荐新代码使用)
    
    /// 在主 actor 上执行并等待完成（异步上下文中使用）
    public static func runOnMain(execute block: @escaping @MainActor @Sendable () -> Void) async {
        await MainActor.run {
            block()
        }
    }
    
    /// 将任务调度到主 actor（不等待）
    public static func asyncOnMain(execute block: @escaping @MainActor @Sendable () -> Void) {
        Task { @MainActor in
            block()
        }
    }
    
    // MARK: - ObjC / 旧调用兼容
    
    /// 同步主线程执行
    @objc public static func syncMainQueue(execute block: @escaping () -> Void ) {
        if Thread.isMainThread {
            block()
        } else {
            let workItem = DispatchWorkItem(block: block)
            DispatchQueue.main.sync(execute: workItem)
        }
    }
    
    /// 主线程执行
    @objc public static func asyncMainQueue(execute block: @escaping () -> Void ) {
        if Thread.isMainThread {
            block()
        } else {
            let workItem = DispatchWorkItem(block: block)
            DispatchQueue.main.async(execute: workItem)
        }
    }
    
    // MARK: 方法耗时
    
    @objc public static func printTimeConsuming(name: String, execute block: @escaping () -> Void ) {
        let start = DispatchTime.now().uptimeNanoseconds
        block()
        let end = DispatchTime.now().uptimeNanoseconds
        let elapsedMs = Int((end - start) / 1_000_000)
        print("TimeConsuming:: \(name)=\(elapsedMs)")
        if elapsedMs > 3000 {
            LogE(String(elapsedMs), tag: "TimeConsuming", tag1: name)
        }
    }
}
