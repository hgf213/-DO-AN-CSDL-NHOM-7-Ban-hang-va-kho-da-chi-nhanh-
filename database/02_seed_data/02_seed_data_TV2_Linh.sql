-- =============================================
-- 02_seed_data_TV2_Linh.sql (Chuẩn hóa từ bản main của TV2)
-- Dữ liệu mẫu đồng bộ (đã bổ sung tài khoản NV09/NV10 và NgayLap cụ thể cho HD01..HD08)
-- Hệ thống: Quản Lý Bán Hàng Đa Chi Nhánh (QuanLyBanHangDaChiNhanh)
-- =============================================

USE QuanLyBanHangDaChiNhanh;
GO

INSERT INTO VAI_TRO (MaVaiTro, TenVaiTro) VALUES
('VT01', N'Admin'),
('VT02', N'Quản lý chi nhánh'),
('VT03', N'Nhân viên bán hàng'),
('VT04', N'Nhân viên kho');

INSERT INTO CHI_NHANH (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai) VALUES
('CN01', N'Chi nhánh Triều Khúc', N'Tân Triều, Thanh Trì, Hà Nội', N'Đang hoạt động'),
('CN02', N'Chi nhánh AEON Hà Đông', N'Dương Nội, Hà Đông, Hà Nội', N'Đang hoạt động'),
('CN03', N'Chi nhánh Trần Duy Hưng', N'Trung Hòa, Cầu Giấy, Hà Nội', N'Đang hoạt động'),
('CN04', N'Chi nhánh Thái Hà', N'Trung Liệt, Đống Đa, Hà Nội', N'Đang hoạt động'),
('CN05', N'Chi nhánh Cầu Giấy', N'Dịch Vọng, Cầu Giấy, Hà Nội', N'Đang hoạt động'),
('CN06', N'Chi nhánh Giải Phóng', N'Đồng Tâm, Hai Bà Trưng, Hà Nội', N'Đang hoạt động'),
('CN07', N'Chi nhánh Hồ Chí Minh', N'Quận 1, TP. HCM', N'Đang hoạt động'),
('CN08', N'Chi nhánh Đà Nẵng', N'Hải Châu, Đà Nẵng', N'Ngừng hoạt động');

INSERT INTO KHO (MaKho, TenKho, LoaiKho, MaChiNhanh, DiaChiKho, TrangThai) VALUES
('K00', N'Tổng Kho Hà Nội', N'Tổng kho', NULL, N'Bắc Từ Liêm, Hà Nội', N'Đang hoạt động'),
('K01', N'Kho Triều Khúc', N'Kho chi nhánh', 'CN01', N'Tân Triều, Thanh Trì', N'Đang hoạt động'),
('K02', N'Kho AEON Hà Đông', N'Kho chi nhánh', 'CN02', N'Dương Nội, Hà Đông', N'Đang hoạt động'),
('K03', N'Kho Trần Duy Hưng', N'Kho chi nhánh', 'CN03', N'Trung Hòa, Cầu Giấy', N'Đang hoạt động'),
('K04', N'Kho Thái Hà', N'Kho chi nhánh', 'CN04', N'Đống Đa, Hà Nội', N'Đang hoạt động'),
('K05', N'Kho Cầu Giấy', N'Kho chi nhánh', 'CN05', N'Cầu Giấy, Hà Nội', N'Đang hoạt động'),
('K06', N'Kho Giải Phóng', N'Kho chi nhánh', 'CN06', N'Hai Bà Trưng, Hà Nội', N'Đang hoạt động'),
('K07', N'Kho Quận 1 HCM', N'Kho chi nhánh', 'CN07', N'Quận 1, TP. HCM', N'Đang hoạt động');

INSERT INTO NHAN_VIEN (MaNV, HoTen, MaVaiTro, MaChiNhanh, MaKho) VALUES
('NV01', N'Nguyễn Văn A', 'VT01', NULL, NULL),
('NV02', N'Trần Thị B', 'VT02', 'CN01', NULL),
('NV03', N'Trịnh Văn C', 'VT03', 'CN01', NULL),
('NV04', N'Nguyễn Văn D', 'VT04', NULL, 'K01'),
('NV05', N'Nguyễn Văn E', 'VT04', NULL, 'K00'),
('NV06', N'Trần Văn H', 'VT02', 'CN02', NULL),
('NV07', N'Văn Thị K', 'VT03', 'CN02', NULL),
('NV08', N'Nguyễn Đình Q', 'VT04', NULL, 'K02'),
('NV09', N'Nhân viên kho Trần Duy Hưng', 'VT04', NULL, 'K03'),
('NV10', N'Quản lý chi nhánh Trần Duy Hưng', 'VT02', 'CN03', NULL);

