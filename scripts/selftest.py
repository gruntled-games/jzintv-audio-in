#!/usr/bin/env python3
"""selftest.py PROGRAM -- checks that a built jzintv-audio-in really hears.

It runs PROGRAM with no window and no sound card (SDL's dummy drivers), a
stand-in BIOS made here (one instruction that loops forever: the real BIOS
can't be shipped), any cartridge, and test/test_notes.wav as the Audio In
source. It drives jzintv's debugger to step through the emulation and read
the Audio In registers at $00C0-$00CF, then checks them:
  - the ID words and version are right,
  - a signal is arriving,
  - the left channel shows C5 (MIDI 72) and the right C3 (MIDI 48), the
    first notes in the test file.
The WAV source runs in step with the emulation, so the result is the same
on every computer. Exit status 0 = pass.
"""
import os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROG = os.path.abspath(sys.argv[1])
WAV = os.path.join(ROOT, 'test', 'test_notes.wav')
CART = [os.path.join(ROOT, 'chroma_organ', f) for f in sorted(os.listdir(os.path.join(ROOT, 'chroma_organ')))
        if f.endswith('.rom')][-1]

SAMPLES, STEP = 24, 25000          # 24 looks, 25,000 instructions apart (about 15 frames)

# Everything goes in one temporary folder and is passed by bare file name:
# jzintv puts its search folders in front of a path like D:/a/... (which is
# what Python makes on Windows), and Windows then rejects the result.
tmp = tempfile.mkdtemp()
with open(os.path.join(tmp, 'exec.bin'), 'wb') as f:   # $1000: B $1000 (0220 0001), the rest zero
    f.write(bytes([0x02, 0x20, 0x00, 0x01]) + bytes(8192 - 4))
with open(os.path.join(tmp, 'grom.bin'), 'wb') as f:
    f.write(bytes(2048))
shutil.copy(WAV, os.path.join(tmp, 'test.wav'))
shutil.copy(CART, os.path.join(tmp, 'cart.rom'))

cmds = ''.join('r %d\nm c0 10\n' % STEP for _ in range(SAMPLES)) + 'q\n'
env = dict(os.environ, SDL_AUDIODRIVER='dummy', SDL_VIDEODRIVER='dummy')
try:
    p = subprocess.run([PROG, '-d', '-z1', '--execimg=exec.bin', '--gromimg=grom.bin',
                        '--audio-in=file:test.wav', 'cart.rom'],
                       input=cmds, capture_output=True, text=True, env=env, timeout=300, cwd=tmp)
    out = p.stdout + p.stderr
except subprocess.TimeoutExpired as e:
    out = (e.stdout or '') if isinstance(e.stdout, str) else ''
    print('FAIL: the program didn\'t finish within 5 minutes')
    print(out[-2000:])
    sys.exit(1)

looks = []                          # one list of 16 register values per 'm c0 10'
for line in out.splitlines():
    line = line.lstrip('> ')
    m = re.match(r'^00C0:\s+(.*?)\s+#', line)
    if m:
        looks.append([int(w.strip('*'), 16) for w in m.group(1).split()][:16])

def fail(msg):
    print('FAIL: ' + msg)
    print('--- program output (last 40 lines) ---')
    print('\n'.join(out.splitlines()[-40:]))
    sys.exit(1)

if len(looks) < SAMPLES // 2:
    fail('read the registers %d times, expected %d' % (len(looks), SAMPLES))
last = looks[-1]
if (last[0], last[1], last[2]) != (0xA0D1, 0x5F2E, 1):
    fail('ID/version read %04X %04X %d, expected A0D1 5F2E 1' % tuple(last[:3]))
if not any(r[3] & 1 for r in looks):
    fail('STATUS never showed a signal arriving')
left = sorted({r[6] for r in looks if r[6]})
right = sorted({r[7] for r in looks if r[7]})
if 72 not in left or 48 not in right:
    fail('notes seen: left %s, right %s; expected 72 (C5) on the left and 48 (C3) on the right' % (left, right))

print('PASS: Audio In registers OK. Notes seen: left %s, right %s; levels up to %d / %d'
      % (left, right, max(r[4] for r in looks), max(r[5] for r in looks)))
