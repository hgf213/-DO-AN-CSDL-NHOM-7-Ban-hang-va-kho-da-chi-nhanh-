/* =====================================================================
   TV3 – FILE 08: KIỂM THỬ TUẦN TỰ (tự kiểm: in PASS / FAIL) trên dữ liệu mẫu của nhom7-do an CSDL.sql
   Chạy sau file 01..07. Mỗi test nằm trong BEGIN TRAN ... ROLLBACK nên không làm bẩn dữ liệu
   (riêng SEQUENCE vẫn nhảy số; T11b COMMIT thật để kiểm thử Temporal rồi hoàn trả giá trị).
   Dữ liệu mẫu dùng: K00 (Tổng kho, NV05 kho, NV01 Admin) · K02 (CN02: NV06 quản lý, NV07 bán hàng, NV08 kho)
   · K01 đang có phiếu kiểm kê PKK04 'Đang kiểm kê' => kho K01 bị TẠM DỪNG nghiệp vụ làm đổi tồn (có test riêng T09b).
   Các test về ngày (KM04 chỉ hiệu lực 01–31/12/2026) phụ thuộc ngày chạy.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- Hàm trợ giúp chỉ dùng trong file kiểm thử (được DROP ở cuối file)
CREATE OR ALTER FUNCTION dbo.fn_KT_Ton (@MaKho VARCHAR(20), @MaSP VARCHAR(20), @TT NVARCHAR(50))
RETURNS INT
AS
BEGIN
    RETURN ISNULL((SELECT SUM(SoLuongTon) FROM dbo.TON_KHO WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TT), 0);
END;
GO

/* ---------- T01. Function giá bán, khuyến mãi, kiểm kê ---------- */
SELECT dbo.fn_GiaBanHienTai('SP03', SYSDATETIME()) AS GiaSP03;                -- 90000
SELECT * FROM dbo.fn_KhuyenMaiTotNhat('SP03', SYSDATETIME());                 -- KM04 (45000 = 50% của 90000) nếu chạy trong 12/2026
SELECT * FROM dbo.fn_KhuyenMaiTotNhat('SP01', '2026-06-15');                   -- KM01 (Tiền mặt 20000)
SELECT * FROM dbo.fn_KhuyenMaiTotNhat('SP01', '2026-10-05');                   -- KM06 (15% của 150000 = 22500)
SELECT dbo.fn_GiaBanHienTai('SP08', '2026-03-01') AS GiaSP08_TruocNgayApDung;  -- NULL (chưa có giá)
PRINT IIF(dbo.fn_SoNgayDoiTra() = 3, N'PASS: thời hạn đổi trả cố định 3 ngày', N'FAIL: fn_SoNgayDoiTra');
PRINT IIF(dbo.fn_KhoDangKiemKe('K01') = 1 AND dbo.fn_KhoDangKiemKe('K02') = 0, N'PASS: K01 đang kiểm kê (PKK04), K02 không', N'FAIL: fn_KhoDangKiemKe');
SELECT * FROM dbo.vw_SanPhamGiaHienTai;
GO

/* ---------- T02. Bán hàng thành công (CN02 / K02) ---------- */
BEGIN TRAN;
    DECLARE @bh dbo.DS_HangBan, @hd VARCHAR(20), @thua DECIMAL(18,2);
    DECLARE @t9 INT = dbo.fn_TonKhaDung('K02', 'SP09'), @t7 INT = dbo.fn_TonKhaDung('K02', 'SP07');
    INSERT INTO @bh VALUES ('SP09', 2), ('SP07', 1);
    DECLARE @kyvong DECIMAL(18,2) = (SELECT SUM(b.SoLuong * (dbo.fn_GiaBanHienTai(b.MaSP, SYSDATETIME()) - ISNULL(km.MucGiamTrenDonVi, 0)))
                                     FROM @bh b OUTER APPLY dbo.fn_KhuyenMaiTotNhat(b.MaSP, SYSDATETIME()) km);
    EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT,
                          @TienKhachDua = 2000000, @TienThua = @thua OUTPUT;            -- trả kèm 1 tập kết quả để in hóa đơn
    IF (SELECT TongTien FROM dbo.HOA_DON WHERE MaHD = @hd) = @kyvong PRINT N'PASS: tổng tiền khớp giá + khuyến mãi'; ELSE PRINT N'FAIL: tổng tiền sai';
    PRINT IIF(@thua = 2000000 - @kyvong, N'PASS: tiền thừa đúng', N'FAIL: tiền thừa sai');
    PRINT IIF(dbo.fn_TonKhaDung('K02', 'SP09') = @t9 - 2 AND dbo.fn_TonKhaDung('K02', 'SP07') = @t7 - 1, N'PASS: trừ tồn đúng', N'FAIL: tồn sai');
    IF (SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = @hd AND LoaiNghiepVu = N'Bán hàng') = 2 PRINT N'PASS: ghi 2 dòng lịch sử "Bán hàng"'; ELSE PRINT N'FAIL: lịch sử';
ROLLBACK;
GO

/* ---------- T03. Bán vượt tồn -> hủy cả hóa đơn (rollback giữa chừng) ---------- */
BEGIN TRAN;
    DECLARE @bh dbo.DS_HangBan, @hd VARCHAR(20), @truoc INT = (SELECT COUNT(*) FROM dbo.HOA_DON), @t7 INT = dbo.fn_TonKhaDung('K02', 'SP07');
    INSERT INTO @bh VALUES ('SP07', 1), ('SP09', 99999);                                -- SP07 trừ được trước, SP09 thiếu hàng
    BEGIN TRY
        EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0;
        PRINT N'FAIL: lẽ ra phải báo lỗi';
    END TRY
    BEGIN CATCH
        PRINT N'PASS (lỗi như mong đợi): ' + ERROR_MESSAGE();
    END CATCH
    IF @truoc = (SELECT COUNT(*) FROM dbo.HOA_DON) AND @t7 = dbo.fn_TonKhaDung('K02', 'SP07') PRINT N'PASS: không tạo hóa đơn, dòng SP07 đã trừ cũng được hoàn lại'; ELSE PRINT N'FAIL: dữ liệu bị thay đổi';
ROLLBACK;
GO

/* ---------- T04. Sai vai trò / phương thức thanh toán / kho đang kiểm kê ---------- */
BEGIN TRAN;
    DECLARE @bh dbo.DS_HangBan, @hd VARCHAR(20);
    INSERT INTO @bh VALUES ('SP03', 1);
    BEGIN TRY EXEC dbo.sp_LapHoaDon @MaNV = 'NV08', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0; PRINT N'FAIL: NV kho lập hóa đơn';
    END TRY BEGIN CATCH PRINT N'PASS (NV kho không được lập hóa đơn): ' + ERROR_MESSAGE(); END CATCH
    BEGIN TRY EXEC dbo.sp_LapHoaDon @MaNV = 'NV03', @PhuongThucThanhToan = N'Thẻ tín dụng', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0; PRINT N'FAIL: phương thức lạ';
    END TRY BEGIN CATCH PRINT N'PASS (phương thức thanh toán sai): ' + ERROR_MESSAGE(); END CATCH
    -- NV03 thuộc CN01, kho K01 đang kiểm kê (PKK04) => tạm dừng bán hàng
    BEGIN TRY EXEC dbo.sp_LapHoaDon @MaNV = 'NV03', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0; PRINT N'FAIL: bán hàng khi kho đang kiểm kê';
    END TRY BEGIN CATCH PRINT N'PASS (kho K01 đang kiểm kê -> tạm dừng bán hàng): ' + ERROR_MESSAGE(); END CATCH
ROLLBACK;
GO

/* ---------- T05. Nhập hàng 2 bước + phân quyền người duyệt ---------- */
BEGIN TRAN;
    DECLARE @ct dbo.DS_ChiTietNhap, @tn dbo.DS_ThucNhan, @pn VARCHAR(20), @pn2 VARCHAR(20), @truoc INT = dbo.fn_TonKhaDung('K00', 'SP01');
    INSERT INTO @ct VALUES ('SP01', 50, 100000);
    EXEC dbo.sp_TaoPhieuNhap @MaKho = 'K00', @MaNCC = 'NCC01', @NguoiTao = 'NV05', @ChiTiet = @ct, @MaPN = @pn OUTPUT;

    BEGIN TRY EXEC dbo.sp_DuyetPhieuNhap @MaPN = @pn, @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT N'FAIL: duyệt khi chưa ghi nhận thực nhận';
    END TRY BEGIN CATCH PRINT N'PASS (chưa ghi nhận thực nhận): ' + ERROR_MESSAGE(); END CATCH

    INSERT INTO @tn VALUES ('SP01', 48);
    BEGIN TRY EXEC dbo.sp_GhiNhanThucNhan @MaPN = @pn, @NguoiKiemNhan = 'NV03', @ThucNhan = @tn; PRINT N'FAIL: NV bán hàng ghi nhận';
    END TRY BEGIN CATCH PRINT N'PASS (chỉ NV kho được ghi nhận): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_GhiNhanThucNhan @MaPN = @pn, @NguoiKiemNhan = 'NV05', @ThucNhan = @tn;

    BEGIN TRY EXEC dbo.sp_DuyetPhieuNhap @MaPN = @pn, @NguoiDuyet = 'NV06', @ChapNhan = 1; PRINT N'FAIL: QL chi nhánh duyệt kho tổng';
    END TRY BEGIN CATCH PRINT N'PASS (QL chi nhánh không duyệt kho tổng): ' + ERROR_MESSAGE(); END CATCH

    EXEC dbo.sp_DuyetPhieuNhap @MaPN = @pn, @NguoiDuyet = 'NV01', @ChapNhan = 1;
    PRINT IIF(dbo.fn_TonKhaDung('K00', 'SP01') = @truoc + 48, N'PASS: cộng tồn theo số thực nhận (48)', N'FAIL: tồn sai');
    IF (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPN = @pn) = 4800000 AND (SELECT TrangThai FROM dbo.PHIEU_NHAP WHERE MaPN = @pn) = N'Đã xác nhận' PRINT N'PASS: TongTien = 4.800.000, trạng thái Đã xác nhận'; ELSE PRINT N'FAIL: tổng tiền / trạng thái';
    BEGIN TRY EXEC dbo.sp_DuyetPhieuNhap @MaPN = @pn, @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT N'FAIL: duyệt lặp';
    END TRY BEGIN CATCH PRINT N'PASS (không duyệt lặp): ' + ERROR_MESSAGE(); END CATCH

    -- Kho chi nhánh K02: Admin KHÔNG duyệt, Quản lý chi nhánh mới duyệt; hủy phiếu
    DELETE FROM @ct; DELETE FROM @tn;
    INSERT INTO @ct VALUES ('SP09', 10, 90000);
    EXEC dbo.sp_TaoPhieuNhap @MaKho = 'K02', @MaNCC = 'NCC01', @NguoiTao = 'NV08', @ChiTiet = @ct, @MaPN = @pn2 OUTPUT;
    INSERT INTO @tn VALUES ('SP09', 10);
    EXEC dbo.sp_GhiNhanThucNhan @MaPN = @pn2, @NguoiKiemNhan = 'NV08', @ThucNhan = @tn;
    BEGIN TRY EXEC dbo.sp_DuyetPhieuNhap @MaPN = @pn2, @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT N'FAIL: Admin duyệt kho chi nhánh';
    END TRY BEGIN CATCH PRINT N'PASS (Admin chỉ duyệt kho tổng): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_DuyetPhieuNhap @MaPN = @pn2, @NguoiDuyet = 'NV06', @ChapNhan = 0;
    IF (SELECT TrangThai FROM dbo.PHIEU_NHAP WHERE MaPN = @pn2) = N'Đã hủy' AND (SELECT NguoiDuyet FROM dbo.PHIEU_NHAP WHERE MaPN = @pn2) = 'NV06' PRINT N'PASS: phiếu chuyển Đã hủy (NguoiDuyet = NV06), tồn không đổi'; ELSE PRINT N'FAIL: hủy phiếu nhập';