INSERT INTO TAI_KHOAN (TenDangNhap, MatKhau, MaNV, TrangThaiHoatDong, SoLanDangNhapSai, SoLanSaiSauMoKhoa) VALUES
('admin_vana', 'hash_pass_123', 'NV01', N'Đang hoạt động', 0, 0),
('ql_thib', 'hash_pass_123', 'NV02', N'Đang hoạt động', 0, 0),
('bh_vanc', 'hash_pass_123', 'NV03', N'Đang hoạt động', 0, 0),
('kho_vand', 'hash_pass_123', 'NV04', N'Đang hoạt động', 0, 0),
('kho_vane', 'hash_pass_123', 'NV05', N'Đang hoạt động', 0, 0),
('ql_vanh', 'hash_pass_123', 'NV06', N'Đang hoạt động', 0, 0),
('bh_thik', 'hash_pass_123', 'NV07', N'Đang hoạt động', 0, 0),
('kho_dinhq', 'hash_pass_123', 'NV08', N'Đang hoạt động', 0, 0),
('kho_tdh', 'hash_pass_123', 'NV09', N'Đang hoạt động', 0, 0),
('ql_tdh', 'hash_pass_123', 'NV10', N'Đang hoạt động', 0, 0);

INSERT INTO DANH_MUC (MaDanhMuc, TenDanhMuc) VALUES
('DM01', N'Cáp sạc bọc dù'),
('DM02', N'Củ sạc nhanh'),
('DM03', N'Ốp lưng điện thoại'),
('DM04', N'Kính cường lực'),
('DM05', N'Sạc dự phòng'),
('DM06', N'Giá đỡ / Tripod'),
('DM07', N'Tai nghe không dây'),
('DM08', N'Phụ kiện làm đẹp');

INSERT INTO SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh) VALUES
('SP01', N'Cáp sạc bọc dù Hoco Type-C 100W', 'DM01', N'Sợi'),
('SP02', N'Củ sạc nhanh Wekome 20W PD', 'DM02', N'Cái'),
('SP03', N'Ốp lưng trong suốt iPhone 15 Pro Max', 'DM03', N'Cái'),
('SP04', N'Kính cường lực chống nhìn trộm KingKong', 'DM04', N'Hộp'),
('SP05', N'Sạc dự phòng DViP 10000mAh', 'DM05', N'Cái'),
('SP06', N'Giá đỡ điện thoại 3 chân Tripod', 'DM06', N'Bộ'),
('SP07', N'Tai nghe Bluetooth KST 5.3', 'DM07', N'Hộp'),
('SP08', N'Cáp Lightning Hoco tự ngắt', 'DM01', N'Sợi'),
('SP09', N'Gương đèn LED trang điểm mini', 'DM08', N'Cái');

INSERT INTO LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) VALUES
('SP01', '2026-01-01T00:00:00', 0, 150000),
('SP02', '2026-01-01T00:00:00', 0, 220000),
('SP03', '2026-01-01T00:00:00', 0, 90000),
('SP04', '2026-02-01T00:00:00', 0, 120000),
('SP05', '2026-02-01T00:00:00', 0, 350000),
('SP06', '2026-03-01T00:00:00', 0, 180000),
('SP07', '2026-03-01T00:00:00', 0, 290000),
('SP08', '2026-04-01T00:00:00', 100000, 110000),
('SP09', '2026-04-01T00:00:00', 0, 160000);

INSERT INTO TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon) VALUES
('K00', 'SP01', N'Hàng bán được', 1000),
('K00', 'SP02', N'Hàng bán được', 820),
('K00', 'SP03', N'Hàng bán được', 502),
('K00', 'SP04', N'Hàng hỏng', 15),
('K01', 'SP01', N'Hàng bán được', 149),
('K01', 'SP02', N'Hàng hỏng', 5),
('K01', 'SP03', N'Hàng bán được', 200),
('K01', 'SP04', N'Hàng hết hạn', 15),
('K01', 'SP04', N'Chờ kiểm tra', 30),
('K01', 'SP04', N'Hàng bán được', 100),
('K02', 'SP07', N'Hàng bán được', 50),
('K02', 'SP02', N'Hàng bán được', 30),
('K02', 'SP04', N'Chờ kiểm tra', 20),
('K02', 'SP04', N'Hàng bán được', 75),
('K02', 'SP05', N'Hàng bán được', 99),
('K02', 'SP05', N'Hàng hỏng', 1),
('K03', 'SP06', N'Hàng bán được', 50),
('K02', 'SP09', N'Hàng bán được', 40);

