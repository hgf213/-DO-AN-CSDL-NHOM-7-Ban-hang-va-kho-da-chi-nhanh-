package com.qlbh.backend.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class ChiNhanhRequest {
    @NotBlank(message = "Mã chi nhánh không được để trống")
    private String maChiNhanh;

    @NotBlank(message = "Tên chi nhánh không được để trống")
    private String tenChiNhanh;

    private String diaChi;
    private String trangThai;
}
