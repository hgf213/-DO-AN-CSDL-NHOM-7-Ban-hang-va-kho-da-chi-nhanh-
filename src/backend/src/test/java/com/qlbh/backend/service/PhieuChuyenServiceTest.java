package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.ConfirmTransferReceipt;
import com.qlbh.backend.dto.WorkflowRequests.CreateTransfer;
import com.qlbh.backend.dto.WorkflowRequests.DiscrepancyResolutionRequest;
import com.qlbh.backend.dto.WorkflowRequests.TransferItem;
import com.qlbh.backend.dto.WorkflowRequests.TransferReceivedItem;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class PhieuChuyenServiceTest {

    @Test
    void createRejectsTransferWhenSourceWarehouseHasInsufficientStock() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuChuyenService service = new PhieuChuyenService(jdbcTemplate, support);
        CreateTransfer request = transferRequest("PC01", "K01", "K02", 2);

        stubActiveWarehouses(support, "K01", "K02");
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.PHIEU_CHUYEN WHERE MaPC = ?"),
                eq("PC01"))).thenReturn(false);
        AuthUserResponse warehouseUser = AuthUserResponse.builder()
                .maNV("NV04").maVaiTro("VT04").maKho("K01").build();
        when(support.currentUser()).thenReturn(warehouseUser);
        when(support.hasRole(warehouseUser, "VT04")).thenReturn(true);
        when(support.currentStock("K01", "SP01", WorkflowSupport.SELLABLE)).thenReturn(1);

        assertThrows(IllegalArgumentException.class, () -> service.create(request));

        verifyNoInteractions(jdbcTemplate);
    }

    @Test
    void createRejectsBranchToCentralWarehouseTransfer() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuChuyenService service = new PhieuChuyenService(jdbcTemplate, support);
        CreateTransfer request = transferRequest("PC02", "K01", "K00", 1);

        stubActiveWarehouses(support, "K01", "K00");
        AuthUserResponse branchManager = AuthUserResponse.builder()
                .maNV("NV02").maVaiTro("VT02").maChiNhanh("CN01").build();
        when(support.currentUser()).thenReturn(branchManager);
        when(support.hasRole(branchManager, "VT02")).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND MaChiNhanh = ?"),
                eq("K01"), eq("CN01"))).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'"),
                eq("K01"))).thenReturn(false);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'"),
                eq("K00"))).thenReturn(true);

        assertThrows(IllegalArgumentException.class, () -> service.create(request));

        verifyNoInteractions(jdbcTemplate);
    }

    @Test
    void createRejectsCentralToCentralWarehouseTransfer() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuChuyenService service = new PhieuChuyenService(jdbcTemplate, support);
        CreateTransfer request = transferRequest("PC03", "K00", "K99", 1);

        stubActiveWarehouses(support, "K00", "K99");
        AuthUserResponse centralStaff = AuthUserResponse.builder()
                .maNV("NV05").maVaiTro("VT04").maKho("K00").build();
        when(support.currentUser()).thenReturn(centralStaff);
        when(support.hasRole(centralStaff, "VT04")).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'"),
                eq("K00"))).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'"),
                eq("K99"))).thenReturn(true);

        assertThrows(IllegalArgumentException.class, () -> service.create(request));

        verifyNoInteractions(jdbcTemplate);
    }

    @Test
    void createAllowsCentralToBranchWarehouseTransfer() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuChuyenService service = new PhieuChuyenService(jdbcTemplate, support);
        CreateTransfer request = transferRequest("PC04", "K00", "K01", 2);

        stubActiveWarehouses(support, "K00", "K01");
        AuthUserResponse centralStaff = AuthUserResponse.builder()
                .maNV("NV05").maVaiTro("VT04").maKho("K00").build();
        when(support.currentUser()).thenReturn(centralStaff);
        when(support.hasRole(centralStaff, "VT04")).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'"),
                eq("K00"))).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'"),
                eq("K01"))).thenReturn(false);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.PHIEU_CHUYEN WHERE MaPC = ?"),
                eq("PC04"))).thenReturn(false);
        when(support.currentStock("K00", "SP01", WorkflowSupport.SELLABLE)).thenReturn(5);

        Map<String, Object> savedHeader = new HashMap<>();
        savedHeader.put("MaPC", "PC04");
        savedHeader.put("KhoGui", "K00");
        savedHeader.put("KhoNhan", "K01");
        savedHeader.put("TrangThai", "Chờ duyệt");
        when(jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_CHUYEN WHERE MaPC = ?", "PC04"))
                .thenReturn(savedHeader);
        when(jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = ? ORDER BY MaSP", "PC04"))
                .thenReturn(List.of(Map.of("MaPC", "PC04", "MaSP", "SP01", "SoLuongXuat", 2)));

        Map<String, Object> result = service.create(request);
        assertEquals("Chờ duyệt", result.get("TrangThai"));
    }

    @Test
    void partialReceiptDiscrepancyResolutionAndDuplicateReceiptPrevention() {
        JdbcTemplate jdbcTemplate = mock(JdbcTemplate.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        PhieuChuyenService service = new PhieuChuyenService(jdbcTemplate, support);

        AuthUserResponse destStaff = AuthUserResponse.builder()
                .maNV("NV08").maVaiTro("VT04").maKho("K02").build();
        when(support.currentUser()).thenReturn(destStaff);

        Map<String, Object> header = new HashMap<>();
        header.put("MaPC", "PC05");
        header.put("KhoGui", "K00");
        header.put("KhoNhan", "K02");
        header.put("TrangThai", "Đang vận chuyển");
        when(jdbcTemplate.queryForMap(
                "SELECT * FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = ?", "PC05"))
                .thenReturn(header);
        when(jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_CHUYEN WHERE MaPC = ?", "PC05"))
                .thenReturn(header);

        Map<String, Object> lineBefore = new HashMap<>();
        lineBefore.put("MaSP", "SP01");
        lineBefore.put("SoLuongDangVanChuyen", 5);
        lineBefore.put("SoLuongNhan", 0);
        Map<String, Object> lineAfter = new HashMap<>();
        lineAfter.put("MaSP", "SP01");
        lineAfter.put("SoLuongDangVanChuyen", 5);
        lineAfter.put("SoLuongNhan", 3);
        when(jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = ? ORDER BY MaSP", "PC05"))
                .thenReturn(List.of(lineBefore), List.of(lineAfter), List.of(lineAfter));

        ConfirmTransferReceipt receiptReq = new ConfirmTransferReceipt();
        TransferReceivedItem receivedItem = new TransferReceivedItem();
        receivedItem.setMaSP("SP01");
        receivedItem.setSoLuongNhan(3);
        receiptReq.setChiTiet(List.of(receivedItem));
        receiptReq.setKetThucNhan(true);

        service.confirmReceipt("PC05", receiptReq);

        verify(support, times(1)).changeStock("K02", "SP01", WorkflowSupport.SELLABLE, 3,
                "Nhận chuyển kho", "PC05");

        header.put("TrangThai", "Chờ xử lý chênh lệch");
        assertThrows(IllegalArgumentException.class, () -> service.confirmReceipt("PC05", receiptReq));
        verify(support, times(1)).changeStock(anyString(), anyString(), anyString(), anyInt(),
                anyString(), anyString());

        AuthUserResponse admin = AuthUserResponse.builder()
                .maNV("NV01").maVaiTro("VT01").build();
        when(support.currentUser()).thenReturn(admin);
        when(support.isGlobalAdmin(admin)).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'"),
                eq("K00"))).thenReturn(true);
        DiscrepancyResolutionRequest resReq = new DiscrepancyResolutionRequest();
        resReq.setNoiDung("Đã đối soát thiếu 2 sản phẩm");
        service.resolveDiscrepancy("PC05", resReq);

        verify(jdbcTemplate).update(
                eq("UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đã hoàn tất', "
                        + "NguoiXuLyChenhLech = ?, ThoiDiemXuLyChenhLech = GETDATE(), "
                        + "NoiDungXuLyChenhLech = ? WHERE MaPC = ?"),
                eq("NV01"), eq("Đã đối soát thiếu 2 sản phẩm"), eq("PC05"));
    }

    private CreateTransfer transferRequest(String maPC, String khoGui, String khoNhan, int qty) {
        CreateTransfer request = new CreateTransfer();
        request.setMaPC(maPC);
        request.setKhoGui(khoGui);
        request.setKhoNhan(khoNhan);
        TransferItem item = new TransferItem();
        item.setMaSP("SP01");
        item.setSoLuongXuat(qty);
        request.setChiTiet(List.of(item));
        return request;
    }

    private void stubActiveWarehouses(WorkflowSupport support, String source, String dest) {
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND TrangThai = N'Đang hoạt động'"),
                eq(source))).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ?"),
                eq(dest))).thenReturn(true);
        when(support.exists(
                eq("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND TrangThai = N'Đang hoạt động'"),
                eq(dest))).thenReturn(true);
    }
}
