package com.qlbh.backend.repository;

import com.qlbh.backend.entity.DanhMuc;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface DanhMucRepository extends JpaRepository<DanhMuc, String> {

    @Query("""
            select d from DanhMuc d
            where :keyword is null
               or lower(d.maDanhMuc) like lower(concat('%', :keyword, '%'))
               or lower(d.tenDanhMuc) like lower(concat('%', :keyword, '%'))
            order by d.tenDanhMuc
            """)
    List<DanhMuc> search(@Param("keyword") String keyword);
}
