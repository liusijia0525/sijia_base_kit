//
//  SJNetworkTrafficReport.m
//  sijia_base_kit
//
//  Created by Sijia on 2026/9/4.
//

#import "SJNetworkTrafficReport.h"

@interface SJNetworkTrafficReport ()

@end

@implementation SJNetworkTrafficReport

- (int64_t)totalDownloadBytes {
    return self.wifiDownloadBytes + self.cellularDownloadBytes;
}

- (int64_t)totalUploadBytes {
    return self.wifiUploadBytes + self.cellularUploadBytes;
}

- (int64_t)totalBytes {
    return self.totalDownloadBytes + self.totalUploadBytes;
}

- (NSDictionary *)toMap {
    return @{
        @"startTime": self.startTime ? @((int64_t)(self.startTime.timeIntervalSince1970 * 1000.0)) : @0,
        @"endTime": self.endTime ? @((int64_t)(self.endTime.timeIntervalSince1970 * 1000.0)) : @0,
        @"wifiDownloadBytes": @(self.wifiDownloadBytes),
        @"wifiUploadBytes": @(self.wifiUploadBytes),
        @"cellularDownloadBytes": @(self.cellularDownloadBytes),
        @"cellularUploadBytes": @(self.cellularUploadBytes),
        @"totalDownloadBytes": @(self.totalDownloadBytes),
        @"totalUploadBytes": @(self.totalUploadBytes),
        @"totalBytes": @(self.totalBytes),
        @"appVersion": self.appVersion ?: @"unknown"
    };
}

@end
