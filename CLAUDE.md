# BoToolCAD – ghi chú cho Claude
- Luật đỏ và quy tắc chung: kho KienThucKienTruc `He-thong/quy-tac/`. Trả lời Phúc bằng tiếng Việt có dấu; chỉ dùng Sonnet.
- ⛔ Tra `LIST-LENH.md` trước mỗi việc CAD; việc lặp lại mới viết xong thì thêm vào đó.
- Cấu trúc: `BoToolCAD.bundle/` (Autoloader của AutoCAD) = `Contents/BoToolCAD.lsp` (bảng, lệnh BT) + `Contents/tools/*.lsp`. `PackageContents.xml` và `BoToolCAD.zip` do `python3 dong_goi.py` tạo.
- Thêm tool (kể cả bảng tiến độ): chỉ cần bỏ file .lsp vào `Contents/tools/`, ASCII, tự ghi tên vào `*bt-tools*` (xem CoDim.lsp); khung tự nạp, tự thêm nút. Icon: thêm hàm trong ve_icon.py (tên = tên lệnh). Tăng VER trong dong_goi.py và BoToolCAD.lsp, thêm dòng CHANGELOG.md, chạy dong_goi.py, PR, tự gộp.
- Cập nhật: BTCAPNHAT đọc `Contents/capnhat.txt` trên main (raw.githubusercontent.com); kho công khai từ 03.01.2027 (Phúc đổi); không tải được thì đọc bản clone `Documents\\GitHub\\BoToolCAD`. Không đặt token trong tool. Kho công khai: không đưa tên khách, file bản vẽ, thông tin riêng vào kho.
- CHƯA chạy trên AutoCAD thật (02.01.2027).
- Nguồn Autoloader: https://help.autodesk.com/cloudhelp/2025/ENU/AutoCAD-Customization/files/GUID-3C25E517-8660-4BB7-9447-2310462EF06F.htm
