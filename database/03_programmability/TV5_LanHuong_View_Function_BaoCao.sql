/* ============================================================================
   TV5 – LAN HƯƠNG (VIEW, FUNCTION & STORED PROCEDURE BÁO CÁO / TRA CỨU)
   File: TV5_LanHuong_View_Function_BaoCao.sql
   Bao gồm:
     1. 18 View báo cáo/tra cứu chuẩn hóa (gồm bản hợp nhất dbo.VW_SanPhamBanChay)
     2. 4 Scalar Function tính toán doanh thu / tồn kho / hóa đơn
     3. 9 Stored Procedure báo cáo & tra cứu có kiểm soát phạm vi dữ liệu BR02/BR03
     4. Bộ kiểm thử tự động toàn bộ View, Function, SP & phân quyền
   ============================================================================ */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- ============================================================================
-- PHẦN 1: 18 VIEW BÁO CÁO & TRA CỨU (view_TV5_LanHuong.sql)
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO
CREATE OR ALTER VIEW dbo.VW_DanhSachSanPham AS
SELECT SP.MaSP, SP.TenSP, DM.MaDanhMuc, DM.TenDanhMuc, SP.DonViTinh
FROM dbo.SAN_PHAM SP JOIN dbo.DANH_MUC DM ON SP.MaDanhMuc = DM.MaDanhMuc;
GO

CREATE OR ALTER VIEW dbo.VW_TonKhoTheoChiNhanh AS
SELECT CN.MaChiNhanh, CN.TenChiNhanh, K.MaKho, K.TenKho, K.LoaiKho,
       SP.MaSP, SP.TenSP, TK.TrangThaiHang, TK.SoLuongTon, TK.NgayCapNhat
FROM dbo.TON_KHO TK JOIN dbo.KHO K ON TK.MaKho = K.MaKho
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.SAN_PHAM SP ON TK.MaSP = SP.MaSP;
GO

CREATE OR ALTER VIEW dbo.VW_LichSuNhapHang AS
SELECT PN.MaPN, PN.NgayTao, K.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh,
       NCC.MaNCC, NCC.TenNCC, SP.MaSP, SP.TenSP, CT.SoLuongDuKien,
       CT.SoLuongThucNhan, CT.DonGiaNhap,
       CASE WHEN PN.TrangThai = N'Đã xác nhận' AND CT.SoLuongThucNhan IS NOT NULL THEN CT.SoLuongThucNhan * CT.DonGiaNhap END AS ThanhTien,
       PN.NguoiTao AS MaNguoiTao, NV.HoTen AS NguoiTao,
       PN.NguoiDuyet, ND.HoTen AS TenNguoiDuyet, PN.TrangThai
FROM dbo.PHIEU_NHAP PN JOIN dbo.CHI_TIET_PHIEU_NHAP CT ON PN.MaPN = CT.MaPN
JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
JOIN dbo.KHO K ON PN.MaKho = K.MaKho
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.NHA_CUNG_CAP NCC ON PN.MaNCC = NCC.MaNCC
JOIN dbo.NHAN_VIEN NV ON PN.NguoiTao = NV.MaNV
LEFT JOIN dbo.NHAN_VIEN ND ON PN.NguoiDuyet = ND.MaNV;
GO

CREATE OR ALTER VIEW dbo.VW_DanhSachHoaDon AS
SELECT HD.MaHD, HD.NgayLap, CN.MaChiNhanh, CN.TenChiNhanh, HD.MaNV,
       NV.HoTen AS TenNhanVien, CT.MaSP, SP.TenSP, CT.SoLuong, CT.DonGia,
       CT.MaKM, CT.MucGiamGia, CT.GiaBanSauGiam, CT.ThanhTien,
       CT.SoLuong * (CT.DonGia - CT.GiaBanSauGiam) AS TienGiamGia,
       HD.TongTien, HD.PhuongThucThanhToan, HD.TrangThai
FROM dbo.HOA_DON HD LEFT JOIN dbo.CT_HOA_DON CT ON HD.MaHD = CT.MaHD
LEFT JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
JOIN dbo.CHI_NHANH CN ON HD.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.NHAN_VIEN NV ON HD.MaNV = NV.MaNV;
GO

CREATE OR ALTER VIEW dbo.VW_DoanhThuTheoNgay AS
WITH GiamGiaHoaDon AS (
    SELECT MaHD, SUM(SoLuong * (DonGia - GiaBanSauGiam)) AS TongGiamGia,
           SUM(CAST(SoLuong AS BIGINT)) AS TongSoLuongBan
    FROM dbo.CT_HOA_DON GROUP BY MaHD
)
SELECT CAST(HD.NgayLap AS DATE) AS Ngay, CN.MaChiNhanh, CN.TenChiNhanh,
       COUNT(HD.MaHD) AS SoHoaDon, SUM(HD.TongTien) AS DoanhThu,
       SUM(ISNULL(GG.TongGiamGia, 0)) AS TongGiamGia,
       SUM(ISNULL(GG.TongSoLuongBan, 0)) AS TongSoLuongBan
FROM dbo.HOA_DON HD JOIN dbo.CHI_NHANH CN ON HD.MaChiNhanh = CN.MaChiNhanh
LEFT JOIN GiamGiaHoaDon GG ON HD.MaHD = GG.MaHD
WHERE HD.TrangThai = N'Đã thanh toán'
GROUP BY CAST(HD.NgayLap AS DATE), CN.MaChiNhanh, CN.TenChiNhanh;
GO

CREATE OR ALTER VIEW dbo.VW_DoanhThuTheoThang AS
SELECT YEAR(Ngay) AS Nam, MONTH(Ngay) AS Thang, MaChiNhanh, TenChiNhanh,
       SUM(SoHoaDon) AS SoHoaDon, SUM(DoanhThu) AS DoanhThu,
       SUM(TongGiamGia) AS TongGiamGia, SUM(TongSoLuongBan) AS TongSoLuongBan
FROM dbo.VW_DoanhThuTheoNgay
GROUP BY YEAR(Ngay), MONTH(Ngay), MaChiNhanh, TenChiNhanh;
GO

CREATE OR ALTER VIEW dbo.VW_DoanhThuTheoChiNhanh AS
WITH CT AS (
    SELECT MaHD, SUM(CAST(SoLuong AS BIGINT)) AS TongSoLuongBan,
           SUM(SoLuong * (DonGia - GiaBanSauGiam)) AS TongGiamGia
    FROM dbo.CT_HOA_DON GROUP BY MaHD
)
SELECT CN.MaChiNhanh, CN.TenChiNhanh, COUNT(HD.MaHD) AS SoHoaDon,
       ISNULL(SUM(HD.TongTien), 0) AS DoanhThu,
       ISNULL(SUM(CT.TongSoLuongBan), 0) AS TongSoLuongBan,
       ISNULL(SUM(CT.TongGiamGia), 0) AS TongGiamGia
