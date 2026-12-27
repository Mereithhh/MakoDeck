#include "razer_usb.h"
#include <string.h>
#include <unistd.h>
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/usb/IOUSBLib.h>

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

bool razer_usb_device_present(uint16_t vid, uint16_t pid) {
    io_service_t svc = find_usb_service(vid, pid);
    if (!svc) return false;
    IOObjectRelease(svc);
    return true;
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
    io_service_t svc = find_usb_service(vid, pid);
    if (!svc) return -1;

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
    if (kr != KERN_SUCCESS || !plug) return (int32_t)kr;

    IOUSBDeviceInterface **dev = NULL;
    HRESULT hr = (*plug)->QueryInterface(
        plug,
        CFUUIDGetUUIDBytes(kIOUSBDeviceInterfaceID),
        (LPVOID *)&dev
    );
    (*plug)->Release(plug);
    if (hr != S_OK || !dev) return -2;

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
        (*dev)->Release(dev);
        return (int32_t)ret;
    }

    if (!read_response) {
        (*dev)->Release(dev);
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
            (*dev)->Release(dev);
            return (int32_t)ret;
        }
        // Status 0x01 == BUSY -> retry
        if (rx90[0] != 0x01) {
            break;
        }
    }

    (*dev)->Release(dev);
    return 0;
}
