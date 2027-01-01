#!/usr/bin/env python3
"""Vẽ icon BMP 16/32 px cho thanh nút (nền 192,192,192 = trong suốt trong AutoCAD). Tool mới: thêm 1 hàm vào VE."""
import os
from PIL import Image, ImageDraw
d = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'BoToolCAD.bundle', 'Contents', 'icons')
XANH, CAM, DEN = (0, 110, 220), (235, 120, 0), (30, 30, 30)
def bang(g):   # 4 ô
    for x, y in ((3, 3), (17, 3), (3, 17), (17, 17)): g.rectangle([x, y, x+11, y+11], fill=XANH)
def codim(g):  # đường kích thước
    g.line([3, 20, 28, 20], fill=DEN, width=2)
    for x in (3, 28): g.line([x, 10, x, 28], fill=DEN, width=2)
    g.polygon([(5, 20), (11, 16), (11, 24)], fill=CAM); g.polygon([(27, 20), (21, 16), (21, 24)], fill=CAM)
def vniuni(g): # chữ A sửa dấu
    g.line([6, 28, 15, 8], fill=DEN, width=3); g.line([15, 8, 24, 28], fill=DEN, width=3); g.line([10, 21, 20, 21], fill=DEN, width=3)
    g.line([16, 5, 22, 1], fill=CAM, width=3)
def capnhat(g): # mũi tên tải về
    g.rectangle([13, 3, 18, 17], fill=XANH); g.polygon([(6, 15), (25, 15), (15, 25)], fill=XANH); g.rectangle([4, 27, 27, 29], fill=DEN)
def tool(g):   # mặc định cho tool chưa có icon
    g.ellipse([6, 6, 25, 25], outline=CAM, width=4)
def tiendo(g): # 3 thanh tien do
    for y, w, c in ((5, 26, XANH), (13, 17, XANH), (21, 9, CAM)): g.rectangle([3, y, 3+w, y+5], fill=c)
VE = {'BTTIENDO': tiendo, 'BT': bang, 'CODIM': codim, 'VNIUNI': vniuni, 'BTCAPNHAT': capnhat, 'TOOL': tool}
os.makedirs(d, exist_ok=True)
for ten, ve in VE.items():
    im = Image.new('RGB', (32, 32), (192, 192, 192)); ve(ImageDraw.Draw(im))
    im.save(os.path.join(d, ten + '_32.bmp')); im.resize((16, 16), Image.NEAREST).save(os.path.join(d, ten + '_16.bmp'))
