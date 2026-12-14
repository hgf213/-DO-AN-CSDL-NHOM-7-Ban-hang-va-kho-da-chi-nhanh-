package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Service
@RequiredArgsConstructor
public class TonKhoService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String maKho, String maSP, String trangThaiHang) {
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.TON_KHO WHERE 1=1");
        List<Object> args = new ArrayList<>();
        AuthUserResponse user = support.currentUser();
        support.requireAnyRole("VT01", "VT02", "VT03", "VT04");
        if (maKho != null && !maKho.isBlank()) {
            support.requireWarehouseReadAccess(maKho.trim());
            sql.append(" AND MaKho = ?");
            args.add(maKho.trim());
        } else if (!support.isGlobalAdmin(user)) {
            if (support.hasRole(user, "VT02") || support.hasRole(user, "VT03")) {
                sql.append(" AND MaKho IN (SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?)");
                args.add(user.getMaChiNhanh());
            } else {
                support.requireWarehouseAccess(user.getMaKho());
                sql.append(" AND MaKho = ?");
                args.add(user.getMaKho());
            }
        }
        if (maSP != null && !maSP.isBlank()) {
            support.requireProduct(maSP.trim());
            sql.append(" AND MaSP = ?");
            args.add(maSP.trim());
        }
        if (trangThaiHang != null && !trangThaiHang.isBlank()) {
            sql.append(" AND TrangThaiHang = ?");
            args.add(trangThaiHang.trim());
        }
        sql.append(" ORDER BY MaKho, MaSP, TrangThaiHang");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }
}
