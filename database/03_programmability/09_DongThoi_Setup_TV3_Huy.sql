/* =====================================================================
   TV3 – FILE 09: KIỂM THỬ ĐỒNG THỜI (2 phiên SQL độc lập) – BƯỚC 1: CHUẨN BỊ DỮ LIỆU
   ---------------------------------------------------------------------
   KHÔNG tạo bảng/cột/sản phẩm mới: dùng dữ liệu mẫu có sẵn (K02/K00/K03, SP09, SP03, SP05, SP06) và hoàn trả tồn kho ở bước Verify.
   Mã chứng từ vừa tạo được IN RA dưới dạng dòng  ##TÊN=GIÁ_TRỊ  để PowerShell (hoặc bạn, khi chạy tay) truyền sang các bước sau.

   Chạy:  sqlcmd ... -i 09_DongThoi_Setup_TV3_Huy.sql -v Scenario=S1
   Kịch bản:
     S1  Hai nhân viên cùng bán sản phẩm khi tồn chỉ đủ cho MỘT giao dịch        (K02 / SP09)
     S2  Hai người cùng duyệt MỘT phiếu nhập                                       (Tổng kho K00 / SP03)
     S3  Hai người (Admin + Quản lý kho nhận) cùng duyệt MỘT phiếu chuyển kho     (K00 -> K02 / SP03)
     S4  Hai người cùng xác nhận MỘT phiếu trả hàng                                (K02 / SP09)
     S5  Hai phiếu trả KHÁC NHAU của cùng một hóa đơn xác nhận đồng thời           (K02 / SP09)
     S6  Hai người cùng duyệt MỘT phiếu hủy hàng                                   (K02 / SP05 Hàng hỏng)
     S7  Hai người cùng duyệt MỘT phiếu kiểm kê                                    (K03 / SP06)
   ===================================================================== */
-- :setvar Scenario S1
USE QuanLyBanHangDaChiNhanh;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
DECLARE @x INT, @ma VARCHAR(20), @ma2 VARCHAR(20), @hd VARCHAR(20);
DECLARE @bh dbo.DS_HangBan, @nhap dbo.DS_ChiTietNhap, @tn dbo.DS_ThucNhan, @hc dbo.DS_HangChuyen, @tra dbo.DS_HangTra, @kq dbo.DS_KiemKe;

IF '$(Scenario)' = 'S1'
BEGIN
    PRINT '##ORIG=' + CAST(dbo.fn_TonKhaDung('K02', 'SP09') AS VARCHAR(20));
    SET @x = 1 - dbo.fn_TonKhaDung('K02', 'SP09');                  -- tồn K02/SP09 đúng 1 => chỉ đủ cho 1 hóa đơn
    IF @x <> 0 EXEC dbo.sp_CapNhatTonKho 'K02', 'SP09', N'Hàng bán được', @x, N'Điều chỉnh kiểm kê', 'KTDT', 'NV08';
    SELECT @x = COUNT(*) FROM dbo.CT_HOA_DON WHERE MaSP = 'SP09';
    PRINT '##CT0=' + CAST(@x AS VARCHAR(20));
END
ELSE IF '$(Scenario)' = 'S2'
BEGIN
    PRINT '##TON0=' + CAST(dbo.fn_TonKhaDung('K00', 'SP03') AS VARCHAR(20));
    INSERT INTO @nhap VALUES ('SP03', 10, 50000);
    EXEC dbo.sp_TaoPhieuNhap @MaKho = 'K00', @MaNCC = 'NCC04', @NguoiTao = 'NV05', @ChiTiet = @nhap, @MaPN = @ma OUTPUT;
    INSERT INTO @tn VALUES ('SP03', 10);
    EXEC dbo.sp_GhiNhanThucNhan @MaPN = @ma, @NguoiKiemNhan = 'NV05', @ThucNhan = @tn;
    PRINT '##MA=' + @ma;
