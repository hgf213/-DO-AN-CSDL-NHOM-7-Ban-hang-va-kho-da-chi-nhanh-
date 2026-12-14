package com.qlbh.backend.repository;

import com.qlbh.backend.entity.NhaCungCap;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface NhaCungCapRepository extends JpaRepository<NhaCungCap, String> {

    @Query("""
            select n from NhaCungCap n
            where :keyword is null
               or lower(n.maNCC) like lower(concat('%', :keyword, '%'))
               or lower(n.tenNCC) like lower(concat('%', :keyword, '%'))
               or lower(n.soDienThoai) like lower(concat('%', :keyword, '%'))
            order by n.tenNCC
            """)
    List<NhaCungCap> search(@Param("keyword") String keyword);
}