FROM dbo.CHI_NHANH CN LEFT JOIN dbo.HOA_DON HD
    ON CN.MaChiNhanh = HD.MaChiNhanh AND HD.TrangThai = N'Đã thanh toán'
LEFT JOIN CT ON HD.MaHD = CT.MaHD
GROUP BY CN.MaChiNhanh, CN.TenChiNhanh;
GO

CREATE OR ALTER VIEW dbo.VW_SanPhamBanChay AS
SELECT SP.MaSP, SP.TenSP, SUM(CT.SoLuong) AS TongSoLuongBan,
       SUM(CT.ThanhTien) AS TongDoanhThu,
       DENSE_RANK() OVER (ORDER BY SUM(CT.SoLuong) DESC) AS XepHang
FROM dbo.SAN_PHAM SP JOIN dbo.CT_HOA_DON CT ON SP.MaSP = CT.MaSP
JOIN dbo.HOA_DON HD ON CT.MaHD = HD.MaHD
WHERE HD.TrangThai = N'Đã thanh toán'
GROUP BY SP.MaSP, SP.TenSP;
GO

CREATE OR ALTER VIEW dbo.VW_BaoCaoNhapXuatTon AS
WITH B AS (
    SELECT *, CAST(ThoiGian AS DATE) AS Ngay,
        LAG(SoLuongSau) OVER (PARTITION BY MaKho, MaSP, TrangThaiHang ORDER BY ThoiGian, MaBD) AS TonSauTruoc,
        ROW_NUMBER() OVER (PARTITION BY MaKho, MaSP, TrangThaiHang, CAST(ThoiGian AS DATE) ORDER BY ThoiGian, MaBD) AS RN1,
        ROW_NUMBER() OVER (PARTITION BY MaKho, MaSP, TrangThaiHang, CAST(ThoiGian AS DATE) ORDER BY ThoiGian DESC, MaBD DESC) AS RN2
    FROM dbo.LICH_SU_BIEN_DONG_TON_KHO
), D AS (
    SELECT MaKho, MaSP, TrangThaiHang, Ngay,
        MAX(CASE WHEN RN1 = 1 THEN SoLuongTruoc END) AS TonDau,
        SUM(CASE WHEN LoaiNghiepVu IN (N'Nhập hàng', N'Nhận chuyển kho', N'Trả hàng') AND SoLuongThayDoi > 0 THEN CAST(SoLuongThayDoi AS BIGINT) ELSE 0 END) AS TongNhap,
        SUM(CASE WHEN LoaiNghiepVu IN (N'Bán hàng', N'Xuất chuyển kho', N'Hủy hàng', N'Đổi hàng') AND SoLuongThayDoi < 0 THEN -CAST(SoLuongThayDoi AS BIGINT) ELSE 0 END) AS TongXuat,
        SUM(CAST(SoLuongThayDoi AS BIGINT)) AS TongBienDong,
        SUM(CASE WHEN NOT ((LoaiNghiepVu IN (N'Nhập hàng', N'Nhận chuyển kho', N'Trả hàng') AND SoLuongThayDoi > 0) OR (LoaiNghiepVu IN (N'Bán hàng', N'Xuất chuyển kho', N'Hủy hàng', N'Đổi hàng') AND SoLuongThayDoi < 0)) THEN CAST(SoLuongThayDoi AS BIGINT) ELSE 0 END) AS DieuChinhVaBienDongKhac,
        MAX(CASE WHEN RN2 = 1 THEN SoLuongSau END) AS TonCuoiNhatKy,
        SUM(CASE WHEN TonSauTruoc IS NOT NULL AND TonSauTruoc <> SoLuongTruoc THEN 1 ELSE 0 END) AS SoLoiLienTuc,
        SUM(CASE WHEN CAST(SoLuongTruoc AS BIGINT) + SoLuongThayDoi <> SoLuongSau THEN 1 ELSE 0 END) AS SoLoiPhepTinh
    FROM B GROUP BY MaKho, MaSP, TrangThaiHang, Ngay
)
SELECT D.Ngay, K.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh,
       SP.MaSP, SP.TenSP, D.TrangThaiHang, D.TonDau, D.TongNhap, D.TongXuat, D.DieuChinhVaBienDongKhac, D.TongBienDong,
       D.TonDau + D.TongBienDong AS TonCuoi,
       D.TonCuoiNhatKy,
       D.TonCuoiNhatKy - (D.TonDau + D.TongBienDong) AS ChenhLechNhatKy,
       D.SoLoiLienTuc, D.SoLoiPhepTinh,
       CASE WHEN D.SoLoiLienTuc > 0 OR D.SoLoiPhepTinh > 0 OR D.TonCuoiNhatKy <> D.TonDau + D.TongBienDong
            THEN N'Cần đối chiếu' ELSE N'Khớp trong nhật ký' END AS KetQuaKiemTra
FROM D JOIN dbo.KHO K ON D.MaKho=K.MaKho
JOIN dbo.SAN_PHAM SP ON D.MaSP=SP.MaSP
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh=CN.MaChiNhanh;
GO

CREATE OR ALTER VIEW dbo.VW_LichSuTraHang AS
SELECT PTH.MaPTH, PTH.MaHD, PTH.NgayTra, CN.MaChiNhanh, CN.TenChiNhanh,
       K.MaKho, K.TenKho, K.LoaiKho, PTH.MaNV, NV.HoTen AS NhanVienLap,
       PTH.NguoiXacNhan, NXN.HoTen AS TenNguoiXacNhan,
       SP.MaSP, SP.TenSP, CT.SoLuongTra, CT.LyDoTra, CT.TinhTrangHang,
       CT.CachXuLy, CT.MaSPDoi, SPD.TenSP AS TenSanPhamDoi, CT.SoLuongDoi, PTH.TrangThai,
       CASE PTH.TrangThai WHEN N'Đã xác nhận' THEN N'Đã xác nhận'
            WHEN N'Chờ xác nhận' THEN N'Chờ xác nhận'
            WHEN N'Từ chối' THEN N'Từ chối' END AS KetQuaTraHang
FROM dbo.PHIEU_TRA_HANG PTH JOIN dbo.CHI_TIET_PHIEU_TRA_HANG CT ON PTH.MaPTH = CT.MaPTH
JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
JOIN dbo.CHI_NHANH CN ON PTH.MaChiNhanh = CN.MaChiNhanh
LEFT JOIN dbo.KHO K ON CN.MaChiNhanh = K.MaChiNhanh AND K.LoaiKho = N'Kho chi nhánh'
JOIN dbo.NHAN_VIEN NV ON PTH.MaNV = NV.MaNV
LEFT JOIN dbo.NHAN_VIEN NXN ON PTH.NguoiXacNhan = NXN.MaNV
LEFT JOIN dbo.SAN_PHAM SPD ON CT.MaSPDoi = SPD.MaSP;
GO

