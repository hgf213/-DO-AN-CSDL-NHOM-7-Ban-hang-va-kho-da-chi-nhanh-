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
import java.time.LocalDate;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class ThongKeApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    private final AuthUserResponse admin = AuthUserResponse.builder()
            .tenDangNhap("statistics-test")
            .maNV("NV01")
            .maVaiTro("VT01")
            .tenVaiTro("Admin")
            .build();

    private String productId;
    private String categoryId;
    private String supplierId;
    private String warehouseId;
    private String warehouseEmployee;
    private String salespersonEmployee;
    private String branchManagerEmployee;
    private String branchId;
    private String customerId;
    private String promotionId;

    @BeforeEach
    void setUp() {
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10).toUpperCase();
        productId = "STS" + suffix;
        categoryId = jdbcTemplate.queryForObject(
                "SELECT TOP (1) MaDanhMuc FROM dbo.DANH_MUC ORDER BY MaDanhMuc", String.class);
        supplierId = "NCC" + suffix;
        warehouseId = jdbcTemplate.queryForObject(
                "SELECT TOP (1) MaKho FROM dbo.KHO WHERE MaChiNhanh IS NOT NULL ORDER BY MaKho", String.class);
        branchId = jdbcTemplate.queryForObject(
                "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, warehouseId);
        salespersonEmployee = jdbcTemplate.queryForObject(
                "SELECT MaNV FROM dbo.NHAN_VIEN WHERE MaChiNhanh = ? AND MaVaiTro = 'VT03'",
                String.class, branchId);
        branchManagerEmployee = jdbcTemplate.queryForObject(
                "SELECT MaNV FROM dbo.NHAN_VIEN WHERE MaChiNhanh = ? AND MaVaiTro = 'VT02'",
                String.class, branchId);
        customerId = "STC" + suffix;
        promotionId = "KM" + suffix;
        warehouseEmployee = jdbcTemplate.queryForObject(
                "SELECT MaNV FROM dbo.NHAN_VIEN WHERE MaKho = ? AND MaVaiTro = 'VT04'",
                String.class, warehouseId);

        jdbcTemplate.update(
                "INSERT INTO dbo.NHA_CUNG_CAP (MaNCC, TenNCC, TrangThai) "
                        + "VALUES (?, ?, N'Đang hoạt động')",
                supplierId, "Statistics test supplier " + suffix);
        jdbcTemplate.update(
                "INSERT INTO dbo.SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh) VALUES (?, ?, ?, N'Cái')",
                productId, "Statistics test product " + suffix, categoryId);
        jdbcTemplate.update(
                "INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) "
                        + "VALUES (?, DATEADD(day, -1, GETDATE()), 0, 10.00)",
                productId);
        jdbcTemplate.update(
                "INSERT INTO dbo.KHUYEN_MAI (MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) "
                        + "VALUES (?, ?, DATEADD(day, -1, GETDATE()), DATEADD(day, 1, GETDATE()), N'Tiền mặt')",
                promotionId, "Statistics promotion " + suffix);
        jdbcTemplate.update(
                "INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) VALUES (?, ?, 1.00)",
                promotionId, productId);
        jdbcTemplate.update(
                "INSERT INTO dbo.KHACH_HANG (MaKH, HoTen) VALUES (?, ?)",
                customerId, "Statistics test customer " + suffix);
        jdbcTemplate.update(
                "INSERT INTO dbo.TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon, NgayCapNhat) "
                        + "VALUES (?, ?, N'Hàng bán được', 20, GETDATE())",
                warehouseId, productId);
    }

    @Test
    void revenueBestSellersInventoryAndBranchReportsReflectConfirmedTransactions() throws Exception {
        String receiptId = testId("PN");
        mockMvc.perform(authenticated(post("/api/phieu-nhap")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maPN\":\"%s\",\"maKho\":\"%s\",\"maNCC\":\"%s\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongDuKien\":4,\"donGiaNhap\":5.00}]}",
                                receiptId, warehouseId, supplierId, productId))),
                        warehouseUser(), "VT04"))
                .andExpect(status().isCreated());

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/thuc-nhan", receiptId)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"chiTiet\":[{\"maSP\":\"%s\",\"soLuongThucNhan\":3}]}",
                                productId))),
                        warehouseUser(), "VT04"))
                .andExpect(status().isOk());

        mockMvc.perform(authenticated(post("/api/phieu-nhap/{id}/phe-duyet", receiptId)))
                .andExpect(status().isOk());

        mockMvc.perform(authenticated(get("/api/thong-ke/nhap-hang")
                        .param("tuNgay", LocalDate.now().minusDays(1).toString())
                        .param("denNgay", LocalDate.now().plusDays(1).toString())
                        .param("maChiNhanh", branchId)
                        .param("maKho", warehouseId)
                        .param("maNCC", supplierId)
                        .param("maSP", productId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.tongHop.TongSoPhieu").value(1))
                .andExpect(jsonPath("$.data.tongHop.TongThucNhan").value(3))
                .andExpect(jsonPath("$.data.tongHop.TongGiaTriNhap").value(15.0));

        mockMvc.perform(authenticated(get("/api/thong-ke/nhap-hang")
                        .param("tuNgay", LocalDate.now().minusDays(1).toString())
                        .param("denNgay", LocalDate.now().plusDays(1).toString())
                        .param("maChiNhanh", branchId)
                        .param("maKho", warehouseId),
                        warehouseUser(), "VT04"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.tongHop.TongThucNhan").value(3))
                .andExpect(jsonPath("$.data.theoKho[0].MaKho").value(warehouseId));
        String otherWarehouse = jdbcTemplate.queryForObject(
                "SELECT TOP (1) MaKho FROM dbo.KHO WHERE MaKho <> ? ORDER BY MaKho",
                String.class, warehouseId);
        mockMvc.perform(authenticated(get("/api/thong-ke/nhap-hang")
                        .param("maKho", otherWarehouse),
                        warehouseUser(), "VT04"))
                .andExpect(status().isForbidden());

        String invoiceId = testId("HD");
        mockMvc.perform(authenticated(post("/api/hoa-don")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(utf8(String.format(
                                "{\"maHD\":\"%s\",\"maChiNhanh\":\"%s\",\"maKH\":\"%s\","
                                        + "\"phuongThucThanhToan\":\"Chuyển khoản thủ công\","
                                        + "\"chiTiet\":[{\"maSP\":\"%s\",\"soLuong\":2,\"maKM\":\"%s\"}]}",
                                invoiceId, branchId, customerId, productId, promotionId))),
                        salespersonUser(), "VT03"))
                .andExpect(status().isCreated());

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
                .andExpect(status().isCreated());

        mockMvc.perform(authenticated(post("/api/phieu-tra-hang/{id}/xac-nhan", returnId),
                        branchManagerUser(), "VT02"))
                .andExpect(status().isOk());

        mockMvc.perform(authenticated(post("/api/phieu-tra-hang/{id}/hoan-tat", returnId),
                        salespersonUser(), "VT03"))
                .andExpect(status().isOk());

        LocalDate from = LocalDate.now().minusDays(1);
        LocalDate to = LocalDate.now().plusDays(1);
        mockMvc.perform(authenticated(get("/api/thong-ke/doanh-thu")
                        .param("tuNgay", from.toString())
                        .param("denNgay", to.toString())
                        .param("maChiNhanh", branchId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].MaChiNhanh").value(branchId))
                .andExpect(jsonPath("$.data[0].SoHoaDon").value(1))
                .andExpect(jsonPath("$.data[0].DoanhThu").value(18.0))
                .andExpect(jsonPath("$.data[0].TongGiamGia").value(2.0))
                .andExpect(jsonPath("$.data[0].DoanhThuTruocGiam").value(20.0))
                .andExpect(jsonPath("$.data[0].TienHoan").value(0.0))
                .andExpect(jsonPath("$.data[0].DoanhThuThuan").value(18.0));

        mockMvc.perform(authenticated(get("/api/thong-ke/doanh-thu")
                        .param("tuNgay", from.toString())
                        .param("denNgay", to.toString())
                        .param("maChiNhanh", branchId)
                        .param("nhomTheo", "thang")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].Ky").value(LocalDate.now().withDayOfMonth(1).toString()))
                .andExpect(jsonPath("$.data[0].TongGiamGia").value(2.0));

        String bestSellerReport = mockMvc.perform(authenticated(get("/api/thong-ke/san-pham-ban-chay")
                        .param("tuNgay", from.toString())
                        .param("denNgay", to.toString())
                        .param("maChiNhanh", branchId)
                        .param("limit", "20")))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertTrue(bestSellerReport.contains("\"MaSP\":\"" + productId + "\""));
        assertTrue(bestSellerReport.contains("\"SoLuongBanThuan\":1"));
        assertTrue(bestSellerReport.contains("\"DoanhThu\":18.00"));

        String inventoryReport = mockMvc.perform(authenticated(get("/api/thong-ke/nhap-xuat-ton")
                        .param("tuNgay", from.toString())
                        .param("denNgay", to.toString())
                        .param("maKho", warehouseId)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertTrue(inventoryReport.contains("\"MaSP\":\"" + productId + "\""));
        assertTrue(inventoryReport.contains("\"NhapMua\":3"));
        assertTrue(inventoryReport.contains("\"NhapTraHang\":1"));
        assertTrue(inventoryReport.contains("\"XuatBan\":2"));
        assertTrue(inventoryReport.contains("\"TonHangBanDuoc\":21"));
        assertTrue(inventoryReport.contains("\"TonHienTai\":21"));

        mockMvc.perform(authenticated(get("/api/thong-ke/chi-nhanh")
                        .param("tuNgay", from.toString())
                        .param("denNgay", to.toString())
                        .param("maChiNhanh", branchId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].MaChiNhanh").value(branchId))
                .andExpect(jsonPath("$.data[0].SoHoaDon").value(1))
                .andExpect(jsonPath("$.data[0].SoLuongBan").value(2))
                .andExpect(jsonPath("$.data[0].DoanhThu").value(18.0))
                .andExpect(jsonPath("$.data[0].TienHoan").value(0.0))
                .andExpect(jsonPath("$.data[0].DoanhThuThuan").value(18.0));
    }

    @Test
    void statisticsRequireAuthenticationAndRejectInvalidDateRanges() throws Exception {
        mockMvc.perform(get("/api/thong-ke/doanh-thu"))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(authenticated(get("/api/thong-ke/doanh-thu")
                        .param("tuNgay", "2026-12-03")
                        .param("denNgay", "2026-12-02")))
                .andExpect(status().isBadRequest());
    }

    @Test
    void programmabilityViewsAndProceduresReturn200ForAuthorizedRoles() throws Exception {
        String adminLogin = jdbcTemplate.queryForObject(
                "SELECT TOP (1) tk.TenDangNhap FROM dbo.TAI_KHOAN tk "
                        + "JOIN dbo.NHAN_VIEN nv ON nv.MaNV = tk.MaNV "
                        + "WHERE nv.MaVaiTro = 'VT01' AND tk.TrangThaiHoatDong = N'Đang hoạt động' "
                        + "ORDER BY tk.TenDangNhap",
                String.class);
        AuthUserResponse realAdmin = AuthUserResponse.builder()
                .tenDangNhap(adminLogin)
                .maNV("NV01")
                .maVaiTro("VT01")
                .tenVaiTro("Admin")
                .build();

        mockMvc.perform(authenticated(get("/api/thong-ke/canh-bao-ton-kho"), realAdmin, "ADMIN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());

        mockMvc.perform(authenticated(get("/api/thong-ke/ton-kho-sp"), realAdmin, "ADMIN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());

        mockMvc.perform(authenticated(get("/api/thong-ke/ton-kho-sp"), salespersonUser(), "VT03"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());

        String otherBranchWarehouse = jdbcTemplate.queryForObject(
                "SELECT TOP (1) MaKho FROM dbo.KHO WHERE MaChiNhanh IS NOT NULL AND MaChiNhanh <> ? ORDER BY MaKho",
                String.class, branchId);
        mockMvc.perform(authenticated(get("/api/thong-ke/ton-kho-sp")
                        .param("maKho", otherBranchWarehouse), salespersonUser(), "VT03"))
                .andExpect(status().isForbidden());

        mockMvc.perform(authenticated(get("/api/thong-ke/view/san-pham-ban-chay")
                        .param("limit", "5"), realAdmin, "ADMIN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());

        mockMvc.perform(authenticated(get("/api/thong-ke/sp/doanh-thu-chi-nhanh")
                        .param("tuNgay", "2026-01-01")
                        .param("denNgay", "2026-12-31"), realAdmin, "ADMIN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());

        mockMvc.perform(authenticated(get("/api/thong-ke/sp/san-pham-ban-chay")
                        .param("tuNgay", "2026-01-01")
                        .param("denNgay", "2026-12-31")
                        .param("limit", "5"), realAdmin, "ADMIN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());

        mockMvc.perform(authenticated(get("/api/thong-ke/sp/nhap-xuat-ton")
                        .param("tuNgay", "2026-01-01")
                        .param("denNgay", "2026-12-31"), realAdmin, "ADMIN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());
    }

    private MockHttpServletRequestBuilder authenticated(MockHttpServletRequestBuilder request) {
        return request.with(SecurityMockMvcRequestPostProcessors.user("statistics-test").roles("ADMIN"))
                .with(SecurityMockMvcRequestPostProcessors.csrf())
                .sessionAttr("AUTH_USER", admin);
    }

    private MockHttpServletRequestBuilder authenticated(
            MockHttpServletRequestBuilder request, AuthUserResponse user, String role) {
        return request.with(SecurityMockMvcRequestPostProcessors.user(user.getTenDangNhap()).roles(role))
                .with(SecurityMockMvcRequestPostProcessors.csrf())
                .sessionAttr("AUTH_USER", user);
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

    private AuthUserResponse branchManagerUser() {
        return AuthUserResponse.builder()
                .tenDangNhap("manager-" + branchManagerEmployee)
                .maNV(branchManagerEmployee)
                .maVaiTro("VT02")
                .tenVaiTro("Quản lý chi nhánh")
                .maChiNhanh(branchId)
                .build();
    }

    private AuthUserResponse warehouseUser() {
        return AuthUserResponse.builder()
                .tenDangNhap("warehouse-" + warehouseEmployee)
                .maNV(warehouseEmployee)
                .maVaiTro("VT04")
                .tenVaiTro("Nhân viên kho")
                .maKho(warehouseId)
                .build();
    }

    private String testId(String prefix) {
        return prefix + UUID.randomUUID().toString().replace("-", "").substring(0, 12).toUpperCase();
    }

    private byte[] utf8(String body) {
        return body.getBytes(StandardCharsets.UTF_8);
    }

}