ROLLBACK;
GO

/* ---------- T06. Chuyển kho: nhiều đợt nhận + chênh lệch + phân quyền (K00 -> K02) ---------- */
BEGIN TRAN;
    DECLARE @hc dbo.DS_HangChuyen, @nc dbo.DS_NhanChuyen, @pc VARCHAR(20), @pc2 VARCHAR(20);
    DECLARE @gui0 INT = dbo.fn_TonKhaDung('K00', 'SP02'), @nhan0 INT = dbo.fn_TonKhaDung('K02', 'SP02');
    INSERT INTO @hc VALUES ('SP02', 10);

    BEGIN TRY EXEC dbo.sp_TaoPhieuChuyen @KhoGui = 'K02', @KhoNhan = 'K00', @NguoiLap = 'NV08', @ChiTiet = @hc, @MaPC = @pc2 OUTPUT; PRINT N'FAIL: chuyển về Tổng kho';
    END TRY BEGIN CATCH PRINT N'PASS (không chuyển về Tổng kho): ' + ERROR_MESSAGE(); END CATCH

    EXEC dbo.sp_TaoPhieuChuyen @KhoGui = 'K00', @KhoNhan = 'K02', @NguoiLap = 'NV05', @ChiTiet = @hc, @MaPC = @pc OUTPUT;
    BEGIN TRY EXEC dbo.sp_DuyetPhieuChuyen @MaPC = @pc, @NguoiDuyet = 'NV07', @ChapNhan = 1; PRINT N'FAIL: NV bán hàng duyệt';
    END TRY BEGIN CATCH PRINT N'PASS (NV bán hàng không được duyệt): ' + ERROR_MESSAGE(); END CATCH
    BEGIN TRY EXEC dbo.sp_DuyetPhieuChuyen @MaPC = @pc, @NguoiDuyet = 'NV02', @ChapNhan = 1; PRINT N'FAIL: QL CN01 duyệt phiếu không liên quan';
    END TRY BEGIN CATCH PRINT N'PASS (QL không liên quan không duyệt): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_DuyetPhieuChuyen @MaPC = @pc, @NguoiDuyet = 'NV06', @ChapNhan = 1;      -- QL của KHO NHẬN duyệt được
    BEGIN TRY EXEC dbo.sp_DuyetPhieuChuyen @MaPC = @pc, @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT N'FAIL: duyệt lặp';
    END TRY BEGIN CATCH PRINT N'PASS (không duyệt lặp): ' + ERROR_MESSAGE(); END CATCH

    EXEC dbo.sp_XuatKhoPhieuChuyen @MaPC = @pc, @NguoiXuat = 'NV05';
    IF dbo.fn_TonKhaDung('K00', 'SP02') = @gui0 - 10 AND (SELECT SoLuongDangVanChuyen FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @pc AND MaSP = 'SP02') = 10
       AND (SELECT DangChuyenDen FROM dbo.vw_TonKhoTongHop WHERE MaKho = 'K02' AND MaSP = 'SP02') >= 10
        PRINT N'PASS: xuất kho: trừ bán được, SoLuongDangVanChuyen = 10, view thấy "đang chuyển đến"';
    ELSE PRINT N'FAIL: tồn sau xuất';

    INSERT INTO @nc VALUES ('SP02', 4);
    EXEC dbo.sp_NhanHangPhieuChuyen @MaPC = @pc, @NguoiNhan = 'NV08', @KetQua = @nc, @LaDotCuoi = 0;
    IF (SELECT TrangThai FROM dbo.PHIEU_CHUYEN WHERE MaPC = @pc) = N'Nhận một phần' AND (SELECT SoLuongDangVanChuyen FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @pc) = 6
        PRINT N'PASS: "Nhận một phần", còn 6 đang vận chuyển';
    ELSE PRINT N'FAIL: trạng thái đợt 1';

    DELETE FROM @nc; INSERT INTO @nc VALUES ('SP02', 7);                                -- còn 6, nhận 7 -> lỗi
    BEGIN TRY EXEC dbo.sp_NhanHangPhieuChuyen @MaPC = @pc, @NguoiNhan = 'NV08', @KetQua = @nc, @LaDotCuoi = 0; PRINT N'FAIL: nhận vượt số còn lại';
    END TRY BEGIN CATCH PRINT N'PASS (nhận vượt số còn lại): ' + ERROR_MESSAGE(); END CATCH

    DELETE FROM @nc; INSERT INTO @nc VALUES ('SP02', 5);                                -- đợt cuối, thiếu 1
    EXEC dbo.sp_NhanHangPhieuChuyen @MaPC = @pc, @NguoiNhan = 'NV08', @KetQua = @nc, @LaDotCuoi = 1;
    IF (SELECT TrangThai FROM dbo.PHIEU_CHUYEN WHERE MaPC = @pc) = N'Chờ xử lý chênh lệch'
       AND (SELECT SoLuongChenhLech FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @pc AND MaSP = 'SP02') = 1
       AND (SELECT SoLuongNhan FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @pc AND MaSP = 'SP02') = 9
       AND (SELECT SoLuongDangVanChuyen FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @pc AND MaSP = 'SP02') = 0
        PRINT N'PASS: "Chờ xử lý chênh lệch": đã nhận 9, chênh lệch 1, hết đang vận chuyển';
    ELSE PRINT N'FAIL: chênh lệch';
    PRINT IIF(dbo.fn_TonKhaDung('K02', 'SP02') = @nhan0 + 9, N'PASS: kho nhận +9', N'FAIL: kho nhận');

    BEGIN TRY EXEC dbo.sp_XuLyChenhLechPhieuChuyen @MaPC = @pc, @NguoiXuLy = 'NV01', @NoiDungXuLy = N''; PRINT N'FAIL: thiếu nội dung xử lý';
    END TRY BEGIN CATCH PRINT N'PASS (bắt buộc nội dung xử lý): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_XuLyChenhLechPhieuChuyen @MaPC = @pc, @NguoiXuLy = 'NV01', @NoiDungXuLy = N'Mất hàng trong quá trình vận chuyển';
    IF (SELECT TrangThai FROM dbo.PHIEU_CHUYEN WHERE MaPC = @pc) = N'Đã hoàn tất' AND (SELECT NguoiXuLyChenhLech FROM dbo.PHIEU_CHUYEN WHERE MaPC = @pc) = 'NV01'
       AND (SELECT NoiDungXuLyChenhLech FROM dbo.PHIEU_CHUYEN WHERE MaPC = @pc) IS NOT NULL
        PRINT N'PASS: Đã hoàn tất, ghi người/nội dung xử lý chênh lệch';
    ELSE PRINT N'FAIL: xử lý chênh lệch';

    -- Từ chối phiếu
    DELETE FROM @nc;
    EXEC dbo.sp_TaoPhieuChuyen @KhoGui = 'K00', @KhoNhan = 'K02', @NguoiLap = 'NV05', @ChiTiet = @hc, @MaPC = @pc2 OUTPUT;
    EXEC dbo.sp_DuyetPhieuChuyen @MaPC = @pc2, @NguoiDuyet = 'NV01', @ChapNhan = 0;
    IF (SELECT TrangThai FROM dbo.PHIEU_CHUYEN WHERE MaPC = @pc2) = N'Từ chối' PRINT N'PASS: từ chối -> "Từ chối"'; ELSE PRINT N'FAIL: từ chối phiếu chuyển';
ROLLBACK;
GO