CREATE OR ALTER VIEW dbo.VW_KetQuaKiemKe AS
SELECT PKK.MaPKK, PKK.NgayKiemKe, K.MaKho, K.TenKho, K.LoaiKho,
       K.MaChiNhanh, CN.TenChiNhanh, SP.MaSP, SP.TenSP, CT.TrangThaiHang,
       CT.SoLuongHeThong, CT.SoLuongThucTe,
       CT.SoLuongThucTe - CT.SoLuongHeThong AS SoLuongChenhLech,
       CASE WHEN CT.SoLuongThucTe IS NULL THEN N'Chưa kiểm kê'
            WHEN CT.SoLuongThucTe > CT.SoLuongHeThong THEN N'Thừa hàng'
            WHEN CT.SoLuongThucTe < CT.SoLuongHeThong THEN N'Thiếu hàng'
            ELSE N'Khớp' END AS KetQuaKiemKe,
       CT.NguyenNhan, PKK.NguoiKiemKe AS MaNguoiKiemKe, NV.HoTen AS NguoiKiemKe,
       PKK.NguoiDuyet, ND.HoTen AS TenNguoiDuyet, PKK.TrangThai
FROM dbo.PHIEU_KIEM_KE PKK JOIN dbo.CHI_TIET_KIEM_KE CT ON PKK.MaPKK = CT.MaPKK
JOIN dbo.KHO K ON PKK.MaKho = K.MaKho
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
LEFT JOIN dbo.NHAN_VIEN NV ON PKK.NguoiKiemKe = NV.MaNV
LEFT JOIN dbo.NHAN_VIEN ND ON PKK.NguoiDuyet = ND.MaNV;
GO

CREATE OR ALTER VIEW dbo.VW_LichSuChuyenKho AS
SELECT PC.MaPC, PC.KhoGui, KG.TenKho AS TenKhoGui, KG.MaChiNhanh AS MaChiNhanhGui,
       CG.TenChiNhanh AS TenChiNhanhGui, KG.LoaiKho AS LoaiKhoGui,
       PC.KhoNhan, KN.TenKho AS TenKhoNhan, KN.MaChiNhanh AS MaChiNhanhNhan,
       CN.TenChiNhanh AS TenChiNhanhNhan, KN.LoaiKho AS LoaiKhoNhan,
       CT.MaSP, SP.TenSP, CT.SoLuongXuat,
       CT.SoLuongDangVanChuyen,
       CT.SoLuongNhan, CT.SoLuongChenhLech,
       CASE WHEN PC.NgayNhan IS NULL OR CT.SoLuongNhan IS NULL THEN N'Chưa nhận'
            WHEN CT.SoLuongNhan = CT.SoLuongXuat AND ISNULL(CT.SoLuongChenhLech, 0) = 0 THEN N'Đã nhận đủ'
            ELSE N'Có chênh lệch' END AS KetQuaNhanHang, PC.TrangThai,
       PC.NgayLap, PC.NgayDuyet, PC.NgayXuat, PC.NgayNhan,
       PC.NguoiLap, NL.HoTen AS TenNguoiLap, PC.NguoiDuyet, ND.HoTen AS TenNguoiDuyet,
       PC.NguoiXuat, NX.HoTen AS TenNguoiXuat, PC.NguoiNhan, NN.HoTen AS TenNguoiNhan
FROM dbo.PHIEU_CHUYEN PC JOIN dbo.CHI_TIET_PHIEU_CHUYEN CT ON PC.MaPC = CT.MaPC
JOIN dbo.KHO KG ON PC.KhoGui = KG.MaKho JOIN dbo.KHO KN ON PC.KhoNhan = KN.MaKho
LEFT JOIN dbo.CHI_NHANH CG ON KG.MaChiNhanh = CG.MaChiNhanh
LEFT JOIN dbo.CHI_NHANH CN ON KN.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
JOIN dbo.NHAN_VIEN NL ON PC.NguoiLap = NL.MaNV
LEFT JOIN dbo.NHAN_VIEN ND ON PC.NguoiDuyet = ND.MaNV
LEFT JOIN dbo.NHAN_VIEN NX ON PC.NguoiXuat = NX.MaNV
LEFT JOIN dbo.NHAN_VIEN NN ON PC.NguoiNhan = NN.MaNV;
GO

CREATE OR ALTER VIEW dbo.VW_HangHuy AS
SELECT HH.MaHH, HH.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh,
       HH.MaSP, SP.TenSP, HH.TrangThaiHangGoc, HH.SoLuong, HH.LyDo, HH.NgayHuy,
       HH.NguoiLap, NL.HoTen AS TenNguoiLap, HH.NguoiDuyet, ND.HoTen AS TenNguoiDuyet, HH.TrangThai
FROM dbo.HANG_HUY HH JOIN dbo.KHO K ON HH.MaKho = K.MaKho
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.SAN_PHAM SP ON HH.MaSP = SP.MaSP
JOIN dbo.NHAN_VIEN NL ON HH.NguoiLap = NL.MaNV
LEFT JOIN dbo.NHAN_VIEN ND ON HH.NguoiDuyet = ND.MaNV;
GO

CREATE OR ALTER VIEW dbo.VW_NhatKyBienDongTonKho AS
SELECT BD.MaBD, BD.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh,
       BD.MaSP, SP.TenSP, BD.LoaiNghiepVu, BD.SoLuongTruoc, BD.SoLuongThayDoi,
       BD.SoLuongSau, BD.TrangThaiHang, BD.MaChungTu, BD.ThoiGian,
       BD.NguoiThucHien, NV.HoTen AS TenNguoiThucHien
FROM dbo.LICH_SU_BIEN_DONG_TON_KHO BD JOIN dbo.KHO K ON BD.MaKho = K.MaKho
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.SAN_PHAM SP ON BD.MaSP = SP.MaSP
JOIN dbo.NHAN_VIEN NV ON BD.NguoiThucHien = NV.MaNV;
GO

CREATE OR ALTER VIEW dbo.VW_BaoCaoTonKhoTheoTrangThai AS
SELECT K.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh,
       SP.MaSP, SP.TenSP,
       SUM(CASE WHEN TK.TrangThaiHang = N'Hàng bán được' THEN TK.SoLuongTon ELSE 0 END) AS SoLuongBanDuoc,
       SUM(CASE WHEN TK.TrangThaiHang <> N'Hàng bán được' THEN TK.SoLuongTon ELSE 0 END) AS SoLuongKhongBanDuoc,
       SUM(CASE WHEN TK.TrangThaiHang = N'Hàng hỏng' THEN TK.SoLuongTon ELSE 0 END) AS SoLuongHangHong,
       SUM(CASE WHEN TK.TrangThaiHang = N'Chờ kiểm tra' THEN TK.SoLuongTon ELSE 0 END) AS SoLuongChoKiemTra,
       SUM(CASE WHEN TK.TrangThaiHang = N'Hàng hết hạn' THEN TK.SoLuongTon ELSE 0 END) AS SoLuongHetHan,
       SUM(TK.SoLuongTon) AS TongTonKho
