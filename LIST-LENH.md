# LIST LỆNH CAD – tra trước, viết sau

Luật: trước mỗi việc CAD, tra bảng này. Có rồi thì DÙNG, không viết lại. Chưa có mà việc sẽ lặp lại thì viết script có vòng lặp, chạy được rồi thêm 1 dòng vào đây. Việc phải suy nghĩ (bố trí, làm theo ref) thì Claude tự làm.

## Lệnh bạn tự gõ trong AutoCAD (bộ BoToolCAD: bấm nút trên thanh, hoặc gõ BT)
| Lệnh | Làm gì | Đã chạy trên AutoCAD thật? |
|---|---|---|
| CODIM | Đổi cỡ dim quét chọn, không đổi số đo | chưa |
| BTTIENDO | Mở bảng tiến độ bên trái (tự mở khi bật CAD) | chưa |
| BT, tab Chat | Gõ hoặc nói (mic) việc cần làm, Gemini viết lệnh, bấm Chạy; Lưu thành nút | chưa |
| VNIUNI | Đổi chữ VNI lỗi font sang Unicode + Arial | chưa |

## Script Claude chạy qua MCP / trong phiên (kho KienThucKienTruc)
| Script | Làm gì | Đổi gì khi dùng lại | Đã chạy thật? |
|---|---|---|---|
| `Ba-Luat/cad/xuat.lsp` | CHỈ ĐỌC: xuất modelspace + block ra file text, MCP chỉ trả 2 số | tên DWG (`PHEP MOI*`), đường file xuất | rồi |
| `Ba-Luat/cad/r.py` | Đọc file xuất, vẽ thành ảnh (không đổ dữ liệu vào chat) | đường file, khung `box` | rồi |
| `Ba-Luat/nhap-36/lung_cad.py` | Dựng nháp lửng từ CAD xuất, tự tô mọi cột layer COT | toạ độ trục | rồi (riêng nhà Quận 8) |
| `Ba-Luat/cad/quet-chong.py` | Quét đồ chồng / cắn tường | toạ độ, layer | rồi (riêng nhà Quận 8) |

Các file `Ba-Luat/cad/ve*.lsp` là script dùng một lần (toạ độ cứng): chỉ tham khảo cách viết, không chạy lại.
