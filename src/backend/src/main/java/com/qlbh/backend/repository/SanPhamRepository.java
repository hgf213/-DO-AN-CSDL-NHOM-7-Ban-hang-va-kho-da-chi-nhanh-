package com.qlbh.backend.repository;

import com.qlbh.backend.entity.SanPham;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface SanPhamRepository extends JpaRepository<SanPham, String> {

    boolean existsByMaDanhMuc(String maDanhMuc);

    @Query("""
            select s from SanPham s
            where (:keyword is null
                or lower(s.maSP) like lower(concat('%', :keyword, '%'))
                or lower(s.tenSP) like lower(concat('%', :keyword, '%')))
              and (:maDanhMuc is null or s.maDanhMuc = :maDanhMuc)
              and (:donViTinh is null or lower(s.donViTinh) = lower(:donViTinh))
            order by s.tenSP
            """)
    List<SanPham> search(
            @Param("keyword") String keyword,
            @Param("maDanhMuc") String maDanhMuc,
            @Param("donViTinh") String donViTinh);
}
