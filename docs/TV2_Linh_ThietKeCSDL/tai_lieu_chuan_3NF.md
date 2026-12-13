# Tài Liệu Chuẩn Hóa Cơ Sở Dữ Liệu (1NF, 2NF, 3NF)

**Hệ thống:** Quản Lý Bán Hàng Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)  
**Phạm vi:** Đánh giá và chứng minh mức độ đạt chuẩn hóa trên các bảng của cơ sở dữ liệu.

## 1. Dạng Chuẩn 1 (1NF - First Normal Form)
- Mọi thuộc tính đều chứa giá trị đơn (nguyên tố - atomic), không chứa danh sách giá trị.
- Các nhóm thuộc tính lặp của phiếu/hóa đơn đều được tách thành bảng chi tiết riêng (`CHI_TIET_PHIEU_NHAP`, `CT_HOA_DON`, `CHI_TIET_PHIEU_TRA_HANG`, `CHI_TIET_KIEM_KE`, `CHI_TIET_PHIEU_CHUYEN`, `CHI_TIET_KHUYEN_MAI`).
- Toàn bộ các bảng đều có `PRIMARY KEY` xác định duy nhất từng bản ghi.
- **Kết luận:** Đạt chuẩn **1NF**.

## 2. Dạng Chuẩn 2 (2NF - Second Normal Form)
- Đã đạt 1NF.
- Các bảng có khóa chính đơn mặc nhiên đạt 2NF.
- Các bảng có khóa chính tổ hợp (`LICH_SU_GIA_BAN`, `TON_KHO`, `CHI_TIET_KHUYEN_MAI`, `CHI_TIET_PHIEU_NHAP`, `CT_HOA_DON`, `CHI_TIET_PHIEU_TRA_HANG`, `CHI_TIET_KIEM_KE`, `CHI_TIET_PHIEU_CHUYEN`) đều có thuộc tính không khóa phụ thuộc hàm **đầy đủ** vào toàn bộ khóa chính.
- **Kết luận:** Đạt chuẩn **2NF**.

## 3. Dạng Chuẩn 3 (3NF - Third Normal Form)
- Đã đạt 2NF và loại bỏ phụ thuộc bắc cầu: thông tin mô tả (`TenVaiTro`, `TenChiNhanh`, `TenKho`, `TenDanhMuc`, `TenNCC`, `TAI_KHOAN`, `LICH_SU_GIA_BAN`) đều đã tách về bảng gốc, bảng giao dịch chỉ giữ khóa ngoại.
- **Phi chuẩn hóa có kiểm soát (Denormalization):** Các cột tổng hợp/lịch sử (`TongTien`, `ThanhTien`, `GiaBanSauGiam`, `CT_HOA_DON.DonGia`, `SoLuongSau`) được giữ lại có chủ đích để bảo toàn số liệu lịch sử và tối ưu hiệu năng truy vấn. Các cột này cần được tầng ứng dụng hoặc Trigger (do thành viên phụ trách Trigger triển khai) / transaction phía ứng dụng cập nhật đồng bộ.
- **Kết luận:** Đạt chuẩn **3NF**.
