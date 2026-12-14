package com.qlbh.backend.repository;

import com.qlbh.backend.entity.Kho;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface KhoRepository extends JpaRepository<Kho, String> {
    Optional<Kho> findByChiNhanh_MaChiNhanh(String maChiNhanh);
    Optional<Kho> findFirstByLoaiKho(String loaiKho);
}
