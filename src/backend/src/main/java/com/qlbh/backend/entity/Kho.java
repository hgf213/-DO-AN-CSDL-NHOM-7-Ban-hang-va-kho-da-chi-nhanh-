package com.qlbh.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "KHO")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class Kho {

    @Id
    @Column(name = "MaKho", length = 20, nullable = false)
    private String maKho;

    @Column(name = "TenKho", columnDefinition = "NVARCHAR(200)", nullable = false)
    private String tenKho;

    @Column(name = "LoaiKho", columnDefinition = "NVARCHAR(50)", nullable = false)
    private String loaiKho;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "MaChiNhanh", unique = true)
    private ChiNhanh chiNhanh;

    @Column(name = "DiaChiKho", columnDefinition = "NVARCHAR(500)")
    private String diaChiKho;

    @Column(name = "TrangThai", columnDefinition = "NVARCHAR(50)")
    private String trangThai;
}