/* ---------- T07. Trả / đổi hàng (BR08): đổi cùng loại, 3 ngày cố định, hàng hết hạn theo dõi riêng ---------- */
BEGIN TRAN;
    DECLARE @bh dbo.DS_HangBan, @tra dbo.DS_HangTra, @hd VARCHAR(20), @hd2 VARCHAR(20), @pth VARCHAR(20), @pth2 VARCHAR(20), @pth3 VARCHAR(20), @pth4 VARCHAR(20);
    -- dựng tồn tại K02 cho 2 sản phẩm cùng danh mục DM01 (SP01, SP08) để thử đổi khác mã
    EXEC dbo.sp_CapNhatTonKho @MaKho = 'K02', @MaSP = 'SP01', @TrangThaiHang = N'Hàng bán được', @SoLuongThayDoi = 5, @LoaiNghiepVu = N'Điều chỉnh kiểm kê', @MaChungTu = 'TEST', @NguoiThucHien = 'NV08';
    EXEC dbo.sp_CapNhatTonKho @MaKho = 'K02', @MaSP = 'SP08', @TrangThaiHang = N'Hàng bán được', @SoLuongThayDoi = 5, @LoaiNghiepVu = N'Điều chỉnh kiểm kê', @MaChungTu = 'TEST', @NguoiThucHien = 'NV08';
    INSERT INTO @bh VALUES ('SP01', 2);
    EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0;

    -- (a) quá hạn 3 ngày: lùi ngày lập hóa đơn 4 ngày (hoàn tác khi ROLLBACK)
    UPDATE dbo.HOA_DON SET NgayLap = DATEADD(DAY, -4, NgayLap) WHERE MaHD = @hd;
    INSERT INTO @tra VALUES ('SP01', 1, N'Nứt vỏ', N'Hàng hỏng', N'Đổi sản phẩm', 'SP08', NULL);
    BEGIN TRY EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth OUTPUT; PRINT N'FAIL: quá hạn đổi trả';
    END TRY BEGIN CATCH PRINT N'PASS (quá hạn 3 ngày): ' + ERROR_MESSAGE(); END CATCH
    BEGIN TRY EXEC dbo.sp_ChiTietHoaDonDeTra @NguoiDung = 'NV07', @MaHD = @hd; PRINT N'FAIL: tra cứu quá hạn';
    END TRY BEGIN CATCH PRINT N'PASS (tra cứu hóa đơn quá hạn): ' + ERROR_MESSAGE(); END CATCH
    UPDATE dbo.HOA_DON SET NgayLap = DATEADD(DAY, 4, NgayLap) WHERE MaHD = @hd;

    -- (b) khác chi nhánh / (c) vượt số lượng mua
    BEGIN TRY EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV03', @ChiTiet = @tra, @MaPTH = @pth OUTPUT; PRINT N'FAIL: NV chi nhánh khác';
    END TRY BEGIN CATCH PRINT N'PASS (khác chi nhánh): ' + ERROR_MESSAGE(); END CATCH
    DELETE FROM @tra; INSERT INTO @tra VALUES ('SP01', 3, N'Nứt vỏ', N'Hàng hỏng', N'Đổi sản phẩm', 'SP08', NULL);
    BEGIN TRY EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth OUTPUT; PRINT N'FAIL: trả vượt số lượng mua';
    END TRY BEGIN CATCH PRINT N'PASS (trả vượt số lượng mua): ' + ERROR_MESSAGE(); END CATCH

    -- (d) đổi sang sản phẩm KHÁC loại (SP07 thuộc DM07) -> lỗi; (e) 'Đổi sản phẩm' thiếu sản phẩm đổi -> lỗi
    DELETE FROM @tra; INSERT INTO @tra VALUES ('SP01', 1, N'Nứt vỏ', N'Hàng hỏng', N'Đổi sản phẩm', 'SP07', NULL);
    BEGIN TRY EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth OUTPUT; PRINT N'FAIL: đổi khác loại';
    END TRY BEGIN CATCH PRINT N'PASS (sản phẩm đổi phải cùng loại): ' + ERROR_MESSAGE(); END CATCH
    DELETE FROM @tra; INSERT INTO @tra VALUES ('SP01', 1, N'Nứt vỏ', N'Hàng hỏng', N'Đổi sản phẩm', NULL, NULL);
    BEGIN TRY EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth OUTPUT; PRINT N'FAIL: đổi thiếu sản phẩm đổi';
    END TRY BEGIN CATCH PRINT N'PASS (đổi phải có sản phẩm đổi): ' + ERROR_MESSAGE(); END CATCH

    -- (f) hợp lệ: trả SP01 (hỏng), ĐỔI SANG SP08 (cùng DM01) -> trừ SP08 bán được, nhập SP01 vào 'Hàng hỏng', SP01 bán được không đổi
    DECLARE @b01 INT = dbo.fn_KT_Ton('K02', 'SP01', N'Hàng bán được'), @b08 INT = dbo.fn_KT_Ton('K02', 'SP08', N'Hàng bán được'), @h01 INT = dbo.fn_KT_Ton('K02', 'SP01', N'Hàng hỏng');
    DELETE FROM @tra; INSERT INTO @tra VALUES ('SP01', 1, N'Nứt vỏ', N'Hàng hỏng', N'Đổi sản phẩm', 'SP08', NULL);
    EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth OUTPUT;
    IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_TRA_HANG WHERE MaPTH = @pth AND MaSP = 'SP01' AND MaSPDoi = 'SP08' AND SoLuongDoi = 1 AND CachXuLy = N'Đổi sản phẩm')
        PRINT N'PASS: ghi nhận cả sản phẩm trả (SP01) và sản phẩm đổi (SP08)';
    ELSE PRINT N'FAIL: chi tiết trả hàng';
    EXEC dbo.sp_ChiTietHoaDonDeTra @NguoiDung = 'NV07', @MaHD = @hd;           -- Tập 1: đã mua/đã trả/còn được trả; Tập 2: SP08 trong danh sách đổi
    BEGIN TRY EXEC dbo.sp_XacNhanPhieuTraHang @MaPTH = @pth, @NguoiXacNhan = 'NV02', @ChapNhan = 1; PRINT N'FAIL: QL chi nhánh khác xác nhận';
    END TRY BEGIN CATCH PRINT N'PASS (QL chi nhánh khác không xác nhận): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_XacNhanPhieuTraHang @MaPTH = @pth, @NguoiXacNhan = 'NV06', @ChapNhan = 1;
    PRINT IIF(dbo.fn_KT_Ton('K02', 'SP08', N'Hàng bán được') = @b08 - 1 AND dbo.fn_KT_Ton('K02', 'SP01', N'Hàng bán được') = @b01
              AND dbo.fn_KT_Ton('K02', 'SP01', N'Hàng hỏng') = @h01 + 1, N'PASS: trừ SP08 bán được, nhập SP01 vào Hàng hỏng', N'FAIL: tồn sau đổi');
    IF EXISTS (SELECT 1 FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = @pth AND LoaiNghiepVu = N'Đổi hàng' AND MaSP = 'SP08' AND SoLuongThayDoi = -1)
       AND EXISTS (SELECT 1 FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = @pth AND LoaiNghiepVu = N'Trả hàng' AND MaSP = 'SP01' AND TrangThaiHang = N'Hàng hỏng' AND SoLuongThayDoi = 1)
        PRINT N'PASS: lịch sử "Đổi hàng" (SP08) + "Trả hàng" (SP01)';
    ELSE PRINT N'FAIL: lịch sử';
    IF (SELECT TrangThai FROM dbo.PHIEU_TRA_HANG WHERE MaPTH = @pth) = N'Đã xác nhận' AND (SELECT NguoiXacNhan FROM dbo.PHIEU_TRA_HANG WHERE MaPTH = @pth) = 'NV06' PRINT N'PASS: phiếu Đã xác nhận bởi NV06'; ELSE PRINT N'FAIL: trạng thái phiếu trả';

    -- (g) 'Nhập lại kho' hàng HẾT HẠN: nhập vào 'Hàng hết hạn' (không lẫn Hàng hỏng), không trừ hàng đổi
    DECLARE @e01 INT = dbo.fn_KT_Ton('K02', 'SP01', N'Hàng hết hạn'), @h01b INT = dbo.fn_KT_Ton('K02', 'SP01', N'Hàng hỏng'), @b08b INT = dbo.fn_KT_Ton('K02', 'SP08', N'Hàng bán được');
    DELETE FROM @tra; INSERT INTO @tra VALUES ('SP01', 1, N'Lô hết hạn', N'Hàng hết hạn', N'Nhập lại kho', NULL, NULL);
    EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth2 OUTPUT;
    EXEC dbo.sp_XacNhanPhieuTraHang @MaPTH = @pth2, @NguoiXacNhan = 'NV06', @ChapNhan = 1;
    PRINT IIF(dbo.fn_KT_Ton('K02', 'SP01', N'Hàng hết hạn') = @e01 + 1 AND dbo.fn_KT_Ton('K02', 'SP01', N'Hàng hỏng') = @h01b AND dbo.fn_KT_Ton('K02', 'SP08', N'Hàng bán được') = @b08b,
              N'PASS: hàng hết hạn nhập vào "Hàng hết hạn" (không gộp Hàng hỏng), không trừ hàng đổi', N'FAIL: Hàng hết hạn');

    -- (h) đã trả đủ 2/2 => phiếu thứ ba bị chặn
    BEGIN TRY EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth3 OUTPUT; PRINT N'FAIL: vượt số lượng còn được trả';
    END TRY BEGIN CATCH PRINT N'PASS (vượt số lượng còn được trả): ' + ERROR_MESSAGE(); END CATCH

    -- (i) 'Hủy/Loại bỏ': hàng trả bị loại, không nhập kho; từ chối phiếu
    DELETE FROM @bh; INSERT INTO @bh VALUES ('SP09', 1);
    EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd2 OUTPUT, @TraVeDuLieu = 0;
    DECLARE @tong9 INT = (SELECT SUM(SoLuongTon) FROM dbo.TON_KHO WHERE MaKho = 'K02' AND MaSP = 'SP09');
    DELETE FROM @tra; INSERT INTO @tra VALUES ('SP09', 1, N'Vỡ đèn', N'Hàng hỏng', N'Hủy/Loại bỏ', NULL, NULL);
    EXEC dbo.sp_TaoPhieuTraHang @MaHD = @hd2, @MaNV = 'NV07', @ChiTiet = @tra, @MaPTH = @pth4 OUTPUT;
    EXEC dbo.sp_XacNhanPhieuTraHang @MaPTH = @pth4, @NguoiXacNhan = 'NV06', @ChapNhan = 1;
    IF (SELECT SUM(SoLuongTon) FROM dbo.TON_KHO WHERE MaKho = 'K02' AND MaSP = 'SP09') = @tong9 PRINT N'PASS: "Hủy/Loại bỏ" không nhập kho'; ELSE PRINT N'FAIL: Hủy/Loại bỏ';