FROM dbo.TON_KHO TK JOIN dbo.KHO K ON TK.MaKho = K.MaKho
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.SAN_PHAM SP ON TK.MaSP = SP.MaSP
GROUP BY K.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh, SP.MaSP, SP.TenSP;
GO

CREATE OR ALTER VIEW dbo.VW_LichSuGiaBan AS
SELECT G.MaSP, SP.TenSP, G.GiaCu, G.GiaMoi, G.NgayBatDauApDung
FROM dbo.LICH_SU_GIA_BAN G JOIN dbo.SAN_PHAM SP ON G.MaSP=SP.MaSP;
GO

CREATE OR ALTER VIEW dbo.VW_BaoCaoNhapHang AS
-- Schema chưa có NgayXacNhan: NgayNhap dùng ngày tạo phiếu, không phải ngày nhận thực tế.
SELECT CAST(PN.NgayTao AS DATE) AS NgayNhap, K.MaKho, K.TenKho, K.LoaiKho,
       K.MaChiNhanh, CN.TenChiNhanh, NCC.MaNCC, NCC.TenNCC, SP.MaSP, SP.TenSP,
       COUNT(DISTINCT PN.MaPN) AS SoPhieuNhap,
       SUM(CAST(CT.SoLuongThucNhan AS BIGINT)) AS SoLuongThucNhan,
       SUM(CT.SoLuongThucNhan * CT.DonGiaNhap) AS GiaTriNhap
FROM dbo.PHIEU_NHAP PN
JOIN dbo.CHI_TIET_PHIEU_NHAP CT ON PN.MaPN = CT.MaPN
JOIN dbo.KHO K ON PN.MaKho = K.MaKho
LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
JOIN dbo.NHA_CUNG_CAP NCC ON PN.MaNCC = NCC.MaNCC
JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
WHERE PN.TrangThai = N'Đã xác nhận'
GROUP BY CAST(PN.NgayTao AS DATE), K.MaKho, K.TenKho, K.LoaiKho,
         K.MaChiNhanh, CN.TenChiNhanh, NCC.MaNCC, NCC.TenNCC, SP.MaSP, SP.TenSP;
GO

CREATE OR ALTER VIEW dbo.VW_HangDangVanChuyen AS
SELECT MaPC, KhoGui, TenKhoGui, MaChiNhanhGui, TenChiNhanhGui, LoaiKhoGui,
       KhoNhan, TenKhoNhan, MaChiNhanhNhan, TenChiNhanhNhan, LoaiKhoNhan,
       MaSP, TenSP, SoLuongXuat, SoLuongDangVanChuyen, NgayXuat, NgayNhan, TrangThai
FROM dbo.VW_LichSuChuyenKho
WHERE NgayXuat IS NOT NULL AND SoLuongDangVanChuyen > 0
      AND TrangThai IN (N'Đang vận chuyển', N'Chờ xử lý chênh lệch', N'Nhận một phần');
-- Nhận một phần: dự phòng nếu nhóm bổ sung trạng thái này vào CHECK của PHIEU_CHUYEN.
GO

PRINT N'view_TV5_LanHuong: hoàn tất tạo 18 View chuẩn.';
GO

-- ============================================================================
-- PHẦN 2: 4 SCALAR FUNCTION (function_TV5_LanHuong.sql)
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

