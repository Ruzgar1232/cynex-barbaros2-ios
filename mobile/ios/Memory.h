#pragma once
#include <stdint.h>
struct sysinfo {uint64_t totalram,freeram,mem_unit;};
extern "C" int PhoneMemory(struct sysinfo*);
#define sysinfo(x) PhoneMemory(x)