ROLLBACK;
GO

/* ---------- T08. Hủy hàng: trừ đúng trạng thái hàng gốc ---------- */
BEGIN TRAN;
    DECLARE @hh VARCHAR(20), @hh2 VARCHAR(20), @sl INT;
    EXEC dbo.sp_CapNhatTonKho @MaKho = 'K02', @MaSP = 'SP02', @TrangThaiHang = N'Hàng hỏng', @SoLuongThayDoi = 3, @LoaiNghiepVu = N'Điều chỉnh kiểm kê', @MaChungTu = 'TEST', @NguoiThucHien = 'NV08';
    EXEC dbo.sp_CapNhatTonKho @MaKho = 'K02', @MaSP = 'SP02', @TrangThaiHang = N'Hàng hết hạn', @SoLuongThayDoi = 2, @LoaiNghiepVu = N'Điều chỉnh kiểm kê', @MaChungTu = 'TEST', @NguoiThucHien = 'NV08';
    DECLARE @h0 INT = dbo.fn_KT_Ton('K02', 'SP02', N'Hàng hỏng'), @e0 INT = dbo.fn_KT_Ton('K02', 'SP02', N'Hàng hết hạn');

    SET @sl = @e0 + 1;
    BEGIN TRY EXEC dbo.sp_LapPhieuHuy @MaKho = 'K02', @MaSP = 'SP02', @TrangThaiHangGoc = N'Hàng hết hạn', @SoLuong = @sl, @LyDo = N'Hết hạn', @NguoiLap = 'NV08', @MaHH = @hh OUTPUT; PRINT N'FAIL: hủy vượt tồn Hàng hết hạn';
    END TRY BEGIN CATCH PRINT N'PASS (hủy vượt tồn "Hàng hết hạn"): ' + ERROR_MESSAGE(); END CATCH

    EXEC dbo.sp_LapPhieuHuy @MaKho = 'K02', @MaSP = 'SP02', @TrangThaiHangGoc = N'Hàng hết hạn', @SoLuong = 2, @LyDo = N'Quá hạn sử dụng', @NguoiLap = 'NV08', @MaHH = @hh OUTPUT;
    IF dbo.fn_KT_Ton('K02', 'SP02', N'Hàng hết hạn') = @e0 AND (SELECT TrangThai FROM dbo.HANG_HUY WHERE MaHH = @hh) = N'Chờ duyệt' PRINT N'PASS: lập phiếu chưa trừ tồn (Chờ duyệt)'; ELSE PRINT N'FAIL: lập phiếu đã trừ tồn';
    BEGIN TRY EXEC dbo.sp_DuyetPhieuHuy @MaHH = @hh, @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT N'FAIL: Admin duyệt kho chi nhánh';
    END TRY BEGIN CATCH PRINT N'PASS (Admin chỉ duyệt kho tổng): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_DuyetPhieuHuy @MaHH = @hh, @NguoiDuyet = 'NV06', @ChapNhan = 1;
    IF dbo.fn_KT_Ton('K02', 'SP02', N'Hàng hết hạn') = @e0 - 2 AND dbo.fn_KT_Ton('K02', 'SP02', N'Hàng hỏng') = @h0
       AND (SELECT TrangThai FROM dbo.HANG_HUY WHERE MaHH = @hh) = N'Đã duyệt'
        PRINT N'PASS: duyệt hủy: trừ đúng "Hàng hết hạn", Hàng hỏng giữ nguyên';
    ELSE PRINT N'FAIL: duyệt hủy';
    BEGIN TRY EXEC dbo.sp_DuyetPhieuHuy @MaHH = @hh, @NguoiDuyet = 'NV06', @ChapNhan = 1; PRINT N'FAIL: duyệt lặp';
    END TRY BEGIN CATCH PRINT N'PASS (không duyệt lặp): ' + ERROR_MESSAGE(); END CATCH

    EXEC dbo.sp_LapPhieuHuy @MaKho = 'K02', @MaSP = 'SP02', @TrangThaiHangGoc = N'Hàng hỏng', @SoLuong = 1, @LyDo = N'Cháy mạch', @NguoiLap = 'NV08', @MaHH = @hh2 OUTPUT;
    EXEC dbo.sp_DuyetPhieuHuy @MaHH = @hh2, @NguoiDuyet = 'NV06', @ChapNhan = 0;
    IF (SELECT TrangThai FROM dbo.HANG_HUY WHERE MaHH = @hh2) = N'Từ chối' AND dbo.fn_KT_Ton('K02', 'SP02', N'Hàng hỏng') = @h0 PRINT N'PASS: từ chối -> "Từ chối", không trừ tồn'; ELSE PRINT N'FAIL: từ chối hủy';
ROLLBACK;
GO

/* ---------- T09. Kiểm kê TOÀN KHO theo trạng thái + tạm dừng nghiệp vụ đổi tồn trong lúc kiểm kê (K02) ---------- */
BEGIN TRAN;
    DECLARE @kk VARCHAR(20), @kq dbo.DS_KiemKe, @bh dbo.DS_HangBan, @hd VARCHAR(20), @sl INT, @hs INT;
    BEGIN TRY EXEC dbo.sp_TaoPhieuKiemKe @MaKho = 'K02', @NguoiTao = 'NV08', @MaPKK = @kk OUTPUT; PRINT N'FAIL: NV kho tạo đợt kiểm kê';
    END TRY BEGIN CATCH PRINT N'PASS (NV kho không được tạo đợt): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_TaoPhieuKiemKe @MaKho = 'K02', @NguoiTao = 'NV06', @MaPKK = @kk OUTPUT;
    SET @sl = (SELECT COUNT(*) FROM dbo.TON_KHO WHERE MaKho = 'K02');
    IF (SELECT COUNT(*) FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @kk) = @sl
       AND EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @kk AND TrangThaiHang = N'Hàng hỏng')
       AND EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @kk AND TrangThaiHang = N'Chờ kiểm tra')
       AND EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @kk AND TrangThaiHang = N'Hàng bán được')
        PRINT N'PASS: snapshot toàn kho theo từng trạng thái hàng (' + CAST(@sl AS NVARCHAR(10)) + N' dòng)';
    ELSE PRINT N'FAIL: snapshot kiểm kê';
    IF (SELECT TrangThai FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = @kk) = N'Đang kiểm kê' AND dbo.fn_KhoDangKiemKe('K02') = 1 PRINT N'PASS: phiếu "Đang kiểm kê", kho K02 bị tạm dừng nghiệp vụ'; ELSE PRINT N'FAIL: trạng thái phiếu';

    -- Trong lúc kiểm kê: bán hàng bị chặn
    INSERT INTO @bh VALUES ('SP09', 1);
    BEGIN TRY EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0; PRINT N'FAIL: bán hàng khi kho đang kiểm kê';
    END TRY BEGIN CATCH PRINT N'PASS (đang kiểm kê -> tạm dừng bán hàng): ' + ERROR_MESSAGE(); END CATCH

    SET @hs = (SELECT SoLuongHeThong FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @kk AND MaSP = 'SP09' AND TrangThaiHang = N'Hàng bán được');
    INSERT INTO @kq SELECT MaSP, TrangThaiHang, SoLuongHeThong - CASE WHEN MaSP = 'SP09' AND TrangThaiHang = N'Hàng bán được' THEN 2 ELSE 0 END, NULL
                    FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @kk;
    INSERT INTO @kq VALUES ('SP08', N'Hàng bán được', 3, N'Tìm thấy hàng chưa ghi sổ');       -- dòng ngoài snapshot
    BEGIN TRY EXEC dbo.sp_GuiKetQuaKiemKe @MaPKK = @kk, @NguoiKiemKe = 'NV08', @KetQua = @kq; PRINT N'FAIL: lệch không nguyên nhân';
    END TRY BEGIN CATCH PRINT N'PASS (chênh lệch bắt buộc nguyên nhân): ' + ERROR_MESSAGE(); END CATCH
    UPDATE @kq SET NguyenNhan = N'Thất thoát 2' WHERE MaSP = 'SP09' AND TrangThaiHang = N'Hàng bán được';
    EXEC dbo.sp_GuiKetQuaKiemKe @MaPKK = @kk, @NguoiKiemKe = 'NV08', @KetQua = @kq;
    IF (SELECT TrangThai FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = @kk) = N'Chờ phê duyệt' AND (SELECT NguoiKiemKe FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = @kk) = 'NV08' PRINT N'PASS: "Chờ phê duyệt", ghi NguoiKiemKe = NV08'; ELSE PRINT N'FAIL: trạng thái sau gửi';

    BEGIN TRY EXEC dbo.sp_DuyetKiemKe @MaPKK = @kk, @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT N'FAIL: Admin duyệt kho chi nhánh';
    END TRY BEGIN CATCH PRINT N'PASS (Admin chỉ duyệt kho tổng): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_DuyetKiemKe @MaPKK = @kk, @NguoiDuyet = 'NV06', @ChapNhan = 1;
    IF dbo.fn_KT_Ton('K02', 'SP09', N'Hàng bán được') = @hs - 2 AND dbo.fn_KT_Ton('K02', 'SP08', N'Hàng bán được') = 3
       AND (SELECT TrangThai FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = @kk) = N'Đã phê duyệt' AND dbo.fn_KhoDangKiemKe('K02') = 0
        PRINT N'PASS: duyệt kiểm kê: tồn = thực tế (SP09 -2, SP08 +3 mới), kho hoạt động trở lại';
    ELSE PRINT N'FAIL: điều chỉnh tồn kiểm kê';
    IF (SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = @kk AND LoaiNghiepVu = N'Điều chỉnh kiểm kê') = 2 PRINT N'PASS: chỉ ghi 2 dòng "Điều chỉnh kiểm kê" (dòng có chênh lệch)'; ELSE PRINT N'FAIL: lịch sử điều chỉnh';
    EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0;
    PRINT IIF(@hd IS NOT NULL, N'PASS: sau khi phê duyệt, bán hàng hoạt động lại', N'FAIL: kho vẫn bị chặn');

    -- Từ chối: phiếu "Từ chối" (bảng yêu cầu có NguoiDuyet), tồn không đổi, kho hoạt động trở lại
    DECLARE @kk2 VARCHAR(20), @kq2 dbo.DS_KiemKe, @t INT = dbo.fn_KT_Ton('K02', 'SP09', N'Hàng bán được');
    EXEC dbo.sp_TaoPhieuKiemKe @MaKho = 'K02', @NguoiTao = 'NV06', @MaPKK = @kk2 OUTPUT;
    INSERT INTO @kq2 SELECT MaSP, TrangThaiHang, SoLuongHeThong + 1, N'Thử' FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @kk2;
    EXEC dbo.sp_GuiKetQuaKiemKe @MaPKK = @kk2, @NguoiKiemKe = 'NV08', @KetQua = @kq2;
    EXEC dbo.sp_DuyetKiemKe @MaPKK = @kk2, @NguoiDuyet = 'NV06', @ChapNhan = 0;
    IF (SELECT TrangThai FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = @kk2) = N'Từ chối' AND dbo.fn_KT_Ton('K02', 'SP09', N'Hàng bán được') = @t AND dbo.fn_KhoDangKiemKe('K02') = 0
        PRINT N'PASS: từ chối -> "Từ chối", tồn không đổi, kho hoạt động trở lại';
    ELSE PRINT N'FAIL: từ chối kiểm kê';
