# MakoDeck — Open Razer Hub for macOS

**Lightweight · Zero Login · Native SwiftUI · Unified Chroma Sync · Pluggable Open-Source Razer Control Center for macOS.**  
轻量、免登录、零 Electron 内存开销、全设备 Chroma RGB 统一同步、开源可扩展的原生 macOS 雷蛇硬件控制中心。

![MakoDeck Preview](Assets/preview.jpg)

---

## Why MakoDeck? / 为什么做它？

- **Zero Account / Ultra-Lightweight**：不强制登录 Razer ID，无臃肿后台进程，纯原生 Swift `@Observable` + `IOKit` + `CoreAudio`；支持**开机静默驻留菜单栏（零弹窗、关窗自动收起 Dock 图标）与息屏/休眠零发包休眠**，实测 **0.0% 空载 CPU、2.1 MB `.app` / 1.5 MB DMG**。
- **Zero-Permission USB Control**：通过 `IOUSBDeviceInterface` Control EP0（含 `Class/CommandID` 响应校验）与 `IOHIDManager` 直连硬件，鼠标/键盘/鼠标垫/音箱/麦克风均无需 root 或输入监控权限。
- **Persistent Full-Desk & Spatial Chroma Sync**：一个面板同步音箱、键盘、鼠标与发光鼠标垫的亮度、灯效与空间桌面流光，完整持久化用户灯效配置（`makodeck.lightingProfile.v1`），在**重启登录、睡眠唤醒、USB 热插拔与 2.4G 无线鼠标唤醒**时自动重同步，并提供在线固件检测中心。
- **Pluggable Multi-Device Architecture**：统一 `VID 0x1532` 热插拔总线与 `RazerDeviceDriver` 插件注册表，欢迎社区按模板轻松扩展更多雷蛇设备。

---

## Supported Devices / 已内置完整驱动（5 款主力设备）

### 1. Razer Mako X (`0x1532:0x05AD` · Desktop 2.0 Speaker)
- **Firmware Auto-Sleep Fix**：直接写硬件寄存器 `0x07/0x08` 与 `0x07/0x03`，持久关闭 15 分钟自动休眠；另配可选 `-88 dBFS` 静默音频保活引擎。
- **Chroma RGB 10-Zone Studio**：亮度、硬件内置灯效、10 区底座逐灯自定义（`0x0F/0x03`）、6 套渐变主题 + 5 种实时流光动画（内置 12 Mbps 全速 USB EP0 帧差去重、`~5.5fps` 节流与热插拔避让护栏，零争用 macOS `usbaudiod` 音频流）。
- **10-Band Hardware DSP EQ**：31Hz–16kHz（±12 dB）硬件均衡器、5 档预设 + 8 套电竞/声学曲线。
- **Audio Source & PD Telemetry**：USB-C / Bluetooth 5.3 / AUX 切换、45W PD 满血供电（30W RMS）遥测、macOS CoreAudio 输出直切与音量控制。

### 2. Razer Huntsman V3 Pro Tenkeyless 8KHz (`0x1532:0x02D0` · Analog Optical Keyboard)
- **Deep Onboard Key, Dial & Button Remapping (`0x02/0x92`, `0x02/0x12`, `0x02/0x8F`)**：1:1 可视化 TKL 87 键 + 右上角数字滚轮（上旋/下旋/按压）与双专用按钮深度改键（Normal / Fn 双层），支持**直接按键盘录制快捷键**、多媒体/音量/亮度、鼠标动作与禁用；一键切回板载硬件模式（`0x00/0x04`）修复 Synapse `Driver Mode` 导致滚轮变鼠标滚动的问题。
- **Per-Key & Global Analog Optical Tuning (`0x02/0x19`, `0x02/0x1A`)**：单键或全盘（`keyId=255`）实时调节 `0.1–4.0mm` 触发行程与 Rapid Trigger 灵敏度。
- **True 8000 Hz HyperPolling (`0x00/0x40`)**：125 / 250 / 500 / 1000 / 2000 / 4000 / **8000 Hz** 硬件轮询率直写。
- **Onboard Analog Profile Slots (`0x05/0x04`)**：一键切换 Custom Slot 1 / Factory Default / FPS Rapid Trigger / Analog WASD / Racing / High Sensitivity。
- **Game Mode (`0x03/0x00`) & Backlight Chroma RGB (`0x0F/0x02`, `0x0F/0x04`)**：屏蔽 Win 键 + 亮度与全套内置灯效（含左右波浪、按键响应、星光闪烁）。

### 3. Razer Basilisk V3 Pro 35K (`0x1532:0x00CC` Wired / `0x00CD` 2.4GHz · Wireless Mouse)
- **Focus Pro 35K DPI Studio (`0x04/0x05`, `0x04/0x06`)**：实时调节 100–35,000 DPI，支持 5 档板载 DPI 切换与修改、125/500/1000Hz 轮询率。
- **HyperScroll Tilt Wheel (`0x02/0x14`, `0x02/0x16`, `0x02/0x17`)**：段落滚动 vs 无极疾速滚轮一键切换、Smart-Reel 智能自动切换、滚轮加速度。
- **Battery & Power (`0x07/0x80`, `0x07/0x84`, `0x07/0x03`)**：实时电量百分比、充电状态、无线闲置休眠时长。
- **3-Region Chroma RGB**：滚轮 (`0x01`) / Logo (`0x04`) / 底盘环光 (`0x0A`) 独立亮度 + 全套内置灯效。

### 4. Razer Seiren V3 Mini (`0x1532:0x056A` · USB Condenser Microphone)
- **Hardware Tap-to-Mute Bidirectional Sync (`0x08/0x88`, `0x08/0x08`)**：与麦克风顶部静音键和红/绿指示灯双向实时同步。
- **Studio Sample Rate (`44.1 / 48 / 96 kHz`) & Gain + Live 24-Segment VU Meter**：原生 CoreAudio 切换 96kHz 录音室采样率、增益滑块与按需实时电平表。

### 5. Razer Firefly V2 Pro (`0x1532:0x0C08` · Illuminated Gaming Mouse Mat)
- **Full-Surface Hardware Chroma RGB (`0x0F/0x84`, `0x0F/0x04`, `0x0F/0x02`)**：Region `0x05` 亮度读写、6 套硬件内置灯效（关闭 / 静态纯色 / 呼吸 / 光谱循环 / 双向波浪 / 星光闪烁）与全桌面统一同步。
- **17-LED Per-Zone Custom Studio & Real-Time Flow Engine (`0x0F/0x03`)**：支持 17 颗边缘灯珠逐灯自定义、6 套多色渐变预设及 5 种 15fps 实时流光动画。

---

## Build & Install / 编译与安装

Requires **macOS 14+** and Swift 5.9+.

```bash
make test     # Run protocol & driver registry unit tests
make app      # Build release dist/MakoDeck.app
make install  # Build & install to /Applications/MakoDeck.app
make dmg      # Package DMG installer
```

---

## License

MIT License — see [LICENSE](LICENSE).
