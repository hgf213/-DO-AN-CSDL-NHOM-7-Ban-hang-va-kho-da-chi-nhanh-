package com.qlbh.backend.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class SanPhamRequest {
    @NotBlank(message = "Mã sản phẩm không được để trống")
    @Size(max = 20, message = "Mã sản phẩm tối đa 20 ký tự")
    private String maSP;

    @NotBlank(message = "Tên sản phẩm không được để trống")
    @Size(max = 255, message = "Tên sản phẩm tối đa 255 ký tự")
    private String tenSP;

    @NotBlank(message = "Danh mục không được để trống")
    @Size(max = 20, message = "Mã danh mục tối đa 20 ký tự")
    private String maDanhMuc;

    @Size(max = 50, message = "Đơn vị tính tối đa 50 ký tự")
    private String donViTinh;
}