ROLLBACK;
GO

/* ---------- T09b. Kho K01 đang kiểm kê (PKK04 của dữ liệu mẫu): đóng phiếu thì kho hoạt động lại ---------- */
BEGIN TRAN;
    DECLARE @kq dbo.DS_KiemKe, @bh dbo.DS_HangBan, @hd VARCHAR(20);
    INSERT INTO @bh VALUES ('SP03', 1);
    BEGIN TRY EXEC dbo.sp_LapHoaDon @MaNV = 'NV03', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0; PRINT N'FAIL: K01 vẫn bán được khi PKK04 đang kiểm kê';
    END TRY BEGIN CATCH PRINT N'PASS (K01 bị tạm dừng bởi PKK04): ' + ERROR_MESSAGE(); END CATCH
    INSERT INTO @kq VALUES ('SP04', N'Chờ kiểm tra', 30, NULL);                          -- khớp số hệ thống của PKK04
    EXEC dbo.sp_GuiKetQuaKiemKe @MaPKK = 'PKK04', @NguoiKiemKe = 'NV04', @KetQua = @kq;
    BEGIN TRY EXEC dbo.sp_LapHoaDon @MaNV = 'NV03', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0; PRINT N'FAIL: vẫn bán được khi chờ phê duyệt';
    END TRY BEGIN CATCH PRINT N'PASS (Chờ phê duyệt vẫn tạm dừng): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_DuyetKiemKe @MaPKK = 'PKK04', @NguoiDuyet = 'NV02', @ChapNhan = 1;
    EXEC dbo.sp_LapHoaDon @MaNV = 'NV03', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0;
    PRINT IIF(@hd IS NOT NULL, N'PASS: sau khi PKK04 được phê duyệt, K01 bán hàng được', N'FAIL: K01 vẫn bị chặn');
ROLLBACK;
GO