-- 1. Tổng tiền hóa đơn: ThanhTien là thành tiền sau giảm giá.
CREATE OR ALTER FUNCTION dbo.FN_TinhTongTienHoaDon
(
    @MaHD VARCHAR(20)
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @TongTien DECIMAL(18,2);
    SELECT @TongTien = ISNULL(SUM(ThanhTien), 0)
    FROM dbo.CT_HOA_DON
    WHERE MaHD = @MaHD;
    RETURN @TongTien;
END;
GO

-- 2. Tồn kho theo sản phẩm, chi nhánh, kho và trạng thái.
-- NULL ở mã chi nhánh/kho: không lọc theo tiêu chí đó.
-- NULL ở trạng thái: tổng tồn mọi trạng thái, KHÔNG phải tồn bán được.
-- Mặc định hàng bán được; khi gọi bằng SELECT phải truyền DEFAULT rõ ràng.
CREATE OR ALTER FUNCTION dbo.FN_TinhSoLuongTonKho
(
    @MaSP VARCHAR(20),
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL,
    @TrangThaiHang NVARCHAR(50) = N'Hàng bán được'
)
RETURNS INT
AS
BEGIN
    DECLARE @SoLuongTon INT;
    SELECT @SoLuongTon = ISNULL(SUM(TK.SoLuongTon), 0)
    FROM dbo.TON_KHO TK
    JOIN dbo.KHO K ON TK.MaKho = K.MaKho
    WHERE TK.MaSP = @MaSP
      AND (@MaChiNhanh IS NULL OR K.MaChiNhanh = @MaChiNhanh)
      AND (@MaKho IS NULL OR TK.MaKho = @MaKho)
      AND (@TrangThaiHang IS NULL OR TK.TrangThaiHang = @TrangThaiHang);
    RETURN @SoLuongTon;
END;
GO

-- 3. Doanh thu hóa đơn đã thanh toán theo thời gian và chi nhánh.
-- NULL ở mã chi nhánh: toàn hệ thống. Ngày không hợp lệ: NULL.
CREATE OR ALTER FUNCTION dbo.FN_TinhDoanhThu
(
    @TuNgay DATE,
    @DenNgay DATE,
    @MaChiNhanh VARCHAR(20) = NULL
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        RETURN NULL;
    DECLARE @DoanhThu DECIMAL(18,2);
    SELECT @DoanhThu = ISNULL(SUM(TongTien), 0)
    FROM dbo.HOA_DON
    WHERE CAST(NgayLap AS DATE) BETWEEN @TuNgay AND @DenNgay
      AND TrangThai = N'Đã thanh toán'
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh);
    RETURN @DoanhThu;
END;
GO

-- 4. Số lượng bán GỘP theo sản phẩm, thời gian và chi nhánh.
-- Không trừ đổi/trả; thống nhất với View sản phẩm bán chạy hiện tại.
CREATE OR ALTER FUNCTION dbo.FN_TongSoLuongSanPhamBan
(
    @MaSP VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE,
    @MaChiNhanh VARCHAR(20) = NULL
)
RETURNS INT
AS
BEGIN
    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        RETURN NULL;
    DECLARE @TongSoLuong INT;
    SELECT @TongSoLuong = ISNULL(SUM(CT.SoLuong), 0)
    FROM dbo.CT_HOA_DON CT
    JOIN dbo.HOA_DON HD ON CT.MaHD = HD.MaHD
    WHERE CT.MaSP = @MaSP
      AND CAST(HD.NgayLap AS DATE) BETWEEN @TuNgay AND @DenNgay
      AND HD.TrangThai = N'Đã thanh toán'
      AND (@MaChiNhanh IS NULL OR HD.MaChiNhanh = @MaChiNhanh);
    RETURN @TongSoLuong;
END;
GO

PRINT N'function_TV5_LanHuong: hoàn tất tạo 4 Function chuẩn.';
GO

-- ============================================================================
-- PHẦN 3: 9 STORED PROCEDURE BÁO CÁO & TRA CỨU (StoredProcedure_TV5_LanHuong.sql)
-- ============================================================================
-- NHOM 7 - TV5: 9 Stored Procedure bao cao va tra cuu.
-- Tuong thich View lan 5 va Function CapNhat.
-- BR02/BR03: @TenDangNhap PHẢI lấy từ phiên đăng nhập đã xác thực ở Backend,
-- không lấy từ request của người dùng. Chỉ Backend tin cậy được EXEC; không cấp
-- quyền truy cập SQL trực tiếp cho người dùng cuối. NULL tài khoản bị từ chối.
-- Quyền nghiệp vụ chi tiết do Backend kiểm tra; phạm vi dưới đây là giới hạn bổ sung.
-- Admin VT01: toàn hệ thống; VT02/VT03: chi nhánh được gán;
-- VT04: kho được gán, chỉ dùng báo cáo kho (giả định bảo thủ, cần nhóm xác nhận).
USE QuanLyBanHangDaChiNhanh;
GO

-- 1. Tra cuu hoa don (mot dong / hoa don, khong nhan ban TongTien).
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuHoaDon
    @MaHD VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL,
    @XemChiTiet BIT = 0,
    @MaSP VARCHAR(20) = NULL,
    @MaKM VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    IF @XemChiTiet=1
    BEGIN
        SELECT MaHD, NgayLap, MaChiNhanh, TenChiNhanh, MaNV, TenNhanVien,
               MaSP, TenSP, SoLuong, DonGia, MaKM, MucGiamGia,
               GiaBanSauGiam, ThanhTien, TienGiamGia, PhuongThucThanhToan, TrangThai
        FROM dbo.VW_DanhSachHoaDon
        WHERE (@MaHD IS NULL OR MaHD=@MaHD)
          AND (@MaChiNhanh IS NULL OR MaChiNhanh=@MaChiNhanh)
          AND (@TuNgay IS NULL OR CAST(NgayLap AS DATE)>=@TuNgay)
          AND (@DenNgay IS NULL OR CAST(NgayLap AS DATE)<=@DenNgay)
          AND (@MaSP IS NULL OR MaSP=@MaSP)
          AND (@MaKM IS NULL OR MaKM=@MaKM)
        ORDER BY NgayLap DESC, MaHD, MaSP;
        RETURN;
    END;
    SELECT HD.MaHD, HD.NgayLap, HD.MaChiNhanh, CN.TenChiNhanh,
           HD.MaNV, NV.HoTen AS TenNhanVien, HD.PhuongThucThanhToan,
           HD.TongTien, dbo.FN_TinhTongTienHoaDon(HD.MaHD) AS TongTienTinhDuoc,
           HD.TrangThai
    FROM dbo.HOA_DON HD
    JOIN dbo.CHI_NHANH CN ON HD.MaChiNhanh = CN.MaChiNhanh
    JOIN dbo.NHAN_VIEN NV ON HD.MaNV = NV.MaNV
    WHERE (@MaHD IS NULL OR HD.MaHD = @MaHD)
      AND (@MaChiNhanh IS NULL OR HD.MaChiNhanh = @MaChiNhanh)
      AND (@TuNgay IS NULL OR CAST(HD.NgayLap AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(HD.NgayLap AS DATE) <= @DenNgay)
      AND ((@MaSP IS NULL AND @MaKM IS NULL) OR EXISTS (
          SELECT 1 FROM dbo.CT_HOA_DON CT WHERE CT.MaHD=HD.MaHD
          AND (@MaSP IS NULL OR CT.MaSP=@MaSP)
          AND (@MaKM IS NULL OR CT.MaKM=@MaKM)))
    ORDER BY HD.NgayLap DESC, HD.MaHD;
END;
GO

-- 2. Lich su nhap hang: bao gom phieu cho xac nhan / da huy.
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuLichSuNhapHang
    @MaPN VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaKho VARCHAR(20) = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaNCC VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_LichSuNhapHang
    WHERE (@MaPN IS NULL OR MaPN = @MaPN)
      AND (@MaKho IS NULL OR MaKho = @MaKho)
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
      AND (@MaNCC IS NULL OR MaNCC = @MaNCC)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayTao AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayTao AS DATE) <= @DenNgay)
    ORDER BY NgayTao DESC, MaPN, MaSP;
END;
GO

-- 3. Lich su chuyen kho: loc theo kho gui/nhan, ngay lap va trang thai.
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuLichSuChuyenKho
    @MaPC VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_LichSuChuyenKho
    WHERE (@MaPC IS NULL OR MaPC = @MaPC)
      AND (@MaKho IS NULL OR KhoGui = @MaKho OR KhoNhan = @MaKho)
      AND (@MaChiNhanh IS NULL OR MaChiNhanhGui = @MaChiNhanh OR MaChiNhanhNhan = @MaChiNhanh)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayLap AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayLap AS DATE) <= @DenNgay)
    ORDER BY NgayLap DESC, MaPC, MaSP;
END;
GO

-- 4. Lich su tra hang: chi doc, khong cap nhat ton kho.
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuLichSuTraHang
    @MaPTH VARCHAR(20) = NULL,
    @MaHD VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_LichSuTraHang
    WHERE (@MaPTH IS NULL OR MaPTH = @MaPTH)
      AND (@MaHD IS NULL OR MaHD = @MaHD)
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayTra AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayTra AS DATE) <= @DenNgay)
    ORDER BY NgayTra DESC, MaPTH, MaSP;
END;
GO

-- 5. Doanh thu theo chi nhanh: dung View da gom chi tiet theo MaHD.
-- Giu ca chi nhanh chua phat sinh hoa don.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeDoanhThuChiNhanh
    @MaChiNhanh VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT CN.MaChiNhanh, CN.TenChiNhanh,
           ISNULL(SUM(CAST(V.SoHoaDon AS BIGINT)), 0) AS SoHoaDon,
           ISNULL(SUM(V.DoanhThu), 0) AS DoanhThu,
           ISNULL(SUM(V.TongSoLuongBan), 0) AS TongSoLuongBan,
           ISNULL(SUM(V.TongGiamGia), 0) AS TongGiamGia
    FROM dbo.CHI_NHANH CN
    LEFT JOIN dbo.VW_DoanhThuTheoNgay V ON CN.MaChiNhanh = V.MaChiNhanh
        AND (@TuNgay IS NULL OR V.Ngay >= @TuNgay)
        AND (@DenNgay IS NULL OR V.Ngay <= @DenNgay)
    WHERE (@MaChiNhanh IS NULL OR CN.MaChiNhanh = @MaChiNhanh)
    GROUP BY CN.MaChiNhanh, CN.TenChiNhanh
    ORDER BY DoanhThu DESC, CN.MaChiNhanh;
END;
GO

