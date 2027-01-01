# BoToolCAD – ghi chú cho Claude
- Luật đỏ và quy tắc chung: kho KienThucKienTruc `He-thong/quy-tac/`. Trả lời Phúc bằng tiếng Việt có dấu; chỉ dùng Sonnet.
- ⛔ Tra `LIST-LENH.md` trước mỗi việc CAD; việc lặp lại mới viết xong thì thêm vào đó.
- Cấu trúc: `BoToolCAD.bundle/` (Autoloader của AutoCAD) = `Contents/BoToolCAD.lsp` (bảng, lệnh BT) + `Contents/tools/*.lsp`. `PackageContents.xml` và `BoToolCAD.zip` do `python3 dong_goi.py` tạo.
- Thêm tool: file .lsp trong `tools/`, ASCII (chữ Việt không dấu, tránh lỗi font AutoCAD đời cũ), tự ghi tên vào `*bt-tools*` (xem CoDim.lsp), nạp riêng vẫn chạy. Tăng VER trong dong_goi.py và BoToolCAD.lsp, thêm dòng CHANGELOG.md, chạy dong_goi.py, PR, tự gộp.
- Chưa có tự cập nhật (kho riêng tư, không đặt token trong tool): bản mới thì tải zip, bấm CaiDat.bat.
- CHƯA chạy trên AutoCAD thật (2026-12-26).
- Nguồn Autoloader: https://help.autodesk.com/cloudhelp/2025/ENU/AutoCAD-Customization/files/GUID-3C25E517-8660-4BB7-9447-2310462EF06F.htm
