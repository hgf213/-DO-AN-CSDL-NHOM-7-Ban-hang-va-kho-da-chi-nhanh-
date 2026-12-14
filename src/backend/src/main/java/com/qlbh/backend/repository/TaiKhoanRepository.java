package com.qlbh.backend.repository;

import com.qlbh.backend.entity.TaiKhoan;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.List;

public interface TaiKhoanRepository extends JpaRepository<TaiKhoan, String> {
    @Override
    @EntityGraph(attributePaths = {"nhanVien", "nhanVien.vaiTro", "nhanVien.chiNhanh", "nhanVien.kho"})
    java.util.Optional<TaiKhoan> findById(String tenDangNhap);

    @Override
    @EntityGraph(attributePaths = {"nhanVien", "nhanVien.vaiTro", "nhanVien.chiNhanh", "nhanVien.kho"})
    List<TaiKhoan> findAll();

    Optional<TaiKhoan> findByNhanVien_MaNV(String maNV);
}
