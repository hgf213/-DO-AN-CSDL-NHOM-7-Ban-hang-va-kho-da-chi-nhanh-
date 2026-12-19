package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.jdbc.core.JdbcTemplate;

import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class ThongKeServiceTest {

    @Test
    void inventoryReportIncludesApprovedDestroyedGoodsInOutgoingMovementsWithoutDoubleCountingTonKho() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        ThongKeService service = new ThongKeService(jdbcTemplate, support);

        AuthUserResponse admin = AuthUserResponse.builder()
                .maNV("NV01").maVaiTro("VT01").tenVaiTro("Admin").build();
        when(support.currentUser()).thenReturn(admin);
        when(support.isGlobalAdmin(admin)).thenReturn(true);
        when(jdbcTemplate.queryForList(any(String.class), any(Object[].class)))
                .thenReturn(List.of());

        service.inventory(LocalDate.of(2026, 12, 1), LocalDate.of(2026, 12, 11), null);

        ArgumentCaptor<String> sqlCaptor = ArgumentCaptor.forClass(String.class);
        verify(jdbcTemplate).queryForList(sqlCaptor.capture(), any(Object[].class));
        String sql = sqlCaptor.getValue();

        assertTrue(sql.contains("FROM dbo.HANG_HUY h"));
        assertTrue(sql.contains("WHERE h.TrangThai = N'Đã duyệt'"));
        assertTrue(sql.contains("d.SoLuongXuat, 0, 0, 0"));
        assertTrue(sql.contains("SUM(XuatHangHuy) AS XuatHangHuy"));
        assertTrue(sql.contains("+ COALESCE(m.XuatHangHuy, 0) AS TongXuat"));
        assertTrue(sql.contains("FROM dbo.TON_KHO"));
    }

    @Test
    void databaseProgrammabilityViewsAndProceduresAreInvoked() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        ThongKeService service = new ThongKeService(jdbcTemplate, support);

        AuthUserResponse admin = AuthUserResponse.builder()
                .tenDangNhap("admin_vana").maNV("NV01").maVaiTro("VT01").tenVaiTro("Admin").build();
        when(support.currentUser()).thenReturn(admin);
        when(support.isGlobalAdmin(admin)).thenReturn(true);
        when(jdbcTemplate.queryForList(any(String.class))).thenReturn(List.of());
        when(jdbcTemplate.queryForList(any(String.class), any(Object[].class))).thenReturn(List.of());

        service.inventoryAlerts(null);
        service.bestSellersFromView(5);
        service.branchRevenueViaSp(LocalDate.of(2026, 1, 1), LocalDate.of(2026, 12, 31), null);
        service.bestSellersViaSp(LocalDate.of(2026, 1, 1), LocalDate.of(2026, 12, 31), null, 5);
        service.inventoryMovementViaSp(LocalDate.of(2026, 1, 1), LocalDate.of(2026, 12, 31), null, null);
        service.inventoryLookupViaSp(null, null);

        verify(jdbcTemplate).queryForList("SELECT * FROM dbo.vw_CanhBaoTonKho ORDER BY MaKho, MaSP");
        verify(jdbcTemplate).queryForList(
                "SELECT TOP (?) MaSP, TenSP, TongSoLuongBan, TongDoanhThu, XepHang FROM dbo.VW_SanPhamBanChay ORDER BY XepHang, MaSP",
                5);
        verify(jdbcTemplate).queryForList(
                "EXEC dbo.SP_ThongKeDoanhThuChiNhanh @MaChiNhanh = ?, @TuNgay = ?, @DenNgay = ?, @TenDangNhap = ?",
                (String) null, java.sql.Date.valueOf("2026-01-01"), java.sql.Date.valueOf("2026-12-31"), "admin_vana");
        verify(jdbcTemplate).queryForList(
                "EXEC dbo.SP_ThongKeSanPhamBanChay @Top = ?, @TuNgay = ?, @DenNgay = ?, @MaChiNhanh = ?, @TenDangNhap = ?",
                5, java.sql.Date.valueOf("2026-01-01"), java.sql.Date.valueOf("2026-12-31"), (String) null, "admin_vana");
        verify(jdbcTemplate).queryForList(
                "EXEC dbo.SP_ThongKeNhapXuatTon @MaKho = ?, @MaSP = ?, @TrangThaiHang = NULL, "
                        + "@TuNgay = ?, @DenNgay = ?, @MaChiNhanh = NULL, @TenDangNhap = ?",
                (String) null, (String) null, java.sql.Date.valueOf("2026-01-01"), java.sql.Date.valueOf("2026-12-31"), "admin_vana");
        verify(jdbcTemplate).queryForList(
                "EXEC dbo.sp_TraCuuTonKho @NguoiDung = ?, @MaKho = ?, @MaSP = ?",
                "NV01", (String) null, (String) null);
    }

    @Test
    void inventoryLookupViaSpResolvesBranchWarehouseForSalesStaff() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        ThongKeService service = new ThongKeService(jdbcTemplate, support);

        AuthUserResponse sales = AuthUserResponse.builder()
                .tenDangNhap("bh_vanc").maNV("NV03").maVaiTro("VT03").tenVaiTro("Nhân viên bán hàng")
                .maChiNhanh("CN01").build();
        when(support.currentUser()).thenReturn(sales);
        when(support.hasRole(sales, "VT03")).thenReturn(true);
        when(support.queryOne("SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?", String.class, "CN01"))
                .thenReturn("K01");
        when(jdbcTemplate.queryForList(any(String.class), any(Object[].class))).thenReturn(List.of());

        service.inventoryLookupViaSp(null, null);

        verify(support).requireWarehouseReadAccess("K01");
        verify(jdbcTemplate).queryForList(
                "EXEC dbo.sp_TraCuuTonKho @NguoiDung = ?, @MaKho = ?, @MaSP = ?",
                "NV03", "K01", null);
    }
}