/* ---------- T10. Đăng nhập: khóa tạm 24 giờ -> khóa chặt; Admin mở khóa ---------- */
BEGIN TRAN;
    DECLARE @pw_thik VARCHAR(255) = (SELECT MatKhau FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik');
    DECLARE @r TABLE (KetQua BIT, ThongBao NVARCHAR(300), MaNV VARCHAR(20), HoTen NVARCHAR(100), MaVaiTro VARCHAR(20), TenVaiTro NVARCHAR(100), MaChiNhanh VARCHAR(20), MaKho VARCHAR(20));
    DECLARE @i INT = 1;
    WHILE @i <= 5 BEGIN INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_thik', 'sai'; SET @i += 1; END
    IF (SELECT TrangThaiHoatDong FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik') = N'Bị khóa' AND (SELECT ThoiDiemKhoa FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik') IS NOT NULL
       AND (SELECT SoLanDangNhapSai FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik') = 5
        PRINT N'PASS: sai 5 lần -> "Bị khóa" (khóa tạm), ghi ThoiDiemKhoa';
    ELSE PRINT N'FAIL: khóa tạm';

    DELETE FROM @r; INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_thik', @pw_thik;
    IF (SELECT KetQua FROM @r) = 0 PRINT N'PASS: đúng mật khẩu nhưng đang khóa tạm -> từ chối'; ELSE PRINT N'FAIL: vẫn đăng nhập được khi bị khóa';

    -- Hết 24 giờ, đăng nhập đúng -> tự mở lại
    UPDATE dbo.TAI_KHOAN SET ThoiDiemKhoa = DATEADD(HOUR, -25, SYSDATETIME()) WHERE TenDangNhap = 'bh_thik';
    DELETE FROM @r; INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_thik', @pw_thik;
    IF (SELECT KetQua FROM @r) = 1 AND (SELECT MaVaiTro FROM @r) = 'VT03' AND (SELECT TrangThaiHoatDong FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik') = N'Đang hoạt động'
        PRINT N'PASS: hết 24 giờ, đăng nhập đúng -> tự mở lại, trả thông tin vai trò';
    ELSE PRINT N'FAIL: tự mở sau 24 giờ';

    -- Khóa lại, hết 24 giờ, sai tiếp 3 lần -> khóa chặt
    SET @i = 1;
    WHILE @i <= 5 BEGIN INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_thik', 'sai'; SET @i += 1; END      -- (tài khoản vừa đăng nhập đúng nên bộ đếm đã về 0) -> khóa tạm lần nữa
    UPDATE dbo.TAI_KHOAN SET ThoiDiemKhoa = DATEADD(HOUR, -25, SYSDATETIME()) WHERE TenDangNhap = 'bh_thik';
    SET @i = 1;
    WHILE @i <= 3 BEGIN INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_thik', 'saiLai'; SET @i += 1; END
    IF (SELECT TrangThaiHoatDong FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik') = N'Bị khóa' AND (SELECT SoLanSaiSauMoKhoa FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik') = 3
        PRINT N'PASS: sau khi mở khóa tạm, sai thêm 3 lần -> khóa chặt (SoLanSaiSauMoKhoa = 3)';
    ELSE PRINT N'FAIL: khóa chặt';
    UPDATE dbo.TAI_KHOAN SET ThoiDiemKhoa = DATEADD(HOUR, -100, SYSDATETIME()) WHERE TenDangNhap = 'bh_thik';
    DELETE FROM @r; INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_thik', @pw_thik;
    IF (SELECT KetQua FROM @r) = 0 PRINT N'PASS: khóa chặt không tự mở dù đã quá 24 giờ'; ELSE PRINT N'FAIL: khóa chặt tự mở';

    BEGIN TRY EXEC dbo.sp_MoKhoaTaiKhoan @NguoiThucHien = 'NV02', @TenDangNhap = 'bh_thik'; PRINT N'FAIL: QL mở khóa';
    END TRY BEGIN CATCH PRINT N'PASS (chỉ Admin mở khóa): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_MoKhoaTaiKhoan @NguoiThucHien = 'NV01', @TenDangNhap = 'bh_thik';
    DELETE FROM @r; INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_thik', @pw_thik;
    IF (SELECT KetQua FROM @r) = 1 AND (SELECT ThoiDiemKhoa FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_thik') IS NULL PRINT N'PASS: Admin mở khóa -> đăng nhập được, bộ đếm được xóa'; ELSE PRINT N'FAIL: mở khóa';
ROLLBACK;
GO

/* ---------- T11. Giá bán & sản phẩm mới ---------- */
BEGIN TRAN;
    BEGIN TRY EXEC dbo.sp_CapNhatGiaBan @NguoiThucHien = 'NV02', @MaSP = 'SP01', @GiaMoi = 160000; PRINT N'FAIL: QL đổi giá';
    END TRY BEGIN CATCH PRINT N'PASS (chỉ Admin đổi giá): ' + ERROR_MESSAGE(); END CATCH
    BEGIN TRY EXEC dbo.sp_CapNhatGiaBan @NguoiThucHien = 'NV01', @MaSP = 'SP01', @GiaMoi = 160000, @NgayBatDauApDung = '2020-01-01'; PRINT N'FAIL: ngày quá khứ';
    END TRY BEGIN CATCH PRINT N'PASS (không áp dụng giá cho quá khứ): ' + ERROR_MESSAGE(); END CATCH

    EXEC dbo.sp_CapNhatGiaBan @NguoiThucHien = 'NV01', @MaSP = 'SP01', @GiaMoi = 160000;
    SELECT * FROM dbo.LICH_SU_GIA_BAN WHERE MaSP = 'SP01' ORDER BY NgayBatDauApDung;       -- dòng mới: GiaCu = 150000, GiaMoi = 160000
    PRINT IIF(dbo.fn_GiaBanHienTai('SP01', SYSDATETIME()) = 160000, N'PASS: giá hiện hành = 160000', N'FAIL: giá hiện hành');

    EXEC dbo.sp_ThemSanPham @NguoiThucHien = 'NV01', @MaSP = 'SP99', @TenSP = N'Sản phẩm thử', @MaDanhMuc = 'DM01', @DonViTinh = N'Cái', @GiaKhoiTao = 55000;
    IF EXISTS (SELECT 1 FROM dbo.LICH_SU_GIA_BAN WHERE MaSP = 'SP99' AND GiaCu = 0 AND GiaMoi = 55000) PRINT N'PASS: SP mới có giá khởi tạo trong lịch sử'; ELSE PRINT N'FAIL: giá khởi tạo';
ROLLBACK;
GO

/* ---------- T11b. TEMPORAL TABLE cho cả 4 bảng: SAN_PHAM, TON_KHO, NHAN_VIEN, KHUYEN_MAI (cần đã chạy 02_Temporal_Index.sql) ----------
   Test này COMMIT thật (system time chỉ ghi nhận khi giao dịch commit) rồi hoàn trả giá trị,
   nên các bảng *_LichSu sẽ có thêm vài dòng lịch sử – đúng mục đích kiểm thử. FOR SYSTEM_TIME dùng giờ UTC. */
DECLARE @t0 DATETIME2, @t1 DATETIME2, @cu NVARCHAR(255), @moi NVARCHAR(255) = N'Cáp sạc bọc dù Hoco (KIỂM THỬ TEMPORAL)';
DECLARE @ds dbo.DS_KhuyenMaiSP, @q0 INT, @q5 INT = 5, @q5am INT = -5;

-- 1) SAN_PHAM
SELECT @cu = TenSP FROM dbo.SAN_PHAM WHERE MaSP = 'SP01';
WAITFOR DELAY '00:00:01'; SET @t0 = SYSUTCDATETIME(); WAITFOR DELAY '00:00:01';
EXEC dbo.sp_CapNhatSanPham @NguoiThucHien = 'NV01', @MaSP = 'SP01', @TenSP = @moi;
WAITFOR DELAY '00:00:01'; SET @t1 = SYSUTCDATETIME();
IF (SELECT TenSP FROM dbo.SAN_PHAM FOR SYSTEM_TIME AS OF @t0 WHERE MaSP = 'SP01') = @cu PRINT N'PASS [SAN_PHAM]: AS OF trước khi sửa trả giá trị cũ'; ELSE PRINT N'FAIL [SAN_PHAM]: AS OF cũ';
IF (SELECT TenSP FROM dbo.SAN_PHAM FOR SYSTEM_TIME AS OF @t1 WHERE MaSP = 'SP01') = @moi PRINT N'PASS [SAN_PHAM]: AS OF sau khi sửa trả giá trị mới'; ELSE PRINT N'FAIL [SAN_PHAM]: AS OF mới';
IF (SELECT COUNT(*) FROM dbo.SAN_PHAM FOR SYSTEM_TIME ALL WHERE MaSP = 'SP01') >= 2 PRINT N'PASS [SAN_PHAM]: FOR SYSTEM_TIME ALL có >= 2 phiên bản'; ELSE PRINT N'FAIL [SAN_PHAM]: ALL';
SELECT MaSP, TenSP, ValidFrom, ValidTo FROM dbo.SAN_PHAM FOR SYSTEM_TIME BETWEEN @t0 AND @t1 WHERE MaSP = 'SP01' ORDER BY ValidFrom;
EXEC dbo.sp_CapNhatSanPham @NguoiThucHien = 'NV01', @MaSP = 'SP01', @TenSP = @cu;                    -- hoàn trả

-- 2) TON_KHO (K03 / SP06 / Hàng bán được)
SET @q0 = dbo.fn_KT_Ton('K03', 'SP06', N'Hàng bán được');
WAITFOR DELAY '00:00:01'; SET @t0 = SYSUTCDATETIME(); WAITFOR DELAY '00:00:01';
EXEC dbo.sp_CapNhatTonKho @MaKho = 'K03', @MaSP = 'SP06', @TrangThaiHang = N'Hàng bán được', @SoLuongThayDoi = @q5, @LoaiNghiepVu = N'Điều chỉnh kiểm kê', @MaChungTu = 'TEST-TEMP', @NguoiThucHien = 'NV09';
WAITFOR DELAY '00:00:01'; SET @t1 = SYSUTCDATETIME();
IF (SELECT SoLuongTon FROM dbo.TON_KHO FOR SYSTEM_TIME AS OF @t0 WHERE MaKho = 'K03' AND MaSP = 'SP06' AND TrangThaiHang = N'Hàng bán được') = @q0 PRINT N'PASS [TON_KHO]: AS OF trước khi đổi trả tồn cũ'; ELSE PRINT N'FAIL [TON_KHO]: AS OF cũ';
IF (SELECT SoLuongTon FROM dbo.TON_KHO FOR SYSTEM_TIME AS OF @t1 WHERE MaKho = 'K03' AND MaSP = 'SP06' AND TrangThaiHang = N'Hàng bán được') = @q0 + 5 PRINT N'PASS [TON_KHO]: AS OF sau khi đổi trả tồn mới (+5)'; ELSE PRINT N'FAIL [TON_KHO]: AS OF mới';
IF (SELECT COUNT(*) FROM dbo.TON_KHO FOR SYSTEM_TIME ALL WHERE MaKho = 'K03' AND MaSP = 'SP06' AND TrangThaiHang = N'Hàng bán được') >= 2 PRINT N'PASS [TON_KHO]: FOR SYSTEM_TIME ALL có >= 2 phiên bản'; ELSE PRINT N'FAIL [TON_KHO]: ALL';
EXEC dbo.sp_CapNhatTonKho @MaKho = 'K03', @MaSP = 'SP06', @TrangThaiHang = N'Hàng bán được', @SoLuongThayDoi = @q5am, @LoaiNghiepVu = N'Điều chỉnh kiểm kê', @MaChungTu = 'TEST-TEMP', @NguoiThucHien = 'NV09';   -- hoàn trả

-- 3) NHAN_VIEN (đổi họ tên NV03)
DECLARE @ten0 NVARCHAR(100) = (SELECT HoTen FROM dbo.NHAN_VIEN WHERE MaNV = 'NV03'), @ten1 NVARCHAR(100) = N'Trịnh Văn C (KIỂM THỬ)';
WAITFOR DELAY '00:00:01'; SET @t0 = SYSUTCDATETIME(); WAITFOR DELAY '00:00:01';
EXEC dbo.sp_CapNhatNhanVien @NguoiThucHien = 'NV02', @MaNV = 'NV03', @HoTen = @ten1;
WAITFOR DELAY '00:00:01'; SET @t1 = SYSUTCDATETIME();
IF (SELECT HoTen FROM dbo.NHAN_VIEN FOR SYSTEM_TIME AS OF @t0 WHERE MaNV = 'NV03') = @ten0 PRINT N'PASS [NHAN_VIEN]: AS OF trước khi sửa trả tên cũ'; ELSE PRINT N'FAIL [NHAN_VIEN]: AS OF cũ';
IF (SELECT HoTen FROM dbo.NHAN_VIEN FOR SYSTEM_TIME AS OF @t1 WHERE MaNV = 'NV03') = @ten1 PRINT N'PASS [NHAN_VIEN]: AS OF sau khi sửa trả tên mới'; ELSE PRINT N'FAIL [NHAN_VIEN]: AS OF mới';
IF (SELECT COUNT(*) FROM dbo.NHAN_VIEN FOR SYSTEM_TIME ALL WHERE MaNV = 'NV03') >= 2 PRINT N'PASS [NHAN_VIEN]: FOR SYSTEM_TIME ALL có >= 2 phiên bản'; ELSE PRINT N'FAIL [NHAN_VIEN]: ALL';
EXEC dbo.sp_CapNhatNhanVien @NguoiThucHien = 'NV02', @MaNV = 'NV03', @HoTen = @ten0;                  -- hoàn trả

-- 4) KHUYEN_MAI (đổi tên KM04)
DECLARE @km0 NVARCHAR(255) = (SELECT TenKM FROM dbo.KHUYEN_MAI WHERE MaKM = 'KM04');
WAITFOR DELAY '00:00:01'; SET @t0 = SYSUTCDATETIME(); WAITFOR DELAY '00:00:01';
EXEC dbo.sp_CapNhatKhuyenMai @NguoiThucHien = 'NV01', @MaKM = 'KM04', @ChiTiet = @ds, @TenKM = N'Xả kho ốp lưng (KIỂM THỬ TEMPORAL)';
WAITFOR DELAY '00:00:01'; SET @t1 = SYSUTCDATETIME();
IF (SELECT TenKM FROM dbo.KHUYEN_MAI FOR SYSTEM_TIME AS OF @t0 WHERE MaKM = 'KM04') = @km0 PRINT N'PASS [KHUYEN_MAI]: AS OF trước khi sửa trả tên cũ'; ELSE PRINT N'FAIL [KHUYEN_MAI]: AS OF cũ';
IF (SELECT TenKM FROM dbo.KHUYEN_MAI FOR SYSTEM_TIME AS OF @t1 WHERE MaKM = 'KM04') LIKE N'%KIỂM THỬ TEMPORAL%' PRINT N'PASS [KHUYEN_MAI]: AS OF sau khi sửa trả tên mới'; ELSE PRINT N'FAIL [KHUYEN_MAI]: AS OF mới';
IF (SELECT COUNT(*) FROM dbo.KHUYEN_MAI FOR SYSTEM_TIME ALL WHERE MaKM = 'KM04') >= 2 PRINT N'PASS [KHUYEN_MAI]: FOR SYSTEM_TIME ALL có >= 2 phiên bản'; ELSE PRINT N'FAIL [KHUYEN_MAI]: ALL';
EXEC dbo.sp_CapNhatKhuyenMai @NguoiThucHien = 'NV01', @MaKM = 'KM04', @ChiTiet = @ds, @TenKM = @km0;   -- hoàn trả

SELECT t.name AS BangHienTai, h.name AS BangLichSu, (SELECT SUM(p.rows) FROM sys.partitions p WHERE p.object_id = h.object_id AND p.index_id IN (0, 1)) AS SoDongLichSu
FROM sys.tables t JOIN sys.tables h ON h.object_id = t.history_table_id WHERE t.temporal_type = 2 ORDER BY t.name;
GO

