package com.qlbh.backend.config;

import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class OpenApiConfig {

    @Bean
    public OpenAPI apiDocumentation() {
        return new OpenAPI()
                .info(new Info()
                        .title("Quản lý bán hàng đa chi nhánh API")
                        .version("v1")
                        .description("API quản lý bán hàng. Đăng nhập qua POST /api/auth/login; "
                                + "Swagger UI trên cùng domain sẽ gửi cookie phiên cho các request tiếp theo."));
    }
}
