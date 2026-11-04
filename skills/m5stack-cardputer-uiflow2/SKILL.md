---
name: m5stack-cardputer-uiflow2
description: 为 M5Stack Cardputer / Cardputer-Adv 编写 UiFlow2（MicroPython）程序时的速查手册。当需要驱动其键盘、microSD、麦克风/扬声器（ES8311）、WiFi/HTTPS，或要把程序导入设备、做语音交互（录音/ASR/LLM/TTS）时使用。触发词：Cardputer、Cardputer ADV、UiFlow2、M5Stack MicroPython、M5.Mic、MatrixKeyboard。
agent_created: true
---

# Cardputer (ADV) UiFlow2 开发速查

## 1. 关键引脚（Cardputer-Adv 官方 pinmap，已核实）

| 外设 | 引脚 |
|---|---|
| microSD | CS=**12**, SCK=**40**, MOSI=**14**, MISO=**39** |
| 键盘 TCA8418 | SDA=**8**, SCL=**9**, INT=**11** |
| ES8311 音频 | SDA=8, SCL=9, SCLK=41, ASDOUT=46, LRCK=43, DSDIN=42 |
| BMI270 IMU | SDA=8, SCL=9 |
| 红外 | G44；电池 ADC=G10 |

Cardputer v1.1（非 ADV）键盘是 GPIO 矩阵扫描（row 8/9/11, col 13/15/3/4/5/6/7），音频是 NS4168+SPM1423。

## 2. UiFlow2 MicroPython API（源码 github.com/m5stack/uiflow-micropython）

```python
import M5
from M5 import *          # 提供 Speaker / Mic / BtnA / Lcd 等

# 键盘（Cardputer-ADV 走 TCA8418 I2C，有中断，无需 tick 轮询）
from hardware import MatrixKeyboard
kb = MatrixKeyboard()
while True:
    M5.update()
    if kb.is_pressed():
        k = kb.get_key()          # int keycode；chr(k) 得字符
        # kb.get_string() / kb.is_key_pressed(code) / kb.set_callback(cb)

# microSD（固件不会自动挂载，必须手动）
from hardware import SDCard
SDCard(slot=1, width=1, sck=40, miso=39, mosi=14, cs=12, freq=20000000)   # 挂到 /sd
# 回退：os.mount(machine.SDCard(slot=1,width=1,sck=Pin(40),miso=Pin(39),mosi=Pin(14),cs=Pin(12)), "/sd")

# 音频：Mic 与 Speaker 互斥，切换前必须 end() 另一个
Mic.setSampleRate(16000); Mic.begin()
buf = bytearray(16000*2//5)                 # 0.2s @16k/16bit
Mic.record(buf, 16000, False)               # 异步，填满后停
while Mic.isRecording(): M5.update(); time.sleep_ms(5)
Mic.end()
Speaker.begin(); Speaker.setVolume(180)
Speaker.playWavFile("/sd/a.wav")            # 只能播 wav，mp3 解不了
while Speaker.isPlaying(): M5.update(); time.sleep_ms(20)
Speaker.tone(2000, 60)                      # 提示音
```

屏幕 240x135：`M5.Lcd.setRotation(1)`、`fillScreen`、`setTextColor(fg,bg)`、`setTextSize`、`drawString(str,x,y)`。默认字体不一定含中文，中文乱码就走串口输出。

## 3. 硬件能力边界（很重要，别承诺做不到的事）

- ESP32-S3FN8：**512KB SRAM，无 PSRAM，8MB flash**。禁止大 buffer，音频必须"边录边写 SD / 边下边写 SD"，分块 4KB。
- **没有内置离线唤醒词**（ESP-SR WakeNet）。UiFlow2 固件下唤醒只能靠按键或能量检测 VAD；真唤醒词需放弃 UiFlow2 改 ESP-IDF/Arduino 自编译。
- 跑不动 ASR/LLM/TTS 大模型，这些必须走云端。
- 3.5mm 耳机插入时扬声器自动禁用。

## 4. 把程序导入设备（四种方式）

1. **UiFlow2 网页版 uiflow2.m5stack.com**：选设备 → USB 连接 → 右下 **Python** 标签粘贴代码 → Run Once / Run Always（写入设备 main.py）。
2. **Thonny**：解释器选 MicroPython (ESP32) → 文件另存为 → MicroPython device → 命名 `main.py`。调试最方便（有 REPL）。
3. **mpremote**：`mpremote connect COM3 cp main.py :main.py` + `mpremote reset`；看日志用 `mpremote repl`。
4. **无线 Access Code（免 USB）**：烧固件时 Boot Option 必须选 **"Show startup menu and network setup"**（选 Run main.py directly 就不联网、拿不到码）→ 设备启动界面选 DEVELOP → 屏幕显示 Access Code → 网页 Controller → Connect Device → 填码配对 → Python 标签粘贴。换浏览器/无痕/清缓存会让配对失效；关标签页不影响。

烧固件用 M5Burner（Cardputer-Adv + UiFlow2 固件）。`BOOT_OPT_NOTHING=0`（Run main.py directly）/ `BOOT_OPT_MENU_NET=1` / `BOOT_OPT_NETWORK=2`。
进入下载模式：电源 OFF → 按住 G0 → 插 USB → 松开。
**通过 UiFlow2 下发代码后设备会自动把 boot_option 切成 0，无需手动设置开机自启。**

