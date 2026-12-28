# 上板過程中的較早版本

最終版是上一層的專案。這裡保留前三版的完整 Quartus 專案,方便對照開發過程與結果圖。

| 資料夾 | 目的 | 結果 |
|---|---|---|
| `1_uart` | 第一個上板版本,用 UART 輸出文字 | LED0 亮(PASS),電腦收不到文字。`flow_summary.png` 與 `board_leds.jpg` 來自這一版 |
| `2_uart_scan` | 輪流從每支 TMD 腳位送出 UART,找出正確腳位 | LED0 亮,仍收不到文字。事後發現 SIF-TMD 模組沒有完全插入,可能是原因,尚未確認 |
| `3_jtag` | 改用 In-System Sources and Probes 經 USB-Blaster 讀結果 | 讀回 22,216 與 12,209 週期,PASS(`board_result.png`) |

最終版再加上獨立的 timer 比較(`timer_result.png`)。結果圖都在 `../../results/90_fpga/`。
