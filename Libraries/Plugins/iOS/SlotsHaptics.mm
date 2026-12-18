#import <UIKit/UIKit.h>
#import <TargetConditionals.h>

extern "C" UIViewController *UnityGetGLViewController();

extern "C" int SlotsReduceMotionEnabled()
{
    return UIAccessibilityIsReduceMotionEnabled() ? 1 : 0;
}

extern "C" void SlotsPlayHaptic(int type)
{
#if !TARGET_OS_SIMULATOR
    UIView *view = UnityGetGLViewController().viewIfLoaded;
    if (!view.window || UIApplication.sharedApplication.applicationState != UIApplicationStateActive)
        return;

    static __unsafe_unretained UIView *boundView;
    static UISelectionFeedbackGenerator *selection;
    static UIImpactFeedbackGenerator *impact;
    static UINotificationFeedbackGenerator *notification;
    if (boundView != view)
    {
        boundView = view;
#if !__has_feature(objc_arc)
        [selection release];
        [impact release];
        [notification release];
#endif
        if (@available(iOS 17.5, *))
        {
            selection = [UISelectionFeedbackGenerator feedbackGeneratorForView:view];
            impact = [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleLight forView:view];
            notification = [UINotificationFeedbackGenerator feedbackGeneratorForView:view];
#if !__has_feature(objc_arc)
            [selection retain];
            [impact retain];
            [notification retain];
#endif
        }
        else
        {
            selection = [UISelectionFeedbackGenerator new];
            impact = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
            notification = [UINotificationFeedbackGenerator new];
        }
    }

    switch (type)
    {
        case 0: [selection selectionChanged]; break;
        case 1: [impact impactOccurred]; break;
        case 2: [notification notificationOccurred:UINotificationFeedbackTypeSuccess]; break;
        case 3: [notification notificationOccurred:UINotificationFeedbackTypeWarning]; break;
    }
#endif
}
