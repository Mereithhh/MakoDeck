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
}
