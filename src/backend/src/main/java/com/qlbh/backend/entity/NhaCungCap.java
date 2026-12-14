package com.qlbh.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "NHA_CUNG_CAP")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class NhaCungCap {

    @Id
    @Column(name = "MaNCC", length = 20, nullable = false)
    private String maNCC;

    @Column(name = "TenNCC", columnDefinition = "NVARCHAR(255)", nullable = false)
    private String tenNCC;

    @Column(name = "SoDienThoai", length = 20)
    private String soDienThoai;

    @Column(name = "DiaChi", columnDefinition = "NVARCHAR(500)")
    private String diaChi;

    @Column(name = "TrangThai", columnDefinition = "NVARCHAR(50)", nullable = false)
    private String trangThai;
}
