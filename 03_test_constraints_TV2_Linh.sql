-- ============================================================================
-- 03_test_constraints.sql
-- Kiểm thử các ràng buộc cấu trúc: PRIMARY KEY, FOREIGN KEY, UNIQUE, INDEX, CHECK
-- Mỗi test case sử dụng TRY...CATCH và dọn sạch dữ liệu test sau khi chạy.
-- ============================================================================

USE QuanLyBanHangDaChiNhanh;
GO

PRINT N'=== BẮT ĐẦU KIỂM THỬ RÀNG BUỘC CẤU TRÚC ===';
GO

-- 1. TEST PRIMARY KEY (PK) - Trùng khóa chính
BEGIN TRY
    INSERT INTO DANH_MUC (MaDanhMuc, TenDanhMuc)
    VALUES ('DM01', N'Danh mục trùng PK');
    PRINT N'[FAIL] PK_DANH_MUC: Không chặn được khóa chính trùng.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] PK_DANH_MUC: Đã chặn khóa chính trùng (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 2. TEST UNIQUE (UQ) - Trùng MaNV trong TAI_KHOAN (quan hệ 1-1)
BEGIN TRY
    INSERT INTO TAI_KHOAN (TenDangNhap, MatKhau, MaNV)
    VALUES ('test_uq', '123456', 'NV01');
    PRINT N'[FAIL] UQ_TAI_KHOAN_MaNV: Không chặn được MaNV trùng.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] UQ_TAI_KHOAN_MaNV: Đã chặn MaNV trùng (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 3. TEST UNIQUE INDEX (UX_ChiMotTongKho) - Không cho phép thêm Tổng kho thứ 2
BEGIN TRY
    INSERT INTO KHO (MaKho, TenKho, LoaiKho, MaChiNhanh)
    VALUES ('K99', N'Tổng Kho Test', N'Tổng kho', NULL);
    PRINT N'[FAIL] UX_ChiMotTongKho: Không chặn được Tổng kho thứ 2.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] UX_ChiMotTongKho: Đã chặn Tổng kho thứ 2 (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 4. TEST FOREIGN KEY (FK) - Tham chiếu đến khóa chính không tồn tại
BEGIN TRY
    INSERT INTO SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh)
    VALUES ('SP_TEST_FK', N'Sản phẩm lỗi FK', 'DM_KHONG_TON_TAI', N'Cái');
    PRINT N'[FAIL] FK_SAN_PHAM_DanhMuc: Không chặn được khóa ngoại không tồn tại.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] FK_SAN_PHAM_DanhMuc: Đã chặn khóa ngoại không tồn tại (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5. TEST CHECK CONSTRAINT - Giá trị âm hoặc sai nghiệp vụ
-- 5a. CHECK SoLuongTon >= 0 trong TON_KHO
BEGIN TRY
    INSERT INTO TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon)
    VALUES ('K00', 'SP01', N'Hàng bán được', -10);
    PRINT N'[FAIL] CHK_TON_KHO_SoLuongTon: Không chặn được số lượng tồn âm.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_TON_KHO_SoLuongTon: Đã chặn số lượng tồn âm (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5b. CHECK KhoGui <> KhoNhan trong PHIEU_CHUYEN
BEGIN TRY
    INSERT INTO PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap, TrangThai)
    VALUES ('PC_TEST_KHO', 'K00', 'K00', 'NV05', N'Chờ duyệt');
    PRINT N'[FAIL] CHK_KhoGui_KhoNhan: Không chặn được chuyển kho cùng mã kho.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_KhoGui_KhoNhan: Đã chặn chuyển kho cùng mã kho (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5c. CHECK TrangThai trong HANG_HUY
BEGIN TRY
    INSERT INTO HANG_HUY (MaHH, MaKho, MaSP, TrangThaiHangGoc, SoLuong, NguoiLap, TrangThai)
    VALUES ('HH_TEST_CHK', 'K00', 'SP04', N'Hàng hỏng', 1, 'NV05', N'Trạng thái sai');
    PRINT N'[FAIL] CHK_HangHuy_TrangThai: Không chặn được trạng thái sai.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_HangHuy_TrangThai: Đã chặn trạng thái sai (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5d. CHECK SoLuongHeThong >= 0 trong CHI_TIET_KIEM_KE
BEGIN TRY
    INSERT INTO CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong, SoLuongThucTe)
    VALUES ('PKK01', 'SP09', N'Hàng bán được', -5, 0);
    PRINT N'[FAIL] CHK_CTKK_SoLuongHeThong: Không chặn được SoLuongHeThong âm.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_CTKK_SoLuongHeThong: Đã chặn SoLuongHeThong âm (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5e. CHECK SoLuongTruoc + SoLuongThayDoi = SoLuongSau trong LICH_SU_BIEN_DONG_TON_KHO
BEGIN TRY
    INSERT INTO LICH_SU_BIEN_DONG_TON_KHO (MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, TrangThaiHang, MaChungTu, NguoiThucHien)
    VALUES ('K00', 'SP01', N'Kiểm thử', 100, -10, 95, N'Hàng bán được', 'TEST01', 'NV05');
    PRINT N'[FAIL] CHK_LSBD_TinhToan: Không chặn được phép tính tồn kho sai.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_LSBD_TinhToan: Đã chặn phép tính tồn kho sai (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 6. TEST INSERT HỢP LỆ VÀ DỌN SẠCH DỮ LIỆU TEST
BEGIN TRANSACTION;
    INSERT INTO DANH_MUC (MaDanhMuc, TenDanhMuc)
    VALUES ('DM_TEST_OK', N'Danh mục test hợp lệ');

    IF EXISTS (SELECT 1 FROM DANH_MUC WHERE MaDanhMuc = 'DM_TEST_OK')
        PRINT N'[PASS] INSERT hợp lệ thành công và đã dọn dữ liệu test.';
ROLLBACK TRANSACTION;
GO

PRINT N'=== HOÀN TẤT KIỂM THỬ RÀNG BUỘC CẤU TRÚC (DỮ LIỆU SẠCH) ===';
GO
