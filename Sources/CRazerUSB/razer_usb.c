#include "razer_usb.h"
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/usb/IOUSBLib.h>

#define MAX_CACHED_USB_DEVICES 8

typedef struct {
    uint16_t vid;
    uint16_t pid;
    IOUSBDeviceInterface **dev;
} cached_usb_device_t;

static pthread_mutex_t g_usb_cache_lock = PTHREAD_MUTEX_INITIALIZER;
static cached_usb_device_t g_usb_cache[MAX_CACHED_USB_DEVICES];

static io_service_t find_usb_service(uint16_t vid, uint16_t pid) {
    CFMutableDictionaryRef dict = IOServiceMatching(kIOUSBDeviceClassName);
    if (!dict) return 0;

    int ivid = (int)vid;
    int ipid = (int)pid;
    CFNumberRef nVid = CFNumberCreate(kCFAllocatorDefault, kCFNumberIntType, &ivid);
    CFNumberRef nPid = CFNumberCreate(kCFAllocatorDefault, kCFNumberIntType, &ipid);
    CFDictionarySetValue(dict, CFSTR(kUSBVendorID), nVid);
    CFDictionarySetValue(dict, CFSTR(kUSBProductID), nPid);
    CFRelease(nVid);
    CFRelease(nPid);

    return IOServiceGetMatchingService(kIOMainPortDefault, dict);
}

static IOUSBDeviceInterface **create_device_interface(uint16_t vid, uint16_t pid, int32_t *out_err) {
    io_service_t svc = find_usb_service(vid, pid);
    if (!svc) {
        if (out_err) *out_err = -1;
        return NULL;
    }

    IOCFPlugInInterface **plug = NULL;
    SInt32 score = 0;
    kern_return_t kr = IOCreatePlugInInterfaceForService(
        svc,
        kIOUSBDeviceUserClientTypeID,
        kIOCFPlugInInterfaceID,
        &plug,
        &score
    );
    IOObjectRelease(svc);
    if (kr != KERN_SUCCESS || !plug) {
        if (out_err) *out_err = (int32_t)kr;
        return NULL;
    }

    IOUSBDeviceInterface **dev = NULL;
    HRESULT hr = (*plug)->QueryInterface(
        plug,
        CFUUIDGetUUIDBytes(kIOUSBDeviceInterfaceID),
        (LPVOID *)&dev
    );
    (*plug)->Release(plug);
    if (hr != S_OK || !dev) {
        if (out_err) *out_err = -2;
        return NULL;
    }
    if (out_err) *out_err = 0;
    return dev;
}

static IOUSBDeviceInterface **get_cached_device_locked(uint16_t vid, uint16_t pid, int32_t *out_err) {
    for (int i = 0; i < MAX_CACHED_USB_DEVICES; i++) {
        if (g_usb_cache[i].dev && g_usb_cache[i].vid == vid && g_usb_cache[i].pid == pid) {
            if (out_err) *out_err = 0;
            return g_usb_cache[i].dev;
        }
    }

    IOUSBDeviceInterface **dev = create_device_interface(vid, pid, out_err);
    if (!dev) return NULL;

    int slot = -1;
    for (int i = 0; i < MAX_CACHED_USB_DEVICES; i++) {
        if (!g_usb_cache[i].dev) {
            slot = i;
            break;
        }
    }
    if (slot < 0) {
        slot = 0;
        if (g_usb_cache[0].dev) {
            (*g_usb_cache[0].dev)->Release(g_usb_cache[0].dev);
        }
    }
    g_usb_cache[slot].vid = vid;
    g_usb_cache[slot].pid = pid;
    g_usb_cache[slot].dev = dev;
    return dev;
}

static void invalidate_cached_device_locked(uint16_t vid, uint16_t pid) {
    for (int i = 0; i < MAX_CACHED_USB_DEVICES; i++) {
        if (g_usb_cache[i].dev && g_usb_cache[i].vid == vid && g_usb_cache[i].pid == pid) {
            (*g_usb_cache[i].dev)->Release(g_usb_cache[i].dev);
            g_usb_cache[i].dev = NULL;
            g_usb_cache[i].vid = 0;
            g_usb_cache[i].pid = 0;
        }
    }
}

bool razer_usb_device_present(uint16_t vid, uint16_t pid) {
    io_service_t svc = find_usb_service(vid, pid);
    if (!svc) {
        pthread_mutex_lock(&g_usb_cache_lock);
        invalidate_cached_device_locked(vid, pid);
        pthread_mutex_unlock(&g_usb_cache_lock);
        return false;
    }
    IOObjectRelease(svc);
    return true;
}

static int32_t perform_transfer_once(
    IOUSBDeviceInterface **dev,
    uint16_t interface_index,
    const uint8_t tx90[90],
    uint8_t rx90[90],
    uint32_t delay_usec,
    bool read_response
) {
    uint8_t out_buf[90];
    memcpy(out_buf, tx90, 90);

    IOUSBDevRequest req;
    memset(&req, 0, sizeof(req));
    req.bmRequestType = USBmakebmRequestType(kUSBOut, kUSBClass, kUSBInterface);
    req.bRequest = 0x09; // HID SET_REPORT
    req.wValue = 0x0300; // Feature report, ID 0
    req.wIndex = interface_index;
    req.wLength = 90;
    req.pData = out_buf;

    IOReturn ret = (*dev)->DeviceRequest(dev, &req);
    if (ret != kIOReturnSuccess) {
        return (int32_t)ret;
    }

    if (!read_response) {
        return 0;
    }

    for (int attempt = 0; attempt < 4; attempt++) {
        usleep(attempt == 0 ? delay_usec : 25000);
        memset(rx90, 0, 90);
        memset(&req, 0, sizeof(req));
        req.bmRequestType = USBmakebmRequestType(kUSBIn, kUSBClass, kUSBInterface);
        req.bRequest = 0x01; // HID GET_REPORT
        req.wValue = 0x0300;
        req.wIndex = interface_index;
        req.wLength = 90;
        req.pData = rx90;

        ret = (*dev)->DeviceRequest(dev, &req);
        if (ret != kIOReturnSuccess) {
            return (int32_t)ret;
        }
        // Status 0x01 == BUSY -> retry
        if (rx90[0] != 0x01) {
            break;
        }
    }

    return 0;
}

int32_t razer_usb_transfer90(
    uint16_t vid,
    uint16_t pid,
    uint16_t interface_index,
    const uint8_t tx90[90],
    uint8_t rx90[90],
    uint32_t delay_usec,
    bool read_response
) {
    pthread_mutex_lock(&g_usb_cache_lock);

    int32_t err = 0;
    IOUSBDeviceInterface **dev = get_cached_device_locked(vid, pid, &err);
    if (!dev) {
        pthread_mutex_unlock(&g_usb_cache_lock);
        return err;
    }

    int32_t ret = perform_transfer_once(dev, interface_index, tx90, rx90, delay_usec, read_response);
    if (ret != 0) {
        // Stale handle after replug/sleep: invalidate and retry once with a fresh handle.
        invalidate_cached_device_locked(vid, pid);
        dev = get_cached_device_locked(vid, pid, &err);
        if (dev) {
            ret = perform_transfer_once(dev, interface_index, tx90, rx90, delay_usec, read_response);
            if (ret != 0) {
                invalidate_cached_device_locked(vid, pid);
            }
        } else {
            ret = err;
        }
    }

    pthread_mutex_unlock(&g_usb_cache_lock);
    return ret;
}
