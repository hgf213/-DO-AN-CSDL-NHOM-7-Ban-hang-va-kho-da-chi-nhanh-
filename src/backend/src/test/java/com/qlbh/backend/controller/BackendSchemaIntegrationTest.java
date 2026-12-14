package com.qlbh.backend.controller;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

@SpringBootTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@Transactional(readOnly = true)
class BackendSchemaIntegrationTest {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Test
    void migratedWorkflowTablesAndColumnsExist() {
        List<RequiredColumn> requiredColumns = List.of(
                new RequiredColumn("dbo", "NHA_CUNG_CAP", "TrangThai"),
                new RequiredColumn("dbo", "CHI_NHANH", "TrangThai"),
                new RequiredColumn("dbo", "KHO", "TrangThai"),
                new RequiredColumn("dbo", "HOA_DON", "MaKH"),
                new RequiredColumn("dbo", "HOA_DON", "NgayThanhToan"),
                new RequiredColumn("dbo", "CT_HOA_DON", "MaKM"),
                new RequiredColumn("dbo", "CT_HOA_DON", "MucGiamGia"),
                new RequiredColumn("dbo", "CT_HOA_DON", "GiaBanSauGiam"),
                new RequiredColumn("dbo", "PHIEU_NHAP", "NguoiNhan"),
                new RequiredColumn("dbo", "PHIEU_NHAP", "ThoiDiemNhan"),
                new RequiredColumn("dbo", "PHIEU_NHAP", "NguoiTuChoi"),
                new RequiredColumn("dbo", "PHIEU_NHAP", "ThoiDiemTuChoi"),
                new RequiredColumn("dbo", "PHIEU_NHAP", "LyDoTuChoi"),
                new RequiredColumn("dbo", "PHIEU_NHAP", "NguoiHuy"),
                new RequiredColumn("dbo", "PHIEU_NHAP", "ThoiDiemHuy"),
                new RequiredColumn("dbo", "CHI_TIET_PHIEU_NHAP", "SoLuongHangBanDuoc"),
                new RequiredColumn("dbo", "CHI_TIET_PHIEU_NHAP", "SoLuongHangHong"),
                new RequiredColumn("dbo", "CHI_TIET_PHIEU_NHAP", "SoLuongChoKiemTra"),
                new RequiredColumn("dbo", "PHIEU_TRA_HANG", "TongTienHoan"),
                new RequiredColumn("dbo", "PHIEU_TRA_HANG", "NguoiTuChoi"),
                new RequiredColumn("dbo", "PHIEU_TRA_HANG", "ThoiDiemTuChoi"),
                new RequiredColumn("dbo", "PHIEU_TRA_HANG", "LyDoTuChoi"),
                new RequiredColumn("dbo", "PHIEU_TRA_HANG", "NguoiHuy"),
                new RequiredColumn("dbo", "PHIEU_TRA_HANG", "ThoiDiemHuy"),
                new RequiredColumn("dbo", "PHIEU_KIEM_KE", "NguoiLap"),
                new RequiredColumn("dbo", "PHIEU_KIEM_KE", "NguoiTuChoi"),
                new RequiredColumn("dbo", "PHIEU_KIEM_KE", "ThoiDiemTuChoi"),
                new RequiredColumn("dbo", "PHIEU_KIEM_KE", "LyDoTuChoi"),
                new RequiredColumn("dbo", "PHIEU_KIEM_KE", "NguoiHuy"),
                new RequiredColumn("dbo", "PHIEU_KIEM_KE", "ThoiDiemHuy"),
                new RequiredColumn("dbo", "HANG_HUY", "NguoiTuChoi"),
                new RequiredColumn("dbo", "HANG_HUY", "ThoiDiemTuChoi"),
                new RequiredColumn("dbo", "HANG_HUY", "LyDoTuChoi"),
                new RequiredColumn("dbo", "HANG_HUY", "NguoiHuy"),
                new RequiredColumn("dbo", "HANG_HUY", "ThoiDiemHuy"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "NguoiXuLyChenhLech"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "ThoiDiemXuLyChenhLech"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "NoiDungXuLyChenhLech"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "NguoiTuChoi"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "ThoiDiemTuChoi"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "LyDoTuChoi"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "NguoiHuy"),
                new RequiredColumn("dbo", "PHIEU_CHUYEN", "ThoiDiemHuy"),
                new RequiredColumn("dbo", "CHI_TIET_KIEM_KE", "NguyenNhan"),
                new RequiredColumn("dbo", "CHI_TIET_PHIEU_TRA_HANG", "LyDoTra"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "MaBD"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "MaKho"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "MaSP"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "LoaiNghiepVu"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "SoLuongTruoc"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "SoLuongThayDoi"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "SoLuongSau"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "TrangThaiHang"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "MaChungTu"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "ThoiGian"),
                new RequiredColumn("dbo", "LICH_SU_BIEN_DONG_TON_KHO", "NguoiThucHien"),
                new RequiredColumn("dbo", "LICH_SU_TRANG_THAI_PHIEU_CHUYEN", "MaLSTT"),
                new RequiredColumn("dbo", "LICH_SU_TRANG_THAI_PHIEU_CHUYEN", "MaPC"),
                new RequiredColumn("dbo", "LICH_SU_TRANG_THAI_PHIEU_CHUYEN", "TrangThaiCu"),
                new RequiredColumn("dbo", "LICH_SU_TRANG_THAI_PHIEU_CHUYEN", "TrangThaiMoi"),
                new RequiredColumn("dbo", "LICH_SU_TRANG_THAI_PHIEU_CHUYEN", "NguoiThucHien"),
                new RequiredColumn("dbo", "LICH_SU_TRANG_THAI_PHIEU_CHUYEN", "ThoiDiem"));

        for (RequiredColumn column : requiredColumns) {
            Integer count = jdbcTemplate.queryForObject(
                    "SELECT COUNT(*) FROM sys.columns c "
                            + "JOIN sys.tables t ON t.object_id = c.object_id "
                            + "JOIN sys.schemas s ON s.schema_id = t.schema_id "
                            + "WHERE s.name = ? AND t.name = ? AND c.name = ?",
                    Integer.class, column.schema(), column.table(), column.name());
            assertEquals(1, count, () -> "Missing database column "
                    + column.schema() + "." + column.table() + "." + column.name());
        }
    }

    private record RequiredColumn(String schema, String table, String name) {
    }
}
