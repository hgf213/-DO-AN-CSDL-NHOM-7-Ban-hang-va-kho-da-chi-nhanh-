package com.qlbh.backend.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AuthUserResponse {
    private String tenDangNhap;
    private String maNV;
    private String hoTen;
    private String maVaiTro;
    private String tenVaiTro;
    private String maChiNhanh;
    private String maKho;
    private String trangThaiHoatDong;
}
