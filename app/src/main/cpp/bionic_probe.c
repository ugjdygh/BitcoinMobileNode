#include <jni.h>
#include <stdio.h>
#include <sys/utsname.h>

JNIEXPORT jstring JNICALL
Java_org_bitcoinmobilenode_MainActivity_nativeRuntimeInfo(JNIEnv *env, jobject thiz) {
    (void) thiz;
    struct utsname info;
    if (uname(&info) != 0) {
        return (*env)->NewStringUTF(env, "Android Bionic ARM64 native library loaded.");
    }

#if defined(__aarch64__)
    const char *abi = "arm64-v8a";
#elif defined(__arm__)
    const char *abi = "armeabi-v7a";
#elif defined(__x86_64__)
    const char *abi = "x86_64";
#else
    const char *abi = "unknown ABI";
#endif

    char result[256];
    (void) snprintf(result, sizeof(result),
                    "Native library loaded successfully. ABI: %s. System: %s %s.",
                    abi, info.sysname, info.release);
    return (*env)->NewStringUTF(env, result);
}
