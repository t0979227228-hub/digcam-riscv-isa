# T-Core:PicoRV32 + 自訂指令 dot2

晶片 10M50DAF484C7G,時脈 50 MHz,UART 115200 8N1。腳位取自老師的 `T_CORE.qsf`。

| 檔案 | 用途 |
|---|---|
| `T_CORE_dot2.qpf` | Quartus 專案,從這裡開啟 |
| `T_CORE_dot2.v` | 頂層:CPU、RAM、UART、LED |
| `pcpi_dot2.v` | 自訂指令 `dot2` 的硬體 |
| `picorv32.v` | YosysHQ PicoRV32 核心(未修改) |
| `fw0.hex`~`fw3.hex` | 測試程式,編譯時放進 Block RAM |
| `firmware/` | 測試程式原始碼,`build.sh` 可重建 hex |
| `sim/` | Icarus 模擬測試,用 `run_sim.sh` 執行 |
| `run_all.bat`、`read_result.bat` | 編譯、燒錄、讀結果 |
| `history/` | 前三個上板版本 |
| `output_files/T_CORE_dot2.sof` | 已編譯的燒錄檔(2026-12-22,Quartus 18.1) |

執行 `run_all.bat` 會編譯、燒錄並讀出結果。板子已燒錄時,`read_result.bat` 只讀結果。結果經 USB-Blaster 讀出,不需要 UART,也會存成 `result.txt`。

Timer 比較:同一個迴圈執行 100,000 次 dot8,分別量 timer(微秒)、cycle 和 retired instructions。Timer 由第二個時脈腳 `MAX10_CLK2_50` 計時,和 CPU 的 cycle 計數器分開。

LED(高電位亮):LED0 = PASS,LED1 = 閃爍(時脈正常),LED2 = CPU 執行中,LED3 = 收到電腦送來的資料。LED0 不亮就是 FAIL 或 CPU 停住。
KEY0 = 重新啟動。UART 輪流從 TMD_D[0]~TMD_D[7] 送出,每段文字的第一行會寫是哪一支腳。

模擬整個設計(Linux):`sim/run_sim.sh`。它把重複次數改成 100 次以縮短時間,最後顯示 `led=1101` 代表 LED0(PASS)亮。

不重新編譯、直接燒錄:在 Quartus Programmer 選 `output_files/T_CORE_dot2.sof`,勾選 Program/Configure 後按 Start,再執行 `read_result.bat` 讀結果。

## 上板步驟(Windows)

1. 安裝 Quartus Prime Lite 18.1 與 MAX 10 device support。
2. 用 USB 連接 T-Core,SW2 設為 SW2.1 = 0(ON)、SW2.2 = 1(OFF),選擇燒錄 MAX 10。
3. 裝置管理員若沒有出現 USB-Blaster II,從 Quartus 的 `drivers/usb-blaster-ii` 安裝驅動程式。
4. 執行 `run_all.bat`,最後會顯示比較表與 PASS。

`.sof` 燒錄後斷電就會消失,重新上電要再燒錄一次。
