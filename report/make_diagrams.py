# -*- coding: utf-8 -*-
"""Блок-схемы для отчёта: вертикальный поток, ветки по бокам."""
import os
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "img")
FONT = r"C:\Windows\Fonts\arial.ttf"
FONTB = r"C:\Windows\Fonts\arialbd.ttf"


def font(size, bold=False):
    return ImageFont.truetype(FONTB if bold else FONT, size)


def wrap(d, text, fnt, maxw):
    words = text.split()
    lines, cur = [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if d.textlength(t, font=fnt) <= maxw:
            cur = t
        else:
            if cur:
                lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def shape(d, x, y, w, h, text, size=24, kind="rect", wrapw=None):
    f = font(size)
    if kind == "term":
        d.rounded_rectangle([x, y, x + w, y + h], radius=h // 2, fill="white", outline="black", width=3)
    elif kind == "diamond":
        d.polygon([(x + w // 2, y), (x + w, y + h // 2), (x + w // 2, y + h), (x, y + h // 2)],
                  fill="white", outline="black", width=3)
    else:
        d.rectangle([x, y, x + w, y + h], fill="white", outline="black", width=3)
    lines = wrap(d, text, f, wrapw if wrapw else w - 26)
    total = len(lines) * (size + 6)
    cy = y + (h - total) / 2
    for line in lines:
        tw = d.textlength(line, font=f)
        d.text((x + (w - tw) / 2, cy), line, font=f, fill="black")
        cy += size + 6


def arrow(d, x1, y1, x2, y2):
    d.line([x1, y1, x2, y2], fill="black", width=3)
    dx, dy = x2 - x1, y2 - y1
    ln = max((dx * dx + dy * dy) ** 0.5, 1)
    ux, uy = dx / ln, dy / ln
    px, py = -uy, ux
    p1 = (x2 - ux * 18 + px * 8, y2 - uy * 18 + py * 8)
    p2 = (x2 - ux * 18 - px * 8, y2 - uy * 18 - py * 8)
    d.polygon([(x2, y2), p1, p2], fill="black")


def line(d, pts):
    d.line(pts, fill="black", width=3)


def label(d, x, y, text, size=20):
    f = font(size)
    bbox = d.textbbox((x, y), text, font=f)
    d.rectangle([bbox[0] - 4, bbox[1] - 3, bbox[2] + 4, bbox[3] + 3], fill="white")
    d.text((x, y), text, font=f, fill="black")


def save(img, name):
    img.save(os.path.join(OUT, name))
    print(name, img.size)


def schema():
    img = Image.new("RGB", (1600, 1080), "white")
    d = ImageDraw.Draw(img)
    shape(d, 180, 30, 560, 90, "Игрок: прицел, клавиша E", 24)
    arrow(d, 460, 120, 460, 175)
    shape(d, 160, 175, 600, 110, "Луч RayCast3D (2,5 м): поиск interact()", 22)
    arrow(d, 460, 285, 460, 340)
    shape(d, 160, 340, 600, 100, "get_prompt(): подсказка «E – действие»", 22)
    arrow(d, 460, 440, 460, 500)
    shape(d, 260, 500, 420, 170, "Условия выполнены?", 22, "diamond")
    label(d, 382, 678, "ключ, код, порядок, флаги", 18)
    arrow(d, 680, 585, 830, 585)
    label(d, 700, 548, "да", 20)
    arrow(d, 260, 585, 222, 585)
    label(d, 228, 548, "нет", 20)
    shape(d, 30, 500, 190, 170, "Отказ: сообщение, объект не меняется", 17, wrapw=170)
    shape(d, 830, 500, 600, 170, "Реакция объекта: дверь открывается, свеча зажигается, выдается ключ", 22)
    arrow(d, 1130, 670, 1130, 730)
    shape(d, 830, 730, 600, 140, "Обратная связь: звук, анимация, уведомление, цель", 22)
    arrow(d, 1130, 870, 1130, 920)
    shape(d, 780, 920, 700, 90, "Повтор: однократно или до верного порядка (сброс)", 22, "term")
    save(img, "schema.png")


def door():
    img = Image.new("RGB", (1400, 1600), "white")
    d = ImageDraw.Draw(img)
    shape(d, 500, 20, 400, 80, "Начало", 24, "term")
    arrow(d, 700, 100, 700, 130)
    shape(d, 480, 130, 440, 90, "Подойти к двери, нажать E", 24)
    arrow(d, 700, 220, 700, 250)
    shape(d, 500, 250, 400, 130, "Дверь заперта?", 24, "diamond")
    label(d, 912, 305, "нет", 20)
    arrow(d, 900, 315, 1040, 315)
    shape(d, 1040, 270, 340, 90, "Открыть дверь", 22)
    line(d, [(1350, 360), (1350, 1490), (900, 1490)])
    arrow(d, 950, 1490, 900, 1490)
    label(d, 710, 392, "да", 20)
    arrow(d, 700, 380, 700, 430)
    shape(d, 480, 430, 440, 90, "Показать «Кодовый замок»", 22)
    arrow(d, 700, 520, 700, 550)
    shape(d, 480, 550, 440, 90, "Ввести три цифры, Enter", 24)
    arrow(d, 700, 640, 700, 670)
    shape(d, 500, 670, 400, 130, "Код верный?", 24, "diamond")
    label(d, 912, 725, "да", 20)
    arrow(d, 900, 735, 1040, 735)
    shape(d, 1040, 690, 340, 90, "Дверь открывается, цель обновляется", 19)
    line(d, [(1220, 780), (1220, 1420), (700, 1420), (700, 1450)])
    label(d, 400, 730, "нет", 20)
    arrow(d, 500, 735, 360, 735)
    shape(d, 40, 690, 320, 90, "Ошибка: звук, тряска, код сброшен", 18)
    line(d, [(200, 690), (200, 595)])
    line(d, [(200, 595), (480, 595)])
    arrow(d, 480, 595, 480, 595)
    shape(d, 500, 1450, 400, 80, "Конец", 24, "term")
    save(img, "door.png")


def candles():
    img = Image.new("RGB", (1400, 1600), "white")
    d = ImageDraw.Draw(img)
    shape(d, 500, 20, 400, 80, "Начало", 24, "term")
    arrow(d, 700, 100, 700, 130)
    shape(d, 480, 130, 440, 90, "Подойти к свече, нажать E", 24)
    arrow(d, 700, 220, 700, 250)
    shape(d, 480, 250, 440, 90, "Зажечь свечу: пламя, свет, звук", 22)
    arrow(d, 700, 340, 700, 370)
    shape(d, 500, 370, 400, 130, "Порядок верный?", 24, "diamond")
    label(d, 912, 425, "да", 20)
    arrow(d, 900, 435, 1040, 435)
    shape(d, 1040, 390, 340, 90, "Открыть сундук, выдать ключ", 20)
    line(d, [(1210, 480), (1210, 1420), (700, 1420), (700, 1450)])
    label(d, 400, 430, "нет", 20)
    arrow(d, 500, 435, 360, 435)
    shape(d, 40, 390, 320, 90, "Потушить все свечи", 20)
    line(d, [(200, 390), (200, 175)])
    line(d, [(200, 175), (480, 175)])
    arrow(d, 330, 175, 480, 175)
    shape(d, 500, 1450, 400, 80, "Конец", 24, "term")
    save(img, "candles.png")


def wine():
    img = Image.new("RGB", (1400, 1600), "white")
    d = ImageDraw.Draw(img)
    shape(d, 500, 20, 400, 80, "Начало", 24, "term")
    arrow(d, 700, 100, 700, 130)
    shape(d, 480, 130, 440, 80, "Прочитать записку", 24)
    arrow(d, 700, 210, 700, 240)
    shape(d, 420, 240, 560, 90, "Посчитать серые корешки до цветного", 20)
    arrow(d, 700, 330, 700, 360)
    shape(d, 480, 360, 440, 80, "Нажать на бутылку", 24)
    arrow(d, 700, 440, 700, 470)
    shape(d, 500, 470, 400, 130, "Три бутылки?", 24, "diamond")
    label(d, 912, 525, "нет", 20)
    arrow(d, 900, 535, 1040, 535)
    shape(d, 1040, 490, 340, 90, "Продолжить набор", 20)
    line(d, [(1210, 490), (1210, 400), (920, 400)])
    arrow(d, 960, 400, 920, 400)
    label(d, 710, 610, "да", 20)
    arrow(d, 700, 600, 700, 630)
    shape(d, 500, 630, 400, 130, "Порядок верный?", 24, "diamond")
    label(d, 912, 685, "да", 20)
    arrow(d, 900, 695, 1040, 695)
    shape(d, 1040, 650, 340, 90, "Открыть потайную дверь", 20)
    line(d, [(1210, 740), (1210, 1420), (700, 1420), (700, 1450)])
    label(d, 400, 690, "нет", 20)
    arrow(d, 500, 695, 360, 695)
    shape(d, 40, 650, 320, 90, "Сбросить последовательность", 19)
    line(d, [(200, 650), (200, 400)])
    line(d, [(200, 400), (480, 400)])
    arrow(d, 510, 400, 480, 400)
    shape(d, 500, 1450, 400, 80, "Конец", 24, "term")
    save(img, "wine.png")


if __name__ == "__main__":
    schema()
    door()
    candles()
    wine()
