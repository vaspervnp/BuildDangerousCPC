#!/usr/bin/env python3
"""The game's rules are a Z80's (../common). This makes a 6502's out of them, for 64tass.

  z80to6502.py MAIN.asm OUT.tas

MAIN.asm is in rasm's dialect, as the other machines' are, with the few directives they use, and one more:
  native "file.s"       6502 as it is (64tass). A line  ;@ name uses a,d,e gives c z  in it is a routine the Z80 part may
                        call: which registers it reads, and which flags it means to say something by. A routine of the
                        same name in the Z80 part is left out: that's how the slow ones get written by hand.

A Z80's A is a 6502's A. The other registers are pairs of bytes in the zero page: zc, zb; ze, zd; zl, zh; zixl, zixh;
ziyl, ziyh; X and Y are for whatever's going on. It isn't an instruction at a time that's translated but the whole
program: what's live is followed through every branch, call and return, and what nobody's going to look at isn't worked
out. That matters most for the flags. A 6502's loads change Z, where a Z80's don't, and its carry's the other way round
after a subtraction; so each thing that sets the carry has it as it comes, unless somebody who reads it could have it
from two places that don't agree.

It does what these sources need, and says so when it's given something else.
"""
import ast
import os
import re
import sys

REGS = ['a', 'b', 'c', 'd', 'e', 'h', 'l', 'ixh', 'ixl', 'iyh', 'iyl']
BIT = {r: 1 << i for i, r in enumerate(REGS)}
FZ, FS, FC = 1 << 11, 1 << 12, 1 << 13
FLAGS = FZ | FS | FC
ALL = (1 << 14) - 1
PAIRS = {'bc': ('b', 'c'), 'de': ('d', 'e'), 'hl': ('h', 'l'), 'ix': ('ixh', 'ixl'), 'iy': ('iyh', 'iyl')}
PB = {p: BIT[h] | BIT[l] for p, (h, l) in PAIRS.items()}
R8 = set(REGS)
CONDS = {'z': FZ, 'nz': FZ, 'c': FC, 'nc': FC, 'm': FS, 'p': FS}


def bits(names):
    m = 0
    for n in names:
        m |= PB[n] if n in PB else {'z': FZ, 's': FS, 'cy': FC}.get(n) or BIT[n]
    return m


# ------------------------------------------------------------------------------------------------ reading
class Ins:
    __slots__ = ('kind', 'op', 'args', 'text', 'where', 'succ', 'use', 'defs', 'live', 'cdefs', 'call', 'fix', 'pair', 'flagged',
                 'entry', 'extern')

    def __init__(self, kind, op=None, args=(), text='', where=''):
        self.kind, self.op, self.args, self.text, self.where = kind, op, list(args), text, where
        self.succ, self.use, self.defs, self.live, self.cdefs = [], 0, 0, 0, frozenset()
        self.call = None                # which instruction it calls
        self.fix = False                # its carry has to be made a Z80's
        self.pair, self.flagged = None, False
        self.extern = None


def split_args(s):
    out, depth, cur, q = [], 0, '', None
    for ch in s:
        if q:
            q = None if ch == q else q
        elif ch in '"':
            q = ch
        elif ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
        if ch == ',' and not depth and not q:
            out.append(cur.strip())
            cur = ''
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


