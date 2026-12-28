# 評分項目、結果與檔案對照

檔名開頭 `wsl_`:作者在自己電腦的 WSL 執行的截圖或輸出(2026-12-21)。
檔名開頭 `rerun_`:2026-12-22 在雲端 Linux 環境用同一份原始碼重跑的紀錄,不是作者電腦上的執行結果。
截圖中的灰色方塊遮住電腦名稱,其他內容未更動。
報告採用的數字都來自 `wsl_` 檔案與 T-Core 開發板。

| 項目 | 結果 | 程式 | 結果檔案 |
|---|---|---|---|
| 50 分:profiling 與改善 | 熱點是 DCT 的 `Y`(29.26%)與 `F`(26.63%)。改成 fixed-point 後,總指令由 42,325,010 降為 28,390,418(-32.9%),輸出不變 | `1_digcam/patches/01_dot8_row.patch`、`02_fixed_point.patch` | `results/50_profiling/` |
| 70 分:Spike | `mac` 測試 52、`dot4` 測試 71。DCT 指令數由 2,463,872 降為 2,004,096(`mac`,-18.7%)與 1,451,083(`dot4`,-41.1%),DIGCAM 輸出一致 | `2_spike/`、`1_digcam/patches/` | `results/70_spike/` |
| 80 分:QEMU | `mac` 測試 52、`dot4` 測試 71。DIGCAM 三個版本的輸出都與標準答案一致 | `3_qemu/`、`1_digcam/patches/` | `results/80_qemu/` |
| 90 分:FPGA | T-Core 上 100,000 次 8 點內積由 444,001 微秒降為 244,000 微秒(1.82 倍),PASS | `4_picorv32_sim/`、`5_tcore_fpga/`(燒錄檔:`output_files/T_CORE_dot2.sof`) | `results/90_fpga/` |

## 重跑數字與報告數字的差異

| 量測 | 報告(WSL) | 重跑(雲端) |
|---|---|---|
| callgrind 總指令,原始版 | 42,325,010 | 42,879,455 |
| callgrind 總指令,fixed-point | 28,390,418(-32.9%) | 28,944,877(-32.5%) |
| Spike DCT 指令數,純軟體 | 2,463,872 | 2,506,368 |
| Spike DCT 指令數,`mac` | 2,004,096(-18.7%) | 2,003,328(-20.1%) |
| Spike DCT 指令數,`dot4` | 1,451,083(-41.1%) | 1,462,888(-41.6%) |

- callgrind 中 `Y`、`F`、`dot8_int` 的指令數兩邊完全相同,差異在 C 函式庫等其他部分。
- Spike 的差異應來自編譯器版本不同,重跑使用 riscv64-linux-gnu-gcc 13.3.0。
- `70_spike/wsl_2_dot4_test.png` 上半部的「illegal instruction」是 `--isa` 還沒加 `zvbb` 時的執行,加上後的結果在 `wsl_3_dct_count.png`。
- `80_qemu/rerun_qemu.log` 另外記錄未修改的 QEMU 執行 `mac` 會出現 Illegal instruction。
