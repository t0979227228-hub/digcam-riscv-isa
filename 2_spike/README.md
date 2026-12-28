# Spike:`mac` 與 `dot4`

`spike_mac_dot4.patch` 修改或新增的檔案:

| 檔案 | 內容 |
|---|---|
| `riscv/insns/mac.h`、`dot4.h` | 指令的行為 |
| `riscv/encoding.h` | MATCH/MASK 編碼與 `DECLARE_INSN` |
| `riscv/riscv.mk.in` | 把指令加入編譯清單 |

建置步驟見[首頁的 README](../README.md#重現步驟ubuntu)。執行 `./run_spike.sh <spike> <pk>`,預期結果:

- `mac_test` 顯示 `acc=52`(10 + 6×7),`dot4_test` 顯示 `acc=71`(1 + 1×5 + 2×6 + 3×7 + 4×8)。
- `base`、`mac`、`dot4` 三個版本都顯示 OK。
- `measure.py` 讀取 Spike 的指令追蹤,只計算位址落在 DCT 函式範圍內的指令。

`--isa` 列出較多擴充,是因為新版 GCC 與 glibc 會產生 Zicond、Zvbb 等標準擴充的指令。
