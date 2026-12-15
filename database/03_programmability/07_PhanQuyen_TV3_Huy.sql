/* =====================================================================
   TV3 – FILE 07: PHÂN QUYỀN CSDL (role / user / GRANT / DENY)
   ---------------------------------------------------------------------
   Mô hình: ứng dụng đăng nhập người dùng bằng TAI_KHOAN (sp_DangNhap) rồi kết nối CSDL bằng user theo vai trò.
   Role KHÔNG có quyền trực tiếp trên bảng (DENY) – chỉ được EXECUTE SP và SELECT view (ownership chaining: SP/view cùng chủ dbo
   nên vẫn đọc/ghi được bảng bên trong). Phạm vi chi nhánh/kho do SP kiểm tra lại theo @MaNV.
   Tạo Login thật + kiểm thử bằng login: xem 07B_TaoLogin.sql.
   Chạy sau file 03, 04, 05, 06.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO

IF DATABASE_PRINCIPAL_ID(N'role_Admin')          IS NULL CREATE ROLE role_Admin;
IF DATABASE_PRINCIPAL_ID(N'role_QuanLyChiNhanh') IS NULL CREATE ROLE role_QuanLyChiNhanh;
IF DATABASE_PRINCIPAL_ID(N'role_NVBanHang')      IS NULL CREATE ROLE role_NVBanHang;
IF DATABASE_PRINCIPAL_ID(N'role_NVKho')          IS NULL CREATE ROLE role_NVKho;
IF DATABASE_PRINCIPAL_ID(N'role_DangNhap')       IS NULL CREATE ROLE role_DangNhap;   -- chỉ được gọi sp_DangNhap
GO

-- User không đăng nhập (dùng cho demo/kiểm thử); gắn Login thật bằng 07B_TaoLogin.sql
IF DATABASE_PRINCIPAL_ID(N'usr_login')   IS NULL CREATE USER usr_login   WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_admin')   IS NULL CREATE USER usr_admin   WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_quanly')  IS NULL CREATE USER usr_quanly  WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_banhang') IS NULL CREATE USER usr_banhang WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_kho')     IS NULL CREATE USER usr_kho     WITHOUT LOGIN;
GO
IF IS_ROLEMEMBER(N'role_DangNhap', N'usr_login') = 0        ALTER ROLE role_DangNhap       ADD MEMBER usr_login;
IF IS_ROLEMEMBER(N'role_Admin', N'usr_admin') = 0           ALTER ROLE role_Admin          ADD MEMBER usr_admin;
IF IS_ROLEMEMBER(N'role_QuanLyChiNhanh', N'usr_quanly') = 0 ALTER ROLE role_QuanLyChiNhanh ADD MEMBER usr_quanly;
IF IS_ROLEMEMBER(N'role_NVBanHang', N'usr_banhang') = 0     ALTER ROLE role_NVBanHang      ADD MEMBER usr_banhang;
IF IS_ROLEMEMBER(N'role_NVKho', N'usr_kho') = 0             ALTER ROLE role_NVKho          ADD MEMBER usr_kho;
GO

-- 1. Cấm truy cập trực tiếp mọi bảng (kể cả TAI_KHOAN chứa mật khẩu); bỏ qua bảng lịch sử của temporal
DECLARE @sqlDeny NVARCHAR(MAX) = N'';
SELECT @sqlDeny += N'DENY SELECT, INSERT, UPDATE, DELETE ON dbo.' + QUOTENAME(name)
                 + N' TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho, role_DangNhap;' + CHAR(10)
FROM sys.tables
WHERE schema_id = SCHEMA_ID(N'dbo') AND temporal_type <> 1;
EXEC sp_executesql @sqlDeny;
GO

-- 2. Quyền dùng table type (bắt buộc để truyền tham số bảng)
GRANT EXECUTE ON TYPE::dbo.DS_KhuyenMaiSP  TO role_Admin;
GRANT EXECUTE ON TYPE::dbo.DS_HangBan      TO role_NVBanHang;
GRANT EXECUTE ON TYPE::dbo.DS_HangTra      TO role_NVBanHang;
GRANT EXECUTE ON TYPE::dbo.DS_ChiTietNhap  TO role_NVKho, role_QuanLyChiNhanh;
GRANT EXECUTE ON TYPE::dbo.DS_ThucNhan     TO role_NVKho;
GRANT EXECUTE ON TYPE::dbo.DS_HangChuyen   TO role_NVKho, role_QuanLyChiNhanh;
GRANT EXECUTE ON TYPE::dbo.DS_NhanChuyen   TO role_NVKho;
GRANT EXECUTE ON TYPE::dbo.DS_KiemKe       TO role_NVKho;
GO

-- 3. Đăng nhập
GRANT EXECUTE ON dbo.sp_DangNhap TO role_DangNhap;

-- 4. Tra cứu chung – mọi vai trò đã đăng nhập; phạm vi do SP kiểm tra
GRANT EXECUTE ON dbo.sp_TraCuuSanPham      TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT EXECUTE ON dbo.sp_TraCuuTonKho       TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT SELECT  ON dbo.vw_SanPhamGiaHienTai  TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;

-- 5. Nhân viên bán hàng
GRANT EXECUTE ON dbo.sp_LapHoaDon          TO role_NVBanHang;
GRANT EXECUTE ON dbo.sp_TaoPhieuTraHang    TO role_NVBanHang;
GRANT EXECUTE ON dbo.sp_ChiTietHoaDonDeTra TO role_NVBanHang;
GRANT SELECT  ON dbo.vw_ChiTietHoaDon      TO role_NVBanHang;

-- 6. Nhân viên kho
GRANT EXECUTE ON dbo.sp_TaoPhieuNhap           TO role_NVKho;
GRANT EXECUTE ON dbo.sp_GhiNhanThucNhan        TO role_NVKho;
GRANT EXECUTE ON dbo.sp_TaoPhieuChuyen         TO role_NVKho;
GRANT EXECUTE ON dbo.sp_XuatKhoPhieuChuyen     TO role_NVKho;
GRANT EXECUTE ON dbo.sp_NhanHangPhieuChuyen    TO role_NVKho;
GRANT EXECUTE ON dbo.sp_LapPhieuHuy            TO role_NVKho;
GRANT EXECUTE ON dbo.sp_GuiKetQuaKiemKe        TO role_NVKho;
GRANT EXECUTE ON dbo.sp_ThongKeTonKho          TO role_NVKho;
GRANT EXECUTE ON dbo.sp_BaoCaoXuatNhapTon      TO role_NVKho;
GRANT EXECUTE ON dbo.sp_ThongKeNhapHang        TO role_NVKho;
GRANT EXECUTE ON dbo.sp_TraCuuLichSuTonKho     TO role_NVKho;
GRANT SELECT  ON dbo.vw_TonKhoChiTiet          TO role_NVKho;
GRANT SELECT  ON dbo.vw_TonKhoTongHop          TO role_NVKho;
GRANT SELECT  ON dbo.vw_CanhBaoTonKho          TO role_NVKho;

-- 7. Quản lý chi nhánh: duyệt/xác nhận chứng từ + báo cáo
GRANT EXECUTE ON dbo.sp_ThemNhanVien           TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_CapNhatNhanVien        TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TaoPhieuNhap           TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetPhieuNhap         TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_XacNhanPhieuTraHang    TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TaoPhieuKiemKe         TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetKiemKe            TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TaoPhieuChuyen         TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetPhieuChuyen       TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_XuLyChenhLechPhieuChuyen TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetPhieuHuy          TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_ThongKeDoanhThu        TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TopSanPhamBanChay      TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_ThongKeNhapHang        TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_ThongKeTonKho          TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_BaoCaoXuatNhapTon      TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TraCuuLichSuTonKho     TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_ChungTuChoXuLy         TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_TonKhoChiTiet          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_TonKhoTongHop          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_CanhBaoTonKho          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_ChiTietHoaDon          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_DoanhThuThang          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_SanPhamBanChay         TO role_QuanLyChiNhanh;

-- 8. Admin: quản trị hệ thống + duyệt kho tổng + xem toàn bộ
GRANT EXECUTE ON dbo.sp_TaoTaiKhoan            TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatTaiKhoan        TO role_Admin;
GRANT EXECUTE ON dbo.sp_MoKhoaTaiKhoan         TO role_Admin;
GRANT EXECUTE ON dbo.sp_DatLaiMatKhau          TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemNhanVien           TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatNhanVien        TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemChiNhanh           TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatChiNhanh        TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatKho             TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemDanhMuc            TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatDanhMuc         TO role_Admin;
GRANT EXECUTE ON dbo.sp_XoaDanhMuc             TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemSanPham            TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatSanPham         TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatGiaBan          TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemKhuyenMai          TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatKhuyenMai       TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemNhaCungCap         TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatNhaCungCap      TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetPhieuNhap         TO role_Admin;
GRANT EXECUTE ON dbo.sp_TaoPhieuKiemKe         TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetKiemKe            TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetPhieuChuyen       TO role_Admin;
GRANT EXECUTE ON dbo.sp_XuLyChenhLechPhieuChuyen TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetPhieuHuy          TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThongKeDoanhThu        TO role_Admin;
GRANT EXECUTE ON dbo.sp_TopSanPhamBanChay      TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThongKeNhapHang        TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThongKeTonKho          TO role_Admin;
GRANT EXECUTE ON dbo.sp_BaoCaoXuatNhapTon      TO role_Admin;
GRANT EXECUTE ON dbo.sp_TraCuuLichSuTonKho     TO role_Admin;
GRANT SELECT  ON dbo.vw_ChungTuChoXuLy         TO role_Admin;
GRANT SELECT  ON dbo.vw_TonKhoChiTiet          TO role_Admin;
GRANT SELECT  ON dbo.vw_TonKhoTongHop          TO role_Admin;
GRANT SELECT  ON dbo.vw_CanhBaoTonKho          TO role_Admin;
GRANT SELECT  ON dbo.vw_ChiTietHoaDon          TO role_Admin;
GRANT SELECT  ON dbo.vw_DoanhThuThang          TO role_Admin;
GRANT SELECT  ON dbo.VW_SanPhamBanChay         TO role_Admin;
GO

-- 9. Bổ sung phân quyền đầy đủ cho toàn bộ 18 View, 4 Function và 9 SP báo cáo của TV5 (Lan Hương)
-- 9a. 4 Function của TV5
GRANT EXECUTE ON dbo.FN_TinhTongTienHoaDon     TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
GRANT EXECUTE ON dbo.FN_TinhSoLuongTonKho      TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT EXECUTE ON dbo.FN_TinhDoanhThu           TO role_Admin, role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.FN_TongSoLuongSanPhamBan  TO role_Admin, role_QuanLyChiNhanh;

-- 9b. 18 View của TV5
GRANT SELECT  ON dbo.VW_DanhSachSanPham        TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT SELECT  ON dbo.VW_LichSuGiaBan           TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT SELECT  ON dbo.VW_TonKhoTheoChiNhanh     TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT SELECT  ON dbo.VW_BaoCaoTonKhoTheoTrangThai TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_LichSuNhapHang         TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_BaoCaoNhapHang         TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_LichSuChuyenKho        TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_HangDangVanChuyen      TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_KetQuaKiemKe           TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_HangHuy                TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_NhatKyBienDongTonKho   TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_BaoCaoNhapXuatTon      TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT SELECT  ON dbo.VW_DanhSachHoaDon         TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
GRANT SELECT  ON dbo.VW_LichSuTraHang          TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
GRANT SELECT  ON dbo.VW_DoanhThuTheoNgay       TO role_Admin, role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.VW_DoanhThuTheoThang      TO role_Admin, role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.VW_DoanhThuTheoChiNhanh   TO role_Admin, role_QuanLyChiNhanh;
-- VW_SanPhamBanChay đã được cấp ở trên cho role_Admin và role_QuanLyChiNhanh

-- 9c. 9 Stored Procedure báo cáo/tra cứu của TV5 (tự kiểm tra BR02/BR03 theo @TenDangNhap)
GRANT EXECUTE ON dbo.SP_TraCuuHoaDon           TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
GRANT EXECUTE ON dbo.SP_TraCuuLichSuTraHang    TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
GRANT EXECUTE ON dbo.SP_ThongKeDoanhThuChiNhanh TO role_Admin, role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.SP_ThongKeDoanhThuThoiGian TO role_Admin, role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.SP_ThongKeSanPhamBanChay  TO role_Admin, role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.SP_TraCuuLichSuNhapHang   TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT EXECUTE ON dbo.SP_TraCuuLichSuChuyenKho  TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT EXECUTE ON dbo.SP_ThongKeNhapXuatTon     TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GRANT EXECUTE ON dbo.SP_ThongKeKetQuaKiemKe    TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GO

/* sp_CapNhatTonKho là SP nội bộ: KHÔNG cấp quyền cho role nào.
   Nếu bị từ chối quyền khi dùng NEXT VALUE FOR (một số môi trường), bổ sung, ví dụ:
     GRANT UPDATE ON OBJECT::dbo.seq_HD TO role_NVBanHang;   (tương tự các sequence khác) */
PRINT N'07_PhanQuyen: hoàn tất phân quyền (đã gộp đầy đủ đối tượng TV3 + TV5).';
GO
