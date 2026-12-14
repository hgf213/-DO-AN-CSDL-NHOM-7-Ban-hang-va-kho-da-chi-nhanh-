package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.LoginRequest;
import com.qlbh.backend.dto.TaiKhoanRequest;
import com.qlbh.backend.entity.NhanVien;
import com.qlbh.backend.entity.VaiTro;
import com.qlbh.backend.service.TaiKhoanService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.context.SecurityContextRepository;
import org.springframework.security.web.csrf.CsrfToken;
import org.springframework.web.bind.annotation.*;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.util.List;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final TaiKhoanService taiKhoanService;
    private final SecurityContextRepository securityContextRepository;

    @GetMapping("/csrf")
    public ResponseEntity<ApiResponse<String>> csrf(CsrfToken csrfToken) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy CSRF token thành công", csrfToken.getToken()));
    }

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<AuthUserResponse>> login(
            @Valid @RequestBody LoginRequest req,
            HttpServletRequest request,
            HttpServletResponse response) {
        AuthUserResponse user = taiKhoanService.login(req);
        String role = user.getMaVaiTro() != null ? user.getMaVaiTro() : "USER";
        java.util.ArrayList<SimpleGrantedAuthority> authorities =
                new java.util.ArrayList<>(List.of(new SimpleGrantedAuthority("ROLE_" + role)));
        String roleName = user.getTenVaiTro() == null ? "" : user.getTenVaiTro().toLowerCase();
        if (roleName.contains("quản trị") || roleName.contains("admin") || roleName.contains("giám đốc")) {
            authorities.add(new SimpleGrantedAuthority("ROLE_ADMIN"));
        }
        UsernamePasswordAuthenticationToken authentication =
                UsernamePasswordAuthenticationToken.authenticated(
                        user.getTenDangNhap(),
                        null,
                        authorities);

        SecurityContext context = SecurityContextHolder.createEmptyContext();
        context.setAuthentication(authentication);
        SecurityContextHolder.setContext(context);
        securityContextRepository.saveContext(context, request, response);
        request.getSession(true).setAttribute("AUTH_USER", user);

        return ResponseEntity.ok(ApiResponse.ok("Đăng nhập thành công", user));
    }

    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Void>> logout(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session != null) {
            session.invalidate();
        }
        SecurityContextHolder.clearContext();
        return ResponseEntity.ok(ApiResponse.ok("Đăng xuất thành công", null));
    }

    @GetMapping("/vai-tro")
    @org.springframework.security.access.prepost.PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<List<VaiTro>>> getVaiTro() {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách vai trò thành công", taiKhoanService.getAllVaiTro()));
    }

    @GetMapping("/nhan-vien")
    @org.springframework.security.access.prepost.PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<List<NhanVien>>> getNhanVien() {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách nhân viên thành công", taiKhoanService.getAllNhanVien()));
    }

    @GetMapping("/tai-khoan")
    @org.springframework.security.access.prepost.PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<List<AuthUserResponse>>> getTaiKhoan() {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách tài khoản thành công", taiKhoanService.getAllTaiKhoan()));
    }

    @PostMapping("/tai-khoan")
    @org.springframework.security.access.prepost.PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<AuthUserResponse>> createTaiKhoan(
            @Valid @RequestBody TaiKhoanRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Thêm tài khoản thành công", taiKhoanService.create(req)));
    }

    @PutMapping("/tai-khoan/{tenDangNhap}")
    @org.springframework.security.access.prepost.PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<AuthUserResponse>> updateTaiKhoan(
            @PathVariable String tenDangNhap,
            @Valid @RequestBody TaiKhoanRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật tài khoản thành công",
                taiKhoanService.update(tenDangNhap, req)));
    }

    @DeleteMapping("/tai-khoan/{tenDangNhap}")
    @org.springframework.security.access.prepost.PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<Void>> deleteTaiKhoan(@PathVariable String tenDangNhap) {
        taiKhoanService.disable(tenDangNhap);
        return ResponseEntity.ok(ApiResponse.ok("Vô hiệu hóa tài khoản thành công", null));
    }
}