INSERT INTO KHUYEN_MAI (MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) VALUES
('KM01', N'Flash Sale Mùa Hè', '2026-06-01T00:00:00', '2026-06-30T23:59:59', N'Tiền mặt'),
('KM02', N'Black Friday Phụ Kiện', '2026-11-20T00:00:00', '2026-11-30T23:59:59', N'Phần trăm'),
('KM03', N'Giảm giá Tân sinh viên', '2026-09-01T00:00:00', '2026-09-30T23:59:59', N'Tiền mặt'),
('KM04', N'Xả kho ốp lưng', '2026-12-01T00:00:00', '2026-12-31T23:59:59', N'Phần trăm'),
('KM05', N'Tuần lễ Wekome', '2026-08-01T00:00:00', '2026-08-10T23:59:59', N'Tiền mặt'),
('KM06', N'Sinh nhật Hoco', '2026-10-01T00:00:00', '2026-10-15T23:59:59', N'Phần trăm'),
('KM07', N'Tri ân khách hàng cũ', '2026-05-01T00:00:00', '2026-05-31T23:59:59', N'Tiền mặt'),
('KM08', N'Lễ hội sạc dự phòng', '2026-07-01T00:00:00', '2026-07-15T23:59:59', N'Phần trăm');

INSERT INTO CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) VALUES
('KM01', 'SP01', 20000),
('KM02', 'SP02', 10),
('KM03', 'SP05', 50000),
('KM04', 'SP03', 50),
('KM05', 'SP02', 30000),
('KM06', 'SP01', 15),
('KM07', 'SP07', 40000),
('KM08', 'SP05', 20);

INSERT INTO NHA_CUNG_CAP (MaNCC, TenNCC, SoDienThoai, DiaChi) VALUES
('NCC01', N'Công ty Hoco VN', '0901234567', N'Đống Đa, Hà Nội'),
('NCC02', N'Đại lý Wekome Store', '0987654321', N'Quận 10, TP.HCM'),
('NCC03', N'Kho Sỉ DViP Official', '0911222333', N'Thanh Trì, Hà Nội'),
('NCC04', N'Xưởng Ốp Lưng Quảng Châu', '0944555666', N'Thâm Quyến, TQ'),
('NCC05', N'Phân phối Kính KingKong', '0933777888', N'Hai Bà Trưng, Hà Nội'),
('NCC06', N'Tai Nghe KST', '0922111000', N'Cầu Giấy, Hà Nội'),
('NCC07', N'Phụ kiện Vinet', '0966444222', N'Thanh Xuân, Hà Nội'),
('NCC08', N'Tổng Kho Tripod SG', '0977888999', N'Bình Tân, TP.HCM');

INSERT INTO PHIEU_NHAP (MaPN, MaKho, MaNCC, NguoiTao, NguoiDuyet, TrangThai, TongTien) VALUES
('PN01', 'K00', 'NCC01', 'NV05', 'NV01', N'Đã xác nhận', 10000000),
('PN02', 'K00', 'NCC02', 'NV05', 'NV01', N'Đã xác nhận', 15000000),
('PN03', 'K01', 'NCC03', 'NV04', NULL, N'Chờ xác nhận', 0),
('PN04', 'K01', 'NCC04', 'NV04', 'NV02', N'Đã xác nhận', 5000000),
('PN05', 'K02', 'NCC05', 'NV08', 'NV06', N'Đã xác nhận', 4750000),
('PN06', 'K02', 'NCC06', 'NV08', NULL, N'Chờ xác nhận', 0),
('PN07', 'K00', 'NCC07', 'NV05', 'NV01', N'Đã hủy', 0),
('PN08', 'K03', 'NCC08', 'NV09', 'NV10', N'Đã xác nhận', 2000000);

