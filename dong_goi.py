#!/usr/bin/env python3
"""Tạo PackageContents.xml từ Contents/tools/*.lsp rồi gói BoToolCAD.zip. Chạy: python3 dong_goi.py [thư_mục_xuất]
Thêm tool: bỏ file .lsp vào BoToolCAD.bundle/Contents/tools (có khối ghi tên vào *bt-tools* như CoDim.lsp), tăng VER, chạy lại."""
import os, re, sys, glob, zipfile
VER = '1.0.0'
d = os.path.dirname(os.path.abspath(__file__)); b = os.path.join(d, 'BoToolCAD.bundle')
tools = sorted(os.path.basename(p) for p in glob.glob(os.path.join(b, 'Contents', 'tools', '*.lsp')))
assert tools, 'không có tool'
assert "BoToolCAD %s\\" % VER in open(os.path.join(b, 'Contents', 'BoToolCAD.lsp'), encoding='ascii').read(), 'đổi số phiên bản trong BoToolCAD.lsp'
entries = ''.join('    <ComponentEntry AppName="%s" AppType="Lisp" ModuleName="./Contents/%s" PerDocument="True"/>\n' % (os.path.basename(f)[:-4], f)
                  for f in ['BoToolCAD.lsp'] + ['tools/' + t for t in tools])
xml_text = '''<?xml version="1.0" encoding="utf-8"?>
<ApplicationPackage SchemaVersion="1.0" AutodeskProduct="AutoCAD" ProductType="Application" Name="BoToolCAD" AppVersion="%s" ProductCode="{6F1B2C7E-3A59-4E1D-9B0A-8C2D5E7F1A34}">
  <Components>
    <RuntimeRequirements OS="Win32|Win64" Platform="AutoCAD*"/>
%s  </Components>
</ApplicationPackage>
''' % (VER, entries)
import xml.dom.minidom
xml_ok = xml_text.encode("utf-8")
xml.dom.minidom.parseString(xml_ok)   # tự kiểm: XML đúng cú pháp
open(os.path.join(b, 'PackageContents.xml'), 'wb').write(xml_ok)
ra = sys.argv[1] if len(sys.argv) > 1 else d
os.makedirs(ra, exist_ok=True)
with zipfile.ZipFile(os.path.join(ra, 'BoToolCAD.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
    for p in glob.glob(b + '/**', recursive=True):
        if os.path.isfile(p): z.write(p, os.path.relpath(p, d))
    for f in ('CaiDat.bat', 'HuongDan.txt'): z.write(os.path.join(d, f), f)
print('BoToolCAD', VER, tools)
