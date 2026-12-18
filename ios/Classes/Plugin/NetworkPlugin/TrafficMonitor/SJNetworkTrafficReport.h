//
//  SJNetworkTrafficReport.h
//  sijia_base_kit
//
//  Created by Sijia on 2026/9/4.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 App 在一个 MetricKit 报告周期内的网络流量。
 */
@interface SJNetworkTrafficReport : NSObject

/// 报告统计周期的开始时间。
@property (nonatomic, strong) NSDate *startTime;

/// 报告统计周期的结束时间。
@property (nonatomic, strong) NSDate *endTime;

/// 报告期结束时的 App 版本。
@property (nonatomic, copy) NSString *appVersion;

/// Wi-Fi 下载流量，单位为字节。
@property (nonatomic, assign) int64_t wifiDownloadBytes;

/// Wi-Fi 上传流量，单位为字节。
@property (nonatomic, assign) int64_t wifiUploadBytes;

/// 蜂窝网络下载流量，单位为字节。
@property (nonatomic, assign) int64_t cellularDownloadBytes;

/// 蜂窝网络上传流量，单位为字节。
@property (nonatomic, assign) int64_t cellularUploadBytes;

/// Wi-Fi 与蜂窝网络的总下载流量。
@property (nonatomic, assign) int64_t totalDownloadBytes;

/// Wi-Fi 与蜂窝网络的总上传流量。
@property (nonatomic, assign) int64_t totalUploadBytes;

/// 上传与下载流量总和。
@property (nonatomic, assign) int64_t totalBytes;

- (NSDictionary *)toMap;

@end

NS_ASSUME_NONNULL_END
