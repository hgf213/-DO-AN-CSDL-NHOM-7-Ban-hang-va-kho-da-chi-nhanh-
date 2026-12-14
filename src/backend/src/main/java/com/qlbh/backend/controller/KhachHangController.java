package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.KhachHangRequest;
import com.qlbh.backend.entity.KhachHang;
import com.qlbh.backend.service.KhachHangService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/khach-hang")
@RequiredArgsConstructor
public class KhachHangController {

    private final KhachHangService khachHangService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<List<KhachHang>>> search(
            @RequestParam(required = false) String keyword) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách khách hàng thành công",
                khachHangService.search(keyword)));
    }

    @GetMapping("/{maKH}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<KhachHang>> getById(@PathVariable String maKH) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy thông tin khách hàng thành công",
                khachHangService.getById(maKH)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<KhachHang>> create(@Valid @RequestBody KhachHangRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Thêm khách hàng thành công", khachHangService.create(req)));
    }

    @PutMapping("/{maKH}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<KhachHang>> update(
            @PathVariable String maKH,
            @Valid @RequestBody KhachHangRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật khách hàng thành công",
                khachHangService.update(maKH, req)));
    }

    @DeleteMapping("/{maKH}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maKH) {
        khachHangService.delete(maKH);
        return ResponseEntity.ok(ApiResponse.ok("Xóa khách hàng thành công", null));
    }
}
