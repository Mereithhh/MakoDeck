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
        XCTAssertEqual(RazerDriverRegistry.descriptor(forVendorID: 0x1532, productID: 0x0C08)?.category, .mousemat)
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

        // Real Basilisk DPIStages command size (0x26 = 38 bytes for all 5 stages) & parse
        XCTAssertEqual(BasiliskV3ProDriver.getDPIStages().dataSize, 38)
        XCTAssertEqual(RazerDriverRegistry.descriptor(forVendorID: 0x1532, productID: 0x00CD)?.category, .mouse)
        let rawStages: [UInt8] = [
            0x01, 0x03, 0x05,
            0x01, 0x01, 0x90, 0x01, 0x90, 0x00, 0x00,
            0x02, 0x03, 0x20, 0x03, 0x20, 0x00, 0x00,
            0x03, 0x06, 0x40, 0x06, 0x40, 0x00, 0x00,
            0x04, 0x0C, 0x80, 0x0C, 0x80, 0x00, 0x00,
            0x05, 0x19, 0x00, 0x19, 0x00, 0x00, 0x00
        ]
        let parsed = BasiliskV3ProDriver.parseDPIStages(rawStages)
        XCTAssertEqual(parsed.activeStage, 3)
        XCTAssertEqual(parsed.stages, [400, 800, 1600, 3200, 6400])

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

    func testFireflyV2ProProtocolAndCustomFrameEncoding() {
        // 1. Registry & metadata
        let desc = RazerDriverRegistry.descriptor(forVendorID: 0x1532, productID: 0x0C08)
        XCTAssertEqual(desc?.id, "razer-firefly-v2-pro")
        XCTAssertEqual(desc?.framing, .standardReport0_90)
        XCTAssertEqual(FireflyV2ProDriver.backlightRegion, 0x05)
        XCTAssertEqual(FireflyV2ProDriver.ledCount, 17)
        XCTAssertFalse(FireflyV2ProDriver.supportedEffects.contains(.reactive))

        // 2. Brightness uses region 0x05 (verified live on firmware v1.0.3.0)
        let getBr = FireflyV2ProDriver.getBrightnessCommand()
        XCTAssertEqual(getBr.commandClass, 0x0F)
        XCTAssertEqual(getBr.commandID, 0x84)
        XCTAssertEqual(getBr.args, [0x01, 0x05, 0x00])

        let setBr = FireflyV2ProDriver.setBrightnessCommand(0xAC)
        let brReport = RazerProtocol25.encodeReport(command: setBr)
        XCTAssertEqual(brReport.count, 90)
        XCTAssertEqual(brReport[1], 0x1F)
        XCTAssertEqual(brReport[6], 0x0F)
        XCTAssertEqual(brReport[7], 0x04)
        XCTAssertEqual(Array(brReport[8...10]), [0x01, 0x05, 0xAC])
        XCTAssertEqual(brReport[88], RazerProtocol25.calculateChecksum(brReport))

        // 3. Parse real hardware 0x0F/0x82 responses (spectrum, wave, dual breathing, custom frame)
        var snap = FireflyV2ProSnapshot()
        FireflyV2ProDriver.parseEffectResponse([0x00, 0x05, 0x03, 0x02, 0x28, 0x01, 0x00, 0xFF, 0x00, 0x00, 0xFF, 0x00], into: &snap)
        XCTAssertFalse(snap.isCustomFrameActive)
        XCTAssertEqual(snap.chromaEffect, .spectrum)
        XCTAssertEqual(snap.primaryColor, MakoRGB(r: 0x00, g: 0xFF, b: 0x00))

        FireflyV2ProDriver.parseEffectResponse([0x00, 0x05, 0x04, 0x02, 0x28, 0x00], into: &snap)
        XCTAssertEqual(snap.chromaEffect, .wave)
        XCTAssertEqual(snap.waveDirection, 2)

        FireflyV2ProDriver.parseEffectResponse([0x00, 0x05, 0x02, 0x00, 0x00, 0x02, 0x44, 0xD6, 0x2C, 0x00, 0xF0, 0xFF], into: &snap)
        XCTAssertEqual(snap.chromaEffect, .breathing)
        XCTAssertFalse(snap.breathingRandom)
        XCTAssertEqual(snap.primaryColor, .razerGreen)
        XCTAssertEqual(snap.secondaryColor, .cyberCyan)

        FireflyV2ProDriver.parseEffectResponse([0x00, 0x05, 0x08, 0x00, 0x00, 0x00], into: &snap)
        XCTAssertTrue(snap.isCustomFrameActive)

        // 4. 17-LED custom mode & frame encoding
        let customMode = RazerProtocol25.setChromaCustomMode()
        XCTAssertEqual(customMode.commandClass, 0x0F)
        XCTAssertEqual(customMode.commandID, 0x02)
        XCTAssertEqual(customMode.args, [0x00, 0x00, 0x08, 0x00, 0x00, 0x00])

        let frameCmd = FireflyV2ProDriver.customFrameCommand(colors: [.razerGreen, .cyberCyan])
        XCTAssertEqual(frameCmd.commandClass, 0x0F)
        XCTAssertEqual(frameCmd.commandID, 0x03)
        XCTAssertEqual(frameCmd.dataSize, 56) // 5 header bytes + 17 * 3 RGB bytes
        XCTAssertEqual(Array(frameCmd.args.prefix(5)), [0x00, 0x00, 0x00, 0x00, 16])
        XCTAssertEqual(Array(frameCmd.args[5...7]), [0x44, 0xD6, 0x2C])
        XCTAssertEqual(Array(frameCmd.args[53...55]), [0x00, 0xF0, 0xFF])
    }

    func testDeskSpatialLayoutMappingAndReordering() {
        var layout = DeskSpatialLayout()
        XCTAssertEqual(layout.preset, .rightHanded)
        XCTAssertEqual(layout.slotOrder, [.makoLeft, .huntsman, .fireflyAndMouse, .makoRight])

        // Verify left-to-right monotonic coordinates across Mako Left -> Huntsman -> Firefly -> Mako Right
        let leftCenter = layout.xCenter(for: .makoLeft)
        let kbCenter = layout.xCenter(for: .huntsman)
        let matCenter = layout.xCenter(for: .fireflyAndMouse)
        let rightCenter = layout.xCenter(for: .makoRight)
        XCTAssertLessThan(leftCenter, kbCenter)
        XCTAssertLessThan(kbCenter, matCenter)
        XCTAssertLessThan(matCenter, rightCenter)

        let makoCoords = layout.makoZoneCoordinates()
        XCTAssertEqual(makoCoords.count, 10)
        XCTAssertEqual(makoCoords.first!, 0.0, accuracy: 0.001)
        XCTAssertEqual(makoCoords.last!, 1.0, accuracy: 0.001)

        let fireflyCoords = layout.fireflyLEDCoordinates()
        XCTAssertEqual(fireflyCoords.count, 17)
        XCTAssertGreaterThan(fireflyCoords.first!, makoCoords[4])
        XCTAssertLessThan(fireflyCoords.last!, makoCoords[5] + 0.001)

        // Switching to left-handed swaps keyboard and mousemat
        layout.applyPreset(.leftHanded)
        XCTAssertLessThan(layout.xCenter(for: .fireflyAndMouse), layout.xCenter(for: .huntsman))

        // Manual move switches to custom preset if order doesn't match built-in presets
        layout.moveSlot(.makoLeft, offset: 1)
        XCTAssertEqual(layout.slotOrder[1], .makoLeft)
        XCTAssertEqual(layout.preset, .custom)

        // Gradient sampling respects direction reversal
        let cStart = DeskSpatialLayout.sampleGradient([.razerGreen, .cyberCyan], at: 0.0, reversed: false)
        let cEnd = DeskSpatialLayout.sampleGradient([.razerGreen, .cyberCyan], at: 1.0, reversed: false)
        let cRev = DeskSpatialLayout.sampleGradient([.razerGreen, .cyberCyan], at: 0.0, reversed: true)
        XCTAssertEqual(cStart, .razerGreen)
        XCTAssertEqual(cEnd, .cyberCyan)
        XCTAssertEqual(cRev, .cyberCyan)
    }

    func testFirmwareVersionComparisonAndManifestEvaluation() {
        // Numeric comparison avoids lexicographic pitfalls ("1.0.11.0" > "1.0.4.0")
        XCTAssertTrue(FirmwareUpdateService.isNewerVersion("1.4.0.0", than: "v1.0.3.0"))
        XCTAssertTrue(FirmwareUpdateService.isNewerVersion("v1.1.0.0", than: "v1.0.4.0"))
        XCTAssertFalse(FirmwareUpdateService.isNewerVersion("v1.0.4.0", than: "v1.0.11.0"))
        XCTAssertFalse(FirmwareUpdateService.isNewerVersion("v1.0.4.0", than: "v1.0.4.0"))
        XCTAssertFalse(FirmwareUpdateService.isNewerVersion("1.4.0.0", than: "—"))

        // Huntsman V3 Pro TKL 8KHz: Windows FWSDK + EXE available, macOS FWSDK not yet open
        let kbStatus = FirmwareUpdateService.evaluateStatus(
            target: DeviceFirmwareTarget(manifestPID: 720, deviceName: "Huntsman", currentVersion: "v1.0.3.0"),
            latestVersion: "1.4.0.0",
            guideURLString: "https://rzr.to/el1uwd",
            releaseDateMs: 1784505600000,
            sizeBytes: 17847704,
            requiredConnectedPIDs: [],
            hasMacSDK: false,
            hasWinSDK: true,
            connectedPIDs: [720]
        )
        XCTAssertEqual(kbStatus.state, .updateAvailable)
        XCTAssertEqual(kbStatus.track, .windowsSDKAndCFU)
        XCTAssertEqual(kbStatus.latestVersion, "v1.4.0.0")

        // Basilisk V3 Pro 35K on standard 0x00CD dongle: 2.50.4.0 requires accessory PID 207 (0x00CF)
        let mouseStatus = FirmwareUpdateService.evaluateStatus(
            target: DeviceFirmwareTarget(manifestPID: 204, activePID: 205, deviceName: "Basilisk", currentVersion: "v1.0.4.0"),
            latestVersion: "2.50.4.0",
            guideURLString: "https://rzr.to/k522ox",
            releaseDateMs: nil,
            sizeBytes: nil,
            requiredConnectedPIDs: [207],
            hasMacSDK: false,
            hasWinSDK: false,
            connectedPIDs: [205]
        )
        XCTAssertEqual(mouseStatus.state, .accessoryRequired(requiredPIDs: [207]))
        XCTAssertFalse(mouseStatus.state.hasActionableUpdate)

        // Mako X: no public firmware update published
        let makoStatus = FirmwareUpdateService.evaluateStatus(
            target: DeviceFirmwareTarget(manifestPID: 1453, deviceName: "Mako X", currentVersion: "v1.0.11.0"),
            latestVersion: nil,
            guideURLString: nil,
            releaseDateMs: nil,
            sizeBytes: nil,
            requiredConnectedPIDs: [],
            hasMacSDK: false,
            hasWinSDK: false,
            connectedPIDs: [1453]
        )
        XCTAssertEqual(makoStatus.state, .noPublicUpdate)
        XCTAssertEqual(makoStatus.track, .nonePublished)
    }

    func testHuntsmanProfileAwareChromaStorageAndSlotWritability() {
        // Slot 2 (Factory Default) rejects 0x0F/0x02 Chroma effect writes; Slots 1 and 3–6 are writable.
        XCTAssertFalse(HuntsmanProfileSlot.factoryDefault.supportsChromaWrite)
        XCTAssertTrue(HuntsmanProfileSlot.onboardCustom1.supportsChromaWrite)
        XCTAssertTrue(HuntsmanProfileSlot.fpsRapidTrigger.supportsChromaWrite)
        XCTAssertTrue(HuntsmanProfileSlot.analogWASD.supportsChromaWrite)
        XCTAssertTrue(HuntsmanProfileSlot.racing.supportsChromaWrite)
        XCTAssertTrue(HuntsmanProfileSlot.highSensitivity.supportsChromaWrite)

        // Default storage remains 0x01 (VARSTORE) for Basilisk / Firefly compatibility.
        let defaultStatic = RazerProtocol25.setChromaStatic(region: 0x05, color: .razerGreen)
        XCTAssertEqual(defaultStatic.args[0], 0x01)
        XCTAssertEqual(defaultStatic.args[1], 0x05)

        // Huntsman live query uses storage 0x00, while profile writes target active writable slot (e.g. Slot 3).
        let liveGet = RazerProtocol25.getChromaEffect(region: HuntsmanV3ProDriver.backlightRegion, storage: 0x00)
        XCTAssertEqual(liveGet.args, [0x00, 0x05])

        let slot3Static = HuntsmanV3ProDriver.buildChromaEffectCommand(
            .static,
            primary: .cyberCyan,
            storage: HuntsmanProfileSlot.fpsRapidTrigger.rawValue
        )
        XCTAssertEqual(slot3Static.commandClass, 0x0F)
        XCTAssertEqual(slot3Static.commandID, 0x02)
        XCTAssertEqual(slot3Static.args, [0x03, 0x05, 0x01, 0x00, 0x00, 0x01, 0x00, 0xF0, 0xFF])

        let slot3Bright = RazerProtocol25.setChromaBrightness(region: HuntsmanV3ProDriver.backlightRegion, brightness: 0xCC, storage: 0x03)
        XCTAssertEqual(slot3Bright.args, [0x03, 0x05, 0xCC])
    }

    func testPersistedLightingStateRoundTripAndFrameDeduplication() {
        var state = PersistedLightingState()
        state.autoSyncOnLaunchAndWake = true
        state.authority = .fullDeskTheme
        state.activeThemeID = "cyberpunk"
        state.syncIncludeMako = true
        state.syncIncludeHuntsman = true
        state.syncIncludeBasilisk = false
        state.syncIncludeFirefly = true
        state.syncMasterBrightness = 230
        state.lastNonZeroMasterBrightness = 230
        state.syncEffectRaw = "wave"
        state.syncPrimaryColor = .magenta
        state.syncSecondaryColor = .cyberCyan
        state.makoChroma.mode = .customFrame
        state.makoChroma.zones = (0..<10).map { MakoRGB(r: UInt8($0 * 20), g: 128, b: 255) }
        state.makoSoftwareEffect = .neonWave
        state.fireflyIsCustomFrameActive = true
        state.fireflySoftwareEffect = .neonWave
        state.fireflyLEDZones = [.magenta, .cyberCyan] // Should auto-normalize to 17 LEDs on decode

        guard let json = state.encodeJSON(),
              let restored = PersistedLightingState.decodeJSON(json) else {
            XCTFail("PersistedLightingState failed JSON round-trip")
            return
        }

        XCTAssertEqual(restored.authority, .fullDeskTheme)
        XCTAssertEqual(restored.activeThemeID, "cyberpunk")
        XCTAssertFalse(restored.syncIncludeBasilisk)
        XCTAssertEqual(restored.syncMasterBrightness, 230)
        XCTAssertEqual(restored.syncEffectRaw, "wave")
        XCTAssertEqual(restored.syncPrimaryColor, .magenta)
        XCTAssertEqual(restored.makoChroma.zones.count, 10)
        XCTAssertEqual(restored.makoSoftwareEffect, .neonWave)
        XCTAssertEqual(restored.fireflyLEDZones.count, FireflyV2ProDriver.ledCount)
        XCTAssertEqual(restored.fireflyLEDZones.first, .magenta)
        XCTAssertEqual(restored.fireflyLEDZones.last, .cyberCyan)

        // Frame deduplication prevents flooding Full-Speed USB EP0 with visually identical frames
        let f1 = Array(repeating: MakoRGB(r: 100, g: 150, b: 200), count: 10)
        let f2 = Array(repeating: MakoRGB(r: 101, g: 149, b: 202), count: 10)
        let f3 = Array(repeating: MakoRGB(r: 105, g: 150, b: 200), count: 10)
        XCTAssertTrue(PersistedLightingState.framesVisuallyEqual(f1, f2, tolerance: 2))
        XCTAssertFalse(PersistedLightingState.framesVisuallyEqual(f1, f3, tolerance: 2))

        // Firefly live Custom Mode query targets volatile storage 0x00 on backlight region 0x05
        let liveFx = FireflyV2ProDriver.getLiveEffectCommand()
        XCTAssertEqual(liveFx.commandClass, 0x0F)
        XCTAssertEqual(liveFx.commandID, 0x82)
        XCTAssertEqual(liveFx.args, [0x00, 0x05])
    }
}
