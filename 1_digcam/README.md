# DIGCAM 的 DCT 修改

`patches/` 是對 SYSLEVEL `codec.c` 的四次修改,依開發順序套用。

| Patch | 內容 |
|---|---|
| `01_dot8_row.patch` | 把 8 點內積抽成 `dot8_row`,只整理結構,仍使用 double |
| `02_fixed_point.patch` | 內積與累加改成整數(`dot8_int`),最後才縮放一次 |
| `03_mac.patch` | 加入 `mac` 指令(`-DUSE_MAC`) |
| `04_dot4.patch` | 加入 `dot4` 指令(`-DUSE_DOT4`),係數 32768 超出 int16 的欄位退回 `mac` |

不加 `-D` 選項時,`codec.c` 是純軟體的 fixed-point 版本。

## 執行

需要課程提供的 `DIGCAM/SYSLEVEL`(`ccd`、`ccdpp`、`cntrl`、`codec`、`main`、`uat` 的 `.c`/`.h` 與 `image.txt`)和標準答案 `uat_out.txt`。

```sh
./prepare.sh <DIGCAM/SYSLEVEL> <uat_out.txt>   # 產生 work/,每個步驟一個資料夾
./check_x86.sh                                 # 五個版本都應該顯示 OK
./build_riscv.sh                               # 產生 build/digcam_base、digcam_mac、digcam_dot4
```

標準答案轉成 Unix 換行後的 SHA-256:

    1d467b9853d75522947c5e17c05e122729b2a46f04bc627db77c029675c5bf94

## Profiling

```sh
cd work/original      # 改善後的版本在 work/fixed_point
gcc -g -O0 *.c -o digcam_dbg -lm
valgrind --tool=callgrind ./digcam_dbg
callgrind_annotate callgrind.out.* | head -30
```

結果在 `../results/50_profiling/`。

## 編譯選項

- `-fsigned-char`:RISC-V 的 `char` 預設無號,DIGCAM 用它存放負數,少了這個選項 -1 會變成 255。
- `-static`:同一個執行檔可以在 QEMU user mode 與 Spike 加 pk 上執行。
