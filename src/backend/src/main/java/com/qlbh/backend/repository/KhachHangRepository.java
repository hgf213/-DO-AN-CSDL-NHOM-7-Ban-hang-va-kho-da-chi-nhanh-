package com.qlbh.backend.repository;

import com.qlbh.backend.entity.KhachHang;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface KhachHangRepository extends JpaRepository<KhachHang, String> {

    @Query("""
            select k from KhachHang k
            where :keyword is null
               or lower(k.maKH) like lower(concat('%', :keyword, '%'))
               or lower(k.hoTen) like lower(concat('%', :keyword, '%'))
               or lower(k.soDienThoai) like lower(concat('%', :keyword, '%'))
               or lower(k.email) like lower(concat('%', :keyword, '%'))
            order by k.hoTen
            """)
    List<KhachHang> search(@Param("keyword") String keyword);
}