-- 6. Doanh thu theo ngay/thang va chi nhanh.
-- Loc tu View theo ngay truoc khi gom thang de dung ca ky le thang.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeDoanhThuThoiGian
    @TuNgay DATE,
    @DenNgay DATE,
    @LoaiThongKe NVARCHAR(10) = N'Ngày',
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    IF @LoaiThongKe = N'Ngày'
    BEGIN
        SELECT Ngay, MaChiNhanh, TenChiNhanh, SoHoaDon, DoanhThu,
               TongSoLuongBan, TongGiamGia
        FROM dbo.VW_DoanhThuTheoNgay
        WHERE Ngay BETWEEN @TuNgay AND @DenNgay
          AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
        ORDER BY Ngay, MaChiNhanh;
    END
    ELSE IF @LoaiThongKe = N'Tháng'
    BEGIN
        SELECT YEAR(Ngay) AS Nam, MONTH(Ngay) AS Thang, MaChiNhanh, TenChiNhanh,
               SUM(CAST(SoHoaDon AS BIGINT)) AS SoHoaDon, SUM(DoanhThu) AS DoanhThu,
               SUM(TongSoLuongBan) AS TongSoLuongBan, SUM(TongGiamGia) AS TongGiamGia
        FROM dbo.VW_DoanhThuTheoNgay
        WHERE Ngay BETWEEN @TuNgay AND @DenNgay
          AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
        GROUP BY YEAR(Ngay), MONTH(Ngay), MaChiNhanh, TenChiNhanh
        ORDER BY Nam, Thang, MaChiNhanh;
    END
    ELSE THROW 50002, N'Chỉ hỗ trợ thống kê theo ngày hoặc tháng.', 1;
END;
GO

-- 7. San pham ban chay: ban GOP, chua tru doi/tra, dong nhat Function va View.
-- View ban chay hien tai khong co ngay/CN, nen tong hop bang goc sau khi loc.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeSanPhamBanChay
    @Top INT = 5,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @Top IS NULL OR @Top <= 0 THROW 50003, N'Số lượng sản phẩm phải lớn hơn 0.', 1;
    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT TOP (@Top) SP.MaSP, SP.TenSP,
           SUM(CAST(CT.SoLuong AS BIGINT)) AS TongSoLuongBan,
           SUM(CT.ThanhTien) AS TongDoanhThu,
           DENSE_RANK() OVER (ORDER BY SUM(CAST(CT.SoLuong AS BIGINT)) DESC) AS XepHang
    FROM dbo.CT_HOA_DON CT
    JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
    JOIN dbo.HOA_DON HD ON CT.MaHD = HD.MaHD
    WHERE HD.TrangThai = N'Đã thanh toán'
      AND (@MaChiNhanh IS NULL OR HD.MaChiNhanh = @MaChiNhanh)
      AND (@TuNgay IS NULL OR CAST(HD.NgayLap AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(HD.NgayLap AS DATE) <= @DenNgay)
    GROUP BY SP.MaSP, SP.TenSP
    ORDER BY TongSoLuongBan DESC, SP.MaSP;
END;
GO

-- 8. Nhap - xuat - ton theo ky, kho, san pham, trang thai.
-- Khong cong TonDau/TonCuoi cua tung ngay; khong dung cot TonHienTai da bo.
-- Khong co nhat ky truoc/trong ky: TonDau/TonCuoi NULL, khong tu tao ton.
-- Neu co nhat ky truoc ky, lay ton sau gan nhat lam ton dau; kiem tra dut chuoi.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeNhapXuatTon
    @MaKho VARCHAR(20) = NULL,
    @MaSP VARCHAR(20) = NULL,
    @TrangThaiHang NVARCHAR(50) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    ;WITH KeysKho AS (
        SELECT MaKho, MaSP, TrangThaiHang FROM dbo.TON_KHO
        UNION
        SELECT MaKho, MaSP, TrangThaiHang FROM dbo.LICH_SU_BIEN_DONG_TON_KHO
    ), A AS (
        SELECT K.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh,
               X.MaSP, SP.TenSP, X.TrangThaiHang,
               COALESCE(P.SoLuongSau, F.SoLuongTruoc) AS TonDau,
               ISNULL(M.TongNhap, 0) AS TongNhap,
               ISNULL(M.TongXuat, 0) AS TongXuat,
               ISNULL(M.DieuChinhVaBienDongKhac, 0) AS DieuChinhVaBienDongKhac,
               ISNULL(M.TongBienDong, 0) AS TongBienDong,
               COALESCE(L.SoLuongSau, P.SoLuongSau) AS TonCuoiNhatKy,
               ISNULL(M.SoLoiLienTuc, 0) AS SoLoiLienTuc,
               ISNULL(M.SoLoiPhepTinh, 0) AS SoLoiPhepTinh,
               ISNULL(M.SoNgayBienDong, 0) AS SoNgayBienDong
        FROM KeysKho X
        JOIN dbo.KHO K ON X.MaKho = K.MaKho
        LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
        JOIN dbo.SAN_PHAM SP ON X.MaSP = SP.MaSP
        OUTER APPLY (
            SELECT TOP 1 B.SoLuongSau
            FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B
            WHERE B.MaKho = X.MaKho AND B.MaSP = X.MaSP AND B.TrangThaiHang = X.TrangThaiHang
              AND @TuNgay IS NOT NULL AND CAST(B.ThoiGian AS DATE) < @TuNgay
            ORDER BY B.ThoiGian DESC, B.MaBD DESC
        ) P
        OUTER APPLY (
            SELECT TOP 1 B.SoLuongTruoc
            FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B
            WHERE B.MaKho = X.MaKho AND B.MaSP = X.MaSP AND B.TrangThaiHang = X.TrangThaiHang
              AND (@TuNgay IS NULL OR CAST(B.ThoiGian AS DATE) >= @TuNgay)
              AND (@DenNgay IS NULL OR CAST(B.ThoiGian AS DATE) <= @DenNgay)
            ORDER BY B.ThoiGian, B.MaBD
        ) F
        OUTER APPLY (
            SELECT TOP 1 B.SoLuongSau
            FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B
            WHERE B.MaKho = X.MaKho AND B.MaSP = X.MaSP AND B.TrangThaiHang = X.TrangThaiHang
              AND (@TuNgay IS NULL OR CAST(B.ThoiGian AS DATE) >= @TuNgay)
              AND (@DenNgay IS NULL OR CAST(B.ThoiGian AS DATE) <= @DenNgay)
            ORDER BY B.ThoiGian DESC, B.MaBD DESC
        ) L
        OUTER APPLY (
            SELECT SUM(V.TongNhap) AS TongNhap, SUM(V.TongXuat) AS TongXuat,
                   SUM(V.DieuChinhVaBienDongKhac) AS DieuChinhVaBienDongKhac,
                   SUM(V.TongBienDong) AS TongBienDong,
                   SUM(V.SoLoiLienTuc) AS SoLoiLienTuc, SUM(V.SoLoiPhepTinh) AS SoLoiPhepTinh,
                   COUNT(*) AS SoNgayBienDong
            FROM dbo.VW_BaoCaoNhapXuatTon V
            WHERE V.MaKho = X.MaKho AND V.MaSP = X.MaSP AND V.TrangThaiHang = X.TrangThaiHang
              AND (@TuNgay IS NULL OR V.Ngay >= @TuNgay)
              AND (@DenNgay IS NULL OR V.Ngay <= @DenNgay)
        ) M
        WHERE (@MaKho IS NULL OR X.MaKho = @MaKho)
          AND (@MaSP IS NULL OR X.MaSP = @MaSP)
          AND (@TrangThaiHang IS NULL OR X.TrangThaiHang = @TrangThaiHang)
          AND (@MaChiNhanh IS NULL OR K.MaChiNhanh = @MaChiNhanh)
    )
    SELECT A.*, TonDau + TongBienDong AS TonCuoi,
           TonCuoiNhatKy - (TonDau + TongBienDong) AS ChenhLechNhatKy,
           CASE WHEN TonDau IS NULL THEN N'Chưa đủ nhật ký'
                WHEN SoLoiLienTuc > 0 OR SoLoiPhepTinh > 0
                     OR TonCuoiNhatKy <> TonDau + TongBienDong THEN N'Cần đối chiếu'
                WHEN SoNgayBienDong = 0 THEN N'Không có biến động ghi nhận trong kỳ'
                ELSE N'Khớp trong nhật ký' END AS KetQuaKiemTra
    FROM A
    ORDER BY MaKho, MaSP, TrangThaiHang;
END;
GO

-- 9. Ket qua kiem ke: phan biet nguoi kiem ke va nguoi duyet.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeKetQuaKiemKe
    @MaKho VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @KetQua NVARCHAR(50) = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @MaSP VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_KetQuaKiemKe
    WHERE (@MaKho IS NULL OR MaKho = @MaKho)
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
      AND (@MaSP IS NULL OR MaSP = @MaSP)
      AND (@KetQua IS NULL OR KetQuaKiemKe = @KetQua)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayKiemKe AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayKiemKe AS DATE) <= @DenNgay)
    ORDER BY NgayKiemKe DESC, MaPKK, MaSP, TrangThaiHang;
