# QuanLyBanHangDaChiNhanh - Hướng Dẫn Bàn Giao DB

- **Tên DB & Thứ tự chạy file:** Database `QuanLyBanHangDaChiNhanh`. Chạy lần lượt: `01_schema_ddl.sql` → `02_seed_data.sql` → `03_test_constraints.sql`.
- **24 bảng & Chuỗi trạng thái (`CHECK`):**
  - *Tổ chức & Nhân sự:* `CHI_NHANH`, `VAI_TRO`, `KHO` (`Tổng kho`, `Kho chi nhánh`), `NHAN_VIEN`, `TAI_KHOAN`.
  - *Sản phẩm & KM:* `DANH_MUC`, `SAN_PHAM`, `LICH_SU_GIA_BAN`, `KHUYEN_MAI` (`Phần trăm`, `Tiền mặt`), `CHI_TIET_KHUYEN_MAI`.
  - *Kho & Nhập:* `TON_KHO` (`Hàng bán được`, `Hàng hỏng`, `Chờ kiểm tra`, `Hàng hết hạn`), `LICH_SU_BIEN_DONG_TON_KHO`, `NHA_CUNG_CAP`, `PHIEU_NHAP` (`Chờ xác nhận`, `Đã xác nhận`, `Đã hủy`), `CHI_TIET_PHIEU_NHAP`.
  - *Bán & Trả:* `HOA_DON` (`Tiền mặt`, `Chuyển khoản thủ công` | `Đã thanh toán`), `CT_HOA_DON`, `PHIEU_TRA_HANG` (`Chờ xác nhận`, `Đã xác nhận`, `Từ chối`), `CHI_TIET_PHIEU_TRA_HANG` (không `Hoàn tiền`).
  - *Chuyển, Kiểm kê, Hủy:* `PHIEU_CHUYEN` (`Chờ duyệt`, `Đã duyệt`, `Đang vận chuyển`, `Đã hoàn tất`, `Chờ xử lý chênh lệch`, `Từ chối`, `Đã hủy`), `CHI_TIET_PHIEU_CHUYEN`, `PHIEU_KIEM_KE` (`Đang kiểm kê`, `Chờ phê duyệt`, `Đã phê duyệt`, `Từ chối`), `CHI_TIET_KIEM_KE`, `HANG_HUY` (`Chờ duyệt`, `Đã duyệt`, `Đã hủy`).
- **Ràng buộc DB đã chặn sẵn:** Chỉ có 1 Tổng kho (`UX_ChiMotTongKho`); Kho CN gắn 1-1 Chi nhánh (`CHK_Logic_LoaiKho`); Phân quyền NV đúng vai trò (`CHK_NhanVien_VaiTro_Phieu`); KM `% <= 100` & tiền mặt `<=` giá bán (`TRG_Check_MucGiam`); Đổi hàng cùng danh mục (`TRG_Check_SanPhamDoi_CungDanhMuc`); Chuyển kho chỉ Tổng → CN hoặc CN → CN (`TRG_Check_TuyenChuyenKho`).
- **Tài khoản & Mã mẫu để test:**
  - *Tài khoản (Pass: `hash_pass_123`):* `admin_vana` (NV01-Admin), `ql_thib` (NV02-QL CN01), `bh_vanc` (NV03-BH CN01), `kho_vand` (NV04-Kho K01), `kho_vane` (NV05-Tổng kho K00).
  - *Mã mẫu:* CN (`CN01`..`CN08`), Kho (`K00` Tổng kho, `K01`..`K07`), SP (`SP01`..`SP08`), KM (`KM01`..`KM08`), PN (`PN01`..`PN08`), HD (`HD01`..`HD08`), PC (`PC01`..`PC08`).
