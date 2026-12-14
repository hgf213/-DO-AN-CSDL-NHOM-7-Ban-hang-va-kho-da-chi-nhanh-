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
@Table(name = "CHI_NHANH")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ChiNhanh {

    @Id
    @Column(name = "MaChiNhanh", length = 20, nullable = false)
    private String maChiNhanh;

    @Column(name = "TenChiNhanh", columnDefinition = "NVARCHAR(200)", nullable = false)
    private String tenChiNhanh;

    @Column(name = "DiaChi", columnDefinition = "NVARCHAR(500)")
    private String diaChi;

    @Column(name = "TrangThai", columnDefinition = "NVARCHAR(50)")
    private String trangThai;
}