/* ---------- T13. Quy tắc quản trị (nhân viên, tài khoản, danh mục, khuyến mãi, kho/chi nhánh) ---------- */
BEGIN TRAN;
    EXEC dbo.sp_ThemNhanVien @NguoiThucHien = 'NV02', @MaNV = 'NV90', @HoTen = N'Nhân viên thử', @MaVaiTro = 'VT03', @MaChiNhanh = 'CN01';
    IF EXISTS (SELECT 1 FROM dbo.NHAN_VIEN WHERE MaNV = 'NV90') PRINT N'PASS: QL thêm NV bán hàng cho chi nhánh mình'; ELSE PRINT N'FAIL: thêm NV';
    BEGIN TRY EXEC dbo.sp_ThemNhanVien @NguoiThucHien = 'NV02', @MaNV = 'NV91', @HoTen = N'Thử', @MaVaiTro = 'VT02', @MaChiNhanh = 'CN01'; PRINT N'FAIL: QL thêm QL';
    END TRY BEGIN CATCH PRINT N'PASS (QL không được thêm quản lý): ' + ERROR_MESSAGE(); END CATCH
    BEGIN TRY EXEC dbo.sp_ThemNhanVien @NguoiThucHien = 'NV02', @MaNV = 'NV92', @HoTen = N'Thử', @MaVaiTro = 'VT03', @MaChiNhanh = 'CN02'; PRINT N'FAIL: thêm NV sang chi nhánh khác';
    END TRY BEGIN CATCH PRINT N'PASS (chỉ thêm NV chi nhánh mình): ' + ERROR_MESSAGE(); END CATCH
    BEGIN TRY EXEC dbo.sp_ThemNhanVien @NguoiThucHien = 'NV01', @MaNV = 'NV93', @HoTen = N'Thử', @MaVaiTro = 'VT02', @MaChiNhanh = 'CN01'; PRINT N'FAIL: chi nhánh có 2 quản lý';
    END TRY BEGIN CATCH PRINT N'PASS (chi nhánh đã có quản lý): ' + ERROR_MESSAGE(); END CATCH
    BEGIN TRY EXEC dbo.sp_CapNhatNhanVien @NguoiThucHien = 'NV02', @MaNV = 'NV07', @HoTen = N'Đổi tên'; PRINT N'FAIL: QL sửa NV chi nhánh khác';
    END TRY BEGIN CATCH PRINT N'PASS (QL không sửa NV chi nhánh khác): ' + ERROR_MESSAGE(); END CATCH

    -- Nghỉ việc => tài khoản 'Ngừng hoạt động', không đăng nhập được, không còn quyền nghiệp vụ
    DECLARE @pw_vanc VARCHAR(255) = (SELECT MatKhau FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_vanc');
    DECLARE @r TABLE (KetQua BIT, ThongBao NVARCHAR(300), MaNV VARCHAR(20), HoTen NVARCHAR(100), MaVaiTro VARCHAR(20), TenVaiTro NVARCHAR(100), MaChiNhanh VARCHAR(20), MaKho VARCHAR(20));
    EXEC dbo.sp_CapNhatNhanVien @NguoiThucHien = 'NV02', @MaNV = 'NV03', @NgungHoatDong = 1;
    INSERT INTO @r EXEC dbo.sp_DangNhap 'bh_vanc', @pw_vanc;
    IF (SELECT TrangThaiHoatDong FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'bh_vanc') = N'Ngừng hoạt động' AND (SELECT KetQua FROM @r) = 0 AND dbo.fn_VaiTro('NV03') IS NULL
        PRINT N'PASS: nghỉ việc -> tài khoản ngừng, không đăng nhập được, không còn vai trò';
    ELSE PRINT N'FAIL: nghỉ việc';

    BEGIN TRY EXEC dbo.sp_CapNhatTaiKhoan @NguoiThucHien = 'NV01', @TenDangNhap = 'admin_vana', @TrangThaiHoatDong = N'Ngừng hoạt động'; PRINT N'FAIL: Admin tự khóa';
    END TRY BEGIN CATCH PRINT N'PASS (Admin không tự khóa mình): ' + ERROR_MESSAGE(); END CATCH

    BEGIN TRY EXEC dbo.sp_XoaDanhMuc @NguoiThucHien = 'NV01', @MaDanhMuc = 'DM01'; PRINT N'FAIL: xóa danh mục có sản phẩm';
    END TRY BEGIN CATCH PRINT N'PASS (không xóa danh mục đang có SP): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_ThemDanhMuc @NguoiThucHien = 'NV01', @MaDanhMuc = 'DM99', @TenDanhMuc = N'Danh mục thử';
    EXEC dbo.sp_XoaDanhMuc @NguoiThucHien = 'NV01', @MaDanhMuc = 'DM99';
    IF NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = 'DM99') PRINT N'PASS: xóa danh mục trống'; ELSE PRINT N'FAIL: xóa danh mục';

    -- Khuyến mãi: tiền mặt vượt giá bán, phần trăm > 100 -> lỗi và SP tự hoàn tác
    DECLARE @ds dbo.DS_KhuyenMaiSP;
    INSERT INTO @ds VALUES ('SP03', 999999);
    BEGIN TRY EXEC dbo.sp_ThemKhuyenMai @NguoiThucHien = 'NV01', @MaKM = 'KM99', @TenKM = N'Thử', @NgayBatDau = '2026-12-01', @NgayKetThuc = '2026-12-31', @HinhThucGiamGia = N'Tiền mặt', @ChiTiet = @ds; PRINT N'FAIL: KM vượt giá';
    END TRY BEGIN CATCH PRINT N'PASS (KM tiền mặt vượt giá bị chặn): ' + ERROR_MESSAGE(); END CATCH
    DELETE FROM @ds; INSERT INTO @ds VALUES ('SP03', 150);
    BEGIN TRY EXEC dbo.sp_ThemKhuyenMai @NguoiThucHien = 'NV01', @MaKM = 'KM99', @TenKM = N'Thử', @NgayBatDau = '2026-12-01', @NgayKetThuc = '2026-12-31', @HinhThucGiamGia = N'Phần trăm', @ChiTiet = @ds; PRINT N'FAIL: KM > 100%';
    END TRY BEGIN CATCH PRINT N'PASS (KM phần trăm > 100 bị chặn): ' + ERROR_MESSAGE(); END CATCH
    IF NOT EXISTS (SELECT 1 FROM dbo.KHUYEN_MAI WHERE MaKM = 'KM99') PRINT N'PASS: không còn khuyến mãi lỗi'; ELSE PRINT N'FAIL: KM lỗi còn lại';
    DELETE FROM @ds; INSERT INTO @ds VALUES ('SP03', 10), ('SP09', 20);
    EXEC dbo.sp_ThemKhuyenMai @NguoiThucHien = 'NV01', @MaKM = 'KM99', @TenKM = N'Thử hợp lệ', @NgayBatDau = '2026-12-01', @NgayKetThuc = '2026-12-31', @HinhThucGiamGia = N'Phần trăm', @ChiTiet = @ds;
    IF (SELECT COUNT(*) FROM dbo.CHI_TIET_KHUYEN_MAI WHERE MaKM = 'KM99') = 2 PRINT N'PASS: thêm khuyến mãi hợp lệ (2 sản phẩm)'; ELSE PRINT N'FAIL: thêm khuyến mãi';

    -- Không ngừng kho còn chứng từ chờ xử lý (K02 còn PN06 'Chờ xác nhận'); chi nhánh mới không có chứng từ thì ngừng được
    BEGIN TRY EXEC dbo.sp_CapNhatKho @NguoiThucHien = 'NV01', @MaKho = 'K02', @TrangThai = N'Ngừng hoạt động'; PRINT N'FAIL: ngừng kho còn phiếu';
    END TRY BEGIN CATCH PRINT N'PASS (kho còn phiếu chờ không ngừng được): ' + ERROR_MESSAGE(); END CATCH
    EXEC dbo.sp_ThemChiNhanh @NguoiThucHien = 'NV01', @MaChiNhanh = 'CN09', @TenChiNhanh = N'Chi nhánh thử', @DiaChi = N'Hà Nội', @MaKho = 'K09', @TenKho = N'Kho thử';
    EXEC dbo.sp_CapNhatChiNhanh @NguoiThucHien = 'NV01', @MaChiNhanh = 'CN09', @TrangThai = N'Ngừng hoạt động';
    IF (SELECT TrangThai FROM dbo.CHI_NHANH WHERE MaChiNhanh = 'CN09') = N'Ngừng hoạt động' PRINT N'PASS: chi nhánh không có chứng từ ngừng được'; ELSE PRINT N'FAIL: ngừng chi nhánh';
ROLLBACK;
GO

/* ---------- T14. Xuất kho giữa chừng lỗi -> hoàn tác trọn vẹn (rollback) ---------- */
BEGIN TRAN;
    DECLARE @hc dbo.DS_HangChuyen, @pc VARCHAR(20), @s2 INT = dbo.fn_TonKhaDung('K00', 'SP02'), @s2am INT;
    INSERT INTO @hc VALUES ('SP01', 5), ('SP02', 5);
    EXEC dbo.sp_TaoPhieuChuyen @KhoGui = 'K00', @KhoNhan = 'K02', @NguoiLap = 'NV05', @ChiTiet = @hc, @MaPC = @pc OUTPUT;
    EXEC dbo.sp_DuyetPhieuChuyen @MaPC = @pc, @NguoiDuyet = 'NV01', @ChapNhan = 1;
    SET @s2am = -@s2;
    EXEC dbo.sp_CapNhatTonKho @MaKho = 'K00', @MaSP = 'SP02', @TrangThaiHang = N'Hàng bán được', @SoLuongThayDoi = @s2am, @LoaiNghiepVu = N'Điều chỉnh kiểm kê', @MaChungTu = 'TEST', @NguoiThucHien = 'NV05';   -- hút cạn SP02 sau khi duyệt
    DECLARE @a1 INT = dbo.fn_KT_Ton('K00', 'SP01', N'Hàng bán được');
    BEGIN TRY EXEC dbo.sp_XuatKhoPhieuChuyen @MaPC = @pc, @NguoiXuat = 'NV05'; PRINT N'FAIL: xuất kho thiếu tồn vẫn thành công';
    END TRY BEGIN CATCH PRINT N'PASS (lỗi giữa chừng): ' + ERROR_MESSAGE(); END CATCH
    IF dbo.fn_KT_Ton('K00', 'SP01', N'Hàng bán được') = @a1 AND (SELECT TrangThai FROM dbo.PHIEU_CHUYEN WHERE MaPC = @pc) = N'Đã duyệt'
       AND NOT EXISTS (SELECT 1 FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = @pc) AND NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @pc AND SoLuongDangVanChuyen IS NOT NULL)
        PRINT N'PASS: xuất kho hoàn tác trọn vẹn (dòng SP01 đã trừ cũng được hoàn lại, phiếu vẫn Đã duyệt, không ghi lịch sử)';
    ELSE PRINT N'FAIL: xuất kho không rollback';