END;
GO

PRINT N'StoredProcedure_TV5_LanHuong: hoàn tất tạo 9 Stored Procedure báo cáo/tra cứu.';
GO

-- ============================================================================
-- PHẦN 4: KIỂM THỬ TOÀN BỘ VIEW, FUNCTION, SP & PHÂN QUYỀN (test_TV5_LanHuong.sql)
-- ============================================================================
-- ============================================================================
-- test_TV5_LanHuong.sql
-- Tách từ phần kiểm thử cuối 3 file view_TV5_LanHuong.sql, function_TV5_LanHuong.sql,
-- và StoredProcedure_TV5_LanHuong.sql để tránh chạy lệnh test khi triển khai.
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

PRINT N'=== 1. KIỂM THỬ 18 VIEW (TV5 - LAN HƯƠNG) ===';
GO
SELECT TOP 5 * FROM dbo.VW_DanhSachSanPham;
SELECT TOP 5 * FROM dbo.VW_TonKhoTheoChiNhanh;
SELECT TOP 5 * FROM dbo.VW_LichSuNhapHang;
SELECT TOP 5 * FROM dbo.VW_DanhSachHoaDon;
SELECT TOP 5 * FROM dbo.VW_DoanhThuTheoNgay;
SELECT TOP 5 * FROM dbo.VW_DoanhThuTheoThang;
SELECT TOP 5 * FROM dbo.VW_DoanhThuTheoChiNhanh;
SELECT TOP 5 * FROM dbo.VW_SanPhamBanChay;
SELECT TOP 5 * FROM dbo.VW_BaoCaoNhapXuatTon;
SELECT TOP 5 * FROM dbo.VW_LichSuTraHang;
SELECT TOP 5 * FROM dbo.VW_KetQuaKiemKe;
SELECT TOP 5 * FROM dbo.VW_LichSuChuyenKho;
SELECT TOP 5 * FROM dbo.VW_HangHuy;
SELECT TOP 5 * FROM dbo.VW_NhatKyBienDongTonKho;
SELECT TOP 5 * FROM dbo.VW_BaoCaoTonKhoTheoTrangThai;
SELECT TOP 5 * FROM dbo.VW_LichSuGiaBan;
SELECT TOP 5 * FROM dbo.VW_BaoCaoNhapHang;
SELECT TOP 5 * FROM dbo.VW_HangDangVanChuyen;
GO

-- Tra cứu giá tại thời điểm tùy chọn (không lấy giá tương lai so với thời điểm đó).
DECLARE @NgayTraCuu DATETIME2 = SYSDATETIME();
WITH G AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY MaSP ORDER BY NgayBatDauApDung DESC) AS RN
    FROM dbo.VW_LichSuGiaBan
    WHERE NgayBatDauApDung <= @NgayTraCuu
)
SELECT MaSP, TenSP, GiaCu, GiaMoi, NgayBatDauApDung FROM G WHERE RN = 1;
GO

