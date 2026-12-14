package com.qlbh.backend.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class NhanVienRequest {
    @NotBlank(message = "Mã nhân viên không được để trống")
    private String maNV;

    @NotBlank(message = "Họ tên không được để trống")
    private String hoTen;

    @NotBlank(message = "Vai trò không được để trống")
    private String maVaiTro;

    private String maChiNhanh;
    private String maKho;
}
