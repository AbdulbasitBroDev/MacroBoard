#include <windows.h>
#include <delayimp.h>

// Node and Electron export Node-API and libuv from the running executable.
static FARPROC WINAPI load_node_host(unsigned int event, PDelayLoadInfo info) {
    if (event == dliNotePreLoadLibrary && lstrcmpiA(info->szDll, "node.exe") == 0) {
        return (FARPROC) GetModuleHandleW(NULL);
    }
    return NULL;
}

PfnDliHook __pfnDliNotifyHook2 = load_node_host;
