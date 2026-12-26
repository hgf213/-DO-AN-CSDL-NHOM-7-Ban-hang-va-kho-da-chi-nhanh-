package com.qlbh.backend.controller;

import com.qlbh.backend.dto.AuthUserResponse;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.transaction.annotation.Transactional;

import java.util.StringJoiner;
import java.util.UUID;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class CatalogApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Test
    void productApiSupportsCrudAndCombinedFilters() throws Exception {
        String productId = testId();
        String categoryId = testId();
        String productName = "SmokeProduct" + productId;

        postJson("/api/danh-muc", json(
                "maDanhMuc", categoryId,
                "tenDanhMuc", "SmokeCategory" + categoryId))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true));

        postJson("/api/san-pham", json(
                "maSP", productId,
                "tenSP", productName,
                "maDanhMuc", categoryId,
                "donViTinh", "Hop"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.maSP").value(productId));

        mockMvc.perform(get("/api/san-pham")
                        .param("keyword", productName)
                        .param("maDanhMuc", categoryId)
                        .param("donViTinh", "hop")
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].maSP").value(productId));

        mockMvc.perform(get("/api/san-pham/{maSP}", productId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.tenSP").value(productName));

        postJson(put("/api/san-pham/{maSP}", productId), json(
                "maSP", productId,
                "tenSP", "Updated" + productId,
                "maDanhMuc", categoryId,
                "donViTinh", "Chai"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.donViTinh").value("Chai"));

        mockMvc.perform(delete("/api/san-pham/{maSP}", productId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", adminSession()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));

        mockMvc.perform(delete("/api/danh-muc/{maDanhMuc}", categoryId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", adminSession()))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/san-pham/{maSP}", productId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isNotFound());
    }

    @Test
    void categoryApiSupportsCrudAndKeywordSearch() throws Exception {
        String categoryId = testId();
        String categoryName = "SmokeCategory" + categoryId;

        postJson("/api/danh-muc", json(
                "maDanhMuc", categoryId,
                "tenDanhMuc", categoryName))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.maDanhMuc").value(categoryId));

        mockMvc.perform(get("/api/danh-muc").param("keyword", categoryName)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].maDanhMuc").value(categoryId));

        postJson(put("/api/danh-muc/{maDanhMuc}", categoryId), json(
                "maDanhMuc", categoryId,
                "tenDanhMuc", "Updated" + categoryId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.tenDanhMuc").value("Updated" + categoryId));

        mockMvc.perform(get("/api/danh-muc/{maDanhMuc}", categoryId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk());

        mockMvc.perform(delete("/api/danh-muc/{maDanhMuc}", categoryId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", adminSession()))
                .andExpect(status().isOk());
    }

    @Test
    void supplierApiSupportsCrudAndKeywordSearch() throws Exception {
        String supplierId = testId();
        String supplierName = "SmokeSupplier" + supplierId;

        postJson("/api/nha-cung-cap", json(
                "maNCC", supplierId,
                "tenNCC", supplierName,
                "soDienThoai", "0900000000",
                "diaChi", "Test address"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.maNCC").value(supplierId));

        mockMvc.perform(get("/api/nha-cung-cap").param("keyword", supplierName)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].maNCC").value(supplierId));

        postJson(put("/api/nha-cung-cap/{maNCC}", supplierId), json(
                "maNCC", supplierId,
                "tenNCC", "Updated" + supplierId,
                "soDienThoai", "0911111111",
                "diaChi", "Updated address"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.tenNCC").value("Updated" + supplierId));

        mockMvc.perform(get("/api/nha-cung-cap/{maNCC}", supplierId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/nha-cung-cap/{maNCC}/ngung-hoat-dong", supplierId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", adminSession()))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/nha-cung-cap/{maNCC}", supplierId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.trangThai").value("Ngừng hoạt động"));

        mockMvc.perform(delete("/api/nha-cung-cap/{maNCC}", supplierId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", adminSession()))
                .andExpect(status().isOk());
    }

    @Test
    void customerApiSupportsCrudAndKeywordSearch() throws Exception {
        String customerId = testId();
        String customerName = "SmokeCustomer" + customerId;

        postJson("/api/khach-hang", json(
                "maKH", customerId,
                "hoTen", customerName,
                "soDienThoai", "0922222222",
                "email", customerId.toLowerCase() + "@example.com",
                "diaChi", "Test address"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.maKH").value(customerId));

        mockMvc.perform(get("/api/khach-hang").param("keyword", customerName)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].maKH").value(customerId));

        postJson(put("/api/khach-hang/{maKH}", customerId), json(
                "maKH", customerId,
                "hoTen", "Updated" + customerId,
                "soDienThoai", "0933333333",
                "email", customerId.toLowerCase() + "@example.com",
                "diaChi", "Updated address"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.hoTen").value("Updated" + customerId));

        mockMvc.perform(get("/api/khach-hang/{maKH}", customerId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01")))
                .andExpect(status().isOk());

        mockMvc.perform(delete("/api/khach-hang/{maKH}", customerId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", adminSession()))
                .andExpect(status().isOk());
    }

    @Test
    void branchManagerCanViewSharedCatalogButCannotChangeItOrManageAccounts() throws Exception {
        mockMvc.perform(get("/api/san-pham")
                        .with(SecurityMockMvcRequestPostProcessors.user("manager").roles("VT02"))
                        .sessionAttr("AUTH_USER", AuthUserResponse.builder()
                                .tenDangNhap("manager")
                                .maNV("NV02")
                                .maVaiTro("VT02")
                                .maChiNhanh("CN01")
                                .build()))
                .andExpect(status().isOk());

        AuthUserResponse branchManager = AuthUserResponse.builder()
                .tenDangNhap("manager")
                .maNV("NV02")
                .maVaiTro("VT02")
                .maChiNhanh("CN01")
                .build();
        mockMvc.perform(get("/api/auth/tai-khoan")
                        .with(SecurityMockMvcRequestPostProcessors.user("manager").roles("VT02"))
                        .sessionAttr("AUTH_USER", branchManager))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/auth/vai-tro")
                        .with(SecurityMockMvcRequestPostProcessors.user("manager").roles("VT02"))
                        .sessionAttr("AUTH_USER", branchManager))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/auth/nhan-vien")
                        .with(SecurityMockMvcRequestPostProcessors.user("manager").roles("VT02"))
                        .sessionAttr("AUTH_USER", branchManager))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/san-pham")
                        .with(SecurityMockMvcRequestPostProcessors.user("manager").roles("VT02"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"maSP\":\"NOPE\",\"tenSP\":\"Nope\",\"maDanhMuc\":\"NOPE\"}"))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/auth/tai-khoan")
                        .with(SecurityMockMvcRequestPostProcessors.user("manager").roles("VT02"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isForbidden());
    }

    @Test
    void creatingBranchAlsoCreatesItsWarehouseAndRejectsSecondWarehouse() throws Exception {
        String branchId = testId();
        String warehouseId = "K" + branchId;
        AuthUserResponse admin = AuthUserResponse.builder()
                .tenDangNhap("api-test")
                .maNV("NV01")
                .maVaiTro("VT01")
                .build();

        mockMvc.perform(post("/api/chi-nhanh")
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", admin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"maChiNhanh\":\"" + branchId + "\","
                                + "\"tenChiNhanh\":\"SmokeBranch" + branchId + "\","
                                + "\"diaChi\":\"Test address\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.maChiNhanh").value(branchId));

        mockMvc.perform(get("/api/kho/{maKho}", warehouseId)
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .sessionAttr("AUTH_USER", admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.MaChiNhanh").value(branchId));

        mockMvc.perform(post("/api/kho")
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", admin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"maKho\":\"X" + branchId + "\",\"tenKho\":\"Second warehouse\","
                                + "\"loaiKho\":\"Kho chi nhánh\",\"maChiNhanh\":\"" + branchId + "\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void creatingSecondCentralWarehouseIsRejected() throws Exception {
        AuthUserResponse admin = AuthUserResponse.builder()
                .tenDangNhap("api-test")
                .maNV("NV01")
                .maVaiTro("VT01")
                .build();

        mockMvc.perform(post("/api/kho")
                        .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                        .with(SecurityMockMvcRequestPostProcessors.csrf())
                        .sessionAttr("AUTH_USER", admin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"maKho\":\"" + testId() + "\",\"tenKho\":\"Second central warehouse\","
                                + "\"loaiKho\":\"Tổng kho\"}"))
                .andExpect(status().isBadRequest());
    }

    private AuthUserResponse adminSession() {
        return AuthUserResponse.builder()
                .tenDangNhap("api-test")
                .maNV("NV01")
                .maVaiTro("VT01")
                .build();
    }

    private ResultActions postJson(String url, String body) throws Exception {
        return postJson(post(url), body);
    }

    private ResultActions postJson(org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder request,
                                   String body) throws Exception {
        return mockMvc.perform(request
                .with(SecurityMockMvcRequestPostProcessors.user("api-test").roles("VT01"))
                .with(SecurityMockMvcRequestPostProcessors.csrf())
                .sessionAttr("AUTH_USER", adminSession())
                .contentType(MediaType.APPLICATION_JSON)
                .content(body));
    }

    private String json(String... fields) {
        StringJoiner json = new StringJoiner(",", "{", "}");
        for (int index = 0; index < fields.length; index += 2) {
            json.add("\"" + fields[index] + "\":\"" + fields[index + 1] + "\"");
        }
        return json.toString();
    }

    private String testId() {
        return "TST" + UUID.randomUUID().toString().replace("-", "").substring(0, 12);
    }
}
