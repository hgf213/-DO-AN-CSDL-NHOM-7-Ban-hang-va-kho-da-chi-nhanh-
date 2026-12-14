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

import java.time.LocalDateTime;

@Entity
@Table(name = "TAI_KHOAN")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TaiKhoan {

    @Id
    @Column(name = "TenDangNhap", length = 50, nullable = false)
    private String tenDangNhap;

    @Column(name = "MatKhau", length = 255, nullable = false)
    private String matKhau;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "MaNV", unique = true, nullable = false)
    private NhanVien nhanVien;

    @Column(name = "TrangThaiHoatDong", columnDefinition = "NVARCHAR(50)")
    private String trangThaiHoatDong;

    @Column(name = "SoLanDangNhapSai")
    private Integer soLanDangNhapSai;

    @Column(name = "SoLanSaiSauMoKhoa")
    private Integer soLanSaiSauMoKhoa;

    @Column(name = "ThoiDiemKhoa")
    private LocalDateTime thoiDiemKhoa;
}