-- Báo cáo xuất-nhập-tồn theo khoảng ngày từ VW_BaoCaoNhapXuatTon
DECLARE @TuNgay DATE = '20260101', @DenNgay DATE = '20261231', @MaKho VARCHAR(20) = NULL, @MaSP VARCHAR(20) = NULL;
WITH KeysKho AS (
    SELECT MaKho, MaSP, TrangThaiHang FROM dbo.TON_KHO
    UNION
    SELECT MaKho, MaSP, TrangThaiHang FROM dbo.LICH_SU_BIEN_DONG_TON_KHO
), A AS (
    SELECT K.*, COALESCE(F.SoLuongTruoc, P.SoLuongSau) AS TonDau,
           ISNULL(M.TongNhap, 0) AS TongNhap,
           ISNULL(M.TongXuat, 0) AS TongXuat,
           ISNULL(M.TongBienDong, 0) AS TongBienDong,
           ISNULL(M.DieuChinhVaBienDongKhac, 0) AS DieuChinhVaBienDongKhac,
           ISNULL(M.SoLoiLienTuc, 0) AS SoLoiLienTuc,
           ISNULL(M.SoLoiPhepTinh, 0) AS SoLoiPhepTinh,
           COALESCE(L.SoLuongSau, P.SoLuongSau) AS TonCuoiNhatKy
    FROM KeysKho K
    OUTER APPLY (SELECT TOP 1 B.SoLuongTruoc FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B WHERE B.MaKho=K.MaKho AND B.MaSP=K.MaSP AND B.TrangThaiHang=K.TrangThaiHang AND CAST(B.ThoiGian AS DATE) BETWEEN @TuNgay AND @DenNgay ORDER BY B.ThoiGian, B.MaBD) F
    OUTER APPLY (SELECT TOP 1 B.SoLuongSau FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B WHERE B.MaKho=K.MaKho AND B.MaSP=K.MaSP AND B.TrangThaiHang=K.TrangThaiHang AND CAST(B.ThoiGian AS DATE) < @TuNgay ORDER BY B.ThoiGian DESC, B.MaBD DESC) P
    OUTER APPLY (SELECT TOP 1 B.SoLuongSau FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B WHERE B.MaKho=K.MaKho AND B.MaSP=K.MaSP AND B.TrangThaiHang=K.TrangThaiHang AND CAST(B.ThoiGian AS DATE) BETWEEN @TuNgay AND @DenNgay ORDER BY B.ThoiGian DESC, B.MaBD DESC) L
    OUTER APPLY (SELECT SUM(V.TongNhap) AS TongNhap, SUM(V.TongXuat) AS TongXuat, SUM(V.TongBienDong) AS TongBienDong, SUM(V.DieuChinhVaBienDongKhac) AS DieuChinhVaBienDongKhac, SUM(V.SoLoiLienTuc) AS SoLoiLienTuc, SUM(V.SoLoiPhepTinh) AS SoLoiPhepTinh FROM dbo.VW_BaoCaoNhapXuatTon V WHERE V.MaKho=K.MaKho AND V.MaSP=K.MaSP AND V.TrangThaiHang=K.TrangThaiHang AND V.Ngay BETWEEN @TuNgay AND @DenNgay) M
    WHERE (@MaKho IS NULL OR K.MaKho = @MaKho) AND (@MaSP IS NULL OR K.MaSP = @MaSP)
)
SELECT A.*, A.TonDau + ISNULL(A.TongBienDong, 0) AS TonCuoi,
       A.TonCuoiNhatKy - (A.TonDau + ISNULL(A.TongBienDong, 0)) AS ChenhLechNhatKy
FROM A
WHERE @TuNgay <= @DenNgay;
GO

PRINT N'=== 2. KIỂM THỬ 4 FUNCTION (TV5 - LAN HƯƠNG) ===';
GO
-- Tổng hóa đơn so với bảng gốc
SELECT MaHD, TongTien AS TongTienGoc,
       dbo.FN_TinhTongTienHoaDon(MaHD) AS TongTienTinhDuoc
FROM dbo.HOA_DON ORDER BY MaHD;

-- Kiểm tra ThanhTien = SoLuong * GiaBanSauGiam
SELECT MaHD, MaSP, SoLuong, DonGia, GiaBanSauGiam, ThanhTien,
       SoLuong * GiaBanSauGiam AS ThanhTienTinhDuoc
FROM dbo.CT_HOA_DON;

-- Tách từng trạng thái tại CN01 & K00
SELECT MaSP, TenSP,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Hàng bán được') AS HangBanDuoc,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Hàng hỏng') AS HangHong,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Chờ kiểm tra') AS ChoKiemTra,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Hàng hết hạn') AS HangHetHan,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, NULL) AS TongTon
FROM dbo.SAN_PHAM ORDER BY MaSP;

SELECT MaSP, TenSP,
       dbo.FN_TinhSoLuongTonKho(MaSP, NULL, 'K00', N'Hàng bán được') AS HangBanDuoc,
       dbo.FN_TinhSoLuongTonKho(MaSP, NULL, 'K00', NULL) AS TongTon
FROM dbo.SAN_PHAM ORDER BY MaSP;

-- Doanh thu theo từng chi nhánh và toàn hệ thống năm 2026
SELECT MaChiNhanh, TenChiNhanh,
       dbo.FN_TinhDoanhThu('20260101', '20261231', MaChiNhanh) AS DoanhThu
FROM dbo.CHI_NHANH ORDER BY MaChiNhanh;
SELECT dbo.FN_TinhDoanhThu('20260101', '20261231', NULL) AS DoanhThuToanHeThong;

-- Số lượng bán gộp theo sản phẩm và chi nhánh
SELECT MaSP, TenSP,
       dbo.FN_TongSoLuongSanPhamBan(MaSP, '20260101', '20261231', NULL) AS BanToanHeThong,
       dbo.FN_TongSoLuongSanPhamBan(MaSP, '20260101', '20261231', 'CN01') AS BanCN01,
       dbo.FN_TongSoLuongSanPhamBan(MaSP, '20260101', '20261231', 'CN02') AS BanCN02
FROM dbo.SAN_PHAM ORDER BY MaSP;
GO

PRINT N'=== 3. KIỂM THỬ 9 STORED PROCEDURE BÁO CÁO (TV5 - LAN HƯƠNG) ===';
GO
EXEC dbo.SP_TraCuuHoaDon @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuLichSuNhapHang @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuLichSuChuyenKho @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuLichSuTraHang @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeDoanhThuChiNhanh @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeDoanhThuThoiGian @TuNgay = '20260101', @DenNgay = '20261231', @LoaiThongKe = N'Tháng', @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeSanPhamBanChay @Top = 5, @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeNhapXuatTon @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeKetQuaKiemKe @TenDangNhap = 'admin_vana';
GO

-- Kiểm thử chi tiết hóa đơn & phân quyền chi nhánh/kho (BR02/BR03)
EXEC dbo.SP_TraCuuHoaDon @MaHD = 'HD01', @XemChiTiet = 1, @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuHoaDon @TenDangNhap = 'ql_thib';
EXEC dbo.SP_ThongKeNhapXuatTon @TenDangNhap = 'kho_vand';
GO

-- Kiểm thử từ chối truy cập ngoài phạm vi
BEGIN TRY
    EXEC dbo.SP_TraCuuHoaDon @MaChiNhanh = 'CN02', @TenDangNhap = 'ql_thib';
    THROW 50099, N'Kiểm thử thất bại: truy cập ngoài quyền.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 50011 THROW;
    PRINT N'[PASS] BR02/BR03 chặn truy cập chi nhánh ngoài quyền: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Đối chiếu loại nghiệp vụ & CHECK constraint hiện hành
SELECT LoaiNghiepVu, COUNT(*) AS SoBanGhi
FROM dbo.LICH_SU_BIEN_DONG_TON_KHO GROUP BY LoaiNghiepVu;

SELECT OBJECT_NAME(parent_object_id) AS TenBang, name AS TenRangBuoc, definition AS DinhNghia
FROM sys.check_constraints
WHERE parent_object_id IN (
    OBJECT_ID('dbo.PHIEU_NHAP'), OBJECT_ID('dbo.HOA_DON'), OBJECT_ID('dbo.PHIEU_CHUYEN'),
    OBJECT_ID('dbo.PHIEU_TRA_HANG'), OBJECT_ID('dbo.PHIEU_KIEM_KE'),
    OBJECT_ID('dbo.HANG_HUY'), OBJECT_ID('dbo.TON_KHO'), OBJECT_ID('dbo.TAI_KHOAN')
);
GO

PRINT N'=== HOÀN TẤT KIỂM THỬ TV5 (LAN HƯƠNG) ===';
GO
