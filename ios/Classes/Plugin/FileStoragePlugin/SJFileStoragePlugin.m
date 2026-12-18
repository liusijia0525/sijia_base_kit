#import "SJFileStoragePlugin.h"
#import "SJFileStorageManager.h"

@implementation SJFileStoragePlugin

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJFileStoragePlugin *plugin = [[SJFileStoragePlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"com.sijia.flutter/FileStorageMethodChannel"];
    return self;
}

- (void)handleMethodCall:(FlutterMethodCall *)call result:(FlutterResult)result {
    NSDictionary *arguments = [call.arguments isKindOfClass:[NSDictionary class]] ? call.arguments : @{};
    if ([@"getStorageDir" isEqualToString:call.method]) {
        result([[SJFileStorageManager shared] getModuleDir:WORK_DIR_NAME]);
        return;
    }
    if ([@"getTempDir" isEqualToString:call.method]) {
        result([[SJFileStorageManager shared] getModuleDir:TEMP_DIR_NAME]);
        return;
    }
    if ([@"createDirAtPath" isEqualToString:call.method]) {
        NSString *path = [SJArgumentParser getStringFromArgs:arguments key:@"path" value:@""];
        if (path.length == 0) {
            result(@(NO));
            return;
        }
        BOOL isDir = NO;
        BOOL exists = [[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDir];
        if (exists && isDir) {
            result(@(YES));
            return;
        }
        NSError *error = nil;
        BOOL created = [[NSFileManager defaultManager] createDirectoryAtPath:path
                                                 withIntermediateDirectories:YES
                                                                  attributes:nil
                                                                       error:&error];
        result(@(created));
        return;
    }
    result(FlutterMethodNotImplemented);
}

@end
