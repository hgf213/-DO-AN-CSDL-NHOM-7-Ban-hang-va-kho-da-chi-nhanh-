# Phân Tích Bất Thường Dữ Liệu & Đánh Giá Đáp Ứng Đa Chi Nhánh

**Cơ sở dữ liệu:** `QuanLyBanHangDaChiNhanh`

## 1. Phân Tích Bất Thường Thêm / Sửa / Xóa (Anomalies)
- **Bất thường Thêm (Insert):** Các thực thể gốc (`CHI_NHANH`, `KHO`, `NHAN_VIEN`, `DANH_MUC`, `SAN_PHAM`, `NHA_CUNG_CAP`, `KHUYEN_MAI`) có thể thêm độc lập. Các ràng buộc `UX_ChiMotTongKho`, `CHK_Logic_LoaiKho`, `CHK_NhanVien_VaiTro_DonVi` chặn dữ liệu sai ngay khi thêm; các quy tắc nghiệp vụ nâng cao dự kiến kiểm soát qua Trigger (do thành viên phụ trách Trigger triển khai) / Backend.
- **Bất thường Sửa (Update):** Tên/mô tả chỉ lưu 1 lần tại bảng gốc nên sửa không gây mâu thuẫn. `CT_HOA_DON.DonGia` lưu cứng giá tại thời điểm bán nên cập nhật `LICH_SU_GIA_BAN` không làm sai lệch hóa đơn cũ.
- **Bất thường Xóa (Delete):** Khóa ngoại dùng `NO ACTION` (không `ON DELETE CASCADE`) để bảo vệ lịch sử giao dịch; hệ thống ưu tiên xóa mềm qua cột `TrangThai`.

## 2. Đánh Giá Khả Năng Đáp Ứng Mô Hình Đa Chi Nhánh
- **Đáp ứng tốt:**
  - 1 Tổng kho duy nhất (`UX_ChiMotTongKho`) và mỗi chi nhánh gắn 1-1 với 1 Kho chi nhánh (`UQ_Kho_MaChiNhanh`).
  - Tồn kho (`TON_KHO`) tách theo từng `MaKho` và `TrangThaiHang`, kèm nhật ký `LICH_SU_BIEN_DONG_TON_KHO`.
  - Điều chuyển hàng liên kho (`PHIEU_CHUYEN`, `CHI_TIET_PHIEU_CHUYEN`) hỗ trợ đầy đủ quy trình Duyệt → Xuất → Vận chuyển → Nhận → Xử lý chênh lệch.
  - Phân quyền nhân sự rõ ràng qua `CHK_NhanVien_VaiTro_DonVi`.
- **Hướng mở rộng:** Có thể bổ sung `MaChiNhanh` vào bảng giá/khuyến mãi nếu cần chính sách riêng theo từng chi nhánh, và bổ sung bảng `KHACH_HANG` để tích điểm liên chi nhánh.