INSERT INTO CHI_TIET_PHIEU_NHAP (MaPN, MaSP, SoLuongDuKien, SoLuongThucNhan, DonGiaNhap) VALUES
('PN01', 'SP01', 100, 100, 100000),
('PN02', 'SP02', 150, 150, 100000),
('PN03', 'SP05', 50, NULL, 200000),
('PN04', 'SP03', 200, 200, 25000),
('PN05', 'SP04', 100, 95, 50000),
('PN06', 'SP07', 30, NULL, 150000),
('PN07', 'SP08', 50, NULL, 40000),
('PN08', 'SP06', 40, 40, 50000);

INSERT INTO HOA_DON (MaHD, MaChiNhanh, MaNV, NgayLap, PhuongThucThanhToan, TongTien, TrangThai) VALUES
('HD01', 'CN01', 'NV03', '2026-06-15T10:00:00', N'Tiền mặt', 130000, N'Đã thanh toán'),
('HD02', 'CN01', 'NV03', '2026-11-25T14:30:00', N'Chuyển khoản thủ công', 396000, N'Đã thanh toán'),
('HD03', 'CN02', 'NV07', '2026-11-26T09:15:00', N'Tiền mặt', 90000, N'Đã thanh toán'),
('HD04', 'CN02', 'NV07', '2026-11-28T16:00:00', N'Chuyển khoản thủ công', 350000, N'Đã thanh toán'),
('HD05', 'CN01', 'NV03', '2026-12-01T11:20:00', N'Tiền mặt', 290000, N'Đã thanh toán'),
('HD06', 'CN01', 'NV03', '2026-12-03T15:45:00', N'Chuyển khoản thủ công', 180000, N'Đã thanh toán'),
('HD07', 'CN02', 'NV07', '2026-12-05T13:10:00', N'Tiền mặt', 120000, N'Đã thanh toán'),
('HD08', 'CN02', 'NV07', '2026-12-08T17:00:00', N'Chuyển khoản thủ công', 220000, N'Đã thanh toán');

INSERT INTO CT_HOA_DON (MaHD, MaSP, SoLuong, DonGia, MaKM, MucGiamGia, GiaBanSauGiam, ThanhTien) VALUES
('HD01', 'SP01', 1, 150000, 'KM01', 20000, 130000, 130000),
('HD02', 'SP02', 2, 220000, 'KM02', 22000, 198000, 396000),
('HD03', 'SP03', 1, 90000, NULL, 0, 90000, 90000),
('HD04', 'SP05', 1, 350000, NULL, 0, 350000, 350000),
('HD05', 'SP07', 1, 290000, NULL, 0, 290000, 290000),
('HD06', 'SP06', 1, 180000, NULL, 0, 180000, 180000),
('HD07', 'SP04', 1, 120000, NULL, 0, 120000, 120000),
('HD08', 'SP02', 1, 220000, NULL, 0, 220000, 220000);

INSERT INTO PHIEU_TRA_HANG (MaPTH, MaHD, MaChiNhanh, MaNV, NguoiXacNhan, TrangThai) VALUES
('PTH01', 'HD01', 'CN01', 'NV03', 'NV02', N'Đã xác nhận'),
('PTH02', 'HD02', 'CN01', 'NV03', 'NV02', N'Đã xác nhận'),
('PTH03', 'HD03', 'CN02', 'NV07', NULL, N'Chờ xác nhận'),
('PTH04', 'HD04', 'CN02', 'NV07', 'NV06', N'Đã xác nhận'),
('PTH05', 'HD05', 'CN01', 'NV03', 'NV02', N'Đã xác nhận'),
('PTH06', 'HD06', 'CN01', 'NV03', NULL, N'Chờ xác nhận'),
('PTH07', 'HD07', 'CN02', 'NV07', 'NV06', N'Đã xác nhận'),
('PTH08', 'HD08', 'CN02', 'NV07', 'NV06', N'Đã xác nhận');

INSERT INTO CHI_TIET_PHIEU_TRA_HANG (MaPTH, MaSP, SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi) VALUES
('PTH01', 'SP01', 1, N'Cáp sạc lỗi không nhận điện', N'Hàng hỏng', N'Đổi sản phẩm', 'SP08', 1),
('PTH02', 'SP02', 1, N'Củ sạc bị nứt vỏ', N'Hàng hỏng', N'Hủy/Loại bỏ', NULL, NULL),
('PTH03', 'SP03', 1, N'Đổi qua ốp màu khác', N'Chờ kiểm tra', N'Đổi sản phẩm', 'SP03', 1),
('PTH04', 'SP05', 1, N'Sạc dự phòng không lên pin', N'Hàng hỏng', N'Đổi sản phẩm', 'SP05', 1),
('PTH05', 'SP07', 1, N'Tai nghe rè', N'Hàng hỏng', N'Nhập lại kho', NULL, NULL),
('PTH06', 'SP06', 1, N'Tripod thiếu chân', N'Chờ kiểm tra', N'Nhập lại kho', NULL, NULL),
('PTH07', 'SP04', 1, N'Kính cường lực xước', N'Hàng hỏng', N'Đổi sản phẩm', 'SP04', 1),
('PTH08', 'SP02', 1, N'Sạc nóng', N'Hàng hỏng', N'Đổi sản phẩm', 'SP02', 1);

