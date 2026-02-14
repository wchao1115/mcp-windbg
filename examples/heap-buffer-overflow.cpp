// heap-buffer-overflow.cpp
// Intentionally triggers a buffer overrun that reliably faults by writing into
// a PAGE_NOACCESS guard page.

#include <windows.h>
#include <cstring>

int main()
{
    SYSTEM_INFO systemInfo{};
    GetSystemInfo(&systemInfo);
    const size_t pageSize = static_cast<size_t>(systemInfo.dwPageSize);

    // Reserve+commit two pages. Make the second page NOACCESS.
    unsigned char* region = static_cast<unsigned char*>(
        VirtualAlloc(nullptr, pageSize * 2, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE));
    if (!region)
    {
        return 1;
    }

    DWORD oldProtect = 0;
    VirtualProtect(region + pageSize, pageSize, PAGE_NOACCESS, &oldProtect);

    // Place an 8-byte buffer at the end of the first page.
    // Writing 16 bytes will cross into the NOACCESS page and crash.
    unsigned char* buf = region + pageSize - 8;
    std::memset(buf, 'A', 16);

    // Unreachable, but kept for completeness.
    VirtualFree(region, 0, MEM_RELEASE);
    return 0;
}
