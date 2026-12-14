package com.qlbh.backend.repository;

import com.qlbh.backend.entity.ChiNhanh;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ChiNhanhRepository extends JpaRepository<ChiNhanh, String> {
    List<ChiNhanh> findByTrangThai(String trangThai);
}
