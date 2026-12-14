package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.SanPhamRequest;
import com.qlbh.backend.entity.SanPham;
import com.qlbh.backend.service.SanPhamService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/san-pham")
@RequiredArgsConstructor
public class SanPhamController {

    private final SanPhamService sanPhamService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<List<SanPham>>> search(
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) String maDanhMuc,
            @RequestParam(required = false) String donViTinh) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách sản phẩm thành công",
                sanPhamService.search(keyword, maDanhMuc, donViTinh)));
    }

    @GetMapping("/{maSP}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<SanPham>> getById(@PathVariable String maSP) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy thông tin sản phẩm thành công",
                sanPhamService.getById(maSP)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<SanPham>> create(@Valid @RequestBody SanPhamRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Thêm sản phẩm thành công", sanPhamService.create(req)));
    }

    @PutMapping("/{maSP}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<SanPham>> update(
            @PathVariable String maSP,
            @Valid @RequestBody SanPhamRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật sản phẩm thành công",
                sanPhamService.update(maSP, req)));
    }

    @DeleteMapping("/{maSP}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maSP) {
        sanPhamService.delete(maSP);
        return ResponseEntity.ok(ApiResponse.ok("Xóa sản phẩm thành công", null));
    }
}
