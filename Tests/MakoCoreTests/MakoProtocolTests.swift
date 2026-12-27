import XCTest
@testable import MakoCore

final class MakoProtocolTests: XCTestCase {
    func testEncodeAutoSleepDisableReport() {
        let cmd = MakoProtocol.setAutoSleepMode(enabled: false)
        let report = MakoProtocol.encodeReport(command: cmd, transactionCounter: 1)

        XCTAssertEqual(report.count, 64)
        XCTAssertEqual(report[0], 0x07)
        XCTAssertEqual(report[1], 0x00)
        XCTAssertEqual(report[2], 0x61)
        XCTAssertEqual(report[6], 0x02)
        XCTAssertEqual(report[7], 0x07)
        XCTAssertEqual(report[8], 0x08)
        XCTAssertEqual(report[9], 0x00)
        XCTAssertEqual(report[10], 0x00)

        let expectedCRC: UInt8 = 0x02 ^ 0x07 ^ 0x08 ^ 0x00 ^ 0x00
        XCTAssertEqual(report[62], expectedCRC)
        XCTAssertEqual(report[63], 0x00)
    }

    func testDecodeRealHardwareResponses() {
        var fwRaw = [UInt8](repeating: 0, count: 64)
        fwRaw[0] = 0x07; fwRaw[1] = 0x02; fwRaw[2] = 0x61; fwRaw[6] = 0x04; fwRaw[7] = 0x00; fwRaw[8] = 0x87
        fwRaw[9] = 0x01; fwRaw[10] = 0x00; fwRaw[11] = 0x0B; fwRaw[12] = 0x00
        let fwResp = MakoProtocol.decodeReport(fwRaw)
        XCTAssertTrue(fwResp.isSuccess)
        XCTAssertEqual(MakoProtocol.parseFirmwareVersion(fwResp.data), "v1.0.11.0")

        XCTAssertEqual(MakoProtocol.parseTimeToSleep([0x03, 0x84]), 900)

        let pwr = MakoProtocol.parsePowerStatus([0x02, 0x01])
        XCTAssertEqual(pwr.pcStatus, .usb5V3A)
        XCTAssertEqual(pwr.pdStatus, .pd45W)
        XCTAssertTrue(pwr.pdStatus.isFullPower)
        XCTAssertEqual(pwr.pdStatus.maxRMSWatts, 30)
    }

    func testEQSignMagnitudeEncodingRoundTrip() {
        for db in -12...12 {
            let encoded = MakoProtocol.encodeEQGain(db)
            let decoded = MakoProtocol.decodeEQGain(encoded)
            XCTAssertEqual(decoded, db)
        }
        XCTAssertEqual(MakoProtocol.encodeEQGain(-5), 0x85)
        XCTAssertEqual(MakoProtocol.encodeEQGain(5), 0x05)
        XCTAssertEqual(MakoProtocol.encodeEQGain(0), 0x00)
    }

    func testChromaCustomFrameEncoding() {
        let zones = Array(repeating: MakoRGB.razerGreen, count: 10)
        let cmd = MakoProtocol.setChromaCustomFrame(zones: zones)
        XCTAssertEqual(cmd.dataSize, 35)
        XCTAssertEqual(cmd.commandClass, 0x0F)
        XCTAssertEqual(cmd.commandID, 0x03)
        XCTAssertEqual(cmd.args.prefix(5), [0, 0, 0, 0, 9])
        XCTAssertEqual(cmd.args[5], 0x44)
        XCTAssertEqual(cmd.args[6], 0xD6)
        XCTAssertEqual(cmd.args[7], 0x2C)
    }

    func testSeirenV3MiniMuteCommandAndDriverRegistry() {
        let muteCmd = SeirenV3MiniDriver.setMicMuteState(muted: true)
        XCTAssertEqual(muteCmd.commandClass, 0x08)
        XCTAssertEqual(muteCmd.commandID, 0x08)
        XCTAssertEqual(muteCmd.args, [0x00, 0x01])
        XCTAssertTrue(SeirenV3MiniDriver.parseMicMute([0x00, 0x01]))

        XCTAssertEqual(RazerDriverRegistry.descriptor(forVendorID: 0x1532, productID: 0x05AD)?.category, .speaker)
        XCTAssertEqual(RazerDriverRegistry.descriptor(forVendorID: 0x1532, productID: 0x056A)?.category, .microphone)
        XCTAssertEqual(RazerDriverRegistry.descriptor(forVendorID: 0x1532, productID: 0x00CC)?.category, .mouse)
        XCTAssertEqual(RazerDriverRegistry.descriptor(forVendorID: 0x1532, productID: 0x02D0)?.category, .keyboard)
    }