class Reader:
    def __init__(self):
        self.items = []                 # Ins of kind 'label', 'ins', 'raw'
        self.glob = ''
        self.consts = {}                # equs whose value's known
        self.equs = {}
        self.natives = {}               # name -> (uses, gives)
        self.skipping = self.elsewhere = False
        self.count = 0

    def name(self, n):
        n = n.lower()
        if n.startswith('.'):
            n = self.glob + n
        return n.replace('.', '__')

    def expr(self, s):
        """rasm's -> 64tass's, with every bracket there is."""
        s = s.strip()
        out, i = '', 0
        while i < len(s):
            c = s[i]
            if c == '#' and re.match(r'#[0-9a-fA-F]+', s[i:]):
                m = re.match(r'#([0-9a-fA-F]+)', s[i:])
                out += '0x' + m[1]
                i += len(m[0])
            elif c == '%' and re.match(r'%[01]+\b', s[i:]) and (not out.strip() or out.strip()[-1] in '(+-*/|&^~<>,'):
                m = re.match(r'%([01]+)', s[i:])
                out += '0b' + m[1]
                i += len(m[0])
            elif c.isalpha() or c in '_.@':
                m = re.match(r'[.@\w]+(?:\.\w+)*', s[i:])
                out += self.name(m[0])
                i += len(m[0])
            elif c.isdigit():
                m = re.match(r'\d\w*', s[i:])
                out += str(int(m[0]))
                i += len(m[0])
            elif c == '$':
                out += 'here__'
                i += 1
            else:
                out += c
                i += 1
        try:
            tree = ast.parse(out.strip(), mode='eval').body
        except SyntaxError:
            raise SystemExit(f"{self.where}: can't read {s!r} ({out})")
        return self.show(tree)

    def show(self, t):
        if isinstance(t, ast.Constant):
            return str(t.value)
        if isinstance(t, ast.Name):
            if t.id in self.consts:
                return str(self.consts[t.id])
            return '*' if t.id == 'here__' else t.id
        if isinstance(t, ast.UnaryOp):
            v = self.show(t.operand)
            if isinstance(t.op, ast.USub):
                return str(-int(v)) if re.fullmatch(r'\d+', v) else f'(-{v})'
            if isinstance(t.op, ast.Invert):
                return f'(~{v})'
        if isinstance(t, ast.BinOp):
            a, b = self.show(t.left), self.show(t.right)
            op = {ast.Add: '+', ast.Sub: '-', ast.Mult: '*', ast.Div: '/', ast.FloorDiv: '/', ast.LShift: '<<', ast.RShift: '>>',
                  ast.BitAnd: '&', ast.BitOr: '|', ast.BitXor: '^', ast.Mod: '%'}[type(t.op)]
            if all(re.fullmatch(r'-?\d+', v) for v in (a, b)):
                return str(eval(f'({a}){op.replace("/", "//")}({b})'))
            return f'({a}{op}{b})'
        if isinstance(t, ast.Compare) and len(t.ops) == 1:
            op = {ast.Eq: '==', ast.NotEq: '!=', ast.Lt: '<', ast.LtE: '<=', ast.Gt: '>', ast.GtE: '>='}[type(t.ops[0])]
            return f'({self.show(t.left)}{op}{self.show(t.comparators[0])})'
        raise SystemExit(f"{self.where}: {ast.dump(t)}")

    def raw(self, text):
        self.items.append(Ins('raw', text=text, where=self.where))

    def label(self, n):
        full = self.name(n)
        if not n.startswith('.'):
            self.glob = n.lower()
            self.skipping = full in self.natives
        if not self.skipping:
            self.items.append(Ins('label', full, where=self.where))

    def native(self, path):
        for line in open(path, encoding='utf-8'):
            m = re.match(r'\s*;@\s+(\w+)(?:\s+uses\s+([\w,]+))?(?:\s+gives\s+([\w ,]+))?\s*$', line)
            if m:
                self.natives[m[1].lower()] = (bits([x for x in (m[2] or '').split(',') if x]), m[3] or '')
        self.items.append(Ins('raw', text=f'        .include "{path}"', where=self.where))

    def file(self, path):
        found = next((p for d in ('', 'src/', '../') for p in [d + path] if os.path.exists(p)), None)
        if not found:
            raise SystemExit(f"no {path}")
        lines = open(found, encoding='utf-8').read().split('\n')
        self.lines(lines, found)

    def lines(self, lines, found, base=0):
        n = 0
        while n < len(lines):
            self.where = f'{found}:{base + n + 1}'
            line = self.uncomment(lines[n])
            if re.match(r'\s*repeat\s', line, re.I):
                times = int(line.split()[1])
                end = next(k for k in range(n, len(lines)) if re.match(r'\s*rend\b', lines[k], re.I))
                for _ in range(times):
                    self.lines(lines[n + 1:end], found, base + n + 1)
                n = end + 1
                continue
            self.line(line)
            n += 1

    @staticmethod
    def uncomment(line):
        q = False
        for i, c in enumerate(line):
            if c == '"':
                q = not q
            elif c == ';' and not q:
                return line[:i].rstrip()
        return line.rstrip()

    def line(self, line):
        if not line.strip():
            return
        m = re.match(r"^(\.?\w[\w.]*):?(?:\s+(.*))?$", line) if not line[0].isspace() else None
        rest = line.strip()
        if m:
            name, rest = m[1], (m[2] or '').strip()
            e = re.match(r'equ\s+(.*)$', rest, re.I)
            if e:
                full, v = self.name(name), self.expr(e[1])
                if re.fullmatch(r'-?\d+', v):
                    self.consts[full] = int(v)
                if full not in self.equs:
                    self.equs[full] = v
                    self.raw(f'{full} = {v}')
                return
            self.label(name)
        for part in self.parts(rest):
            self.statement(part)

    @staticmethod
    def parts(rest):
        out, cur, q = [], '', False
        for c in rest:
            if c == '"':
                q = not q
            if c == ':' and not q:
                out.append(cur)
                cur = ''
            else:
                cur += c
        return [p.strip() for p in out + [cur] if p.strip()]

    def statement(self, s):
        op, _, rest = s.partition(' ')
        op, rest = op.lower(), rest.strip()
        if op == 'include':
            keep = self.where
            self.file(rest.strip('"'))
            self.where = keep
            return
        if op == 'native':
            return self.native(rest.strip('"'))
        if self.skipping:
            return
        if op in ('db', 'defb'):
            vals = [self.expr(a) for a in split_args(rest)]
            return self.raw('        .byte ' + ', '.join(v if re.fullmatch(r'\d+', v) else f'({v})&$ff' for v in vals))
        if op in ('dw', 'defw'):
            args = split_args(rest)
            vals = [self.expr(a) for a in args]
            self.raw('        .word ' + ', '.join(f'({v})&$ffff' for v in vals))
            self.items[-1].args = vals
            return
        if op in ('ds', 'defs'):
            a = [self.expr(x) for x in split_args(rest)]
            return self.raw(f"        .fill {a[0]}, {a[1] if len(a) > 1 else 0}")
        if op == 'incbin':
            return self.raw(f'        .binary {rest}')
        if op == 'assert':
            a = split_args(rest)
            return self.raw(f"        .cerror !({self.expr(a[0])}), {a[1] if len(a) > 1 else chr(34) * 2}")
        if op == 'org':
            a = split_args(rest)
            if self.elsewhere:
                self.raw("        .here")
            self.elsewhere = len(a) > 1
            if self.elsewhere:          # it runs there, but it comes next in the file (rasm's second is where that is)
                return self.raw(f"        .logical {self.expr(a[0])}")
            return self.raw(f"* = {self.expr(rest)}")
        if op == 'native_line':
            return self.raw('        ' + rest)
        args = []
        for a in split_args(rest):
            low = re.sub(r'\s+', '', a.lower())
            if low in R8 or low in PAIRS or low in ('sp', 'af', "af'") or low in ('(hl)', '(de)', '(bc)', '(sp)') or \
                    op in ('jr', 'jp', 'call', 'ret') and low in CONDS:
                args.append(low)
            elif re.match(r'\(i[xy]([+-].*)?\)$', low):
                m = re.match(r'\((i[xy])(.*)\)$', a.strip(), re.I)
                args.append((m[1].lower(), self.expr('0' + m[2]) if m[2].strip() else '0'))
            elif low.startswith('(') and low.endswith(')') and self.closed(low):
                args.append(('mem', self.expr(a.strip()[1:-1])))
            else:
                args.append(('imm', self.expr(a)))
        self.items.append(Ins('ins', op, args, s, self.where))

    def value(self, v):
        """A number, if that's what it comes to by now."""
        w = re.sub(r'\b[a-z_]\w*', lambda m: str(self.consts.get(m[0], m[0])), v)
        if re.search(r'[a-z_*]', w.replace('0x', '')) and not re.fullmatch(r'[\d+\-*/|&^~<>() ]+', w):
            return v
        try:
            return str(int(eval(w.replace('/', '//'))))
        except SyntaxError:
            return v

    def resolve(self):
        """What's an equ of something that came later."""
        more = True
        while more:
            more = False
            for n, v in self.equs.items():
                if n not in self.consts and re.fullmatch(r'-?\d+', self.value(v)):
                    self.consts[n] = int(self.value(v))
                    more = True
        for i in self.items:
            if i.kind == 'ins' and i.op not in ('jp', 'jr', 'call', 'djnz'):
                i.args = [(a[0], self.value(a[1])) if isinstance(a, tuple) else a for a in i.args]

    @staticmethod
    def closed(s):
        d = 0
        for i, c in enumerate(s):
            d += (c == '(') - (c == ')')
            if not d and i < len(s) - 1:
                return False
        return True


# ------------------------------------------------------------------------------------------------ what each does
ALU = {'add', 'adc', 'sub', 'sbc', 'and', 'or', 'xor', 'cp'}


def src_use(a):
    if isinstance(a, tuple):
        return PB[a[0]] if a[0] in ('ix', 'iy') else 0
    if a in R8:
        return BIT[a]
    if a in PAIRS:
        return PB[a]
    if a in ('(hl)', '(de)', '(bc)'):
        return PB[a[1:3]]
    if a == '(sp)' or a == 'sp':
        return 0
    raise KeyError(a)


