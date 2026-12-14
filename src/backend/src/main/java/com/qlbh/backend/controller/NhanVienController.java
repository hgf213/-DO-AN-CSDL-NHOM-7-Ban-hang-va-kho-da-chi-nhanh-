package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.NhanVienRequest;
import com.qlbh.backend.entity.NhanVien;
import com.qlbh.backend.service.NhanVienService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/nhan-vien")
@RequiredArgsConstructor
public class NhanVienController {
    private final NhanVienService nhanVienService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<List<NhanVien>>> getAll() {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách nhân viên thành công", nhanVienService.getAll()));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<NhanVien>> create(@Valid @RequestBody NhanVienRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Thêm nhân viên thành công", nhanVienService.create(req)));
    }

    @PutMapping("/{maNV}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<NhanVien>> update(
            @PathVariable String maNV, @Valid @RequestBody NhanVienRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật nhân viên thành công",
                nhanVienService.update(maNV, req)));
    }

    @DeleteMapping("/{maNV}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maNV) {
        nhanVienService.delete(maNV);
        return ResponseEntity.ok(ApiResponse.ok("Xóa nhân viên thành công", null));
    }
}
