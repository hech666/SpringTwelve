#import <Foundation/Foundation.h>

@interface PSSpecifier : NSObject
@property (nonatomic, copy) NSString *name;
- (id)propertyForKey:(NSString *)key;
- (void)setProperty:(id)property forKey:(NSString *)key;
@end
