package com.qlbh.backend.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class VaiTroRequest {
    @NotBlank(message = "Mã vai trò không được để trống")
    private String maVaiTro;

    @NotBlank(message = "Tên vai trò không được để trống")
    private String tenVaiTro;
}