END
ELSE IF '$(Scenario)' = 'S3'
BEGIN
    INSERT INTO @hc VALUES ('SP03', 5);
    EXEC dbo.sp_TaoPhieuChuyen @KhoGui = 'K00', @KhoNhan = 'K02', @NguoiLap = 'NV05', @ChiTiet = @hc, @MaPC = @ma OUTPUT;
    PRINT '##MA=' + @ma;
END
ELSE IF '$(Scenario)' IN ('S4', 'S5')
BEGIN
    PRINT '##ORIG=' + CAST(dbo.fn_TonKhaDung('K02', 'SP09') AS VARCHAR(20));
    SET @x = 10 - dbo.fn_TonKhaDung('K02', 'SP09');
    IF @x <> 0 EXEC dbo.sp_CapNhatTonKho 'K02', 'SP09', N'Hàng bán được', @x, N'Điều chỉnh kiểm kê', 'KTDT', 'NV08';
    INSERT INTO @bh VALUES ('SP09', 2);
    EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0;
    PRINT '##MAHD=' + @hd;
    IF '$(Scenario)' = 'S4'
    BEGIN
        INSERT INTO @tra VALUES ('SP09', 1, N'Kiểm thử đồng thời', N'Hàng bán được', N'Đổi sản phẩm', 'SP09', NULL);
        EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @ma OUTPUT;
        PRINT '##MA=' + @ma;
    END
    ELSE
    BEGIN
        -- hai phiếu trả khác nhau, MỖI phiếu trả đủ 2/2 của cùng hóa đơn (tạo được vì lúc tạo chưa phiếu nào được xác nhận)
        INSERT INTO @tra VALUES ('SP09', 2, N'Kiểm thử đồng thời', N'Hàng bán được', N'Đổi sản phẩm', 'SP09', NULL);
        EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @ma OUTPUT;
        EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @ma2 OUTPUT;
        PRINT '##MA=' + @ma;
        PRINT '##MA2=' + @ma2;
    END
END
ELSE IF '$(Scenario)' = 'S6'
BEGIN
    SELECT @x = ISNULL(SUM(SoLuongTon), 0) FROM dbo.TON_KHO WHERE MaKho = 'K02' AND MaSP = 'SP05' AND TrangThaiHang = N'Hàng hỏng';
    PRINT '##ORIG=' + CAST(@x AS VARCHAR(20));
    IF @x < 1 EXEC dbo.sp_CapNhatTonKho 'K02', 'SP05', N'Hàng hỏng', 1, N'Điều chỉnh kiểm kê', 'KTDT', 'NV08';
    EXEC dbo.sp_LapPhieuHuy @MaKho = 'K02', @MaSP = 'SP05', @TrangThaiHangGoc = N'Hàng hỏng', @SoLuong = 1, @LyDo = N'Kiểm thử đồng thời', @NguoiLap = 'NV08', @MaHH = @ma OUTPUT;
    PRINT '##MA=' + @ma;
END
ELSE IF '$(Scenario)' = 'S7'
BEGIN
    SET @x = dbo.fn_TonKhaDung('K03', 'SP06');
    PRINT '##ORIG=' + CAST(@x AS VARCHAR(20));
    EXEC dbo.sp_TaoPhieuKiemKe @MaKho = 'K03', @NguoiTao = 'NV10', @MaPKK = @ma OUTPUT;
    INSERT INTO @kq SELECT MaSP, TrangThaiHang, CASE WHEN MaSP = 'SP06' AND TrangThaiHang = N'Hàng bán được' THEN SoLuongHeThong - 1 ELSE SoLuongHeThong END, N'Kiểm thử đồng thời'
                    FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @ma;
    EXEC dbo.sp_GuiKetQuaKiemKe @MaPKK = @ma, @NguoiKiemKe = 'NV09', @KetQua = @kq;
    PRINT '##MA=' + @ma;
END
ELSE THROW 50001, N'Kịch bản không hợp lệ (S1..S7).', 1;
GO
