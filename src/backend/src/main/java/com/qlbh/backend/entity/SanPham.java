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
@Table(name = "SAN_PHAM")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SanPham {

    @Id
    @Column(name = "MaSP", length = 20, nullable = false)
    private String maSP;

    @Column(name = "TenSP", columnDefinition = "NVARCHAR(255)", nullable = false)
    private String tenSP;

    @Column(name = "MaDanhMuc", length = 20, nullable = false)
    private String maDanhMuc;

    @Column(name = "DonViTinh", columnDefinition = "NVARCHAR(50)")
    private String donViTinh;
}
