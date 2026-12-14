package com.qlbh.backend.repository;

import com.qlbh.backend.entity.NhanVien;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface NhanVienRepository extends JpaRepository<NhanVien, String> {
    @EntityGraph(attributePaths = {"vaiTro", "chiNhanh", "kho"})
    @Override
    java.util.List<NhanVien> findAll();

    List<NhanVien> findByChiNhanh_MaChiNhanh(String maChiNhanh);
    List<NhanVien> findByVaiTro_MaVaiTro(String maVaiTro);
}