### 4b. 无线下发报 "Failed to transfer code to device" → 用「极简引导 + SD 卡本体」

云端通道下发**大程序（>20~30KB）容易失败**。解决办法是把程序挪到 SD 卡，flash 里只留一个几十行的引导：

```python
# 写入设备 main.py 的引导程序（约 1~5KB）
import os, sys, gc
import M5
# 1) 挂载 SD（hardware.SDCard，回退 machine.SDCard + os.mount）
# 2) 校验 /sd/app.py 存在，否则屏幕显示 "app.py MISSING"
# 3) sys.path.append("/sd"); gc.collect(); import app; app.main()
```

- 程序本体放 SD 卡根目录 **`app.py`**（即把 main.py 改名）；config.json 同目录
- `import app` 时 `__name__ == "app"`，**模块里的 `if __name__ == "__main__"` 不会执行，必须显式调用 `app.main()`**
- 内存上没有额外代价：原本 flash 里的 main.py 也是在 WiFi 初始化前编译，条件相同
- 附赠好处：以后改代码只需拔卡换 `app.py`，再也不用连电脑
- 诊断阶梯：先用带注释版（~5KB），仍失败就用无注释版（~1.4KB）。若 1.4KB 也传不上去 → 问题在无线通道，不是代码体积

`.m5f2` 是 **Blockly 积木**工程（JSON，type 字段 Cardputer ADV 为 `"cardputer-adv"`，Python 由积木生成），装不下复杂程序；复杂项目直接传 `.py`。

## 5. MicroPython 兼容坑

- `int(b"200")` **报错**——`int()` 不接受 bytes，必须先 decode。
- 部分版本 `bytes.decode()` 不支持 errors 参数 → 封装 `try: b.decode("utf-8") except: b.decode()`。
- `binascii.crc32` 可能不存在 → 依次回退 `uzlib.crc32`、FNV 哈希。
- `socket.getaddrinfo(h,p)[0]` → `socket.socket(ai[0],ai[1],ai[2])`，`s.connect(ai[-1])`；TLS 用 `ussl.wrap_socket(s, server_hostname=host, cert_reqs=ssl.CERT_NONE)`（旧版可能不接受 cert_reqs，要 try 降级）。
- HTTPS 响应常见 chunked，必须自己解 chunked 头；大响应流式写文件，不要读入内存。
- 模块名：优先 `usocket/ussl/ujson/ustruct`，import 失败再退回 `socket/ssl/json/struct`。
- 键盘无反应时先按 Fn 唤醒（部分固件键盘默认睡眠）。

## 6. 语音助手可用架构（已验证可行）

待机按键唤醒 → Mic 16k/16bit 单声道边录边写 SD（RMS 能量做 VAD，静音 700ms 结束，最长 8s）
→ 硅基流动 SenseVoiceSmall（POST multipart，`FunAudioLLM/SenseVoiceSmall`）
→ DeepSeek `chat/completions`（历史记忆存 `/sd/memory.json`）
→ 硅基流动 CosyVoice2（`response_format="wav"`，可直接播；mp3 不行）
→ `Speaker.playWavFile`；对回答文本 crc32 做缓存文件名，命中即零流量秒回；`/sd/offline.json` 可放完全离线问答包。

遇到 API 不确定的时候，用 GitHub API 查源码而不是猜：
`curl -s "https://api.github.com/repos/m5stack/uiflow-micropython/contents/m5stack/libs/hardware"`

## 7. SD 卡不能当启动盘（高频误区，已核实源码）

往 SD 卡拷 `main.py` **不会**让设备运行它。证据：

- `modules/_boot.py`：只 `vfs.mount` 了 `/system` 和 `/flash`，然后 `os.chdir("/flash")`，**全文无任何 SD 逻辑**
- sys.path = `['', '/system', '/flash/libs']`，`/sd` 不在其中 → MicroPython 只从 `/flash/main.py` 启动
- 启动器 `startup/cardputeradv/apps/launcher.py` 只有固定三项 SETTING / DEVELOP / EZDATA，**不扫描 SD 卡**
- `apps/dev.py` 只显示 MAC / Access Code / Nickname，没有文件浏览
- M5Burner Boot Option 只有 3 个，**没有"从 SD 卡运行"**；`.bin` 装不了（能装 .bin 的是第三方 M5Launcher，但 MicroPython 类固件在 Launcher 上是已知弱项）

**唯一可行的"SD 卡参与启动"方式**：flash 里放一个引导 main.py，由它去 SD 载入 `/sd/app.py`（见 4b）。

### 开机强制进启动菜单的隐藏按键

`startup/_detect_boot_override()`：Cardputer-Adv 判定 `keyboard.is_key_pressed(0x60)`，即**键码 0x60（反引号 `` ` ``，一般键盘左上角第一个键）**；命中后把 NVS 的 `boot_option` 写为 1 并进菜单。
检测窗口仅开机后 **100ms**，需稳定按住 **30ms** → 必须"开机前按住、上电后再松"。其它板子用 BtnA / 触摸。

### 没有 USB 时的降级链

USB 串口连不上（充电线、缺 CP210x/CH34x 驱动、端口被 M5Burner 占用、Web Serial 需 Chromium）时：
**修 USB（最省事）→ 无线 Access Code（见 4/4b）→ M5Launcher 从 SD 装 .bin（仍需一次 USB 装 Launcher）→ 自己编译固件把 main.py 冻结进去**。

