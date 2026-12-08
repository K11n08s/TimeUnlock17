#import <Preferences/PSListController.h>

@interface TURootListController : PSListController
@end

@implementation TURootListController
- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}
@end
