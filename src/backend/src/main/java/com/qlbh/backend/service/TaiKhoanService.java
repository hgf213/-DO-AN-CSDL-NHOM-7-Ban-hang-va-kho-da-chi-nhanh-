package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.LoginRequest;
import com.qlbh.backend.dto.TaiKhoanRequest;
import com.qlbh.backend.entity.NhanVien;
import com.qlbh.backend.entity.TaiKhoan;
import com.qlbh.backend.entity.VaiTro;
import com.qlbh.backend.repository.NhanVienRepository;
import com.qlbh.backend.repository.TaiKhoanRepository;
import com.qlbh.backend.repository.VaiTroRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class TaiKhoanService {

    private final TaiKhoanRepository taiKhoanRepository;
    private final NhanVienRepository nhanVienRepository;
    private final VaiTroRepository vaiTroRepository;
    private final PasswordEncoder passwordEncoder;
    private final WorkflowSupport support;

    public List<VaiTro> getAllVaiTro() {
        support.requireAnyRole("VT01", "VT02");
        if (!support.isGlobalAdmin(support.currentUser())) {
            return vaiTroRepository.findAll().stream()
                    .filter(role -> List.of("VT03", "VT04").contains(role.getMaVaiTro()))
                    .toList();
        }
        return vaiTroRepository.findAll();
    }

    @Transactional(readOnly = true)
    public List<NhanVien> getAllNhanVien() {
        return nhanVienServiceEmployees();
    }

    @Transactional(readOnly = true)
    public List<AuthUserResponse> getAllTaiKhoan() {
        support.requireAnyRole("VT01", "VT02");
        AuthUserResponse user = support.currentUser();
        return taiKhoanRepository.findAll().stream()
                .filter(account -> support.isGlobalAdmin(user)
                        || support.belongsToBranchEmployee(account.getNhanVien(), user.getMaChiNhanh()))
                .map(this::toAuthUserResponse)
                .toList();
    }

    @Transactional
    public AuthUserResponse create(TaiKhoanRequest req) {
        support.requireAnyRole("VT01");
        if (taiKhoanRepository.existsById(req.getTenDangNhap().trim())) {
            throw new IllegalArgumentException("Tên đăng nhập đã tồn tại: " + req.getTenDangNhap());
        }
        NhanVien nhanVien = nhanVienRepository.findById(req.getMaNV().trim())
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy nhân viên: " + req.getMaNV()));
        requireAccountEmployeeScope(nhanVien);
        if (req.getMatKhau() == null || req.getMatKhau().isBlank()) {
            throw new IllegalArgumentException("Mật khẩu không được để trống");
        }
        String status = req.getTrangThaiHoatDong() == null || req.getTrangThaiHoatDong().isBlank()
                ? "Đang hoạt động" : req.getTrangThaiHoatDong();
        requireAllowedStatus(status);
        TaiKhoan tk = TaiKhoan.builder()
                .tenDangNhap(req.getTenDangNhap().trim())
                .matKhau(passwordEncoder.encode(req.getMatKhau()))
                .nhanVien(nhanVien)
                .trangThaiHoatDong(status)
                .soLanDangNhapSai(0)
                .soLanSaiSauMoKhoa(0)
                .build();
        return toAuthUserResponse(taiKhoanRepository.save(tk));
    }

    @Transactional
    public AuthUserResponse update(String tenDangNhap, TaiKhoanRequest req) {
        support.requireAnyRole("VT01");
        TaiKhoan tk = taiKhoanRepository.findById(tenDangNhap)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy tài khoản: " + tenDangNhap));
        if (req.getMaNV() != null && !req.getMaNV().isBlank()) {
            NhanVien nhanVien = nhanVienRepository.findById(req.getMaNV().trim())
                    .orElseThrow(() -> new NoSuchElementException("Không tìm thấy nhân viên: " + req.getMaNV()));
            requireAccountEmployeeScope(nhanVien);
            tk.setNhanVien(nhanVien);
        }
        if (req.getMatKhau() != null && !req.getMatKhau().isBlank()) {
            tk.setMatKhau(passwordEncoder.encode(req.getMatKhau()));
        }
        if (req.getTrangThaiHoatDong() != null && !req.getTrangThaiHoatDong().isBlank()) {
            requireAllowedStatus(req.getTrangThaiHoatDong());
            if ("Bị khóa".equals(tk.getTrangThaiHoatDong())
                    && "Đang hoạt động".equals(req.getTrangThaiHoatDong())) {
                tk.setSoLanDangNhapSai(0);
                tk.setSoLanSaiSauMoKhoa(0);
                tk.setThoiDiemKhoa(null);
            }
            tk.setTrangThaiHoatDong(req.getTrangThaiHoatDong());
        }
        return toAuthUserResponse(taiKhoanRepository.save(tk));
    }

    @Transactional
    public void disable(String tenDangNhap) {
        support.requireAnyRole("VT01");
        TaiKhoan tk = taiKhoanRepository.findById(tenDangNhap)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy tài khoản: " + tenDangNhap));
        requireAccountEmployeeScope(tk.getNhanVien());
        tk.setTrangThaiHoatDong("Ngừng hoạt động");
        taiKhoanRepository.save(tk);
    }

    @Transactional(noRollbackFor = IllegalArgumentException.class)
    public AuthUserResponse login(LoginRequest req) {
        TaiKhoan tk = taiKhoanRepository.findById(req.getTenDangNhap().trim())
                .orElseThrow(() -> new NoSuchElementException("Tên đăng nhập không tồn tại"));

        java.time.LocalDateTime now = java.time.LocalDateTime.now();
        if ("Bị khóa".equals(tk.getTrangThaiHoatDong())) {
            if (tk.getThoiDiemKhoa() == null || tk.getThoiDiemKhoa().plusHours(24).isAfter(now)) {
                throw new IllegalArgumentException("Tài khoản đang bị khóa; có thể thử lại sau 24 giờ");
            }
            tk.setTrangThaiHoatDong("Đang hoạt động");
            tk.setSoLanDangNhapSai(0);
            tk.setSoLanSaiSauMoKhoa(0);
        }
        if (!"Đang hoạt động".equals(tk.getTrangThaiHoatDong())) {
            throw new IllegalArgumentException("Tài khoản hiện không ở trạng thái hoạt động: " + tk.getTrangThaiHoatDong());
        }

        boolean unlockedPreviously = tk.getThoiDiemKhoa() != null;
        boolean passwordMatches = tk.getMatKhau().startsWith("$2")
                && passwordEncoder.matches(req.getMatKhau(), tk.getMatKhau());

        if (!passwordMatches) {
            int sai = (tk.getSoLanDangNhapSai() != null ? tk.getSoLanDangNhapSai() : 0) + 1;
            tk.setSoLanDangNhapSai(sai);
            int saiSauMoKhoa = tk.getSoLanSaiSauMoKhoa() == null ? 0 : tk.getSoLanSaiSauMoKhoa();
            if (unlockedPreviously) {
                saiSauMoKhoa++;
                tk.setSoLanSaiSauMoKhoa(saiSauMoKhoa);
            }
            int maxFailures = unlockedPreviously ? 3 : 5;
            boolean shouldLock = unlockedPreviously
                    ? saiSauMoKhoa >= maxFailures
                    : sai >= maxFailures;
            if (shouldLock) {
                tk.setTrangThaiHoatDong("Bị khóa");
                tk.setThoiDiemKhoa(now);
            }
            taiKhoanRepository.save(tk);
            throw new IllegalArgumentException(shouldLock
                    ? "Tài khoản đã bị khóa sau " + maxFailures + " lần đăng nhập sai"
                    : "Mật khẩu không chính xác");
        }

        tk.setSoLanDangNhapSai(0);
        tk.setSoLanSaiSauMoKhoa(0);
        tk.setThoiDiemKhoa(null);
        taiKhoanRepository.save(tk);
        return toAuthUserResponse(tk);
    }

    private List<NhanVien> nhanVienServiceEmployees() {
        support.requireAnyRole("VT01", "VT02");
        AuthUserResponse user = support.currentUser();
        if (support.isGlobalAdmin(user)) {
            return nhanVienRepository.findAll();
        }
        return nhanVienRepository.findAll().stream()
                .filter(employee -> support.belongsToBranchEmployee(employee, user.getMaChiNhanh()))
                .toList();
    }

    private void requireAccountEmployeeScope(NhanVien employee) {
        support.requireSameBranchEmployee(employee);
        support.requireEmployeeRoleAllowedForCurrentUser(employee.getVaiTro().getMaVaiTro());
    }

    private void requireAllowedStatus(String status) {
        if (!List.of("Đang hoạt động", "Ngừng hoạt động").contains(status)) {
            throw new IllegalArgumentException("Trạng thái tài khoản không hợp lệ");
        }
    }

    private AuthUserResponse toAuthUserResponse(TaiKhoan tk) {
        NhanVien nv = tk.getNhanVien();
        return AuthUserResponse.builder()
                .tenDangNhap(tk.getTenDangNhap())
                .maNV(nv != null ? nv.getMaNV() : null)
                .hoTen(nv != null ? nv.getHoTen() : null)
                .maVaiTro(nv != null && nv.getVaiTro() != null ? nv.getVaiTro().getMaVaiTro() : null)
                .tenVaiTro(nv != null && nv.getVaiTro() != null ? nv.getVaiTro().getTenVaiTro() : null)
                .maChiNhanh(nv != null && nv.getChiNhanh() != null ? nv.getChiNhanh().getMaChiNhanh() : null)
                .maKho(nv != null && nv.getKho() != null ? nv.getKho().getMaKho() : null)
                .trangThaiHoatDong(tk.getTrangThaiHoatDong())
                .build();
    }
}
