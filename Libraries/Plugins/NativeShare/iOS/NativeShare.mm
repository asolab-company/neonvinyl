#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

extern "C" UIViewController* UnityGetGLViewController();
extern "C" void UnitySendMessage(const char*, const char*, const char*);

@interface UNativeShareEmailItemProvider : NSObject <UIActivityItemSource>
@property (nonatomic, copy) NSString *subject;
@property (nonatomic, copy) NSString *body;
@end

@implementation UNativeShareEmailItemProvider
- (id)activityViewControllerPlaceholderItem:(UIActivityViewController *)controller { return self.body; }
- (id)activityViewController:(UIActivityViewController *)controller itemForActivityType:(UIActivityType)type { return self.body; }
- (NSString *)activityViewController:(UIActivityViewController *)controller subjectForActivityType:(UIActivityType)type { return self.subject; }
@end

extern "C" void _NativeShare_Share(const char* files[], int filesCount, const char* subject, const char* text, const char* link)
{
    NSMutableArray *items = [NSMutableArray new];
    NSString *subjectString = subject ? [NSString stringWithUTF8String:subject] : @"";
    NSString *body = text ? [NSString stringWithUTF8String:text] : @"";
    if (body.length > 0)
    {
        if (subjectString.length > 0)
        {
            UNativeShareEmailItemProvider *provider = [UNativeShareEmailItemProvider new];
            provider.subject = subjectString;
            provider.body = body;
            [items addObject:provider];
        }
        else [items addObject:body];
    }
    if (link && strlen(link) > 0)
    {
        NSURL *url = [NSURL URLWithString:[NSString stringWithUTF8String:link]];
        if (url) [items addObject:url];
    }
    for (int i = 0; i < filesCount; i++)
    {
        if (!files[i]) continue;
        NSString *path = [NSString stringWithUTF8String:files[i]];
        UIImage *image = [UIImage imageWithContentsOfFile:path];
        [items addObject:image ? (id)image : (id)[NSURL fileURLWithPath:path]];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *presenter = UnityGetGLViewController();
        while (presenter.presentedViewController && !presenter.presentedViewController.isBeingDismissed)
            presenter = presenter.presentedViewController;
        if (items.count == 0 || !presenter.view.window)
        {
            UnitySendMessage("NSShareResultCallbackiOS", "OnShareCompleted", "2");
            return;
        }
        UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:items applicationActivities:nil];
        if (subjectString.length > 0) [activity setValue:subjectString forKey:@"subject"];
        activity.completionWithItemsHandler = ^(UIActivityType type, BOOL completed, NSArray *returned, NSError *error) {
            NSString *result = [NSString stringWithFormat:@"%d%@", completed && !error ? 1 : 2, type ?: @""];
            UnitySendMessage("NSShareResultCallbackiOS", "OnShareCompleted", result.UTF8String);
        };
        UIPopoverPresentationController *popover = activity.popoverPresentationController;
        if (popover)
        {
            popover.sourceView = presenter.view;
            popover.sourceRect = CGRectMake(CGRectGetMidX(presenter.view.bounds), CGRectGetMidY(presenter.view.bounds), 1, 1);
            popover.permittedArrowDirections = 0;
        }
        [presenter presentViewController:activity animated:YES completion:nil];
    });
}
