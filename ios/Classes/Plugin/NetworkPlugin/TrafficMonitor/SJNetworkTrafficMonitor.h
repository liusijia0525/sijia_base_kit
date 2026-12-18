//
//  SJNetworkTrafficMonitor.h
//  sijia_base_kit
//
//  Created by Sijia on 2026/9/4.
//

#import <Foundation/Foundation.h>
#import "SJNetworkTrafficReport.h"


NS_ASSUME_NONNULL_BEGIN

/**
 MetricKit 网络流量报告回调。

 @param report 提取后的网络流量数据
 @param rawPayload MetricKit 原始 JSON 数据
 */
typedef void (^SJNetworkTrafficReportHandler)(
    SJNetworkTrafficReport *report,
    NSData *rawPayload
);

/**
 使用 MetricKit 接收 App 周期性网络流量报告。

 MetricKit 通常每天最多投递一次报告，不适合秒级实时监控。
 */
@interface SJNetworkTrafficMonitor : NSObject

+ (instancetype)shared;

/// 收到 MetricKit 网络报告时触发。
@property (nonatomic, copy, nullable) SJNetworkTrafficReportHandler trafficReportHandler;

- (void)startMonitoring;
- (void)stopMonitoring;

@end

NS_ASSUME_NONNULL_END
