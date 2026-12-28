# DIGCAM on RISC-V:自訂指令加速 DCT

以 Frank Vahid《Embedded System Design》的 Digital Camera(DIGCAM)為對象,先用 profiling 找出最耗運算的 DCT,再設計 RISC-V 自訂指令加速內積,並在 Spike、QEMU 和實體 FPGA(Terasic T-Core)上驗證。

這是國立彰化師範大學課程的 Final Project,範圍是 Instruction Set Architecture 部分。

## 結果

| 量測 | 改善前 | 改善後 |
|---|---|---|
| 整支程式的指令數(x86,callgrind) | 42,325,010 | fixed-point:28,390,418(-32.9%) |
| DCT 指令數(RISC-V,Spike) | 2,463,872 | `mac`:2,004,096(-18.7%)<br>`dot4`:1,451,083(-41.1%) |
| 100,000 次 8 點內積的時間(T-Core 實測) | 444,001 微秒 | `dot2`:244,000 微秒(1.82 倍) |

每個 DIGCAM 版本的輸出都與標準答案 `uat_out.txt` 一致。各項目的結果檔案見 [RESULTS.md](RESULTS.md)。

![T-Core timer 比較結果](results/90_fpga/timer_result.png)

## 開發過程

1. **先找瓶頸。** gprof 因為程式太快跑完,時間全是 0,所以改用 callgrind 計算指令數。DCT 的 `Y` 和 `F` 合計約佔 56%,因此以 DCT 為目標。
2. **先改善軟體。** `Y` 每次都把係數轉成 double,但係數表本來就是乘上 32768 的整數,所以改成 fixed-point。熱點集中到 8 點內積 `dot8_int`,正好適合做成指令。
3. **第一條指令 `mac`。** 語意最簡單,用來走通編碼、模擬器到 C 程式的流程。DCT 指令數只少 18.7%,因為每個像素仍要各自載入、各自運算。
4. **第二條指令 `dot4`。** 像素是 16 位元,一個 64 位元暫存器可放 4 個,8 點內積只需要兩條指令,DCT 指令數減少 41.1%。係數 32768 超出 int16 範圍,該欄退回使用 `mac`。
5. **在 QEMU 再實作一次。** 兩個模擬器得到相同結果,可確認結果來自指令定義,不是某個模擬器的實作。
6. **做成硬體 `dot2`。** 指令變少不代表硬體變快,所以用 PicoRV32 的 PCPI 介面實作。它是 32 位元且讀不到 rd 的舊值,因此改成一次算 2 組、不累加的版本。
7. **上板量測。** 移植到 T-Core(MAX 10),結果經 USB-Blaster 讀回,再用獨立的 timer 確認時間也按相同比例縮短。

## 自訂指令

使用 custom-0(opcode `0x0b`),R-type,funct7 = 0。

| 指令 | funct3 | 語意 | 平台 |
|---|---|---|---|
| `mac` | 0 | rd += rs1 × rs2 | Spike、QEMU(RV64) |
| `dot4` | 1 | rd += 4 組 int16 乘積的和 | Spike、QEMU(RV64) |
| `dot2` | 1 | rd = 2 組 int16 乘積的和 | PicoRV32、T-Core(RV32) |

C 程式以 inline assembly 呼叫,例如 `.insn r 0x0b, 1, 0, rd, rs1, rs2`,不需要修改編譯器。

## 資料夾

| 資料夾 | 內容 |
|---|---|
| [`1_digcam/`](1_digcam) | 對 DIGCAM `codec.c` 的四個 patch(依開發順序)與編譯、比對腳本 |
| [`2_spike/`](2_spike) | Spike 的 patch、指令測試、DCT 指令數統計 |
| [`3_qemu/`](3_qemu) | QEMU 的 patch 與測試腳本 |
| [`4_picorv32_sim/`](4_picorv32_sim) | `dot2` 的 RTL(`pcpi_dot2.v`)與 Icarus Verilog 模擬 |
| [`5_tcore_fpga/`](5_tcore_fpga) | T-Core 的 Quartus 18.1 專案、韌體與已編譯的 `.sof`,`history/` 是較早的上板版本 |
| [`results/`](results) | 各項目的截圖、照片與紀錄 |

## 重現步驟(Ubuntu)

測試環境:作者的 WSL2 Ubuntu(GCC 14.2 的 `riscv64-unknown-elf`)與 Ubuntu 24.04(GCC 13)。FPGA 使用 Quartus Prime Lite 18.1。

套件:`build-essential gcc-riscv64-linux-gnu gcc-riscv64-unknown-elf iverilog yosys valgrind device-tree-compiler libboost-regex-dev libboost-system-dev ninja-build libglib2.0-dev python3-venv`

**1. 準備 DIGCAM。** 課本的原始碼標示 All Rights Reserved,所以這裡只放修改的 patch。含 DIGCAM 的完整原始碼在作業繳交的壓縮檔 `DIGCAM_ISA_source.zip`。請先取得課程提供的 DIGCAM,再執行(細節見 [1_digcam/README.md](1_digcam/README.md)):

```sh
1_digcam/prepare.sh <DIGCAM/SYSLEVEL 資料夾> <標準答案 uat_out.txt>
1_digcam/check_x86.sh      # 在電腦上比對每個步驟的輸出
1_digcam/build_riscv.sh    # 編譯 RISC-V 版本
```

**2. Spike 與 pk**

```sh
git clone https://github.com/riscv-software-src/riscv-isa-sim && cd riscv-isa-sim
git checkout 7b0bced84fcb4d562db2ab5f93d563eb174d31dc
git submodule update --init --recursive
git apply <本 repo>/2_spike/spike_mac_dot4.patch
mkdir build && cd build && ../configure && make -j4

# riscv-pk
git clone https://github.com/riscv-software-src/riscv-pk && cd riscv-pk
git checkout 63ec556e258fcf8de2b6ad2a2d9d5550f646f536
mkdir build && cd build
../configure --host=riscv64-linux-gnu --with-arch=rv64gc --with-abi=lp64d && make

2_spike/run_spike.sh <spike> <pk>
```

**3. QEMU**

```sh
git clone https://github.com/qemu/qemu && cd qemu
git checkout 7126e448b1f46beb74021aae970cb4244a546b65
git apply <本 repo>/3_qemu/qemu_xcustom.patch
mkdir build && cd build
../configure --target-list=riscv64-linux-user --disable-docs --disable-werror && ninja

3_qemu/run_qemu.sh <qemu-riscv64>
```

**4. RTL 模擬:** `4_picorv32_sim/run_sim.sh`(核心加 `dot2`)與 `5_tcore_fpga/sim/run_sim.sh`(整個 T-Core 設計)

**5. 上板:** 在 Windows 執行 `5_tcore_fpga/run_all.bat`,細節見 [5_tcore_fpga/README.md](5_tcore_fpga/README.md)。

指令數和週期數會隨編譯器版本略有不同。

不需要 DIGCAM 就能執行的部分:RTL 模擬、T-Core 專案、`mac` 與 `dot4` 的單一指令測試。

## 來源與授權

- **DIGCAM**:Frank Vahid《Embedded System Design》的範例程式,著作權屬原作者。本 repo 不含其原始碼與影像資料,只有 patch。
- **`picorv32.v`**:[YosysHQ PicoRV32](https://github.com/YosysHQ/picorv32),ISC License,未修改,授權文字在檔案開頭。
- **Spike、QEMU**:只有 patch,上游專案各自依其授權。
- **T-Core 腳位**:取自課程 Lab4 專案的 `T_CORE.qsf`。
