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
| `sim/tb.v` | Icarus 模擬測試 |

執行 `run_all.bat` 會編譯、燒錄並讀出結果。板子已燒錄時,`read_result.bat` 只讀結果。結果經 USB-Blaster 讀出,不需要 UART。

LED(高電位亮):LED0 = PASS,LED1 = 閃爍(時脈正常),LED2 = CPU 執行中,LED3 = 收到電腦送來的資料。LED0 不亮就是 FAIL 或 CPU 停住。
KEY0 = 重新啟動。UART 輪流從 TMD_D[0]~TMD_D[7] 送出,每段文字的第一行會寫是哪一支腳。

模擬(在專案資料夾執行):

    iverilog -g2005 -o /tmp/tb sim/tb.v sim/altsource_probe.v T_CORE_dot2.v picorv32.v pcpi_dot2.v && vvp /tmp/tb
