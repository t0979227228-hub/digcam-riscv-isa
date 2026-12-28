import sys, subprocess, re
exe = sys.argv[1]
out = subprocess.run(['riscv64-linux-gnu-nm','-S','--defined-only',exe],capture_output=True,text=True).stdout
want = {'CodecDoFdct','F','dot8_int','dot8_row','Y','C','MAC'}
rng = []
for l in out.splitlines():
    p = l.split()
    if len(p) == 4 and p[3] in want:
        a = int(p[0],16); n = int(p[1],16); rng.append((a,a+n,p[3]))
cnt = 0; per = {}
rx = re.compile(r'^core\s+\d+: 0x([0-9a-f]+) ')
for line in sys.stdin:
    m = rx.match(line)
    if not m: continue
    a = int(m.group(1),16)
    for lo,hi,nm in rng:
        if lo <= a < hi:
            cnt += 1; per[nm] = per.get(nm,0)+1; break
print(exe, "DCT_INSTR =", cnt, per)