INSERT INTO HANG_HUY (MaHH, MaKho, MaSP, TrangThaiHangGoc, SoLuong, LyDo, NguoiLap, NguoiDuyet, TrangThai) VALUES
('HH01', 'K01', 'SP01', N'Hàng hỏng', 2, N'Cáp sạc đứt ngầm', 'NV04', 'NV02', N'Đã duyệt'),
('HH02', 'K01', 'SP02', N'Hàng hỏng', 1, N'Củ sạc cháy mạch', 'NV04', 'NV02', N'Đã duyệt'),
('HH03', 'K02', 'SP05', N'Hàng hỏng', 1, N'Pin phồng rộp', 'NV08', NULL, N'Chờ duyệt'),
('HH04', 'K00', 'SP04', N'Hàng hỏng', 5, N'Vỡ kính trong kho', 'NV05', 'NV01', N'Đã duyệt'),
('HH05', 'K01', 'SP07', N'Hàng hết hạn', 2, N'Lỗi pin do để quá lâu', 'NV04', 'NV02', N'Đã duyệt'),
('HH06', 'K02', 'SP08', N'Hàng hỏng', 3, N'Đứt dây', 'NV08', 'NV06', N'Đã duyệt'),
('HH07', 'K00', 'SP03', N'Hàng hỏng', 10, N'Ốp bị ố vàng', 'NV05', 'NV01', N'Đã duyệt'),
('HH08', 'K01', 'SP06', N'Hàng hỏng', 1, N'Gãy khớp nối', 'NV04', 'NV02', N'Đã duyệt');

INSERT INTO PHIEU_KIEM_KE (MaPKK, MaKho, NguoiKiemKe, NguoiDuyet, TrangThai) VALUES
('PKK01', 'K01', 'NV04', 'NV02', N'Đã phê duyệt'),
('PKK02', 'K02', 'NV08', 'NV06', N'Đã phê duyệt'),
('PKK03', 'K00', 'NV05', 'NV01', N'Đã phê duyệt'),
('PKK04', 'K01', 'NV04', NULL, N'Đang kiểm kê'),
('PKK05', 'K02', 'NV08', 'NV06', N'Đã phê duyệt'),
('PKK06', 'K00', 'NV05', 'NV01', N'Đã phê duyệt'),
('PKK07', 'K03', 'NV09', 'NV10', N'Đã phê duyệt'),
('PKK08', 'K01', 'NV04', 'NV02', N'Đã phê duyệt');

INSERT INTO CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong, SoLuongThucTe, NguyenNhan) VALUES
('PKK01', 'SP01', N'Hàng bán được', 150, 149, N'Thất thoát trong kho'),
('PKK02', 'SP02', N'Hàng bán được', 30, 30, N'Khớp'),
('PKK03', 'SP03', N'Hàng bán được', 502, 502, N'Khớp với tồn kho'),
('PKK04', 'SP04', N'Chờ kiểm tra', 30, NULL, NULL),
('PKK05', 'SP05', N'Hàng bán được', 100, 99, N'Mất tem mác'),
('PKK06', 'SP06', N'Hàng bán được', 0, 0, N'Chưa có hàng trong kho'),
('PKK07', 'SP07', N'Hàng bán được', 0, 0, N'Chưa có hàng trong kho'),
('PKK08', 'SP08', N'Hàng bán được', 0, 0, N'Chưa có hàng trong kho');

