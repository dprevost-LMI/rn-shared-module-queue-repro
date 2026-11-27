#import <React/RCTBridgeModule.h>
#import <React/RCTEventEmitter.h>
#import <React/RCTLog.h>

// A: legacy module, NO methodQueue (like react-native-contacts). Slow work.
@interface QPSlow : NSObject <RCTBridgeModule> @end
@implementation QPSlow
RCT_EXPORT_MODULE()
RCT_EXPORT_METHOD(slow:(double)ms resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  NSLog(@"QPTHREAD QPSlow.slow start on %s t=%.0f", dispatch_queue_get_label(DISPATCH_CURRENT_QUEUE_LABEL), [[NSDate date] timeIntervalSince1970] * 1000.0);
  usleep((useconds_t)(ms * 1000));
  resolve(@(1));
}
@end

// B: legacy module, NO methodQueue. Innocent victim (e.g. any other module).
@interface QPVictim : NSObject <RCTBridgeModule> @end
@implementation QPVictim
RCT_EXPORT_MODULE()
RCT_EXPORT_METHOD(ping:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  NSLog(@"QPTHREAD QPVictim.ping on %s t=%.0f", dispatch_queue_get_label(DISPATCH_CURRENT_QUEUE_LABEL), [[NSDate date] timeIntervalSince1970] * 1000.0);
  resolve(@(1));
}
@end

// C: explicit main queue (control, like notifee).
@interface QPMain : RCTEventEmitter <RCTBridgeModule> @end
@implementation QPMain
RCT_EXPORT_MODULE()
- (dispatch_queue_t)methodQueue { return dispatch_get_main_queue(); }
- (NSArray<NSString *> *)supportedEvents { return @[@"qpEvent"]; }
RCT_EXPORT_METHOD(ping:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  resolve(@(1));
}
RCT_EXPORT_METHOD(scheduleEvent:(double)ms) {
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(ms * NSEC_PER_MSEC)),
                 dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    double now = [[NSDate date] timeIntervalSince1970] * 1000.0;
    [self sendEventWithName:@"qpEvent" body:@{@"sentAt": @(now)}];
  });
}
RCT_EXPORT_METHOD(report:(NSString *)json) {
  NSLog(@"QPRESULT %@", [json stringByReplacingOccurrencesOfString:@"\n" withString:@" "]);
}
@end

// D: workaround: module owns a dedicated serial queue.
@interface QPOwnQueue : NSObject <RCTBridgeModule> @end
@implementation QPOwnQueue { dispatch_queue_t _q; }
RCT_EXPORT_MODULE()
- (dispatch_queue_t)methodQueue {
  if (!_q) _q = dispatch_queue_create("qp.ownqueue", DISPATCH_QUEUE_SERIAL);
  return _q;
}
RCT_EXPORT_METHOD(ping:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  resolve(@(1));
}
@end

// E: a SECOND slow module that owns its queue, to test the workaround on the slow side.
@interface QPSlowOwn : NSObject <RCTBridgeModule> @end
@implementation QPSlowOwn { dispatch_queue_t _q; }
RCT_EXPORT_MODULE()
- (dispatch_queue_t)methodQueue {
  if (!_q) _q = dispatch_queue_create("qp.slowown", DISPATCH_QUEUE_SERIAL);
  return _q;
}
RCT_EXPORT_METHOD(slow:(double)ms resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  usleep((useconds_t)(ms * 1000));
  resolve(@(1));
}
@end
