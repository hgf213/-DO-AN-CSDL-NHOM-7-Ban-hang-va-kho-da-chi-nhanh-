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