#!/usr/bin/env python3
"""Tạo PackageContents.xml, Contents/capnhat.txt (danh sách cho nút Cập nhật) rồi gói BoToolCAD.zip.
Chạy: python3 dong_goi.py [thư_mục_xuất]. Thêm tool: bỏ file .lsp vào Contents/tools, tăng VER, thêm CHANGELOG, chạy lại."""
import os, re, sys, glob, zipfile
import xml.dom.minidom
VER = '1.6.1'
d = os.path.dirname(os.path.abspath(__file__)); b = os.path.join(d, 'BoToolCAD.bundle')
khung = open(os.path.join(b, 'Contents', 'BoToolCAD.lsp'), encoding='ascii').read()
assert 'BoToolCAD v%s ' % VER in khung, 'đổi số phiên bản trong BoToolCAD.lsp'
assert 'v' + VER in open(os.path.join(d, 'CHANGELOG.md'), encoding='utf-8').read(), 'thiếu dòng CHANGELOG'
def ngoac(p):  # tự kiểm: ngoặc cân, file ASCII
    s = open(p, encoding='ascii').read()
    s = re.sub(r';[^\n]*', '', re.sub(r'"(\\.|[^"\\])*"', '""', s))
    assert s.count('(') == s.count(')'), 'lệch ngoặc: ' + p
for p in glob.glob(b + '/Contents/**/*.lsp', recursive=True): ngoac(p)
xml_ok = ('''<?xml version="1.0" encoding="utf-8"?>
<ApplicationPackage SchemaVersion="1.0" AutodeskProduct="AutoCAD" ProductType="Application" Name="BoToolCAD" AppVersion="%s" ProductCode="{6F1B2C7E-3A59-4E1D-9B0A-8C2D5E7F1A34}">
  <Components>
    <RuntimeRequirements OS="Win32|Win64" Platform="AutoCAD*"/>
    <ComponentEntry AppName="BoToolCAD" AppType="Lisp" ModuleName="./Contents/BoToolCAD.lsp" PerDocument="True"/>
  </Components>
</ApplicationPackage>
''' % VER).encode('utf-8')
xml.dom.minidom.parseString(xml_ok)
open(os.path.join(b, 'PackageContents.xml'), 'wb').write(xml_ok)
mf = os.path.join(b, 'Contents', 'capnhat.txt')
files = sorted(os.path.relpath(p, b).replace(os.sep, '/') for p in glob.glob(b + '/**', recursive=True) if os.path.isfile(p))
files = sorted(set(files) | {'Contents/capnhat.txt'})
open(mf, 'w', newline='\r\n').write(VER + '\n' + ''.join('file %s\n' % f for f in files))
ra = sys.argv[1] if len(sys.argv) > 1 else d
os.makedirs(ra, exist_ok=True)
with zipfile.ZipFile(os.path.join(ra, 'BoToolCAD.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
    for f in files: z.write(os.path.join(b, f), 'BoToolCAD.bundle/' + f)
    for f in ('CaiDat.bat', 'HuongDan.txt'): z.write(os.path.join(d, f), f)
print('BoToolCAD', VER, len(files), 'file')
