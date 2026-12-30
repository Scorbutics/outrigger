#ifdef __linux__
#define _GNU_SOURCE
#include <dlfcn.h>
#endif
#include "CMotuInit.h"
#include <stddef.h>

// (From C: Swift would call it by its own convention, two arguments more, which WebAssembly does not let pass.)
extern void *swift_allocObject(const void *metadata, size_t size, size_t alignmentMask);
void *motu_empty_object_make(const void *metadata) { return swift_allocObject(metadata, 16, 15); }

#if defined(__linux__) || defined(__wasi__)
// Swift's runtime (stable ABI): the implementation of a method in a class's table.
extern void *swift_lookUpClassMethod(const void *metadata, const void *method, const void *description);
// Foundation.NSObject.__allocating_init(): its descriptor; and NSObject's own.
extern const char nsobject_init __asm__("$s10Foundation8NSObjectCACycfCTq");
extern const char nsobject __asm__("$s10Foundation8NSObjectCMn");

typedef __attribute__((swiftcall)) void *(*AllocatingInit)(__attribute__((swift_context)) const void *metadata);

void *motu_nsobject_make(const void *metadata) {
    return ((AllocatingInit)swift_lookUpClassMethod(metadata, &nsobject_init, &nsobject))(metadata);
}
#endif

#ifdef __wasi__
// The names of CoreFoundation's run loop modes, which its WebAssembly library leaves out and Foundation's Timer passes:
// the one loop there (AppleAdditions/WASI.swift) reads neither.
const void *const kCFRunLoopDefaultMode = 0;
const void *const kCFRunLoopCommonModes = 0;
#endif

#ifdef __linux__
// Foundation starts a redirected load again on the curl handle that asked for the first address, and dies when curl will
// not set the handle's buffer size once more: over HTTP/2 it is still in use, so any picture behind a redirect ends the
// app. The size is already the one asked for: that refusal, and no other, is taken for done. (Found before Foundation's
// own by the dynamic linker, which it calls this one through.)
typedef struct { int value; } CurlNumber;
CurlNumber CFURLSession_easy_setopt_long(void *handle, CurlNumber option, long value) {
    static CurlNumber (*foundation)(void *, CurlNumber, long);
    if (!foundation) foundation = (CurlNumber (*)(void *, CurlNumber, long))dlsym(RTLD_NEXT, "CFURLSession_easy_setopt_long");
    CurlNumber answer = foundation(handle, option, value);
    const int bufferSize = 98, badArgument = 43;
    if (option.value == bufferSize && answer.value == badArgument) answer.value = 0;
    return answer;
}
#endif
