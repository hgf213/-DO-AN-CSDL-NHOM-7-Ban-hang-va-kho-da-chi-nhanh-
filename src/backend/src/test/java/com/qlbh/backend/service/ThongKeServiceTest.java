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
        service.inventoryLookupViaSp(null, null);

        verify(jdbcTemplate).queryForList("SELECT * FROM dbo.vw_CanhBaoTonKho ORDER BY MaKho, MaSP");
        verify(jdbcTemplate).queryForList(
                "SELECT TOP (?) MaSP, TenSP, TongSoLuongBan, TongDoanhThu, XepHang FROM dbo.VW_SanPhamBanChay ORDER BY XepHang, MaSP",
                5);
    }
}