def effects(i):
    """-> (what it reads, what it sets)"""
    op, a = i.op, i.args
    if op == 'ld':
        d, s = a
        use = src_use(s)
        if isinstance(d, tuple) or d in ('(hl)', '(de)', '(bc)'):
            return use | src_use(d), 0
        if d == 'sp':
            return use, 0
        return use, src_use(d)
    if op in ALU:
        if len(a) == 2 and a[0] in PAIRS:
            use = src_use(a[0]) | src_use(a[1])
            if op == 'add':
                return use, PB[a[0]] | FC
            return use | FC, PB[a[0]] | FLAGS
        s = a[-1]
        use = src_use(s) | BIT['a']
        if s == 'a' and op in ('xor', 'sub'):
            use = 0
        if s == 'a' and op == 'sbc':
            use = 0
        if op in ('adc', 'sbc'):
            use |= FC
        return use, FLAGS | (0 if op == 'cp' else BIT['a'])
    if op in ('inc', 'dec'):
        if a[0] in PAIRS:
            return PB[a[0]], PB[a[0]]
        if isinstance(a[0], tuple) or a[0] == '(hl)':
            return src_use(a[0]), FZ | FS
        return BIT[a[0]], BIT[a[0]] | FZ | FS
    if op in ('rlca', 'rrca'):
        return BIT['a'], BIT['a'] | FC
    if op in ('rla', 'rra'):
        return BIT['a'] | FC, BIT['a'] | FC
    if op in ('sla', 'sra', 'srl', 'rrc', 'rlc'):
        return src_use(a[0]), src_use(a[0]) | FLAGS
    if op in ('rl', 'rr'):
        return src_use(a[0]) | FC, src_use(a[0]) | FLAGS
    if op == 'bit':
        return src_use(a[1]), FZ | FS
    if op in ('set', 'res'):
        return src_use(a[1]), 0 if a[1] == '(hl)' or isinstance(a[1], tuple) else BIT[a[1]]
    if op == 'neg':
        return BIT['a'], BIT['a'] | FLAGS
    if op == 'cpl':
        return BIT['a'], BIT['a']
    if op == 'scf':
        return 0, FC
    if op == 'ccf':
        return FC, FC
    if op == 'daa':
        return BIT['a'], BIT['a'] | FLAGS
    if op == 'ex':
        return PB['de'] | PB['hl'], PB['de'] | PB['hl']
    if op == 'push':
        return (BIT['a'] | (FLAGS if i.flagged else 0)) if a[0] == 'af' else PB[a[0]], 0
    if op == 'pop':
        return 0, (BIT['a'] | (FLAGS if i.flagged else 0)) if a[0] == 'af' else PB[a[0]]
    if op in ('ldir', 'lddr'):
        return bits(('bc', 'de', 'hl')), bits(('bc', 'de', 'hl'))
    if op == 'cpir':
        return bits(('a', 'bc', 'hl')), bits(('bc', 'hl')) | FZ | FS
    if op == 'djnz':
        return BIT['b'], BIT['b']
    if op in ('jr', 'jp'):
        if a[0] in CONDS:
            return CONDS[a[0]], 0
        return PB['hl'] if a[0] == '(hl)' else 0, 0
    if op in ('call', 'ret'):
        return CONDS[a[0]] if a and a[0] in CONDS else 0, 0
    if op in ('di', 'ei', 'nop'):
        return 0, 0
    raise SystemExit(f"{i.where}: {i.text}: that one isn't known here")


class Program:
    def __init__(self, reader):
        self.r = reader
        self.items = reader.items
        self.names = {}
        for k, i in enumerate(self.items):
            if i.kind == 'label':
                self.names[i.op] = k
        self.after = self.following()
        self.graph()

    def following(self):
        nxt, cur = [None] * (len(self.items) + 1), None
        for k in range(len(self.items) - 1, -1, -1):
            i = self.items[k]
            if i.kind == 'ins':
                cur = k
            elif i.kind == 'raw' and i.text.strip() and '=' not in i.text.split('"')[0]:
                cur = None
            nxt[k] = cur
        return nxt

    def target(self, i, arg):
        name = arg[1]
        if name in self.names:
            k = self.after[self.names[name]]
            if k is None:
                raise SystemExit(f"{i.where}: {i.text}: {name} isn't code")
            return k, None
        if name in self.r.natives:
            return None, name
        if name in self.r.equs or re.fullmatch(r'\d+', name):
            return None, name
        raise SystemExit(f"{i.where}: {i.text}: there's no {name}")

    def graph(self):
        self.taken = set()              # code whose address somebody has
        for k, i in enumerate(self.items):
            vals = i.args if i.kind == 'raw' and '.word' in i.text else \
                [a[1] for a in i.args if isinstance(a, tuple) and a[0] == 'imm'] if i.kind == 'ins' and i.op == 'ld' else ()
            for v in vals:
                for w in re.findall(r'[a-z_]\w*', v):
                    if w in self.names and self.after[self.names[w]] is not None and self.isolated(self.names[w]):
                        self.taken.add(self.after[self.names[w]])
            if i.kind != 'ins':
                continue
            nxt = self.after[k + 1]
            a = i.args
            if i.op in ('jr', 'jp', 'djnz', 'call'):
                t = a[-1]
                if t == '(hl)':
                    i.succ, i.extern = [], '*'
                    continue
                to, ext = self.target(i, t)
                if i.op == 'call':
                    i.call, i.extern = to, ext
                    i.succ = [nxt]
                else:
                    i.succ = [to] if to is not None else []
                    i.extern = ext
                    if len(a) == 2 or i.op == 'djnz':
                        i.succ.append(nxt)
            elif i.op == 'ret':
                i.succ = [nxt] if a else []
            else:
                i.succ = [nxt]
            if None in i.succ:
                raise SystemExit(f"{i.where}: {i.text}: and then it runs into something that isn't code")
        self.code = [k for k, i in enumerate(self.items) if i.kind == 'ins']
        for k in self.code:             # somewhere to come back to, put on the stack: a 6502 goes back to the byte after that
            i, j = self.items[k], self.items[min(k + 1, len(self.items) - 1)]
            if i.op == 'ld' and j.kind == 'ins' and j.op == 'push' and j.args == i.args[:1] and isinstance(i.args[1], tuple) and \
                    i.args[1][0] == 'imm' and i.args[1][1] in self.names and self.isolated(self.names[i.args[1][1]]):
                i.args[1] = ('imm', f'({i.args[1][1]}-1)')
        self.members()

    def isolated(self, k):
        """Is what's at this label code, and not data?"""
        for j in range(k, len(self.items)):
            i = self.items[j]
            if i.kind == 'ins':
                return True
            if i.kind == 'raw' and re.search(r'\.(byte|word|fill|binary)', i.text):
                return False
        return False

    def members(self):
        """For each routine that's called, which returns end it; and for each return, where it goes back to."""
        entries = {i.call for i in (self.items[k] for k in self.code) if i.call is not None} | self.taken
        self.rets = {}
        for e in entries:
            seen, todo, rets = {e}, [e], []
            while todo:
                k = todo.pop()
                i = self.items[k]
                if i.op == 'ret':
                    rets.append(k)
                if i.op in ('jp', 'jr') and i.extern:
                    rets.append(k)
                for s in i.succ:
                    if s not in seen:
                        seen.add(s)
                        todo.append(s)
            self.rets[e] = rets
        self.back = {}                  # return -> what's run after it
        for k in self.code:
            i = self.items[k]
            if i.op == 'call' and i.call is not None:
                for r in self.rets[i.call]:
                    self.back.setdefault(r, set()).add(i.succ[0])
        self.unknown = {r for e in self.taken for r in self.rets[e]}    # returns to who knows where
        self.preds = {}
        for k in self.code:
            for s in self.items[k].succ:
                self.preds.setdefault(s, set()).add(k)

    def stack(self):
        """Which pop belongs to which push; and which pushes of AF have to take the flags with them."""
        self.pops = {}
        for k in self.code:
            i = self.items[k]
            if i.op != 'push' or i.args[0] != 'af':
                continue
            seen, todo, found = set(), [(s, 1) for s in i.succ], set()
            while todo:
                n, depth = todo.pop()
                if (n, depth) in seen:
                    continue
                seen.add((n, depth))
                j = self.items[n]
                if j.op == 'push':
                    depth += 1
                elif j.op == 'pop':
                    depth -= 1
                    if not depth:
                        if j.args[0] != 'af':
                            raise SystemExit(f"{j.where}: that's an AF it pops")
                        found.add(n)
                        continue
                for s in j.succ:
                    todo.append((s, depth))
            self.pops[k] = found
        groups = []
        for k, f in self.pops.items():
            mine = [g for g in groups if g[1] & f]
            g = ({k}, set(f))
            for o in mine:
                groups.remove(o)
                g[0].update(o[0])
                g[1].update(o[1])
            groups.append(g)
        self.groups = groups

    def liveness(self):
        for k in self.code:
            i = self.items[k]
            i.use, i.defs = effects(i)
        before = {k: 0 for k in self.code}
        rback = {}
        for r, s in self.back.items():
            for t in s:
                rback.setdefault(t, set()).add(r)
        callers = {}
        for k in self.code:
            i = self.items[k]
            if i.call is not None:
                callers.setdefault(i.call, set()).add(k)
        todo = set(self.code)
        while todo:
            k = todo.pop()
            i = self.items[k]
            out = 0
            if i.op == 'ret':
                for b in self.back.get(k, ()):
                    out |= before[b]
                if k in self.unknown or k not in self.back:
                    out |= ALL & ~FLAGS
                if i.succ:
                    out |= before[i.succ[0]]
            elif i.op == 'call':
                out = before[i.succ[0]]
                i.live = out
                through = before[i.call] if i.call is not None else out & ~self.gives(i.extern) | self.uses(i.extern)
                new = through | i.use | (out if len(i.args) == 2 else 0)
                self.set(before, k, new, todo, rback, callers)
                continue
            else:
                for s in i.succ:
                    out |= before[s]
                if i.extern:
                    out |= ALL & ~FLAGS if i.extern == '*' else self.uses(i.extern)
                    for b in self.back.get(k, ()):
                        out |= before[b] & ~self.gives(i.extern)
                    if k in self.unknown or k not in self.back:
                        out |= ALL & ~FLAGS
            i.live = out
            self.set(before, k, out & ~i.defs | i.use, todo, rback, callers)
        self.before = before

    def set(self, before, k, new, todo, rback, callers):
        if new != before[k]:
            before[k] = new
            todo.update(self.preds.get(k, ()))
            todo.update(rback.get(k, ()))
            todo.update(callers.get(k, ()))
            # (a call that goes on here)
            todo.update(p for p in self.preds.get(k, ()))

    def uses(self, name):
        if name in self.r.natives:
            return self.r.natives[name][0]
        return ALL & ~FLAGS

    def gives(self, name):
        g = self.r.natives.get(name, (0, ''))[1].split()
        m = 0
        for x in g:
            m |= {'z': FZ, 'cy': FC, 's': FS, 'nc': FC}.get(x) or bits([x])
        return m

    # -------------------------------------------------------- the carry
    def carry_kind(self, k):
        """How a thing that sets the carry leaves it: 'z' as a Z80's, 'i' the other way round, 0 or 1 if it's always that."""
        i = self.items[k]
        if i.op == 'call':
            return 'z'
        if i.op in ('and', 'or', 'xor'):
            return 0
        if i.op == 'scf':
            return 1
        if i.op == 'sub' and i.args[-1] == 'a':
            return 0
        if i.op in ('sub', 'cp', 'sbc', 'neg'):
            return 'i'
        if i.op == 'ccf':
            return 'i'
        return 'z'

    def carry(self):
        """Where each carry comes from; and those that have to be put right, because they're read together with others."""
        into = {k: frozenset() for k in self.code}
        ext = {}
        callers_of_ret = self.back
        todo = set(self.code)
        cb = {}
        for k in self.code:
            i = self.items[k]
            if i.call is not None:
                cb.setdefault(i.call, set()).add(k)
        while todo:
            k = todo.pop()
            i = self.items[k]
            inn = into[k]
            if i.op == 'call':
                if i.call is not None:
                    self.flow(into, i.call, inn, todo)
                    out = inn if len(i.args) == 2 else frozenset()
                else:
                    out = frozenset([k]) if self.gives(i.extern) & FC else inn
                    if len(i.args) == 2:
                        out |= inn
                self.flow(into, i.succ[0], out, todo)
                continue
            out = frozenset([k]) if i.defs & FC and not (i.op == 'pop') else inn
            if i.op == 'pop' and i.flagged:
                out = frozenset([k])
            if i.op == 'ret' or i.extern:
                for b in callers_of_ret.get(k, ()):
                    self.flow(into, b, frozenset([k]) if i.extern and self.gives(i.extern) & FC else out, todo)
            for s in i.succ:
                self.flow(into, s, out, todo)
        self.into = into

    @staticmethod
    def flow(into, k, what, todo):
        if not what <= into[k]:
            into[k] = into[k] | what
            todo.add(k)

    def settle(self):
        while True:
            again = False
            for k in self.code:
                i = self.items[k]
                need = i.use & FC or i.op == 'push' and i.flagged
                if not need or not self.into[k]:
                    continue
                kinds = {self.kind(d) for d in self.into[k]}
                strict = i.op == 'push' or i.op == 'ccf' or (i.op in ('jr', 'jp', 'call') and i.extern and i.use & FC == 0)
                if len(kinds) > 1 or strict and kinds != {'z'}:
                    for d in self.into[k]:
                        if self.kind(d) != 'z':
                            self.items[d].fix = True
                            again = True
            if not again:
                return

    def kind(self, d):
        i = self.items[d]
        return 'z' if i.fix or i.op == 'pop' else self.carry_kind(d)

    def carry_in(self, k):
        kinds = {self.kind(d) for d in self.into[k]}
        if not kinds:
            return 0                    # (nobody's ever set it)
        assert len(kinds) == 1, self.items[k].where
        return kinds.pop()

    def analyse(self):
        self.stack()
        for i in (self.items[k] for k in self.code):
            i.flagged = False
        while True:
            self.liveness()
            more = False
            for pushes, pops in self.groups:
                if any(self.items[p].live & FLAGS for p in pops) and not self.items[next(iter(pushes))].flagged:
                    for x in pushes | pops:
                        self.items[x].flagged = True
                    more = True
            if not more:
                break
        self.carry()
        self.settle()