INSERT INTO PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap, NguoiDuyet, NguoiXuat, NguoiNhan, TrangThai, NgayLap, NgayDuyet, NgayXuat, NgayNhan, NguoiXuLyChenhLech, ThoiDiemXuLyChenhLech, NoiDungXuLyChenhLech) VALUES
('PC01', 'K00', 'K01', 'NV05', 'NV01', 'NV05', 'NV04', N'Đã hoàn tất', '2026-11-01T08:00:00', '2026-11-01T10:00:00', '2026-11-02T09:00:00', '2026-11-03T14:00:00', NULL, NULL, NULL),
('PC02', 'K00', 'K02', 'NV05', 'NV01', 'NV05', 'NV08', N'Đã hoàn tất', '2026-11-01T08:30:00', '2026-11-01T11:00:00', '2026-11-02T09:30:00', '2026-11-03T15:00:00', NULL, NULL, NULL),
('PC03', 'K01', 'K02', 'NV04', 'NV02', 'NV04', NULL, N'Đang vận chuyển', '2026-11-05T08:00:00', '2026-11-05T10:00:00', '2026-11-06T09:00:00', NULL, NULL, NULL, NULL),
('PC04', 'K00', 'K01', 'NV05', 'NV01', 'NV05', 'NV04', N'Đã hoàn tất', '2026-11-10T08:00:00', '2026-11-10T10:00:00', '2026-11-11T09:00:00', '2026-11-12T14:00:00', NULL, NULL, NULL),
('PC05', 'K00', 'K01', 'NV05', NULL, NULL, NULL, N'Chờ duyệt', '2026-11-14T08:00:00', NULL, NULL, NULL, NULL, NULL, NULL),
('PC06', 'K02', 'K01', 'NV08', 'NV06', 'NV08', 'NV04', N'Chờ xử lý chênh lệch', '2026-11-15T08:00:00', '2026-11-15T10:00:00', '2026-11-16T09:00:00', '2026-11-17T14:00:00', 'NV06', '2026-11-17T16:00:00', N'Chờ đối chiếu camera xuất kho K02'),
('PC07', 'K00', 'K02', 'NV05', 'NV01', 'NV05', 'NV08', N'Đã hoàn tất', '2026-11-20T08:00:00', '2026-11-20T10:00:00', '2026-11-21T09:00:00', '2026-11-22T14:00:00', NULL, NULL, NULL),
('PC08', 'K00', 'K01', 'NV05', 'NV01', 'NV05', NULL, N'Đang vận chuyển', '2026-11-25T08:00:00', '2026-11-25T10:00:00', '2026-11-26T09:00:00', NULL, NULL, NULL, NULL);

INSERT INTO CHI_TIET_PHIEU_CHUYEN (MaPC, MaSP, SoLuongXuat, SoLuongDangVanChuyen, SoLuongNhan, SoLuongChenhLech) VALUES
('PC01', 'SP01', 50, 0, 50, 0),
('PC02', 'SP02', 30, 0, 30, 0),
('PC03', 'SP03', 20, 20, NULL, NULL),
('PC04', 'SP04', 100, 0, 100, 0),
('PC05', 'SP05', 40, NULL, NULL, NULL),
('PC06', 'SP06', 15, 0, 14, 1),
('PC07', 'SP07', 50, 0, 50, 0),
('PC08', 'SP08', 25, 25, NULL, NULL);

INSERT INTO LICH_SU_BIEN_DONG_TON_KHO (MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, TrangThaiHang, MaChungTu, NguoiThucHien) VALUES
('K00', 'SP02', N'Nhập hàng', 700, 150, 850, N'Hàng bán được', 'PN02', 'NV05'),
('K00', 'SP02', N'Xuất chuyển kho', 850, -30, 820, N'Hàng bán được', 'PC02', 'NV05'),
('K00', 'SP01', N'Nhập hàng', 900, 100, 1000, N'Hàng bán được', 'PN01', 'NV05'),
('K01', 'SP01', N'Bán hàng', 150, -1, 149, N'Hàng bán được', 'HD01', 'NV03'),
('K01', 'SP02', N'Trả hàng', 4, 1, 5, N'Hàng hỏng', 'PTH02', 'NV03'),
('K01', 'SP03', N'Nhập hàng', 0, 200, 200, N'Hàng bán được', 'PN04', 'NV04'),
('K02', 'SP02', N'Nhận chuyển kho', 0, 30, 30, N'Hàng bán được', 'PC02', 'NV08'),
('K00', 'SP04', N'Hủy hàng', 20, -5, 15, N'Hàng hỏng', 'HH04', 'NV05');
GO
PRINT N'02_seed_data: hoàn tất chèn dữ liệu mẫu chuẩn cho 24 bảng.';
GO
