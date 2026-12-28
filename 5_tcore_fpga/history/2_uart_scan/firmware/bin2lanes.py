"""Split a firmware binary into fw0..fw3.hex, one file per byte lane of the 128 KB RAM."""
import os
import sys

WORDS = 32768
data = open(sys.argv[1], 'rb').read()
if len(data) > WORDS * 4:
    sys.exit('firmware is larger than 128 KB')
data = data.ljust(WORDS * 4, b'\0')
for lane in range(4):
    with open(os.path.join(sys.argv[2], 'fw%d.hex' % lane), 'w') as f:
        f.writelines('%02x\n' % b for b in data[lane::4])
