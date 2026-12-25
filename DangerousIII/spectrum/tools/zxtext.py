#!/usr/bin/env python3
"""common/assets/text/NAME.txt with a Spectrum's own words in it (assets/text.txt), or another machine's.

  zxtext.py NAME OUT.txt [WORDS.txt]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
name, out, *words = sys.argv[1:]
words = words[0] if words else os.path.join(HERE, '../assets/text.txt')
mine = {}
for n, line in enumerate(open(words, encoding='utf-8'), 1):
    if line.strip() and not line.startswith(';'):
        where, rest = line.split(None, 1)
        if rest.count('|') != 2:
            sys.exit(f"{words}:{n}: expected '<file> ID | English | Greek'")
        if where == name:
            mine[rest.split('|')[0].strip()] = rest
lines = []
for line in open(os.path.join(HERE, f'../../common/assets/text/{name}.txt'), encoding='utf-8'):
    lines.append(mine.pop(line.split('|')[0].strip(), line) if '|' in line else line)
lines += mine.values()
with open(out, 'w', encoding='utf-8') as f:
    f.writelines(lines)
