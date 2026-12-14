package com.qlbh.backend.service;

import com.qlbh.backend.dto.ChiNhanhRequest;
import com.qlbh.backend.entity.ChiNhanh;
import com.qlbh.backend.repository.ChiNhanhRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.transaction.annotation.Transactional;
import com.qlbh.backend.dto.AuthUserResponse;
import jakarta.servlet.http.HttpServletRequest;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class ChiNhanhService {

    private final ChiNhanhRepository chiNhanhRepository;
    private final HttpServletRequest request;
    private final JdbcTemplate jdbcTemplate;

    public List<ChiNhanh> getAll() {
        AuthUserResponse user = getCurrentUser();
        if (isGlobalAdmin(user)) {
            return chiNhanhRepository.findAll();
        }
        if (user.getMaChiNhanh() == null) {
            throw new org.springframework.security.access.AccessDeniedException("Tài khoản chưa được gán chi nhánh");
        }
        return chiNhanhRepository.findById(user.getMaChiNhanh())
                .map(List::of)
                .orElse(List.of());
    }

    public ChiNhanh getById(String maChiNhanh) {
        ChiNhanh chiNhanh = chiNhanhRepository.findById(maChiNhanh)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy chi nhánh: " + maChiNhanh));
        AuthUserResponse user = getCurrentUser();
        if (!isGlobalAdmin(user) && !maChiNhanh.equals(user.getMaChiNhanh())) {
            throw new org.springframework.security.access.AccessDeniedException("Không được truy cập chi nhánh này");
        }
        return chiNhanh;
    }

    @Transactional
    public ChiNhanh create(ChiNhanhRequest req) {
        requireBranchManagement();
        if (req.getMaChiNhanh() == null || req.getMaChiNhanh().isBlank()) {
            throw new IllegalArgumentException("Mã chi nhánh không được để trống");
        }
        String branchId = req.getMaChiNhanh().trim();
        if (branchId.length() > 19) {
            throw new IllegalArgumentException(
                    "Mã chi nhánh tối đa 19 ký tự để tạo mã kho tương ứng");
        }
        if (req.getTenChiNhanh() == null || req.getTenChiNhanh().isBlank()) {
            throw new IllegalArgumentException("Tên chi nhánh không được để trống");
        }
        String branchName = req.getTenChiNhanh().trim();
        String warehouseName = "Kho " + branchName;
        if (warehouseName.length() > 200) {
            throw new IllegalArgumentException("Tên chi nhánh quá dài để tạo tên kho tương ứng");
        }
        String warehouseId = "K" + branchId;
        if (chiNhanhRepository.existsById(branchId)) {
            throw new IllegalArgumentException("Mã chi nhánh đã tồn tại: " + branchId);
        }
        if (jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ?", Integer.class, warehouseId) > 0) {
            throw new IllegalArgumentException("Mã kho được tạo tự động đã tồn tại: " + warehouseId);
        }
        String status = status(req.getTrangThai(), "Đang hoạt động");
        ChiNhanh entity = ChiNhanh.builder()
                .maChiNhanh(branchId)
                .tenChiNhanh(branchName)
                .diaChi(req.getDiaChi())
                .trangThai(status)
                .build();
        ChiNhanh created = chiNhanhRepository.saveAndFlush(entity);
        jdbcTemplate.update(
                "INSERT INTO dbo.KHO (MaKho, TenKho, LoaiKho, MaChiNhanh, DiaChiKho, TrangThai) "
                        + "VALUES (?, ?, N'Kho chi nhánh', ?, ?, ?)",
                warehouseId, warehouseName, branchId, req.getDiaChi(), status);
        return created;
    }

    @Transactional
    public ChiNhanh update(String maChiNhanh, ChiNhanhRequest req) {
        requireBranchManagement();
        ChiNhanh current = getById(maChiNhanh);
        current.setTenChiNhanh(req.getTenChiNhanh().trim());
        current.setDiaChi(req.getDiaChi());
        current.setTrangThai(status(req.getTrangThai(), current.getTrangThai()));
        ChiNhanh updated = chiNhanhRepository.save(current);
        syncWarehouseStatus(maChiNhanh, updated.getTrangThai());
        return updated;
    }

    @Transactional
    public void disable(String maChiNhanh) {
        requireBranchManagement();
        ChiNhanh current = getById(maChiNhanh);
        current.setTrangThai("Ngừng hoạt động");
        chiNhanhRepository.save(current);
        syncWarehouseStatus(maChiNhanh, "Ngừng hoạt động");
    }

    private void syncWarehouseStatus(String maChiNhanh, String status) {
        int updated = jdbcTemplate.update(
                "UPDATE dbo.KHO SET TrangThai = ? WHERE MaChiNhanh = ?", status, maChiNhanh);
        if (updated != 1) {
            throw new NoSuchElementException("Chi nhánh chưa được gán kho: " + maChiNhanh);
        }
    }

    private String status(String requestedStatus, String defaultStatus) {
        String value = requestedStatus == null || requestedStatus.isBlank()
                ? defaultStatus : requestedStatus.trim();
        if (!List.of("Đang hoạt động", "Ngừng hoạt động").contains(value)) {
            throw new IllegalArgumentException("Trạng thái chi nhánh không hợp lệ");
        }
        return value;
    }

    private void requireBranchManagement() {
        AuthUserResponse user = getCurrentUser();
        if (!isGlobalAdmin(user)) {
            throw new AccessDeniedException("Vai trò không được quản lý chi nhánh");
        }
    }

    private AuthUserResponse getCurrentUser() {
        var session = request.getSession(false);
        if (session == null) throw new AccessDeniedException("Chưa đăng nhập");
        AuthUserResponse user = (AuthUserResponse) session.getAttribute("AUTH_USER");
        if (user == null) throw new AccessDeniedException("Phiên đăng nhập không hợp lệ");
        return user;
    }

    private boolean isGlobalAdmin(AuthUserResponse user) {
        String roleCode = user.getMaVaiTro() == null ? "" : user.getMaVaiTro().toUpperCase();
        String roleName = user.getTenVaiTro() == null ? "" : user.getTenVaiTro().toLowerCase();
        return "ADMIN".equals(roleCode) || "VT01".equals(roleCode)
                || roleName.contains("quản trị") || roleName.contains("admin")
                || roleName.contains("giám đốc");
    }
}
