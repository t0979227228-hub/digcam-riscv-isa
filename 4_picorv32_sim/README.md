# PicoRV32 加 `dot2`:RTL 模擬

| 檔案 | 內容 |
|---|---|
| `pcpi_dot2.v` | 自訂指令的硬體,接在 PicoRV32 的 PCPI 協處理器介面 |
| `picorv32.v` | YosysHQ PicoRV32(未修改) |
| `tb.v` | 測試平台:記憶體與文字輸出 |
| `main.c`、`start.S`、`link.ld` | 測試程式 |
| `bin2hex.py`、`fw.hex` | 轉檔工具與已編譯的測試程式 |

```sh
./run_sim.sh            # 使用附上的 fw.hex
./run_sim.sh rebuild    # 重新編譯 main.c 再模擬
./synth.sh              # 用 Yosys 看 pcpi_dot2 的硬體用量
```

預期輸出 `plain=22217 hw=12217 PASS`。`pcpi_dot2` 用 2 個 DSP48E1,共 147 個基本單元。
