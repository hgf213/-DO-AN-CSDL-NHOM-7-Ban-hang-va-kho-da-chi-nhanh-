package com.qlbh.backend.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class NhaCungCapRequest {
    @NotBlank(message = "Mã nhà cung cấp không được để trống")
    @Size(max = 20, message = "Mã nhà cung cấp tối đa 20 ký tự")
    private String maNCC;

    @NotBlank(message = "Tên nhà cung cấp không được để trống")
    @Size(max = 255, message = "Tên nhà cung cấp tối đa 255 ký tự")
    private String tenNCC;

    @Size(max = 20, message = "Số điện thoại tối đa 20 ký tự")
    private String soDienThoai;

    @Size(max = 500, message = "Địa chỉ tối đa 500 ký tự")
    private String diaChi;

    @Size(max = 50, message = "Trạng thái nhà cung cấp tối đa 50 ký tự")
    private String trangThai;
}
