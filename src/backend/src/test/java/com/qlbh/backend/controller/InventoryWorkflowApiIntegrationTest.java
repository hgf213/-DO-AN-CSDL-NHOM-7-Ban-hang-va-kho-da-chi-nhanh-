package com.qlbh.backend.controller;

import com.qlbh.backend.dto.AuthUserResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.StringJoiner;
import java.util.UUID;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.junit.jupiter.api.Assertions.assertTrue;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class InventoryWorkflowApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    private final AuthUserResponse admin = AuthUserResponse.builder()
            .tenDangNhap("workflow-test")
            .maNV("NV01")
            .maVaiTro("VT01")
            .tenVaiTro("Admin")
            .build();

    private String productId;
    private String categoryId;
    private String supplierId;
    private String sourceWarehouse;
    private String destinationWarehouse;
    private String sourceWarehouseEmployee;
    private String destinationWarehouseEmployee;
    private String branchManagerEmployee;
    private String salespersonEmployee;
    private String branchId;
    private String customerId;
    private String promotionId;

    @BeforeEach
    void setUp() {
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10).toUpperCase();
        productId = "TST" + suffix;
        categoryId = jdbcTemplate.queryForObject(
                "SELECT TOP (1) MaDanhMuc FROM dbo.DANH_MUC ORDER BY MaDanhMuc", String.class);
        supplierId = "NCC" + suffix;
        sourceWarehouse = jdbcTemplate.queryForObject(
                "SELECT TOP (1) MaKho FROM dbo.KHO WHERE MaChiNhanh IS NOT NULL ORDER BY MaKho", String.class);
        destinationWarehouse = jdbcTemplate.queryForObject(
                "SELECT TOP (1) MaKho FROM dbo.KHO WHERE MaChiNhanh IS NOT NULL AND MaKho <> ? ORDER BY MaKho",
                String.class, sourceWarehouse);
        branchId = jdbcTemplate.queryForObject(
                "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, sourceWarehouse);
        branchManagerEmployee = jdbcTemplate.queryForObject(
                "SELECT MaNV FROM dbo.NHAN_VIEN WHERE MaChiNhanh = ? AND MaVaiTro = 'VT02'",
                String.class, branchId);
        salespersonEmployee = jdbcTemplate.queryForObject(
                "SELECT MaNV FROM dbo.NHAN_VIEN WHERE MaChiNhanh = ? AND MaVaiTro = 'VT03'",
                String.class, branchId);
        sourceWarehouseEmployee = jdbcTemplate.queryForObject(
                "SELECT MaNV FROM dbo.NHAN_VIEN WHERE MaKho = ? AND MaVaiTro = 'VT04'",
                String.class, sourceWarehouse);
        destinationWarehouseEmployee = jdbcTemplate.queryForObject(
                "SELECT MaNV FROM dbo.NHAN_VIEN WHERE MaKho = ? AND MaVaiTro = 'VT04'",
                String.class, destinationWarehouse);
        customerId = "TSC" + suffix;
        promotionId = "KM" + suffix;

        jdbcTemplate.update(
                "INSERT INTO dbo.NHA_CUNG_CAP (MaNCC, TenNCC, TrangThai) "
                        + "VALUES (?, ?, N'Đang hoạt động')",
                supplierId, "Workflow test supplier " + suffix);
        jdbcTemplate.update(
                "INSERT INTO dbo.SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh) VALUES (?, ?, ?, N'Cái')",
                productId, "Workflow test product " + suffix, categoryId);
        jdbcTemplate.update(
                "INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) "
                        + "VALUES (?, DATEADD(day, -1, GETDATE()), 0, 10.00)",
                productId);
        jdbcTemplate.update(
                "INSERT INTO dbo.KHUYEN_MAI (MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) "
                        + "VALUES (?, ?, DATEADD(day, -1, GETDATE()), DATEADD(day, 1, GETDATE()), N'Tiền mặt')",
                promotionId, "Workflow promotion " + suffix);
        jdbcTemplate.update(
                "INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) VALUES (?, ?, 1.00)",
                promotionId, productId);
        jdbcTemplate.update(
                "INSERT INTO dbo.KHACH_HANG (MaKH, HoTen) VALUES (?, ?)",
                customerId, "Workflow test customer " + suffix);
        jdbcTemplate.update(
                "INSERT INTO dbo.TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon, NgayCapNhat) "
                        + "VALUES (?, ?, N'Hàng bán được', 20, GETDATE())",
                sourceWarehouse, productId);
    }

    @Test
    void receiptInvoicePaymentTransferReturnAndStocktakeWorkEndToEnd() throws Exception {
        String receiptId = testId("PN");
        mockMvc.perform(authenticated(post("/api/phieu-nhap")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPN\":\"%s\",\"maKho\":\"%s\",\"maNCC\":\"%s\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongDuKien\":4,\"donGiaNhap\":5.00}]}",
                                receiptId, sourceWarehouse, supplierId, productId))),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.TrangThai").value("Chờ xác nhận"));

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/thuc-nhan", receiptId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongThucNhan\":1}]}",
                                productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Nhận một phần"))
                .andExpect(jsonPath("$.data.ThoiDiemNhan").isNotEmpty());
        org.junit.jupiter.api.Assertions.assertEquals(20, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId));

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/thuc-nhan", receiptId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongHangBanDuoc\":1,"
                                        + "\"soLuongHangHong\":1,\"soLuongChoKiemTra\":1}]}",
                                productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.chiTiet[0].SoLuongThucNhan").value(4));

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/phe-duyet", receiptId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã xác nhận"))
                .andExpect(jsonPath("$.data.TongTien").value(20.0));
        org.junit.jupiter.api.Assertions.assertEquals(22, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId));
        org.junit.jupiter.api.Assertions.assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng hỏng'",
                Integer.class, sourceWarehouse, productId));
        org.junit.jupiter.api.Assertions.assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Chờ kiểm tra'",
                Integer.class, sourceWarehouse, productId));

        String invoiceId = testId("HD");
        mockMvc.perform(authenticated(post("/api/hoa-don")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHD\":\"%s\",\"maChiNhanh\":\"%s\",\"maKH\":\"%s\","
                                        + "\"phuongThucThanhToan\":\"Tiền mặt\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuong\":2,\"maKM\":\"%s\"}]}",
                                invoiceId, branchId, customerId, productId, promotionId))),
                        salespersonUser(), "VT03"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã thanh toán"))
                .andExpect(jsonPath("$.data.PhuongThucThanhToan").value("Tiền mặt"))
                .andExpect(jsonPath("$.data.NgayThanhToan").isNotEmpty())
                .andExpect(jsonPath("$.data.TongTien").value(18.0));

        mockMvc.perform(authenticated(get("/api/hoa-don")
                        .param("maHD", invoiceId)
                        .param("maChiNhanh", branchId)
                        .param("maKH", customerId)
                        .param("trangThai", "Đã thanh toán")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].MaHD").value(invoiceId));

        String transferId = testId("PC");
        mockMvc.perform(authenticated(post("/api/phieu-chuyen")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPC\":\"%s\",\"khoGui\":\"%s\",\"khoNhan\":\"%s\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongXuat\":2}]}",
                                transferId, sourceWarehouse, destinationWarehouse, productId))),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.TrangThai").value("Chờ duyệt"));

        mockMvc.perform(authenticated(post("/api/phieu-chuyen/{id}/duyet", transferId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã duyệt"));

        mockMvc.perform(authenticated(post("/api/phieu-chuyen/{id}/xac-nhan-xuat", transferId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongThucXuat\":2}]}",
                                productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đang vận chuyển"));

        mockMvc.perform(authenticated(post("/api/phieu-chuyen/{id}/xac-nhan-nhan", transferId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongNhan\":1}]}",
                                productId))),
                        warehouseUser(destinationWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Nhận một phần"))
                .andExpect(jsonPath("$.data.chiTiet[0].SoLuongNhan").value(1));
        org.junit.jupiter.api.Assertions.assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, destinationWarehouse, productId));

        mockMvc.perform(authenticated(post("/api/phieu-chuyen/{id}/xac-nhan-nhan", transferId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongNhan\":1}]}",
                                productId))),
                        warehouseUser(destinationWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã hoàn tất"));
        int destinationStock = jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, destinationWarehouse, productId);
        mockMvc.perform(authenticated(post("/api/phieu-chuyen/{id}/xac-nhan-nhan", transferId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongNhan\":1}]}",
                                productId))),
                        warehouseUser(destinationWarehouse), "VT04"))
                .andExpect(status().isBadRequest());
        org.junit.jupiter.api.Assertions.assertEquals(destinationStock, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, destinationWarehouse, productId));
        mockMvc.perform(authenticated(get("/api/phieu-chuyen/{id}/lich-su", transferId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(5))
                .andExpect(jsonPath("$.data[0].TrangThaiMoi").value("Chờ duyệt"))
                .andExpect(jsonPath("$.data[4].TrangThaiMoi").value("Đã hoàn tất"));

        String returnId = testId("PTH");
        mockMvc.perform(authenticated(post("/api/phieu-tra-hang")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPTH\":\"%s\",\"maHD\":\"%s\",\"chiTiet\":["
                                        + "{\"maSP\":\"%s\",\"soLuongTra\":1,\"lyDoTra\":\"Test\","
                                        + "\"tinhTrangHang\":\"Hàng bán được\",\"cachXuLy\":\"Đổi sản phẩm\","
                                        + "\"maSPDoi\":\"%s\",\"soLuongDoi\":1}]}",
                                returnId, invoiceId, productId, productId))),
                        salespersonUser(), "VT03"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.TongTienHoan").value(0.0));

        int branchStockBeforeReturnConfirm = jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId);

        mockMvc.perform(authenticated(post("/api/phieu-tra-hang/{id}/xac-nhan", returnId),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã xác nhận"));

        org.junit.jupiter.api.Assertions.assertEquals(branchStockBeforeReturnConfirm, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId));

        mockMvc.perform(authenticated(post("/api/phieu-tra-hang/{id}/hoan-tat", returnId),
                        salespersonUser(), "VT03"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã xác nhận"))
                .andExpect(jsonPath("$.data.daHoanTatDoiHang").value(true));

        mockMvc.perform(authenticated(post("/api/phieu-tra-hang/{id}/hoan-tat", returnId),
                        salespersonUser(), "VT03"))
                .andExpect(status().isBadRequest());

        String stocktakeId = testId("PKK");
        mockMvc.perform(authenticated(post("/api/phieu-kiem-ke")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPKK\":\"%s\",\"maKho\":\"%s\",\"chiTiet\":%s}",
                                stocktakeId, sourceWarehouse, stocktakePlanJson(sourceWarehouse)))),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.TrangThai").value("Đang kiểm kê"));

        mockMvc.perform(authenticated(post("/api/phieu-kiem-ke/{id}/ghi-nhan", stocktakeId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(stocktakeRecordJson(sourceWarehouse, productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Chờ phê duyệt"));

        mockMvc.perform(authenticated(post("/api/phieu-kiem-ke/{id}/phe-duyet", stocktakeId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã phê duyệt"));

        mockMvc.perform(authenticated(get("/api/phieu-nhap").param("maKho", sourceWarehouse)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].MaPN").value(receiptId));

        mockMvc.perform(authenticated(get("/api/phieu-chuyen/{id}", transferId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.chiTiet[0].SoLuongNhan").value(2));
        org.junit.jupiter.api.Assertions.assertEquals(3, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = ?",
                Integer.class, transferId));

        mockMvc.perform(authenticated(get("/api/phieu-tra-hang/{id}", returnId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.chiTiet[0].CachXuLy").value("Đổi sản phẩm"));

        mockMvc.perform(authenticated(get("/api/phieu-kiem-ke").param("maKho", sourceWarehouse)
                        .param("trangThai", "Đã phê duyệt")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].MaPKK").value(stocktakeId));

        String movementHistory = mockMvc.perform(authenticated(get("/api/lich-su-bien-dong-ton-kho")
                        .param("maKho", sourceWarehouse)
                        .param("maSP", productId)
                        .param("limit", "100"),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertTrue(movementHistory.contains("\"MaChungTu\":\"" + invoiceId + "\""));
    }

    @Test
    void workflowEndpointsRequireAuthentication() throws Exception {
        mockMvc.perform(get("/api/phieu-nhap"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void inactiveSupplierBlocksReceiptCreationReceivingAndApproval() throws Exception {
        jdbcTemplate.update(
                "UPDATE dbo.NHA_CUNG_CAP SET TrangThai = N'Ngừng hoạt động' WHERE MaNCC = ?",
                supplierId);

        String blockedCreateId = testId("PN");
        mockMvc.perform(authenticated(post("/api/phieu-nhap")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPN\":\"%s\",\"maKho\":\"%s\",\"maNCC\":\"%s\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongDuKien\":1,"
                                        + "\"donGiaNhap\":5.00}]}",
                                blockedCreateId, sourceWarehouse, supplierId, productId))),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isBadRequest());
        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.PHIEU_NHAP WHERE MaPN = ?",
                Integer.class, blockedCreateId));

        jdbcTemplate.update(
                "UPDATE dbo.NHA_CUNG_CAP SET TrangThai = N'Đang hoạt động' WHERE MaNCC = ?",
                supplierId);
        String blockedReceiveId = createReceiptForSupplierStatusTest();
        jdbcTemplate.update(
                "UPDATE dbo.NHA_CUNG_CAP SET TrangThai = N'Ngừng hoạt động' WHERE MaNCC = ?",
                supplierId);

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/thuc-nhan", blockedReceiveId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongThucNhan\":1}]}",
                                productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isBadRequest());
        org.junit.jupiter.api.Assertions.assertEquals("Chờ xác nhận", jdbcTemplate.queryForObject(
                "SELECT TrangThai FROM dbo.PHIEU_NHAP WHERE MaPN = ?",
                String.class, blockedReceiveId));

        jdbcTemplate.update(
                "UPDATE dbo.NHA_CUNG_CAP SET TrangThai = N'Đang hoạt động' WHERE MaNCC = ?",
                supplierId);
        String blockedApprovalId = createReceiptForSupplierStatusTest();
        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/thuc-nhan", blockedApprovalId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongThucNhan\":1}]}",
                                productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isOk());

        int stockBeforeApproval = jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId);
        jdbcTemplate.update(
                "UPDATE dbo.NHA_CUNG_CAP SET TrangThai = N'Ngừng hoạt động' WHERE MaNCC = ?",
                supplierId);

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/phe-duyet", blockedApprovalId),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isBadRequest());
        org.junit.jupiter.api.Assertions.assertEquals("Nhận một phần", jdbcTemplate.queryForObject(
                "SELECT TrangThai FROM dbo.PHIEU_NHAP WHERE MaPN = ?",
                String.class, blockedApprovalId));
        org.junit.jupiter.api.Assertions.assertEquals(stockBeforeApproval, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId));
    }

    @Test
    void invoiceUsesTheHighestEligiblePromotionInsteadOfTheClientSelection() throws Exception {
        String betterPromotionId = testId("KM");
        jdbcTemplate.update(
                "INSERT INTO dbo.KHUYEN_MAI (MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) "
                        + "VALUES (?, N'Higher discount', DATEADD(day, -1, GETDATE()), "
                        + "DATEADD(day, 1, GETDATE()), N'Tiền mặt')",
                betterPromotionId);
        jdbcTemplate.update(
                "INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) VALUES (?, ?, 3.00)",
                betterPromotionId, productId);

        String invoiceId = testId("HD");
        mockMvc.perform(authenticated(post("/api/hoa-don")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHD\":\"%s\",\"maChiNhanh\":\"%s\","
                                        + "\"phuongThucThanhToan\":\"Tiền mặt\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuong\":1,"
                                        + "\"maKM\":\"%s\"}]}",
                                invoiceId, branchId, productId, promotionId))),
                        salespersonUser(), "VT03"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.TongTien").value(7.0))
                .andExpect(jsonPath("$.data.chiTiet[0].MaKM").value(betterPromotionId))
                .andExpect(jsonPath("$.data.chiTiet[0].MucGiamGia").value(3.0))
                .andExpect(jsonPath("$.data.chiTiet[0].GiaBanSauGiam").value(7.0));

        mockMvc.perform(authenticated(post("/api/phieu-tra-hang")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPTH\":\"%s\",\"maHD\":\"%s\",\"chiTiet\":[{"
                                        + "\"maSP\":\"%s\",\"soLuongTra\":1,\"lyDoTra\":\" \","
                                        + "\"tinhTrangHang\":\"Hàng bán được\","
                                        + "\"cachXuLy\":\"Đổi sản phẩm\",\"maSPDoi\":\"%s\","
                                        + "\"soLuongDoi\":1}]}",
                                testId("PTH"), invoiceId, productId, productId))),
                        salespersonUser(), "VT03"))
                .andExpect(status().isBadRequest());
        mockMvc.perform(authenticated(post("/api/hang-huy")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHH\":\"%s\",\"maKho\":\"%s\",\"maSP\":\"%s\","
                                        + "\"trangThaiHangGoc\":\"Hàng hỏng\",\"soLuong\":1,"
                                        + "\"lyDo\":\" \"}",
                                testId("HH"), sourceWarehouse, productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void inactiveBranchStopsSalesAndSynchronizesItsWarehouse() throws Exception {
        String invoiceId = testId("HD");
        int stockBefore = jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId);

        mockMvc.perform(authenticated(put("/api/chi-nhanh/{id}", branchId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maChiNhanh\":\"%s\",\"tenChiNhanh\":\"Disabled branch\","
                                        + "\"trangThai\":\"Ngừng hoạt động\"}",
                                branchId)))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.trangThai").value("Ngừng hoạt động"));

        org.junit.jupiter.api.Assertions.assertEquals("Ngừng hoạt động", jdbcTemplate.queryForObject(
                "SELECT TrangThai FROM dbo.KHO WHERE MaKho = ?", String.class, sourceWarehouse));
        mockMvc.perform(authenticated(post("/api/hoa-don")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHD\":\"%s\",\"maChiNhanh\":\"%s\","
                                        + "\"phuongThucThanhToan\":\"Tiền mặt\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuong\":1}]}",
                                invoiceId, branchId, productId))),
                        salespersonUser(), "VT03"))
                .andExpect(status().isBadRequest());

        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaHD = ?", Integer.class, invoiceId));
        org.junit.jupiter.api.Assertions.assertEquals(stockBefore, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId));
    }

    @Test
    void insufficientStockRollsBackInvoiceAndEarlierLineStockChanges() throws Exception {
        String secondProductId = testId("SP");
        jdbcTemplate.update(
                "INSERT INTO dbo.SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh) VALUES (?, ?, ?, N'Cái')",
                secondProductId, "No-stock product " + secondProductId, categoryId);
        jdbcTemplate.update(
                "INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) "
                        + "VALUES (?, DATEADD(day, -1, GETDATE()), 0, 10.00)",
                secondProductId);
        String invoiceId = testId("HD");
        int stockBefore = jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId);

        mockMvc.perform(authenticated(post("/api/hoa-don")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHD\":\"%s\",\"maChiNhanh\":\"%s\","
                                        + "\"phuongThucThanhToan\":\"Tiền mặt\",\"chiTiet\":["
                                        + "{\"maSP\":\"%s\",\"soLuong\":1},"
                                        + "{\"maSP\":\"%s\",\"soLuong\":1}]}",
                                invoiceId, branchId, productId, secondProductId))),
                        salespersonUser(), "VT03"))
                .andExpect(status().isBadRequest());

        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaHD = ?", Integer.class, invoiceId));
        org.junit.jupiter.api.Assertions.assertEquals(stockBefore, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId));
        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = ?",
                Integer.class, invoiceId));
    }

    @Test
    void insufficientStockRollsBackTransferExportStatusAndMovementHistory() throws Exception {
        String transferId = testId("PC");
        mockMvc.perform(authenticated(post("/api/phieu-chuyen")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPC\":\"%s\",\"khoGui\":\"%s\",\"khoNhan\":\"%s\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongXuat\":10}]}",
                                transferId, sourceWarehouse, destinationWarehouse, productId))),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isCreated());

        mockMvc.perform(authenticated(post("/api/phieu-chuyen/{id}/duyet", transferId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã duyệt"));

        jdbcTemplate.update(
                "UPDATE dbo.TON_KHO SET SoLuongTon = 5, NgayCapNhat = GETDATE() "
                        + "WHERE MaKho = ? AND MaSP = ? AND TrangThaiHang = N'Hàng bán được'",
                sourceWarehouse, productId);
        int sourceStockBefore = jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId);

        mockMvc.perform(authenticated(post("/api/phieu-chuyen/{id}/xac-nhan-xuat", transferId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongThucXuat\":10}]}",
                                productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isBadRequest());

        org.junit.jupiter.api.Assertions.assertEquals("Đã duyệt", jdbcTemplate.queryForObject(
                "SELECT TrangThai FROM dbo.PHIEU_CHUYEN WHERE MaPC = ?",
                String.class, transferId));
        org.junit.jupiter.api.Assertions.assertEquals(sourceStockBefore, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng bán được'",
                Integer.class, sourceWarehouse, productId));
        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = ?",
                Integer.class, transferId));
        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.CHI_TIET_PHIEU_CHUYEN "
                        + "WHERE MaPC = ? AND SoLuongDangVanChuyen <> 0",
                Integer.class, transferId));
    }

    @Test
    void stocktakeMustIncludeEveryProductStateWithPositiveWarehouseStock() throws Exception {
        String stocktakeId = testId("PKK");
        mockMvc.perform(authenticated(post("/api/phieu-kiem-ke")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPKK\":\"%s\",\"maKho\":\"%s\",\"chiTiet\":["
                                        + "{\"maSP\":\"%s\",\"trangThaiHang\":\"Hàng bán được\"}]}",
                                stocktakeId, sourceWarehouse, productId))),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isBadRequest());

        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = ?",
                Integer.class, stocktakeId));
    }

    @Test
    void salespersonCannotReceiveStockOrApproveStocktakes() throws Exception {
        AuthUserResponse salesperson = AuthUserResponse.builder()
                .tenDangNhap("sales-test")
                .maNV("NV03")
                .maVaiTro("VT03")
                .tenVaiTro("Nhân viên bán hàng")
                .maChiNhanh(branchId)
                .build();

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/thuc-nhan", "missing")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"chiTiet\":[]}"), salesperson, "VT03"))
                .andExpect(status().isForbidden());

        mockMvc.perform(authenticated(post("/api/phieu-kiem-ke/{id}/phe-duyet", "missing"),
                        salesperson, "VT03"))
                .andExpect(status().isForbidden());

        mockMvc.perform(authenticated(post("/api/phieu-kiem-ke")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"maPKK\":\"not-allowed\",\"maKho\":\""
                                + sourceWarehouse + "\",\"chiTiet\":[]}"), salesperson, "VT03"))
                .andExpect(status().isForbidden());

        mockMvc.perform(authenticated(post("/api/hoa-don")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}")))
                .andExpect(status().isForbidden());
    }

    @Test
    void approvedDisposalAndCanceledDisposalHaveDifferentFinalStates() throws Exception {
        jdbcTemplate.update(
                "INSERT INTO dbo.TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon, NgayCapNhat) "
                        + "VALUES (?, ?, N'Hàng hỏng', 2, GETDATE())",
                sourceWarehouse, productId);

        String disposedId = testId("HH");
        mockMvc.perform(authenticated(post("/api/hang-huy")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHH\":\"%s\",\"maKho\":\"%s\",\"maSP\":\"%s\","
                                        + "\"trangThaiHangGoc\":\"Hàng hỏng\",\"soLuong\":1,"
                                        + "\"lyDo\":\"Hỏng khi kiểm tra\"}",
                                disposedId, sourceWarehouse, productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.TrangThai").value("Chờ duyệt"));

        mockMvc.perform(authenticated(post("/api/hang-huy/{id}/phe-duyet", disposedId),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã duyệt"));

        String canceledId = testId("HH");
        mockMvc.perform(authenticated(post("/api/hang-huy")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHH\":\"%s\",\"maKho\":\"%s\",\"maSP\":\"%s\","
                                        + "\"trangThaiHangGoc\":\"Hàng hỏng\",\"soLuong\":1,"
                                        + "\"lyDo\":\"Hỏng khi kiểm tra\"}",
                                canceledId, sourceWarehouse, productId))),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isCreated());

        mockMvc.perform(authenticated(post("/api/hang-huy/{id}/huy", canceledId),
                        warehouseUser(sourceWarehouse), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.TrangThai").value("Đã hủy phiếu"));

        org.junit.jupiter.api.Assertions.assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaKho = ? AND MaSP = ? "
                        + "AND TrangThaiHang = N'Hàng hỏng'",
                Integer.class, sourceWarehouse, productId));
        org.junit.jupiter.api.Assertions.assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = ?",
                Integer.class, disposedId));
        org.junit.jupiter.api.Assertions.assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = ?",
                Integer.class, canceledId));
    }

    private MockHttpServletRequestBuilder authenticated(MockHttpServletRequestBuilder request) {
        return request.characterEncoding("UTF-8")
                .with(SecurityMockMvcRequestPostProcessors.user("workflow-test").roles("ADMIN"))
                .with(SecurityMockMvcRequestPostProcessors.csrf())
                .sessionAttr("AUTH_USER", admin);
    }

    private MockHttpServletRequestBuilder authenticated(
            MockHttpServletRequestBuilder request, AuthUserResponse user, String role) {
        return request.characterEncoding("UTF-8")
                .with(SecurityMockMvcRequestPostProcessors.user(user.getTenDangNhap()).roles(role))
                .with(SecurityMockMvcRequestPostProcessors.csrf())
                .sessionAttr("AUTH_USER", user);
    }

    private AuthUserResponse warehouseUser(String warehouseId) {
        String employeeId = warehouseId.equals(sourceWarehouse)
                ? sourceWarehouseEmployee : destinationWarehouseEmployee;
        return AuthUserResponse.builder()
                .tenDangNhap("warehouse-" + employeeId)
                .maNV(employeeId)
                .maVaiTro("VT04")
                .tenVaiTro("Nhân viên kho")
                .maKho(warehouseId)
                .build();
    }

    private String createReceiptForSupplierStatusTest() throws Exception {
        String receiptId = testId("PN");
        mockMvc.perform(authenticated(post("/api/phieu-nhap")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPN\":\"%s\",\"maKho\":\"%s\",\"maNCC\":\"%s\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongDuKien\":1,"
                                        + "\"donGiaNhap\":5.00}]}",
                                receiptId, sourceWarehouse, supplierId, productId))),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isCreated());
        return receiptId;
    }

    private AuthUserResponse branchManagerUser() {
        return AuthUserResponse.builder()
                .tenDangNhap("manager-" + branchManagerEmployee)
                .maNV(branchManagerEmployee)
                .maVaiTro("VT02")
                .tenVaiTro("Quản lý chi nhánh")
                .maChiNhanh(branchId)
                .build();
    }

    private AuthUserResponse salespersonUser() {
        return AuthUserResponse.builder()
                .tenDangNhap("sales-" + salespersonEmployee)
                .maNV(salespersonEmployee)
                .maVaiTro("VT03")
                .tenVaiTro("Nhân viên bán hàng")
                .maChiNhanh(branchId)
                .build();
    }

    private String stocktakePlanJson(String warehouseId) {
        List<Map<String, Object>> inventory = jdbcTemplate.queryForList(
                "SELECT MaSP, TrangThaiHang FROM dbo.TON_KHO "
                        + "WHERE MaKho = ? AND SoLuongTon > 0 ORDER BY MaSP, TrangThaiHang",
                warehouseId);
        StringJoiner items = new StringJoiner(",");
        for (Map<String, Object> row : inventory) {
            items.add(String.format(
                    "{\"maSP\":\"%s\",\"trangThaiHang\":\"%s\"}",
                    row.get("MaSP"), row.get("TrangThaiHang")));
        }
        return "[" + items + "]";
    }

    private String stocktakeRecordJson(String warehouseId, String changedProductId) {
        List<Map<String, Object>> inventory = jdbcTemplate.queryForList(
                "SELECT MaSP, TrangThaiHang, SoLuongTon FROM dbo.TON_KHO "
                        + "WHERE MaKho = ? AND SoLuongTon > 0 ORDER BY MaSP, TrangThaiHang",
                warehouseId);
        StringJoiner items = new StringJoiner(",");
        for (Map<String, Object> row : inventory) {
            String product = (String) row.get("MaSP");
            String state = (String) row.get("TrangThaiHang");
            int systemQuantity = ((Number) row.get("SoLuongTon")).intValue();
            boolean discrepancy = changedProductId.equals(product)
                    && "Hàng bán được".equals(state);
            int actualQuantity = discrepancy ? systemQuantity - 1 : systemQuantity;
            items.add(String.format(
                    "{\"maSP\":\"%s\",\"trangThaiHang\":\"%s\",\"soLuongThucTe\":%d%s}",
                    product, state, actualQuantity,
                    discrepancy ? ",\"nguyenNhan\":\"Test discrepancy\"" : ""));
        }
        return "{\"chiTiet\":[" + items + "]}";
    }

    private String testId(String prefix) {
        return prefix + UUID.randomUUID().toString().replace("-", "").substring(0, 12).toUpperCase();
    }

    private byte[] utf8(String body) {
        return body.getBytes(StandardCharsets.UTF_8);
    }
}
