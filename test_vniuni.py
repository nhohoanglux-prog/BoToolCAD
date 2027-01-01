#!/usr/bin/env python3
"""Tự kiểm bảng mã trong tools/VniUni.lsp (mô phỏng lại vu:doi). Không thay cho chạy thử trên AutoCAD."""
import re, os
t=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'BoToolCAD.bundle/Contents/tools/VniUni.lsp')).read()
block=lambda n:t[t.index('(setq %s '%n):].split('))\n',1)[0]
pairs={(int(a),int(b)):int(c) for a,b,c in re.findall(r'\(\((\d+) (\d+)\) \. (\d+)\)',block('*vu-pairs*'))}
single={int(a):int(b) for a,b in re.findall(r'\((\d+) \. (\d+)\)',block('*vu-single*'))}
weak={(int(a),int(b)) for a,b in re.findall(r'\((\d+) (\d+)\)',block('*vu-weak*'))}
strong1={int(x) for x in re.search(r"\*vu-strong1\* '\(([\d ]+)\)",t).group(1).split()}
def doi(s,vni=False):
    if any(ord(c)>255 for c in s): return s
    i,out,manh=0,'',False
    while i<len(s):
        a=ord(s[i]); k=(a,ord(s[i+1]) if i+1<len(s) else 0)
        if k in pairs: manh|=k not in weak; out+=chr(pairs[k]); i+=2
        elif a in single: manh|=a in strong1; out+=chr(single[a]); i+=1
        else: out+=s[i]; i+=1
    return out if manh or vni else s
for a,b in [('PHOØNG NGUÛ MASTER','PHÒNG NGỦ MASTER'),('TAÉM','TẮM'),('PHOØNG THAY ÑOÀ','PHÒNG THAY ĐỒ'),
            ('KHO BÍ MAÄT','KHO BÍ MẬT'),('TUÛ QUAÀN AÙO','TỦ QUẦN ÁO'),('TI VI','TI VI'),('BEÁP','BẾP'),('SAÂN THÖÔÏNG','SÂN THƯỢNG'),
            ('Xuân Huê','Xuân Huê'),('Phòng ngủ','Phòng ngủ')]:
    assert doi(a)==b,(a,doi(a),b)
s=re.sub(r';[^\n]*','',re.sub(r'"(\\.|[^"\\])*"','""',t))
assert s.count('(')==s.count(')'),'lệch ngoặc'
print('OK',len(pairs),'cặp mã')
