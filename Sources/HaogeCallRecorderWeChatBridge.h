#pragma once
#import <Foundation/Foundation.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN
typedef void (^HaogeCallRecorderWeChatBridgeHandler)(BOOL active, uint64_t session);
typedef void (^HaogeCallRecorderWeChatBridgeLog)(NSString *message);

// Construct and retain on the recorder's serial queue. All handlers run there.
// Only validated event hints are delivered; this class never spawns a recorder.
@interface HaogeCallRecorderWeChatBridge : NSObject
- (instancetype)initWithQueue:(dispatch_queue_t)queue
                      handler:(HaogeCallRecorderWeChatBridgeHandler)handler
                          log:(HaogeCallRecorderWeChatBridgeLog)log;
- (void)setEnabled:(BOOL)enabled;
@end
NS_ASSUME_NONNULL_END
