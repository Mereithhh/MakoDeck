#ifndef RAZER_USB_H
#define RAZER_USB_H

#include <stdint.h>
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Checks whether a USB device with the given VID/PID is currently attached on macOS IOKit USB bus.
bool razer_usb_device_present(uint16_t vid, uint16_t pid);

/// Performs a Razer Protocol 2.5 90-byte HID Feature Report SET_REPORT + GET_REPORT transaction
/// directly over USB Control Endpoint 0 (no root or Input Monitoring permission required).
/// Returns 0 on success, or non-zero IOReturn/error code.
int32_t razer_usb_transfer90(
    uint16_t vid,
    uint16_t pid,
    uint16_t interface_index,
    const uint8_t tx90[90],
    uint8_t rx90[90],
    uint32_t delay_usec,
    bool read_response
);

#ifdef __cplusplus
}
#endif

#endif