    func testProtocol25BasiliskAndHuntsmanEncoding() {
        // 90-byte Protocol 2.5 framing + XOR checksum
        let cmd = BasiliskV3ProDriver.setDPI(x: 1600, y: 1600)
        let report = RazerProtocol25.encodeReport(command: cmd)
        XCTAssertEqual(report.count, 90)
        XCTAssertEqual(report[1], 0x1F)
        XCTAssertEqual(report[5], 7)
        XCTAssertEqual(report[6], 0x04)
        XCTAssertEqual(report[7], 0x05)
        XCTAssertEqual(report[9], 0x06)  // 1600 >> 8
        XCTAssertEqual(report[10], 0x40) // 1600 & 0xFF
        XCTAssertEqual(report[88], RazerProtocol25.calculateChecksum(report))

        // Real Basilisk DPIStages parse
        let rawStages: [UInt8] = [0x01, 0x03, 0x03, 0x01, 0x01, 0x90, 0x01, 0x90, 0x00, 0x00, 0x02, 0x03, 0x20, 0x03, 0x20, 0x00, 0x00, 0x03, 0x06, 0x40, 0x06, 0x40, 0x00, 0x00]
        let parsed = BasiliskV3ProDriver.parseDPIStages(rawStages)
        XCTAssertEqual(parsed.activeStage, 3)
        XCTAssertEqual(parsed.stages, [400, 800, 1600])

        // Real Huntsman 8KHz polling rate parse & encode
        XCTAssertEqual(HuntsmanV3ProDriver.parseHighSpeedPollingRate([0x00, 0x01]), 8000)
        XCTAssertEqual(HuntsmanV3ProDriver.parseHighSpeedPollingRate([0x00, 0x08]), 1000)
        XCTAssertEqual(HuntsmanV3ProDriver.parseHighSpeedPollingRate([0x00, 0x10]), 500)
        let set8K = HuntsmanV3ProDriver.setHighSpeedPollingRate(hz: 8000)
        XCTAssertEqual(set8K.commandClass, 0x00)
        XCTAssertEqual(set8K.commandID, 0x40)
        XCTAssertEqual(set8K.args, [0x01, 0x01])
    }

    func testHuntsmanKeymapAndAnalogOpticalProtocol() {
        // 1. DeviceMode Normal vs Driver
        let normalCmd = HuntsmanV3ProDriver.setDeviceMode(.normal)
        XCTAssertEqual(normalCmd.commandClass, 0x00)
        XCTAssertEqual(normalCmd.commandID, 0x04)
        XCTAssertEqual(normalCmd.args, [0x00, 0x00])

        // 2. Parse live hardware 0x02/0x92 response for Dial Up (keyId 204 = VolumeUp 0x00E9)
        let rawDialUp: [UInt8] = [0x02, 0xCC, 0x00, 0x7F, 0x79, 0x0A, 0x02, 0x00, 0xE9]
        let parsedDial = HuntsmanV3ProDriver.parseSingleAnalogKeyAssignment(rawDialUp)
        XCTAssertEqual(parsedDial?.profileId, 2)
        XCTAssertEqual(parsedDial?.keyId, 204)
        XCTAssertEqual(parsedDial?.layer, .normal)
        XCTAssertEqual(parsedDial?.thresholdL, 0x7F)
        XCTAssertEqual(parsedDial?.thresholdH, 0x79)
        XCTAssertEqual(parsedDial?.action, .mediaKey(usage: HuntsmanMediaUsage.volumeUp.rawValue))

        // 3. Encode 0x02/0x12 shortcut assignment (Cmd+Shift+4 screenshot on Top-Right Button 214)
        let shortcutAction = HuntsmanKeyAction.keyCode(modifiers: [.leftGUI, .leftShift], hidKey: 0x21)
        let assign = HuntsmanKeyAssignment(profileId: 1, keyId: 214, layer: .normal, thresholdL: 0x4C, thresholdH: 0x46, action: shortcutAction)
        let setCmd = HuntsmanV3ProDriver.setSingleAnalogKeyAssignment(assign)
        XCTAssertEqual(setCmd.commandClass, 0x02)
        XCTAssertEqual(setCmd.commandID, 0x12)
        XCTAssertEqual(setCmd.args, [1, 214, 0, 0x4C, 0x46, 0x02, 0x02, 0x0A, 0x21])
        XCTAssertEqual(shortcutAction.displayName, "⇧⌘4")

        // 4. Parse live 0x02/0x8F key assignment list chunk
        let rawList: [UInt8] = [
            0x02, 0x00,
            0x01, 0x02, 0x02, 0x00, 0x35, 0x00, 0x00, 0x00,
            0x02, 0x02, 0x02, 0x00, 0x1E, 0x00, 0x00, 0x00
        ]
        let listMap = HuntsmanV3ProDriver.parseKeyAssignmentList(rawList)
        XCTAssertEqual(listMap[1], .keyCode(modifiers: [], hidKey: 0x35))
        XCTAssertEqual(listMap[2], .keyCode(modifiers: [], hidKey: 0x1E))

        // 5. Analog Optical Actuation Point & Rapid Trigger scaling (verified against 2.0mm=0x7FF8, 1.2mm=0x4CC8)
        XCTAssertEqual(HuntsmanAnalogKeyTuning.mmToFirmware(2.0), 0x7FF8)
        XCTAssertEqual(HuntsmanAnalogKeyTuning.mmToFirmware(1.2), 0x4CC8)
        XCTAssertEqual(HuntsmanAnalogKeyTuning.firmwareToMm(0x7FF8), 2.0)
        XCTAssertEqual(HuntsmanAnalogKeyTuning.firmwareToMm(0x4CC8), 1.2)

        let actCmd = HuntsmanV3ProDriver.setAnalogActuationPoint(profileId: 2, keyId: 18, actuationMm: 1.2)
        XCTAssertEqual(actCmd.commandClass, 0x02)
        XCTAssertEqual(actCmd.commandID, 0x19)
        XCTAssertEqual(actCmd.args, [0x00, 0x02, 18, 0x46, 0x62, 0x4C, 0xC8])

        let rtCmd = HuntsmanV3ProDriver.setAnalogRapidTrigger(profileId: 2, keyId: 18, enabled: true, upMm: 0.3, downMm: 0.3)
        XCTAssertEqual(rtCmd.commandClass, 0x02)
        XCTAssertEqual(rtCmd.commandID, 0x1A)
        XCTAssertEqual(rtCmd.args, [0x00, 0x02, 18, 1, 0x13, 0x32, 0x13, 0x32])
    }
}