# ------------------------------------------------------------------------------------------------ writing
NO_NZ = {'sta', 'stx', 'sty', 'clc', 'sec', 'sei', 'cli', 'cld', 'sed', 'jmp', 'beq', 'bne', 'bcc', 'bcs', 'bmi', 'bpl', 'pha', 'php',
         'nop', 'rts'}
HITS_C = {'adc', 'sbc', 'cmp', 'cpx', 'cpy', 'asl', 'lsr', 'rol', 'ror', 'clc', 'sec'}
OP = {'add': 'adc', 'adc': 'adc', 'sub': 'sbc', 'sbc': 'sbc', 'and': 'and', 'or': 'ora', 'xor': 'eor', 'cp': 'cmp'}


class Writer:
    def __init__(self, prog):
        self.p = prog
        self.out = []
        self.n = 0
        self.reset()

    def reset(self):
        self.y = None                   # what's in Y, if it's known
        self.nz = None                  # 'a': N and Z say what's in A
        self.at = {}                    # pairs that are known: 'hl' -> an expression
        self.off = {'hl': 0}            # how far HL should be past where its two bytes point

    def fresh(self):
        self.n += 1
        return f'z_{self.n}'

    def run(self):
        items = self.p.items
        k = 0
        while k < len(items):
            i = items[k]
            if i.kind == 'raw':
                self.flush_all(None)
                self.reset()
                self.out.append(i.text)
            elif i.kind == 'label':
                self.out.append(f'{i.op}:')
                self.reset()
            else:
                k += self.instruction(k)
                continue
            k += 1
        return '\n'.join(self.out) + '\n'

    def flush_all(self, live):
        assert not self.off['hl'], "HL's still on its way"

    # ------------------------------------------------ helpers: they give lists of lines
    def hl(self, live):
        """Lines that bring HL up to date (kills Z and N)."""
        n, self.off['hl'] = self.off['hl'], 0
        if n and 'hl' in self.at:
            self.at['hl'] += f'+{n}'
        if not n or not live & PB['hl']:
            return []
        if n <= 3 or live & (BIT['a'] | FC):
            out = []
            for _ in range(n):
                f = self.fresh()
                out += ['inc zl', f'bne {f}', 'inc zh', f'{f}:']
            return out
        f = self.fresh()
        return ['lda zl', 'clc', f'adc #{n}', 'sta zl', f'bcc {f}', 'inc zh', f'{f}:']

    def ldy(self, v):
        if self.y == v:
            return []
        out = ['iny'] if isinstance(self.y, int) and isinstance(v, int) and v == self.y + 1 else [f'ldy #{v}']
        self.y = v
        return out

    def mem(self, a):
        """-> (lines first, operand) for what's at (hl), (de), (bc), (ix+d), (nn)."""
        if isinstance(a, tuple):
            if a[0] == 'mem':
                b = self.bare(a[1])
                return [], '0+' + b if b.startswith('(') else b
            if a[0] in self.at:
                return [], f'{self.at[a[0]]}+{a[1]}'
            v = int(a[1]) if re.fullmatch(r'\d+', a[1]) else a[1]
            return self.ldy(v), f'(z{a[0]}l),y'
        p = a[1:3]
        off = self.off['hl'] if p == 'hl' else 0
        if p in self.at:
            return [], f'{self.at[p]}+{off}' if off else self.at[p]
        return self.ldy(off), f'(z{p[1]}),y'

    def src(self, a):
        """The operand of anything that goes with A."""
        if isinstance(a, tuple) and a[0] == 'imm':
            return [], '#' + self.low(a[1])
        if a in R8:
            return [], 'z' + a
        return self.mem(a)

    @staticmethod
    def bare(v):
        while v.startswith('(') and Reader.closed(v):
            v = v[1:-1]
        return v

    @staticmethod
    def low(v):
        return v if re.fullmatch(r'\d+', v) and int(v) < 256 else f'<({Writer.bare(v)})'

    @staticmethod
    def high(v):
        return str(int(v) >> 8 & 255) if re.fullmatch(r'\d+', v) else f'>({Writer.bare(v)})'

    # ------------------------------------------------ an instruction
    def instruction(self, k):
        i, items = self.p.items[k], self.p.items
        live, took = i.live, 1
        half = None
        if i.op == 'ld' and i.args[1] == '(hl)' and i.args[0] in ('h', 'l') and not live & BIT['l' if i.args[0] == 'h' else 'h']:
            half = True
        reads_hl = i.use & PB['hl'] and '(hl)' not in i.args and not (i.op in ('inc', 'dec') and i.args[0] == 'hl') and i.op not in ('call', 'ret')
        lines = []
        if self.off['hl'] and not half and (reads_hl or i.defs & PB['hl'] and not (i.op in ('inc', 'dec') and i.args[0] == 'hl')
                               or i.op in ('call', 'ret', 'jr', 'jp', 'djnz') or i.op == 'pop'):
            if i.defs & PB['hl'] and not i.use & PB['hl'] and i.defs & PB['hl'] == PB['hl'] and i.op != 'call':
                self.off['hl'] = 0
            elif not (i.op in ('inc', 'dec') and i.args[0] == 'hl'):
                need = self.p.before[k] | (live if i.op != 'ret' else live)
                if i.op == 'call':
                    need |= live
                lines += self.keep(self.hl(need), self.p.before[k] & ~PB['hl'], k)
                self.nz = None if lines else self.nz
        body = getattr(self, 'op_' + i.op)(k, i, live)
        if isinstance(body, tuple):
            body, took = body
        last = items[k + took - 1] if took > 1 else i
        lines += body
        if half:
            self.off['hl'] = 0
        for r, bit_ in PB.items():      # what's known of the pairs
            if (i.defs | last.defs) & bit_ and not getattr(self, 'kept', None) == r:
                self.at.pop(r, None)
        self.kept = None
        if i.op == 'call':
            self.at, self.y, self.nz = {}, None, None
        # (nothing that's kept on the stack for a moment may be mixed up with what's put there for longer)
        assert not ('php' in lines and 'plp' in lines and i.op in ('push', 'pop') and not i.flagged and 'sta zf' not in lines), i.where
        # the next thing's a label: whatever's still on its way has to be there
        nx = items[k + took] if k + took < len(items) else None
        if self.off['hl'] and (nx is None or nx.kind != 'ins'):
            tail = self.keep(self.hl(live), live & ~PB['hl'], k)
            lines += tail
            if tail:
                self.nz = None
        self.out.append(f'; {i.text}' + ''.join(' : ' + items[k + j].text for j in range(1, took)) + (f'   ({i.where})' if took else ''))
        self.out += [x if x.endswith(':') else '        ' + x for x in lines]
        return took

    def keep(self, lines, live, k, sets=0):
        """`lines`, and whatever flags are still wanted after them as they were."""
        if not lines:
            return lines
        ops = [x.split()[0] for x in lines if not x.endswith(':')]
        hurts_z = live & (FZ | FS) & ~sets and any(o not in NO_NZ for o in ops)
        hurts_c = live & FC & ~sets and any(o in HITS_C for o in ops)
        if not hurts_z and not hurts_c:
            return lines
        if sets & FLAGS:
            raise SystemExit(f"{self.p.items[k].where}: {self.p.items[k].text}: one flag's new and the other's to be kept: {lines}")
        return ['php'] + lines + ['plp']

    def save_a(self, body, live, sets_flags=False):
        """body, with A as it was after it if that matters."""
        if not live & BIT['a']:
            self.nz = None
            return body
        if any(re.match(r'(ldx|stx|tax|txa|inx|dex)\b', x) for x in body):
            tail = ['lda zt']
            head = ['sta zt']
        else:
            head, tail = ['tax'], ['txa']
        if sets_flags and live & FLAGS:
            tail = ['php'] + ['lda zt'] + ['plp']
            head = ['sta zt']
            self.nz = None
        else:
            self.nz = 'a'
        return head + body + tail

    def done(self, k, body, live, sets=0):
        return self.keep(body, live, k, sets)

    # ---- loads
    def op_ld(self, k, i, live):
        d, s = i.args
        if not isinstance(d, tuple) and d in R8 | set(PAIRS) and not live & src_use(d):
            return []                                           # nobody'll look
        if d in PAIRS:
            return self.ld_pair(k, d, s, live)
        if s in PAIRS:
            return self.store_pair(k, d, s, live)
        if d == 'a':
            pre, op = self.src(s)
            self.nz = 'a'
            return self.done(k, pre + [f'lda {op}'], live)
        if d in R8:
            if s == 'a':
                return [f'sta z{d}']
            if isinstance(s, tuple) and s[0] == 'imm' or s in R8:
                op = '#' + self.low(s[1]) if isinstance(s, tuple) else 'z' + s
                if not live & BIT['a'] and s in R8:
                    self.nz = 'a'
                    return self.done(k, [f'lda {op}', f'sta z{d}'], live)
                self.nz = None
                return self.done(k, [f'ldx {op}', f'stx z{d}'], live)
            pre, op = self.mem(s)
            if not op.endswith(',y') and live & BIT['a']:
                self.nz = None
                return self.done(k, pre + [f'ldx {op}', f'stx z{d}'], live)
            return self.done(k, self.save_a(pre + [f'lda {op}', f'sta z{d}'], live), live)
        # to memory
        pre, op = self.mem(d)
        if s == 'a':
            if pre:
                self.nz = None
            return self.done(k, pre + [f'sta {op}'], live)
        val = '#' + self.low(s[1]) if isinstance(s, tuple) else 'z' + s
        if not op.endswith(',y'):
            self.nz = None
            return self.done(k, pre + [f'ldx {val}', f'stx {op}'], live)
        return self.done(k, self.save_a(pre + [f'lda {val}', f'sta {op}'], live), live)

    def ld_pair(self, k, d, s, live):
        hi, lo = PAIRS[d]
        self.kept = None
        if isinstance(s, tuple) and s[0] == 'imm':
            out = []
            a, b = self.low(s[1]), self.high(s[1])
            wants = self.needed(k, d)
            if wants:
                if live & BIT[lo]:
                    out += [f'ldx #{a}', f'stx z{lo}']
                if live & BIT[hi]:
                    out += ([] if a == b and live & BIT[lo] else [f'ldx #{b}']) + [f'stx z{hi}']
            if live & PB[d] == PB[d]:
                self.at[d] = self.bare(s[1])
                if self.at[d].startswith('('):
                    self.at[d] = '0+' + self.at[d]
                self.kept = d
            if out:
                self.nz = None
            return self.done(k, out, live)
        out = []
        if s in PAIRS:
            h2, l2 = PAIRS[s]
            if d == s:
                return []
            for x, y in ((lo, l2), (hi, h2)):
                if live & BIT[x]:
                    out += [f'ldx z{y}', f'stx z{x}']
        else:
            m = self.mem(s)[1]
            if live & BIT[lo]:
                out += [f'ldx {m}', f'stx z{lo}']
            if live & BIT[hi]:
                out += [f'ldx {m}+1', f'stx z{hi}']
        self.nz = None
        return self.done(k, out, live)

    def needed(self, k, d):
        """Is a pair that's known looked at in any way other than (hl) before it's changed? Only what follows in a straight
        line can do without the two bytes."""
        items, j, off = self.p.items, k + 1, 0
        while j < len(items) and items[j].kind == 'ins':
            i = items[j]
            if i.op in ('jr', 'jp', 'djnz', 'call', 'ret'):
                if i.op in ('call', 'ret') and not i.args[1:]:
                    return bool(self.p.before[j] & PB[d])
                if i.op == 'ret':
                    return True
                if i.op == 'call':
                    return True
                return bool(self.p.before[j] & PB[d])
            wide = [a for a in i.args if a == f'({d})' or isinstance(a, tuple) and a[0] == d]
            if i.op == 'add' and i.args[1] == d and i.args[0] != d or i.op == 'ld' and isinstance(i.args[0], tuple) and i.args[1] == d and not off:
                wide = True                                     # (as a number, then)
            plain = i.use & PB[d] and not wide
            if i.op in ('ldir', 'lddr', 'cpir', 'push') or i.op == 'ex':
                plain = i.use & PB[d]
            if plain:
                if i.op == 'inc' and i.args[0] == d == 'hl':
                    off += 1
                    j += 1
                    continue
                return True
            if i.defs & PB[d]:
                return i.defs & PB[d] != PB[d] or False
            if not i.live & PB[d]:
                return False
            j += 1
        return bool(self.p.items[j - 1].live & PB[d])

    def store_pair(self, k, d, s, live):
        assert isinstance(d, tuple), self.p.items[k].where
        hi, lo = PAIRS[s]
        self.nz = None
        m = self.mem(d)[1]
        if s in self.at and re.fullmatch(r'[\w+()\-*]+', self.at[s]):
            v = self.at[s]
            a, b = f'<({v})', f'>({v})'
            return self.done(k, [f'ldx #{a}', f'stx {m}', f'ldx #{b}', f'stx {m}+1'], live)
        return self.done(k, [f'ldx z{lo}', f'stx {m}', f'ldx z{hi}', f'stx {m}+1'], live)

    # ---- sums
    def carry_for(self, k, want):
        """Lines that make the 6502's carry 'z' or 'i'."""
        got = self.p.carry_in(k)
        if got in (0, 1):
            return ['sec' if (got == 1) == (want == 'z') else 'clc']
        if got == want:
            return []
        return ['rol a', 'eor #1', 'ror a']                     # the other way round, and A as it was

    def alu(self, k, i, live):
        op, s = i.op, i.args[-1]
        self.fixed = False
        if s == 'a':
            if op in ('or', 'and', 'cp'):
                if op == 'cp':
                    return ['cmp #0' if False else 'ora #0'] if False else self.set_known(k, live)
                if not live & (FZ | FS) or self.nz == 'a':
                    out = []
                else:
                    out = ['ora #0']
                self.nz = 'a'
                return out + self.fix(k, i, live)
            if op in ('xor', 'sub'):
                if not live & (BIT['a'] | FZ | FS):
                    return self.fix(k, i, live)
                self.nz = 'a'
                return ['lda #0'] + self.fix(k, i, live)
            if op == 'add':
                self.nz = 'a'
                return ['asl a'] + self.fix(k, i, live)
            if op == 'sbc':
                self.nz = 'a'
                return self.carry_for(k, 'i') + ['lda #0', 'sbc #0'] + self.fix(k, i, live)
            if op == 'adc':
                self.nz = 'a'
                return self.carry_for(k, 'z') + ['rol a'] + self.fix(k, i, live)
        pre, opnd = self.src(s)
        head = []
        if op == 'add':
            head = ['clc']
        elif op == 'sub':
            head = ['sec']
        elif op == 'adc':
            head = self.carry_for(k, 'z')
        elif op == 'sbc':
            head = self.carry_for(k, 'i')
        if op in ('and', 'or', 'xor') and not live & (BIT['a'] | FZ | FS):
            return self.fix(k, i, live)
        self.nz = None if op == 'cp' else 'a'
        if op == 'cp' and opnd == '#0' and not live & FC and self.nz_is_a():
            return []
        return head[:0] + pre + head + [f'{OP[op]} {opnd}'] + self.fix(k, i, live)

    def nz_is_a(self):
        return False

    def set_known(self, k, live):                               # cp a
        return self.save_a(['lda #0'], live & BIT['a'], True) if live & BIT['a'] else ['lda #0']

    def fix(self, k, i, live):
        """Its carry, as a Z80 would have it, if somebody's asked."""
        if not i.fix or not live & FC:
            return []
        kind = self.p.carry_kind(k)
        if kind in (0, 1):
            return ['sec' if kind else 'clc']
        if kind == 'z':
            return []
        if live & (FZ | FS):
            f, g = self.fresh(), self.fresh()                   # (Z stays right if it's put back from A or from what it was)
            self.nz = None
            return ['php', 'sta zt', 'pla', 'eor #1', 'pha', 'lda zt', 'plp'] if f and g else []
        self.nz = None
        if not live & BIT['a']:
            return ['lda #0', 'rol a', 'eor #1', 'lsr a']
        return ['rol a', 'eor #1', 'ror a']

    def op_alu8(self, k, i, live):
        items = self.p.items
        nx = items[k + 1] if k + 1 < len(items) else None
        if nx is not None and nx.kind == 'ins' and nx.op == 'daa':
            assert i.op in ('add', 'adc'), i.where
            s = i.args[-1]
            head = ['clc'] if i.op == 'add' else self.carry_for(k, 'z')
            if s == 'a':
                pre, op = ['sta zt'], 'zt'
            else:
                pre, op = self.src(s)
            out = pre + head + ['sed', f'adc {op}', 'cld']
            if nx.live & (FZ | FS):
                out.append('tax')
            self.nz = None
            return self.done(k, out, nx.live, FLAGS), 2
        return self.alu(k, i, live)

    def op_add(self, k, i, live):
        d = i.args[0]
        if d in PAIRS and len(i.args) == 2:
            s = i.args[1]
            (h1, l1), (h2, l2) = PAIRS[d], PAIRS[s]
            if not live & (PB[d] | FC):
                return []
            if d == s:
                self.nz = None
                return self.done(k, [f'asl z{l1}', f'rol z{h1}'], live, FC)
            known = s in self.at and self.at[s]
            lo, hi = (f'#<({known})', f'#>({known})') if known else (f'z{l2}', f'z{h2}')
            body = ['clc', f'lda z{l1}', f'adc {lo}', f'sta z{l1}', f'lda z{h1}', f'adc {hi}', f'sta z{h1}']
            return self.done(k, self.save_a(body, live), live, FC)
        return self.op_alu8(k, i, live)

    def op_adc(self, k, i, live):
        assert i.args[0] not in PAIRS, i.where
        return self.op_alu8(k, i, live)

    def op_sbc(self, k, i, live):
        d = i.args[0]
        if d in PAIRS:
            (h1, l1), (h2, l2) = PAIRS[d], PAIRS[i.args[1]]
            head = self.carry_for(k, 'i')
            body = [f'lda z{l1}', f'sbc z{l2}', f'sta z{l1}', f'lda z{h1}', f'sbc z{h2}', f'sta z{h1}']
            if live & FZ:
                body.append(f'ora z{l1}')
            if len(head) > 1 and live & BIT['a']:
                head = ['sta zt'] + head
                body += ['php', 'lda zt', 'plp']
                self.nz = None
                return self.done(k, head + body, live, FLAGS) + self.fix(k, i, live)
            return self.done(k, self.save_a(head + body, live, True), live, FLAGS) + self.fix(k, i, live)
        return self.alu(k, i, live)

    op_sub = op_and = op_or = op_xor = op_cp = op_alu8

    def step(self, k, i, live, up):
        a = i.args[0]
        if a in PAIRS:
            hi, lo = PAIRS[a]
            if not live & PB[a]:
                return []
            if a == 'hl' and not up and self.off['hl']:
                self.off['hl'] -= 1
                self.kept = 'hl'
                return []
            if a == 'hl' and up and self.off['hl'] < 120:
                self.off['hl'] += 1
                self.kept = 'hl'
                return []
            f = self.fresh()
            self.nz = None
            if up:
                return self.done(k, [f'inc z{lo}', f'bne {f}', f'inc z{hi}', f'{f}:'], live)
            self.nz = None
            return self.done(k, [f'ldx z{lo}', f'bne {f}', f'dec z{hi}', f'{f}:', f'dec z{lo}'], live)
        if a == 'a':
            self.nz = 'a'
            if not live & FC:
                return ['clc', 'adc #1'] if up else ['sec', 'sbc #1']
            return ['tax', 'inx' if up else 'dex', 'txa']
        self.nz = None
        op = 'inc' if up else 'dec'
        if a in R8:
            if not live & (BIT[a] | FZ | FS):
                return []
            return [f'{op} z{a}']
        pre, opnd = self.mem(a)
        if not opnd.endswith(',y'):
            return pre + [f'{op} {opnd}']
        body = pre + [f'lda {opnd}'] + ((['clc', 'adc #1'] if up else ['sec', 'sbc #1']) if not live & FC else
                                        ['tax', 'inx' if up else 'dex', 'txa']) + [f'sta {opnd}']
        return self.save_a(body, live, True)

    def op_inc(self, k, i, live):
        return self.step(k, i, live, True)

    def op_dec(self, k, i, live):
        return self.step(k, i, live, False)

    # ---- bits
    def turns(self, k):
        """How many the same as this one in a row, and what's after them."""
        items, n = self.p.items, 1
        while items[k + n].kind == 'ins' and items[k + n].op == items[k].op:
            n += 1
        return n, items[k + n]

    def op_rrca(self, k, i, live):
        n, nx = self.turns(k)
        self.nz = None
        if nx.kind == 'ins' and nx.op == 'and' and isinstance(nx.args[-1], tuple) and nx.args[-1][0] == 'imm':
            m = nx.args[-1][1]
            if m.isdigit() and not int(m) & (0xFF00 >> n) & 0xFF and not nx.fix:
                self.nz = 'a'
                rest = [] if int(m) == 0xFF >> n else [f'and #{m}']
                return ['lsr a'] * n + rest, n + 1
        if n == 4 and not self.p.items[k + 3].live & FC:
            return self.done(k, ['asl a', 'adc #$80', 'rol a', 'asl a', 'adc #$80', 'rol a'], self.p.items[k + 3].live, FC), 4
        f = self.fresh()
        return self.done(k, ['lsr a', f'bcc {f}', 'ora #$80', f'{f}:'], live, FC)

    def op_rlca(self, k, i, live):
        n, nx = self.turns(k)
        self.nz = None
        if nx.kind == 'ins' and nx.op == 'and' and isinstance(nx.args[-1], tuple) and nx.args[-1][0] == 'imm':
            m = nx.args[-1][1]
            if m.isdigit() and not int(m) & ((1 << n) - 1) and not nx.fix:
                self.nz = 'a'
                return ['asl a'] * n + [f'and #{m}'], n + 1
        return self.done(k, ['cmp #$80', 'rol a'], live, FC)

    def op_rla(self, k, i, live):
        self.nz = None
        return self.done(k, self.carry_for(k, 'z') + ['rol a'], live, FC)

    def op_rra(self, k, i, live):
        self.nz = None
        return self.done(k, self.carry_for(k, 'z') + ['ror a'], live, FC)

    def shift(self, k, i, live, op, a_too=None):
        a = i.args[0]
        self.nz = 'a' if a == 'a' else None
        return [f"{op} {'a' if a == 'a' else 'z' + a}"]

    def op_srl(self, k, i, live):
        return self.shift(k, i, live, 'lsr')

    def op_sla(self, k, i, live):
        return self.shift(k, i, live, 'asl')

    def op_rl(self, k, i, live):
        return self.with_carry(k, i, live, 'rol')

    def op_rr(self, k, i, live):
        return self.with_carry(k, i, live, 'ror')

    def with_carry(self, k, i, live, op):
        head = self.carry_for(k, 'z')
        if len(head) > 1 and i.args[0] != 'a' and False:
            pass
        return head + self.shift(k, i, live, op)

    def op_sra(self, k, i, live):
        if i.args[0] == 'a':
            self.nz = 'a'
            return ['cmp #$80', 'ror a']
        assert not live & BIT['a'], i.where
        r = i.args[0]
        self.nz = None
        return [f'lda z{r}', 'cmp #$80', f'ror z{r}']

    def op_rrc(self, k, i, live):
        r = i.args[0]
        self.nz = None
        return self.save_a([f'lda z{r}', 'lsr a', f'ror z{r}'], live, True)

    def op_bit(self, k, i, live):
        n, a = int(i.args[0][1]), i.args[1]
        nx = self.p.items[k + 1]
        mask = 1 << n
        if not live & (FZ | FS):
            return []
        if n == 7 and nx.kind == 'ins' and nx.op in ('jr', 'jp', 'ret', 'call') and nx.args and nx.args[0] in ('z', 'nz') and \
                not nx.live & (FZ | FS):
            out = []                                            # it's in N
            if a == 'a':
                if self.nz != 'a':
                    out = ['ora #0']
            elif a in R8:
                out = [f'ldx z{a}']
            else:
                pre, op = self.mem(a)
                out = pre + ([f'ldx {op}'] if not op.endswith(',y') else self.save_a([f'lda {op}'], live, True))
            self.bit7 = True
            self.nz = None if a != 'a' else 'a'
            return self.done(k, out, live, FZ | FS)
        self.nz = None
        if a == 'a':
            if not live & BIT['a']:
                self.nz = 'a'
                return [f'and #{mask}']
            return [f'bit z_bits+{n}']
        if a in R8:
            if not live & BIT['a']:
                return [f'lda #{mask}', f'bit z{a}']
            return ['sta zt', f'lda z{a}', f'and #{mask}', 'php', 'lda zt', 'plp']
        pre, op = self.mem(a)
        return self.save_a(pre + [f'lda {op}', f'and #{mask}'], live, True)

    bit7 = False

    def setres(self, k, i, live, on):
        n, a = int(i.args[0][1]), i.args[1]
        m = f'ora #{1 << n}' if on else f'and #{255 - (1 << n)}'
        if a == 'a':
            self.nz = 'a'
            return self.done(k, [m], live)
        pre, op = self.src(a)
        return self.done(k, self.save_a(pre + [f'lda {op}', m, f'sta {op}'], live), live)

    def op_set(self, k, i, live):
        return self.setres(k, i, live, True)

    def op_res(self, k, i, live):
        return self.setres(k, i, live, False)

    def op_cpl(self, k, i, live):
        self.nz = 'a'
        return self.done(k, ['eor #$ff'], live)

    def op_neg(self, k, i, live):
        self.nz = 'a'
        return ['eor #$ff', 'clc', 'adc #1'] + self.fix(k, i, live)

    def op_scf(self, k, i, live):
        return ['sec'] if i.fix else []

    def op_ccf(self, k, i, live):
        return self.fix(k, i, live)

    def op_daa(self, k, i, live):
        raise SystemExit(f"{i.where}: a DAA that isn't after an addition")

    # ---- moves
    def op_ex(self, k, i, live):
        assert i.args == ['de', 'hl'], i.where
        out = []
        for a, b in (('l', 'e'), ('h', 'd')):
            if live & BIT[a] and live & BIT[b]:
                out += [f'ldx z{a}', f'ldy z{b}', f'sty z{a}', f'stx z{b}']
                self.y = None
            elif live & BIT[a]:
                out += [f'ldx z{b}', f'stx z{a}']
            elif live & BIT[b]:
                out += [f'ldx z{a}', f'stx z{b}']
        self.nz = None
        return self.done(k, out, live)

    def op_push(self, k, i, live):
        r = i.args[0]
        if r == 'af':
            if not i.flagged:
                return ['pha']
            if self.p.into[k]:
                assert self.p.carry_in(k) == 'z', i.where
            return ['php', 'pha']
        hi, lo = PAIRS[r]
        return self.stacked([f'lda z{hi}', 'pha', f'lda z{lo}', 'pha'], live)

    def stacked(self, body, live):
        """Something that leaves the stack other than it was: so the flags can't be kept there meanwhile."""
        if not live & FLAGS or not live & (FZ | FS):
            return self.save_a(body, live)                      # (none of it does anything to the carry)
        self.nz = None
        if live & BIT['a']:
            return ['php', 'sta zt', 'pla', 'sta zf'] + body + ['lda zf', 'pha', 'lda zt', 'plp']
        return ['php', 'pla', 'sta zf'] + body + ['lda zf', 'pha', 'plp']

    def odd(self, i):
        raise SystemExit(f"{i.where}: {i.text}: with flags to be kept")

    def op_pop(self, k, i, live):
        r = i.args[0]
        if r == 'af':
            self.nz = 'a' if not i.flagged else None
            return ['pla', 'plp'] if i.flagged else self.stacked(['pla'], live & ~BIT['a']) if not live & (FZ | FS) else self.odd(i)
        hi, lo = PAIRS[r]
        body = ['pla', f'sta z{lo}', 'pla', f'sta z{hi}'] if live & PB[r] else ['pla', 'pla']
        return self.stacked(body, live)

    def block(self, k, live, name):
        self.y = self.nz = None
        return self.done(k, [f'jsr {name}'], live & ~FC | (live & FC))

    def op_ldir(self, k, i, live):
        return self.block(k, live, 'z_ldir')

    def op_lddr(self, k, i, live):
        return self.block(k, live, 'z_lddr')

    def op_cpir(self, k, i, live):
        assert not live & (FZ | FS), i.where
        return self.block(k, live, 'z_cpir')

    def op_di(self, k, i, live):
        return ['sei']

    def op_ei(self, k, i, live):
        return ['cli']

    def op_nop(self, k, i, live):
        return ['nop']

    # ---- going places
    def branch(self, k, cond):
        """-> the 6502 branches (any of them) taken when cond's true; or True, or False."""
        if cond in ('c', 'nc'):
            kind = self.p.carry_in(k)
            if kind in (0, 1):
                return (kind == 1) == (cond == 'c')
            return 'bcs' if (kind == 'z') == (cond == 'c') else 'bcc'
        if cond in ('z', 'nz'):
            if self.bit7:
                self.bit7 = False
                return 'bpl' if cond == 'z' else 'bmi'
            return 'beq' if cond == 'z' else 'bne'
        return 'bmi' if cond == 'm' else 'bpl'

    NOT = {'beq': 'bne', 'bne': 'beq', 'bcs': 'bcc', 'bcc': 'bcs', 'bmi': 'bpl', 'bpl': 'bmi'}

    def goto(self, k, i, live):
        t = i.args[-1]
        if t == '(hl)':
            return ['jmp (zl)']
        if len(i.args) == 1:
            return [f'jmp {t[1]}']
        b = self.branch(k, i.args[0])
        return ([f'jmp {t[1]}'] if b else []) if isinstance(b, bool) else [f'{b} {t[1]}']

    op_jr = op_jp = goto

    def op_djnz(self, k, i, live):
        t = i.args[0][1]
        self.nz = None
        if live & (FZ | FS):
            f = self.fresh()
            return ['php', 'dec zb', f'beq {f}', 'plp', f'jmp {t}', f'{f}:', 'plp']
        return ['dec zb', f'bne {t}']

    def op_call(self, k, i, live):
        t = i.args[-1][1]
        if len(i.args) == 1:
            return [f'jsr {t}']
        b = self.branch(k, i.args[0])
        if isinstance(b, bool):
            return [f'jsr {t}'] if b else []
        f = self.fresh()
        return [f'{self.NOT[b]} {f}', f'jsr {t}', f'{f}:']

    def op_ret(self, k, i, live):
        if not i.args:
            return ['rts']
        b = self.branch(k, i.args[0])
        if isinstance(b, bool):
            return ['rts'] if b else []
        f = self.fresh()
        return [f'{self.NOT[b]} {f}', 'rts', f'{f}:']


def main(argv):
    if len(argv) != 3:
        sys.exit(__doc__)
    r = Reader()
    r.where = ''
    # what's native has to be known before what it replaces
    for line in open(argv[1], encoding='utf-8'):
        m = re.match(r'\s*native\s+"(.*)"', line)
        if m:
            items = r.items
            r.items = []
            r.native(m[1])
            r.items = items
    r.file(argv[1])
    r.resolve()
    p = Program(r)
    p.analyse()
    text = Writer(p).run()
    with open(argv[2], 'w', encoding='utf-8') as f:
        f.write(f"; Made by tools/z80to6502.py from {argv[1]}. Don't edit.\n" + text)
    fixes = sum(i.fix for i in p.items if i.kind == 'ins')
    print(f"{argv[2]}: {len(p.code)} Z80 instructions; {fixes} carries put right, "
          f"{sum(len(g[0]) for g in p.groups if p.items[next(iter(g[0]))].flagged)} pushes with flags")


if __name__ == '__main__':
    main(sys.argv)
