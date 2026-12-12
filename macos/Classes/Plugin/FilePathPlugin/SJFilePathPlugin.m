//
//  SJFilePathPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2023/3/20.
//

#import "SJFilePathPlugin.h"

@interface SJFilePathPlugin()

@property (nonatomic, weak) NSObject<FlutterPluginRegistrar> *registrar;

@end

@implementation SJFilePathPlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJFilePathPlugin *plugin = [[SJFilePathPlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

#pragma mark - 实例

- (void)dealloc {

}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"com.sijia.flutter/FilePathMethodChannel"];
    if (self) {
        _registrar = registrar;
    }
    return self;
}

#pragma mark - Flutter call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"getTemporaryDirectory" isEqualToString:call.method]) {
        NSString *directory = [SJFilePathPlugin getFileDirectory:NSCachesDirectory];
        result(directory);
    } else if ([@"getDocumentDirectory" isEqualToString:call.method]) {
        NSString *directory = [SJFilePathPlugin getFileDirectory:NSDocumentDirectory];
        result(directory);
    } else if ([@"getApplicationSupportDirectory" isEqualToString:call.method]) {
        NSURL *directory = [[NSFileManager defaultManager] URLForDirectory:NSApplicationSupportDirectory
                                                                  inDomain:NSUserDomainMask
                                                         appropriateForURL:nil
                                                                    create:YES
                                                                     error:NULL];
        result(directory.path);
    } else if ([@"getExternalStorageDirectory" isEqualToString:call.method]) {
        result(nil);
    } else if ([@"getExternalStorageDirectories" isEqualToString:call.method]) {
        result(nil);
    } else if ([@"getExternalCacheDirectories" isEqualToString:call.method]) {
        result(nil);
    } else if ([@"lookupPathForAsset" isEqualToString:call.method]) {
        [self lookupPathForAsset:call result:result];
    } else {
        result(FlutterMethodNotImplemented);
    }
}

- (void)lookupPathForAsset:(FlutterMethodCall*)call result:(FlutterResult)result {
    NSDictionary *arguments = [call.arguments isKindOfClass:[NSDictionary class]] ? call.arguments : @{};
    NSString *flutterAssetPath = [SJArgumentParser getStringFromArgs:arguments key:@"flutterAssetPath" value:@""];
    if (flutterAssetPath.length == 0) {
        result(@"");
        return;
    }

    NSString *package = [SJArgumentParser getStringFromArgs:arguments key:@"package" value:@""];
    NSString *key = nil;
    if (package.length > 0) {
        key = [self.registrar lookupKeyForAsset:flutterAssetPath fromPackage:package];
    } else {
        key = [self.registrar lookupKeyForAsset:flutterAssetPath];
    }
    if (key.length == 0) {
        result(@"");
        return;
    }

    NSString *path = [[NSBundle mainBundle] pathForResource:key ofType:nil];
    if (path.length == 0) {
        path = [[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:key];
    }
    BOOL isDirectory = NO;
    if ([[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDirectory] && !isDirectory) {
        result(path);
        return;
    }
    result(@"");
}

+ (NSString * _Nullable)getFileDirectory:(NSSearchPathDirectory)directory {
    NSArray<NSString *> *directories = NSSearchPathForDirectoriesInDomains(directory, NSUserDomainMask, YES);
    if (directories && directories.count > 0) {
        return [directories firstObject];
    }
    return nil;
}

@end
