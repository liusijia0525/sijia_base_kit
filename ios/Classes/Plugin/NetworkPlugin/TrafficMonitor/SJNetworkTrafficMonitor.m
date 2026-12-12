//
//  SJNetworkTrafficMonitor.m
//  sijia_base_kit
//
//  Created by Sijia on 2026/9/4.
//

#import "SJNetworkTrafficMonitor.h"
#import <MetricKit/MetricKit.h>
#import <stdint.h>
#import <math.h>


@interface SJNetworkTrafficMonitor () <MXMetricManagerSubscriber>

/// 防止重复注册
@property (nonatomic, assign) BOOL monitoring;

@end

@implementation SJNetworkTrafficMonitor

+ (instancetype)shared {
    static SJNetworkTrafficMonitor *monitor = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        monitor = [[SJNetworkTrafficMonitor alloc] init];
    });
    return monitor;
}

- (void)startMonitoring {
    @synchronized (self) {
        if (self.monitoring) {
            return;
        }

        self.monitoring = YES;

        // 注册 MetricKit 报告接收者。
        [[MXMetricManager sharedManager] addSubscriber:self];
    }
}

- (void)stopMonitoring {
    @synchronized (self) {
        if (!self.monitoring) {
            return;
        }
        self.monitoring = NO;
        
        // 移除 MetricKit 报告接收者。
        [[MXMetricManager sharedManager] removeSubscriber:self];
    }
}

#pragma mark - MXMetricManagerSubscriber

/**
 接收系统生成的日级 MetricKit 报告。

 系统可能一次投递多个 payload，包括之前没有成功投递的历史报告。
 */
- (void)didReceiveMetricPayloads: (NSArray<MXMetricPayload *> *)payloads {
    for (MXMetricPayload *payload in payloads) {
        MXNetworkTransferMetric *networkMetrics = payload.networkTransferMetrics;

        // 当前 payload 可能不包含网络流量指标。
        if (networkMetrics == nil) {
            continue;
        }

        // 流量报告
        SJNetworkTrafficReport *report = [[SJNetworkTrafficReport alloc] init];
        report.startTime = payload.timeStampBegin;
        report.endTime = payload.timeStampEnd;
        report.appVersion = payload.latestApplicationVersion ?: @"unknown";
        report.wifiDownloadBytes = [self bytesFromMeasurement: networkMetrics.cumulativeWifiDownload];
        report.wifiUploadBytes = [self bytesFromMeasurement: networkMetrics.cumulativeWifiUpload];
        report.cellularDownloadBytes = [self bytesFromMeasurement: networkMetrics.cumulativeCellularDownload];
        report.cellularUploadBytes = [self bytesFromMeasurement: networkMetrics.cumulativeCellularUpload];

        // 保留 Apple 提供的完整 JSON 数据。
        NSData *rawPayload = [payload JSONRepresentation];

        // 回调
        SJNetworkTrafficReportHandler handler = self.trafficReportHandler;
        if (handler != nil) {
            handler(report, rawPayload);
        }
    }
}

#pragma mark - Private

/**
 将 MetricKit 的存储单位统一转换成字节。
 */
- (int64_t)bytesFromMeasurement: (NSMeasurement<NSUnitInformationStorage *> *)measurement {

    NSMeasurement *convertedMeasurement =
        [measurement measurementByConvertingToUnit:
            [NSUnitInformationStorage bytes]];

    double value = convertedMeasurement.doubleValue;

    // 避免无效值或负数。
    if (!isfinite(value) || value <= 0) {
        return 0;
    }

    // 避免转换成 int64_t 时溢出。
    if (value >= (double)INT64_MAX) {
        return INT64_MAX;
    }

    return (int64_t)llround(value);
}

@end
