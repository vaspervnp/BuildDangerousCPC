"""A disk and a tape for tools/cpcrun.py, as far as a game with readers of its own can tell.

Disk: a uPD765 with one drive and a .dsk in it. It answers the commands a reader needs (read data,
seek, recalibrate, sense interrupt, specify, sense drive), and it's strict: the motor has to be on and
up to speed, a byte that isn't fetched within 32 us is an overrun, a sector takes its time to come
round, and nothing says when to stop, so a read ends in "end of cylinder", as on a CPC.

Tape: the pulses of a .cdt (blocks #10, #11, #20) as a level on PPI port B, bit 7. It moves while the
motor (port C, bit 4) is on.

Times are in T-states of a 4 MHz Z80.
"""
import bisect
import struct

BYTE_T = 128                # 32 us
SPINUP_T = 1_600_000        # 0.4 s: a slow 3" drive
STEP_T = 48_000             # 12 ms a track
LATENCY_T = 60_000          # until a sector comes by: 15 ms


class Disk:
    def __init__(self, path):
        d = open(path, 'rb').read()
        extended = d[:8] == b'EXTENDED'
        tracks, sides = d[0x30], d[0x31]
        size = struct.unpack_from('<H', d, 0x32)[0]
        self.sectors = {}
        at = 0x100
        for t in range(tracks * sides):
            length = d[0x34 + t] * 256 if extended else size
            if not length:
                continue
            data = at + 0x100
            for s in range(d[at + 0x15]):
                c, h, r, n = d[at + 0x18 + 8 * s:at + 0x1c + 8 * s]
                self.sectors[c, h, r] = d[data:data + (128 << n)]
                data += 128 << n
            at += length
        self.motor_t = None
        self.track = 0
        self.command, self.result = [], []
        self.data = None            # (bytes, when the first is ready, how many are gone)
        self.interrupt = None       # (when, ST0)
        self.reads = 0
        self.broken = 0             # so many reads from now fail
        self.back = 0               # not in the drive until then
        self.missed = False         # somebody's tried to read it meanwhile

    def motor(self, on, t):
        self.motor_t = (self.motor_t if self.motor_t is not None else t) if on else None

    def ready(self, t):
        return t >= self.back and self.motor_t is not None and t - self.motor_t >= SPINUP_T

    def space(self, t):
        """Somebody lets go of SPACE, and half a second after the disk is back presses it."""
        if t - self.back > 2_400_000:
            self.back, self.missed = 0, False
        return self.back and t - self.back > 2_000_000

    def reading(self, t):
        """Moves a read along. -> the data's still coming."""
        if not self.data:
            return False
        data, first, gone = self.data
        if gone == len(data):
            self.finish(0x40, 0x80)
        elif t > first + (gone + 1) * BYTE_T:
            self.finish(0x40, 0x10)                     # overrun
        return self.data is not None

    def finish(self, st0, st1):
        self.data = None
        c, h, r, n = self.command[2:6]
        self.result = [st0, st1, 0, c, h, r, n]
        self.command = []

    def status(self, t):
        if self.reading(t):
            data, first, gone = self.data
            return 0xF0 if t >= first + gone * BYTE_T else 0x70
        if self.result:
            return 0xD0
        return 0x90 if self.command else 0x80

    def get(self, t):
        if self.reading(t):
            data, first, gone = self.data
            self.data = (data, first, gone + 1)
            return data[gone]
        return self.result.pop(0) if self.result else 0xFF

    def put(self, v, t):
        if self.result or self.data:
            raise RuntimeError("the FDC was sent a byte when it had something to say")
        self.command.append(v)
        c, op = self.command, self.command[0] & 0x1F
        if len(c) < {6: 9, 15: 3, 7: 2, 3: 3, 4: 2, 8: 1}.get(op, 1):
            return
        if op == 6:
            self.reads += 1
            drive, sector = c[1] & 3, self.sectors.get((c[2], c[3], c[4]))
            self.missed |= t < self.back
            if drive or not self.ready(t):
                self.finish(0x48 | drive, 0)
            elif self.broken or sector is None or c[2] != self.track:
                self.broken = max(0, self.broken - 1)
                self.finish(0x40, 0x04)                 # no such sector
            else:
                self.data = (sector, t + LATENCY_T, 0)
            return
        self.command = []
        if op in (7, 15):
            to = c[2] if op == 15 else 0
            self.interrupt = (t + abs(to - self.track) * STEP_T, 0x20 | c[1] & 3)
            self.track = to
        elif op == 8:
            if self.interrupt and t >= self.interrupt[0]:
                self.result = [self.interrupt[1], self.track]
                self.interrupt = None
            else:
                self.result = [0x80]
        elif op == 4:
            self.result = [c[1] & 3 | (0x20 if self.ready(t) else 0) | (0 if self.track else 0x10)]
        elif op != 3:
            self.result = [0x80]


class Tape:
    def __init__(self, path, speed=1.0):
        """speed: of the deck (1.05: five per cent fast)."""
        d = open(path, 'rb').read()
        self.edges = []             # times at which the level changes
        t = 0.0
        scale = 4 / 3.5 / speed
        self.records = []           # when each starts

        def pulses(n, length):
            nonlocal t
            for _ in range(n):
                t += length * scale
                self.edges.append(int(t))
        i = 10
        while i < len(d):
            kind = d[i]
            if kind == 0x20:
                t += struct.unpack_from('<H', d, i + 1)[0] * 3500 * scale
                i += 3
                continue
            if kind != 0x11:
                raise ValueError(f"{path}: block #{kind:02x}")
            pilot, s1, s2, zero, one, n, last, pause = struct.unpack_from('<HHHHHHBH', d, i + 1)
            size = int.from_bytes(d[i + 16:i + 19], 'little')
            self.records.append(int(t))
            self.edges.append(int(t))
            pulses(n, pilot)
            pulses(1, s1)
            pulses(1, s2)
            for b in d[i + 19:i + 19 + size]:
                for bit in range(7, -1, -1):
                    pulses(2, one if b >> bit & 1 else zero)
            t += pause * 3500 * scale
            i += 19 + size
        self.end = int(t)
        self.at = 0                 # where the tape is
        self.since = None           # when the motor was last looked at, running
        self.hole = None            # (from, to, where the record starts)

    def motor(self, on, t):
        self.move(t)
        self.since = t if on else None

    def move(self, t):
        if self.since is not None:
            self.at += t - self.since
            self.since = t

    def wipe(self, n, after, length):
        self.hole = (self.records[n] + after, self.records[n] + after + length, self.records[n],
                     self.records[n + 1] - 8_000_000)     # (in the silence after it)

    def level(self, t):
        self.move(t)
        if self.hole and self.at >= self.hole[0]:
            if self.at < self.hole[1]:
                return 0
            if self.at > self.hole[3]:                  # it's over, and somebody has read the message
                self.at = self.hole[2] - 1000
                self.hole = None
        return bisect.bisect_right(self.edges, self.at) & 1
