package com.qlbh.backend.service;

import com.qlbh.backend.dto.NhanVienRequest;
import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.entity.ChiNhanh;
import com.qlbh.backend.entity.Kho;
import com.qlbh.backend.entity.NhanVien;
import com.qlbh.backend.entity.VaiTro;
import com.qlbh.backend.repository.ChiNhanhRepository;
import com.qlbh.backend.repository.KhoRepository;
import com.qlbh.backend.repository.NhanVienRepository;
import com.qlbh.backend.repository.VaiTroRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class NhanVienService {
    private final NhanVienRepository nhanVienRepository;
    private final VaiTroRepository vaiTroRepository;
    private final ChiNhanhRepository chiNhanhRepository;
    private final KhoRepository khoRepository;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<NhanVien> getAll() {
        AuthUserResponse user = support.currentUser();
        support.requireAnyRole("VT01", "VT02");
        if (support.isGlobalAdmin(user)) {
            return nhanVienRepository.findAll();
        }
        return nhanVienRepository.findAll().stream()
                .filter(employee -> support.belongsToBranchEmployee(employee, user.getMaChiNhanh()))
                .toList();
    }

    @Transactional
    public NhanVien create(NhanVienRequest req) {
        support.requireAnyRole("VT01", "VT02");
        support.requireText(req.getMaNV(), "Mã nhân viên", 20);
        support.requireText(req.getMaVaiTro(), "Vai trò", 20);
        if (nhanVienRepository.existsById(req.getMaNV().trim())) {
            throw new IllegalArgumentException("Mã nhân viên đã tồn tại: " + req.getMaNV());
        }
        AuthUserResponse user = support.currentUser();
        String roleCode = req.getMaVaiTro().trim();
        support.requireEmployeeRoleAllowedForCurrentUser(roleCode);
        EmployeeLocation location = resolveLocation(
                roleCode, req.getMaChiNhanh(), req.getMaKho(), user, null);
        requireUniqueBranchManager(roleCode,
                location.branch() == null ? null : location.branch().getMaChiNhanh(), null);
        VaiTro vaiTro = vaiTroRepository.findById(roleCode)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy vai trò: " + req.getMaVaiTro()));
        NhanVien.NhanVienBuilder builder = NhanVien.builder()
                .maNV(req.getMaNV().trim())
                .hoTen(req.getHoTen().trim())
                .vaiTro(vaiTro);
        applyLocation(builder, location);
        return nhanVienRepository.save(builder.build());
    }

    @Transactional
    public NhanVien update(String maNV, NhanVienRequest req) {
        NhanVien nv = nhanVienRepository.findById(maNV)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy nhân viên: " + maNV));
        support.requireAnyRole("VT01", "VT02");
        support.requireSameBranchEmployee(nv);
        support.requireText(req.getMaVaiTro(), "Vai trò", 20);
        AuthUserResponse user = support.currentUser();
        String roleCode = req.getMaVaiTro().trim();
        support.requireEmployeeRoleAllowedForCurrentUser(nv.getVaiTro().getMaVaiTro());
        support.requireEmployeeRoleAllowedForCurrentUser(roleCode);
        EmployeeLocation location = resolveLocation(
                roleCode, req.getMaChiNhanh(), req.getMaKho(), user, nv);
        requireUniqueBranchManager(roleCode,
                location.branch() == null ? null : location.branch().getMaChiNhanh(), nv.getMaNV());
        nv.setHoTen(req.getHoTen().trim());
        VaiTro vaiTro = vaiTroRepository.findById(roleCode)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy vai trò: " + req.getMaVaiTro()));
        nv.setVaiTro(vaiTro);
        nv.setChiNhanh(location.branch());
        nv.setKho(location.warehouse());
        return nhanVienRepository.save(nv);
    }

    @Transactional
    public void delete(String maNV) {
        NhanVien employee = nhanVienRepository.findById(maNV)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy nhân viên: " + maNV));
        support.requireAnyRole("VT01", "VT02");
        support.requireSameBranchEmployee(employee);
        support.requireEmployeeRoleAllowedForCurrentUser(employee.getVaiTro().getMaVaiTro());
        nhanVienRepository.delete(employee);
    }

    private EmployeeLocation resolveLocation(
            String roleCode, String requestedBranch, String requestedWarehouse,
            AuthUserResponse user, NhanVien existingEmployee) {
        String branchId = normalize(requestedBranch);
        String warehouseId = normalize(requestedWarehouse);
        boolean globalAdmin = support.isGlobalAdmin(user);

        if (!globalAdmin) {
            if (branchId != null && !branchId.equals(user.getMaChiNhanh())) {
                throw new org.springframework.security.access.AccessDeniedException(
                        "Không được gán nhân viên sang chi nhánh khác");
            }
            if ("VT03".equals(roleCode)) {
                if (warehouseId != null) {
                    throw new IllegalArgumentException("Nhân viên bán hàng không được gán kho");
                }
                branchId = user.getMaChiNhanh();
            } else if ("VT04".equals(roleCode)) {
                if (branchId != null) {
                    throw new IllegalArgumentException("Nhân viên kho không được gán trực tiếp chi nhánh");
                }
                if (warehouseId == null && existingEmployee != null
                        && existingEmployee.getKho() != null) {
                    warehouseId = existingEmployee.getKho().getMaKho();
                }
                if (warehouseId == null) {
                    throw new IllegalArgumentException("Nhân viên kho phải được phân công kho thuộc chi nhánh");
                }
                support.requireWarehouseAccess(warehouseId);
            }
        } else if (existingEmployee != null) {
            if (requestedBranch == null) {
                branchId = existingEmployee.getChiNhanh() == null
                        ? null : existingEmployee.getChiNhanh().getMaChiNhanh();
            }
            if (requestedWarehouse == null) {
                warehouseId = existingEmployee.getKho() == null
                        ? null : existingEmployee.getKho().getMaKho();
            }
        }

        validateLocationForRole(roleCode, branchId, warehouseId);
        String resolvedBranchId = branchId;
        String resolvedWarehouseId = warehouseId;
        ChiNhanh branch = resolvedBranchId == null ? null : chiNhanhRepository.findById(resolvedBranchId)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy chi nhánh: " + resolvedBranchId));
        Kho warehouse = resolvedWarehouseId == null ? null : khoRepository.findById(resolvedWarehouseId)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy kho: " + resolvedWarehouseId));
        return new EmployeeLocation(branch, warehouse);
    }

    private void validateLocationForRole(String roleCode, String branchId, String warehouseId) {
        boolean valid = switch (roleCode) {
            case "VT01" -> branchId == null && warehouseId == null;
            case "VT02", "VT03" -> branchId != null && warehouseId == null;
            case "VT04" -> branchId == null && warehouseId != null;
            default -> false;
        };
        if (!valid) {
            throw new IllegalArgumentException("Phân công chi nhánh hoặc kho không phù hợp với vai trò");
        }
    }

    private void requireUniqueBranchManager(String roleCode, String branchId, String currentEmployeeId) {
        if (!"VT02".equals(roleCode)) {
            return;
        }
        String sql = "SELECT COUNT(*) FROM dbo.NHAN_VIEN WHERE MaVaiTro = 'VT02' AND MaChiNhanh = ?";
        if (currentEmployeeId != null) {
            sql += " AND MaNV <> ?";
        }
        Object[] args = currentEmployeeId == null
                ? new Object[]{branchId}
                : new Object[]{branchId, currentEmployeeId};
        if (support.exists(sql, args)) {
            throw new IllegalArgumentException("Chi nhánh đã có Quản lý chi nhánh");
        }
    }

    private void applyLocation(NhanVien.NhanVienBuilder builder, EmployeeLocation location) {
        builder.chiNhanh(location.branch()).kho(location.warehouse());
    }

    private String normalize(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }

    private record EmployeeLocation(ChiNhanh branch, Kho warehouse) {
    }
}
