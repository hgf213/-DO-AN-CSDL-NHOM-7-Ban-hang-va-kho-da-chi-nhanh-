package com.qlbh.backend.controller;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.cookie;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@DirtiesContext(classMode = DirtiesContext.ClassMode.BEFORE_CLASS)
class SwaggerDocumentationTest {

    @Autowired
    private MockMvc mockMvc;

    @Test
    void openApiDocumentIsPublicAndListsApplicationEndpoints() throws Exception {
        mockMvc.perform(get("/v3/api-docs"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.info.title").value("Quản lý bán hàng đa chi nhánh API"))
                .andExpect(jsonPath("$.paths['/api/auth/login'].post").exists())
                .andExpect(jsonPath("$.paths['/api/auth/csrf'].get").exists())
                .andExpect(jsonPath("$.paths['/api/san-pham'].get").exists())
                .andExpect(jsonPath("$.paths['/api/danh-muc'].get").exists())
                .andExpect(jsonPath("$.paths['/api/nha-cung-cap'].get").exists())
                .andExpect(jsonPath("$.paths['/api/khach-hang'].get").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-nhap'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-nhap/{maPN}/thuc-nhan'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-nhap/{maPN}/thuc-nhan'].post.description")
                        .value(org.hamcrest.Matchers.containsString("Chỉ nhân viên kho VT04")))
                .andExpect(jsonPath("$.paths['/api/phieu-nhap/{maPN}/phe-duyet'].post").exists())
                .andExpect(jsonPath("$.paths['/api/hoa-don'].get").exists())
                .andExpect(jsonPath("$.paths['/api/hoa-don'].post").exists())
                .andExpect(jsonPath("$.paths['/api/hoa-don/{maHD}/thanh-toan']").doesNotExist())
                .andExpect(jsonPath("$.paths['/api/phieu-chuyen'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-chuyen/{maPC}/duyet'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-chuyen/{maPC}/xac-nhan-xuat'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-chuyen/{maPC}/xac-nhan-nhan'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-tra-hang'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-tra-hang'].post.description")
                        .value(org.hamcrest.Matchers.containsString("không hoàn tiền")))
                .andExpect(jsonPath("$.paths['/api/phieu-tra-hang/{maPTH}/xac-nhan'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-tra-hang/{maPTH}/hoan-tat'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-kiem-ke'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-kiem-ke/{maPKK}/ghi-nhan'].post").exists())
                .andExpect(jsonPath("$.paths['/api/phieu-kiem-ke/{maPKK}/phe-duyet'].post").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/doanh-thu'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/san-pham-ban-chay'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/nhap-xuat-ton'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/chi-nhanh'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/canh-bao-ton-kho'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/ton-kho-sp'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/view/san-pham-ban-chay'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/sp/doanh-thu-chi-nhanh'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/sp/san-pham-ban-chay'].get").exists())
                .andExpect(jsonPath("$.paths['/api/thong-ke/sp/nhap-xuat-ton'].get").exists())
                .andExpect(jsonPath("$.paths['/api/lich-su-gia-ban'].get").exists())
                .andExpect(jsonPath("$.paths['/api/lich-su-gia-ban'].post").exists())
                .andExpect(jsonPath("$.paths['/api/khuyen-mai'].get").exists())
                .andExpect(jsonPath("$.paths['/api/khuyen-mai'].post").exists())
                .andExpect(jsonPath("$.paths['/api/kho'].get").exists())
                .andExpect(jsonPath("$.paths['/api/ton-kho'].get").exists())
                .andExpect(jsonPath("$.paths['/api/hang-huy'].post").exists());
    }

    @Test
    void swaggerUiIsPublic() throws Exception {
        mockMvc.perform(get("/swagger-ui.html"))
                .andExpect(status().is3xxRedirection());
    }

    @Test
    void csrfTokenEndpointIsPublic() throws Exception {
        mockMvc.perform(get("/api/auth/csrf"))
                .andExpect(status().isOk())
                .andExpect(cookie().exists("XSRF-TOKEN"))
                .andExpect(jsonPath("$.data").isNotEmpty());
    }

    @Test
    void stateChangingRequestsRequireCsrfToken() throws Exception {
        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isForbidden());
    }
}
