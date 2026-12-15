/* =====================================================================
   TV3 – FILE 01: ĐỐI TƯỢNG HỖ TRỢ CHO STORED PROCEDURE (SEQUENCE + TABLE TYPE)
   ---------------------------------------------------------------------
   Chạy SAU file nhom7-do an CSDL.sql của nhóm (KHÔNG sửa file đó).
   File này KHÔNG tạo bảng, KHÔNG thêm cột vào bảng nào.
   - SEQUENCE: sinh mã chứng từ (HD09, PN09, PC09, PTH09, HH09, PKK09 ...), giá trị bắt đầu = mã lớn nhất hiện có + 1.
   - TABLE TYPE: kiểu dữ liệu để truyền danh sách dòng chi tiết vào Stored Procedure (không phải bảng của CSDL).
   Chạy lại nhiều lần được.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @cfg TABLE (Seq SYSNAME, Tbl SYSNAME, Col SYSNAME, Pre INT);
INSERT INTO @cfg VALUES
    (N'seq_HD',  N'HOA_DON',        N'MaHD',  2),
    (N'seq_PN',  N'PHIEU_NHAP',     N'MaPN',  2),
    (N'seq_PC',  N'PHIEU_CHUYEN',   N'MaPC',  2),
    (N'seq_PTH', N'PHIEU_TRA_HANG', N'MaPTH', 3),
    (N'seq_HH',  N'HANG_HUY',       N'MaHH',  2),
    (N'seq_PKK', N'PHIEU_KIEM_KE',  N'MaPKK', 3);

DECLARE @seq SYSNAME, @tbl SYSNAME, @col SYSNAME, @pre INT, @sql NVARCHAR(MAX);
DECLARE cur_seq CURSOR LOCAL FAST_FORWARD FOR SELECT Seq, Tbl, Col, Pre FROM @cfg;
OPEN cur_seq;
FETCH NEXT FROM cur_seq INTO @seq, @tbl, @col, @pre;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF OBJECT_ID(N'dbo.' + @seq, N'SO') IS NULL
    BEGIN
        SET @sql = N'DECLARE @n INT = ISNULL((SELECT MAX(TRY_CAST(SUBSTRING(' + QUOTENAME(@col) + N',' + CAST(@pre + 1 AS NVARCHAR(5))
                 + N',20) AS INT)) FROM dbo.' + QUOTENAME(@tbl) + N'), 0) + 1; '
                 + N'DECLARE @s NVARCHAR(200) = N''CREATE SEQUENCE dbo.' + @seq + N' AS INT START WITH '' + CAST(@n AS NVARCHAR(10)); '
                 + N'EXEC (@s);';
        EXEC (@sql);
    END
    FETCH NEXT FROM cur_seq INTO @seq, @tbl, @col, @pre;
END
CLOSE cur_seq;
DEALLOCATE cur_seq;
GO

IF TYPE_ID(N'dbo.DS_HangBan') IS NULL
    CREATE TYPE dbo.DS_HangBan AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuong INT NOT NULL);
IF TYPE_ID(N'dbo.DS_ChiTietNhap') IS NULL
    CREATE TYPE dbo.DS_ChiTietNhap AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongDuKien INT NOT NULL, DonGiaNhap DECIMAL(18,2) NOT NULL);
IF TYPE_ID(N'dbo.DS_ThucNhan') IS NULL
    CREATE TYPE dbo.DS_ThucNhan AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongThucNhan INT NOT NULL);
IF TYPE_ID(N'dbo.DS_HangTra') IS NULL
    CREATE TYPE dbo.DS_HangTra AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongTra INT NOT NULL, LyDoTra NVARCHAR(500) NULL,
                                         TinhTrangHang NVARCHAR(100) NOT NULL, CachXuLy NVARCHAR(100) NOT NULL,
                                         MaSPDoi VARCHAR(20) NULL, SoLuongDoi INT NULL);
IF TYPE_ID(N'dbo.DS_HangChuyen') IS NULL
    CREATE TYPE dbo.DS_HangChuyen AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongXuat INT NOT NULL);
IF TYPE_ID(N'dbo.DS_NhanChuyen') IS NULL
    CREATE TYPE dbo.DS_NhanChuyen AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongNhanLanNay INT NOT NULL);
IF TYPE_ID(N'dbo.DS_KiemKe') IS NULL
    CREATE TYPE dbo.DS_KiemKe AS TABLE (MaSP VARCHAR(20) NOT NULL, TrangThaiHang NVARCHAR(50) NOT NULL, SoLuongThucTe INT NOT NULL, NguyenNhan NVARCHAR(500) NULL);
IF TYPE_ID(N'dbo.DS_KhuyenMaiSP') IS NULL
    CREATE TYPE dbo.DS_KhuyenMaiSP AS TABLE (MaSP VARCHAR(20) NOT NULL, MucGiam DECIMAL(18,2) NOT NULL);
GO
PRINT N'01_DoiTuongHoTro: hoàn tất sequence và table type.';
GO
