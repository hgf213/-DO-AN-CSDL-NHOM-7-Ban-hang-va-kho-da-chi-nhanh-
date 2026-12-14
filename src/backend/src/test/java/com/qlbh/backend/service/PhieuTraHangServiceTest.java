package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class PhieuTraHangServiceTest {

    @Test
    void confirmOnlyUpdatesStatusWithoutChangingStock() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuTraHangService service = new PhieuTraHangService(jdbcTemplate, support);

        AuthUserResponse manager = AuthUserResponse.builder()
                .maNV("NV02").maVaiTro("VT02").maChiNhanh("CN01").build();
        when(support.currentUser()).thenReturn(manager);

        Map<String, Object> header = new HashMap<>();
        header.put("MaPTH", "PTH01");
        header.put("MaChiNhanh", "CN01");
        header.put("MaNV", "NV03");
        header.put("TrangThai", "Chờ xác nhận");
        when(jdbcTemplate.queryForMap(
                "SELECT * FROM dbo.PHIEU_TRA_HANG WITH (UPDLOCK, HOLDLOCK) WHERE MaPTH = ?", "PTH01"))
                .thenReturn(header);
        when(jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_TRA_HANG WHERE MaPTH = ?", "PTH01"))
                .thenReturn(header);
        when(jdbcTemplate.queryForObject(
                "SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?", String.class, "CN01"))
                .thenReturn("K01");

        service.confirm("PTH01");

        verify(jdbcTemplate).update(
                "UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Đã xác nhận', NguoiXacNhan = ? WHERE MaPTH = ?",
                "NV02", "PTH01");
        verify(support, never()).changeStock(
                anyString(), anyString(), anyString(), anyInt(), anyString(), anyString());
    }

    @Test
    void completeExchangeUpdatesStockOnceAndBlocksDuplicateExecution() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuTraHangService service = new PhieuTraHangService(jdbcTemplate, support);

        AuthUserResponse salesperson = AuthUserResponse.builder()
                .maNV("NV03").maVaiTro("VT03").maChiNhanh("CN01").build();
        when(support.currentUser()).thenReturn(salesperson);

        Map<String, Object> header = new HashMap<>();
        header.put("MaPTH", "PTH01");
        header.put("MaChiNhanh", "CN01");
        header.put("MaNV", "NV03");
        header.put("TrangThai", "Đã xác nhận");
        when(jdbcTemplate.queryForMap(
                "SELECT * FROM dbo.PHIEU_TRA_HANG WITH (UPDLOCK, HOLDLOCK) WHERE MaPTH = ?", "PTH01"))
                .thenReturn(header);
        when(jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_TRA_HANG WHERE MaPTH = ?", "PTH01"))
                .thenReturn(header);
        when(jdbcTemplate.queryForObject(
                "SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?", String.class, "CN01"))
                .thenReturn("K01");

        Map<String, Object> line = Map.of(
                "MaSP", "SP01",
                "SoLuongTra", 1,
                "TinhTrangHang", "Hàng hỏng",
                "CachXuLy", "Đổi sản phẩm",
                "MaSPDoi", "SP02",
                "SoLuongDoi", 1
        );
        when(jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_PHIEU_TRA_HANG WHERE MaPTH = ? ORDER BY MaSP", "PTH01"))
                .thenReturn(List.of(line));

        String appliedSql = "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO "
                + "WHERE MaChungTu = ? AND LoaiNghiepVu IN (N'Trả hàng', N'Đổi hàng')";
        when(support.exists(eq(appliedSql), eq("PTH01")))
                .thenReturn(false, true, true);

        Map<String, Object> result = service.completeExchange("PTH01");
        assertEquals(true, result.get("daHoanTatDoiHang"));

        verify(support, times(1)).changeStock("K01", "SP01", "Hàng hỏng", 1, "Trả hàng", "PTH01");
        verify(support, times(1)).changeStock("K01", "SP02", WorkflowSupport.SELLABLE, -1, "Đổi hàng", "PTH01");

        assertThrows(IllegalArgumentException.class, () -> service.completeExchange("PTH01"));
        verify(support, times(2)).changeStock(anyString(), anyString(), anyString(), anyInt(),
                anyString(), anyString());
    }

    @Test
    void completeExchangeRejectsUnconfirmedReturnSlip() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuTraHangService service = new PhieuTraHangService(jdbcTemplate, support);

        Map<String, Object> header = new HashMap<>();
        header.put("MaPTH", "PTH02");
        header.put("MaChiNhanh", "CN01");
        header.put("TrangThai", "Chờ xác nhận");
        when(jdbcTemplate.queryForMap(
                "SELECT * FROM dbo.PHIEU_TRA_HANG WITH (UPDLOCK, HOLDLOCK) WHERE MaPTH = ?", "PTH02"))
                .thenReturn(header);

        assertThrows(IllegalArgumentException.class, () -> service.completeExchange("PTH02"));
        verify(support, never()).changeStock(
                anyString(), anyString(), anyString(), anyInt(), anyString(), anyString());
    }
}
