# QEMU:`mac` 與 `dot4`

`qemu_xcustom.patch` 修改或新增的檔案(都在 `target/riscv/`):

| 檔案 | 內容 |
|---|---|
| `xcustom.decode` | 兩條指令的編碼 |
| `tcg/insn_trans/trans_xcustom.c.inc` | 把指令翻譯成 TCG 運算 |
| `tcg/translate.c`、`cpu_cfg.h`、`meson.build` | 登記新的 decoder |

建置步驟見[首頁的 README](../README.md#重現步驟ubuntu)。執行 `./run_qemu.sh <qemu-riscv64>`,預期 `acc=52`、`acc=71`,三個 DIGCAM 版本都顯示 OK。未修改的 QEMU 執行 `mac_test` 會出現 Illegal instruction。
