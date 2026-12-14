package com.qlbh.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "DANH_MUC")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DanhMuc {

    @Id
    @Column(name = "MaDanhMuc", length = 20, nullable = false)
    private String maDanhMuc;

    @Column(name = "TenDanhMuc", columnDefinition = "NVARCHAR(200)", nullable = false)
    private String tenDanhMuc;
}
