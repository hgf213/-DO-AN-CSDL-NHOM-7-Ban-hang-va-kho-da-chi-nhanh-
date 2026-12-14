package com.qlbh.backend.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class TaiKhoanRequest {
    @NotBlank(message = "Tên đăng nhập không được để trống")
    private String tenDangNhap;

    private String matKhau;

    @NotBlank(message = "Mã nhân viên không được để trống")
    private String maNV;

    private String trangThaiHoatDong;
}
