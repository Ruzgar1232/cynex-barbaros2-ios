#pragma once
// Never forward game messages or account data into device logs.
static inline int PhoneLog(int,const char*,const char*,...){return 0;}
#define ANDROID_LOG_FATAL 7
#define ANDROID_LOG_ERROR 6
#define ANDROID_LOG_WARN 5
#define ANDROID_LOG_INFO 4
#define ANDROID_LOG_DEBUG 3
#define __android_log_print PhoneLog
#define __android_log_write PhoneLog
