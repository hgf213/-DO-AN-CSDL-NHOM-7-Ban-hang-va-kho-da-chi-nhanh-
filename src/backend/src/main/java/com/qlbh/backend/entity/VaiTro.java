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
@Table(name = "VAI_TRO")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class VaiTro {

    @Id
    @Column(name = "MaVaiTro", length = 20, nullable = false)
    private String maVaiTro;

    @Column(name = "TenVaiTro", columnDefinition = "NVARCHAR(100)", nullable = false)
    private String tenVaiTro;
}