ROLLBACK;
GO

/* ---------- T15. Báo cáo & tra cứu ---------- */
SELECT * FROM dbo.vw_TonKhoTongHop ORDER BY MaKho, MaSP;
SELECT * FROM dbo.vw_CanhBaoTonKho;
SELECT * FROM dbo.vw_ChungTuChoXuLy ORDER BY LoaiChungTu, MaChungTu;
SELECT * FROM dbo.vw_DoanhThuThang;
SELECT * FROM dbo.VW_SanPhamBanChay ORDER BY XepHang;
EXEC dbo.sp_ThongKeDoanhThu @NguoiDung = 'NV01', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @NhomTheo = 'THANG';
EXEC dbo.sp_ThongKeDoanhThu @NguoiDung = 'NV02', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @NhomTheo = 'NGAY';     -- chỉ chi nhánh CN01
EXEC dbo.sp_TopSanPhamBanChay @NguoiDung = 'NV01', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @Top = 3, @SapXepTheo = 'DOANH_THU';
EXEC dbo.sp_ThongKeNhapHang @NguoiDung = 'NV01', @TuNgay = '2026-01-01', @DenNgay = '2027-12-31';
EXEC dbo.sp_ThongKeTonKho @NguoiDung = 'NV08';                                                                            -- NV kho: chỉ K02
EXEC dbo.sp_BaoCaoXuatNhapTon @NguoiDung = 'NV01', @MaKho = 'K00', @TuNgay = '2026-01-01', @DenNgay = '2027-12-31';
EXEC dbo.sp_TraCuuLichSuTonKho @NguoiDung = 'NV01', @MaKho = 'K00';
EXEC dbo.sp_TraCuuSanPham @NguoiDung = 'NV07', @TuKhoa = N'sạc';
GO
BEGIN TRY EXEC dbo.sp_ThongKeDoanhThu @NguoiDung = 'NV02', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @MaChiNhanh = 'CN02'; PRINT N'FAIL: QL xem chi nhánh khác';
END TRY BEGIN CATCH PRINT N'PASS (QL chỉ xem chi nhánh mình): ' + ERROR_MESSAGE(); END CATCH
BEGIN TRY EXEC dbo.sp_ThongKeDoanhThu @NguoiDung = 'NV03', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31'; PRINT N'FAIL: NV bán hàng xem doanh thu';
END TRY BEGIN CATCH PRINT N'PASS (NV bán hàng không xem doanh thu): ' + ERROR_MESSAGE(); END CATCH
BEGIN TRY EXEC dbo.sp_TraCuuTonKho @NguoiDung = 'NV08', @MaKho = 'K00'; PRINT N'FAIL: NV kho xem kho khác';
END TRY BEGIN CATCH PRINT N'PASS (NV kho chỉ xem kho của mình): ' + ERROR_MESSAGE(); END CATCH
GO

/* ---------- T16. Index: so sánh số trang đọc (bật Actual Execution Plan) ---------- */
SET STATISTICS IO ON;
SELECT SUM(TongTien) FROM dbo.HOA_DON WITH (INDEX(0)) WHERE MaChiNhanh = 'CN01' AND NgayLap >= '2026-01-01' AND NgayLap < '2027-01-01';                                -- quét bảng
SELECT SUM(TongTien) FROM dbo.HOA_DON WITH (INDEX(IX_HoaDon_ChiNhanh_NgayLap)) WHERE MaChiNhanh = 'CN01' AND NgayLap >= '2026-01-01' AND NgayLap < '2027-01-01';   -- Index Seek, covering
SET STATISTICS IO OFF;
-- Dữ liệu mẫu nhỏ nên chênh lệch chỉ rõ khi nạp thêm vài chục nghìn hóa đơn.
GO

/* ---------- T17. Ma trận quyền SQL Server theo role (HAS_PERMS_BY_NAME dưới EXECUTE AS USER) ---------- */
DECLARE @m TABLE (Id INT IDENTITY(1,1), Usr SYSNAME, Obj NVARCHAR(200), Perm VARCHAR(20), KyVong BIT);
INSERT INTO @m (Usr, Obj, Perm, KyVong) VALUES
 ('usr_admin',   'dbo.sp_CapNhatGiaBan',        'EXECUTE', 1), ('usr_admin',   'dbo.sp_TaoTaiKhoan',         'EXECUTE', 1),
 ('usr_admin',   'dbo.sp_DuyetPhieuNhap',       'EXECUTE', 1), ('usr_admin',   'dbo.sp_LapHoaDon',           'EXECUTE', 0),
 ('usr_admin',   'dbo.sp_CapNhatTonKho',        'EXECUTE', 0),
 ('usr_quanly',  'dbo.sp_DuyetPhieuNhap',       'EXECUTE', 1), ('usr_quanly',  'dbo.sp_XacNhanPhieuTraHang', 'EXECUTE', 1),
 ('usr_quanly',  'dbo.sp_ThongKeDoanhThu',      'EXECUTE', 1), ('usr_quanly',  'dbo.sp_CapNhatGiaBan',       'EXECUTE', 0),
 ('usr_quanly',  'dbo.sp_LapHoaDon',            'EXECUTE', 0), ('usr_quanly',  'dbo.sp_TaoTaiKhoan',         'EXECUTE', 0),
 ('usr_banhang', 'dbo.sp_LapHoaDon',            'EXECUTE', 1), ('usr_banhang', 'dbo.sp_TaoPhieuTraHang',     'EXECUTE', 1),
 ('usr_banhang', 'dbo.sp_ChiTietHoaDonDeTra',   'EXECUTE', 1), ('usr_banhang', 'dbo.sp_TaoPhieuNhap',        'EXECUTE', 0),
 ('usr_banhang', 'dbo.sp_ThongKeDoanhThu',      'EXECUTE', 0), ('usr_banhang', 'dbo.sp_XacNhanPhieuTraHang', 'EXECUTE', 0),
 ('usr_kho',     'dbo.sp_TaoPhieuNhap',         'EXECUTE', 1), ('usr_kho',     'dbo.sp_GhiNhanThucNhan',     'EXECUTE', 1),
 ('usr_kho',     'dbo.sp_XuatKhoPhieuChuyen',   'EXECUTE', 1), ('usr_kho',     'dbo.sp_LapPhieuHuy',         'EXECUTE', 1),
 ('usr_kho',     'dbo.sp_GuiKetQuaKiemKe',      'EXECUTE', 1), ('usr_kho',     'dbo.sp_DuyetPhieuNhap',      'EXECUTE', 0),
 ('usr_kho',     'dbo.sp_LapHoaDon',            'EXECUTE', 0), ('usr_kho',     'dbo.sp_DuyetKiemKe',         'EXECUTE', 0),
 ('usr_login',   'dbo.sp_DangNhap',             'EXECUTE', 1), ('usr_login',   'dbo.sp_LapHoaDon',           'EXECUTE', 0),
 ('usr_login',   'dbo.sp_TraCuuSanPham',        'EXECUTE', 0);
INSERT INTO @m (Usr, Obj, Perm, KyVong)
SELECT u.Usr, o.Obj, p.Perm, 0
FROM (VALUES ('usr_admin'), ('usr_quanly'), ('usr_banhang'), ('usr_kho'), ('usr_login')) u (Usr)
CROSS JOIN (VALUES ('dbo.TAI_KHOAN'), ('dbo.HOA_DON'), ('dbo.TON_KHO')) o (Obj)
CROSS JOIN (VALUES ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE')) p (Perm);

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @m), @u SYSNAME, @o NVARCHAR(200), @p VARCHAR(20), @ky BIT, @r INT, @sai INT = 0;
WHILE @i <= @n
BEGIN
    SELECT @u = Usr, @o = Obj, @p = Perm, @ky = KyVong FROM @m WHERE Id = @i;
    EXECUTE AS USER = @u;
    SET @r = ISNULL(HAS_PERMS_BY_NAME(@o, 'OBJECT', @p), 0);
    REVERT;
    IF @r <> @ky
    BEGIN
        SET @sai += 1;
        PRINT N'FAIL: ' + @u + N' ' + @p + N' ' + @o + N' (kỳ vọng ' + CAST(@ky AS NVARCHAR(1)) + N', thực tế ' + CAST(@r AS NVARCHAR(5)) + N')';
    END
    SET @i += 1;
END
PRINT IIF(@sai = 0, N'PASS: ma trận quyền của 5 role đúng (' + CAST(@n AS NVARCHAR(10)) + N' kiểm tra)', N'FAIL: có ' + CAST(@sai AS NVARCHAR(10)) + N' quyền sai');
GO
-- Gọi thật dưới quyền role: NV bán hàng lập hóa đơn qua SP được; đọc trực tiếp bảng bị từ chối
BEGIN TRAN;
    EXECUTE AS USER = 'usr_banhang';
    BEGIN TRY SELECT TOP 1 * FROM dbo.TAI_KHOAN; PRINT N'FAIL: đọc trực tiếp TAI_KHOAN'; END TRY BEGIN CATCH PRINT N'PASS (cấm đọc trực tiếp bảng): ' + ERROR_MESSAGE(); END CATCH
    DECLARE @bh dbo.DS_HangBan, @hd VARCHAR(20);
    INSERT INTO @bh VALUES ('SP09', 1);
    EXEC dbo.sp_LapHoaDon 'NV07', N'Tiền mặt', @bh, @hd OUTPUT, NULL, NULL, 0;
    PRINT IIF(@hd IS NOT NULL, N'PASS: usr_banhang lập hóa đơn qua SP (không cần quyền bảng)', N'FAIL: không lập được hóa đơn');
    REVERT;
ROLLBACK;
GO

DROP FUNCTION IF EXISTS dbo.fn_KT_Ton;
GO
