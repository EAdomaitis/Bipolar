// Keeps a Godot that is filming away from the person using the computer: it never becomes the active app, and its windows stay behind the others.
// quiet.sh builds this and starts a private copy of Godot with it. The installed Godot is never changed.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
static void swap(Class c, SEL s, id block) { Method m = class_getInstanceMethod(c, s); if (m) class_replaceMethod(c, s, imp_implementationWithBlock(block), method_getTypeEncoding(m)); }
__attribute__((constructor)) static void quiet(void) {
	Class app = NSApplication.class, win = NSWindow.class;
	Method p = class_getInstanceMethod(app, @selector(setActivationPolicy:));
	BOOL (*set)(id, SEL, NSInteger) = (BOOL (*)(id, SEL, NSInteger))method_getImplementation(p);
	swap(app, @selector(setActivationPolicy:), ^BOOL(id a, NSInteger x) { return set(a, @selector(setActivationPolicy:), NSApplicationActivationPolicyAccessory); });
	swap(app, @selector(activateIgnoringOtherApps:), ^(id a, BOOL b) {});
	swap(app, NSSelectorFromString(@"activate"), ^(id a) {});
	swap(NSRunningApplication.class, @selector(activateWithOptions:), ^BOOL(id a, NSUInteger o) { return NO; });
	swap(win, @selector(makeKeyAndOrderFront:), ^(NSWindow *w, id s) { [w orderBack:nil]; });
	swap(win, @selector(orderFront:), ^(NSWindow *w, id s) { [w orderBack:nil]; });
	swap(win, @selector(orderFrontRegardless), ^(NSWindow *w) { [w orderBack:nil]; });
	swap(win, @selector(makeKeyWindow), ^(NSWindow *w) {});
}
