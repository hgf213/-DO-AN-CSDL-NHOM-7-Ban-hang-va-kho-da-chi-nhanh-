package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.ConfirmReceipt;
import com.qlbh.backend.dto.WorkflowRequests.ReceivedItem;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class PhieuNhapServiceTest {

    @Test
    void multipleReceiptsAccumulateWithoutUpdatingStockUntilApproved() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuNhapService service = new PhieuNhapService(jdbcTemplate, support);

        AuthUserResponse warehouseStaff = AuthUserResponse.builder()
                .maNV("NV04").maVaiTro("VT04").maKho("K01").build();
        when(support.currentUser()).thenReturn(warehouseStaff);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.NHA_CUNG_CAP WHERE MaNCC = ? AND TrangThai = N'Đang hoạt động'"),
                eq("NCC01"))).thenReturn(true);

        Map<String, Object> header = new HashMap<>();
        header.put("MaPN", "PN01");
        header.put("MaKho", "K01");
        header.put("MaNCC", "NCC01");
        header.put("NguoiTao", "NV04");
        header.put("TrangThai", "Chờ xác nhận");
        when(jdbcTemplate.queryForMap(
                "SELECT * FROM dbo.PHIEU_NHAP WITH (UPDLOCK, HOLDLOCK) WHERE MaPN = ?", "PN01"))
                .thenReturn(header);
        when(jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_NHAP WHERE MaPN = ?", "PN01"))
                .thenReturn(header);
        when(jdbcTemplate.queryForObject(
                "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, "K01"))
                .thenReturn("CN01");

        Map<String, Object> lineFirst = new HashMap<>();
        lineFirst.put("MaSP", "SP01");
        lineFirst.put("SoLuongDuKien", 5);
        lineFirst.put("SoLuongThucNhan", 0);
        lineFirst.put("SoLuongHangBanDuoc", 0);
        lineFirst.put("SoLuongHangHong", 0);
        lineFirst.put("SoLuongChoKiemTra", 0);
        lineFirst.put("DonGiaNhap", BigDecimal.TEN);

        Map<String, Object> lineSecond = new HashMap<>(lineFirst);
        lineSecond.put("SoLuongThucNhan", 2);
        lineSecond.put("SoLuongHangBanDuoc", 2);

        Map<String, Object> lineFinal = new HashMap<>(lineFirst);
        lineFinal.put("SoLuongThucNhan", 5);
        lineFinal.put("SoLuongHangBanDuoc", 4);
        lineFinal.put("SoLuongHangHong", 1);

        when(jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = ? ORDER BY MaSP", "PN01"))
                .thenReturn(List.of(lineFirst), List.of(lineSecond),
                        List.of(lineSecond), List.of(lineFinal), List.of(lineFinal), List.of(lineFinal));

        ConfirmReceipt first = new ConfirmReceipt();
        ReceivedItem item1 = new ReceivedItem();
        item1.setMaSP("SP01");
        item1.setSoLuongThucNhan(2);
        first.setChiTiet(List.of(item1));
        service.confirm("PN01", first);

        header.put("TrangThai", "Nhận một phần");
        header.put("NguoiNhan", "NV04");
        header.put("ThoiDiemNhan", Timestamp.from(Instant.now()));

        ConfirmReceipt second = new ConfirmReceipt();
        ReceivedItem item2 = new ReceivedItem();
        item2.setMaSP("SP01");
        item2.setSoLuongHangBanDuoc(2);
        item2.setSoLuongHangHong(1);
        second.setChiTiet(List.of(item2));
        service.confirm("PN01", second);

        verify(jdbcTemplate).update(
                "UPDATE dbo.CHI_TIET_PHIEU_NHAP SET SoLuongThucNhan = ?, "
                        + "SoLuongHangBanDuoc = ?, SoLuongHangHong = ?, SoLuongChoKiemTra = ? "
                        + "WHERE MaPN = ? AND MaSP = ?",
                5, 4, 1, 0, "PN01", "SP01");
        verify(support, never()).changeStock(
                anyString(), anyString(), anyString(), anyInt(), anyString(), anyString());

        AuthUserResponse manager = AuthUserResponse.builder()
                .maNV("NV02").maVaiTro("VT02").maChiNhanh("CN01").build();
        when(support.currentUser()).thenReturn(manager);

        Map<String, Object> approved = service.approve("PN01");
        assertEquals("PN01", approved.get("MaPN"));
        verify(support, times(1)).changeStock("K01", "SP01", WorkflowSupport.SELLABLE, 4, "Nhập hàng", "PN01");
        verify(support, times(1)).changeStock("K01", "SP01", "Hàng hỏng", 1, "Nhập hàng", "PN01");
    }
}
