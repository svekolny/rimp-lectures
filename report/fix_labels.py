# -*- coding: utf-8 -*-
"""Переносит подписи «да/нет» с фигур на свободные места (белый фон уже в label)."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
p = os.path.join(HERE, "make_diagrams.py")
s = open(p, encoding="utf-8").read()

repl = {
    'label(d, 698, 548, "да", 20)': 'label(d, 700, 548, "да", 20)',
    'label(d, 210, 548, "нет", 20)': 'label(d, 228, 548, "нет", 20)',
    'label(d, 700, 392, "да", 20)': 'label(d, 710, 392, "да", 20)',
    'label(d, 625, 727, "нет", 20)': 'label(d, 400, 730, "нет", 20)',
    'label(d, 625, 425, "нет", 20)': 'label(d, 400, 430, "нет", 20)',
    'label(d, 625, 525, "да", 20)': 'label(d, 710, 610, "да", 20)',
    'label(d, 625, 685, "нет", 20)': 'label(d, 400, 690, "нет", 20)',
}
for a, b in repl.items():
    s = s.replace(a, b)
open(p, "w", encoding="utf-8").write(s)
print("labels fixed:", len(repl))
