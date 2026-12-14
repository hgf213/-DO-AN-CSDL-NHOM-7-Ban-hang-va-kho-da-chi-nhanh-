package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.DanhMucRequest;
import com.qlbh.backend.entity.DanhMuc;
import com.qlbh.backend.service.DanhMucService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/danh-muc")
@RequiredArgsConstructor
public class DanhMucController {

    private final DanhMucService danhMucService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<List<DanhMuc>>> search(
            @RequestParam(required = false) String keyword) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách danh mục thành công",
                danhMucService.search(keyword)));
    }

    @GetMapping("/{maDanhMuc}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<DanhMuc>> getById(@PathVariable String maDanhMuc) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy thông tin danh mục thành công",
                danhMucService.getById(maDanhMuc)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<DanhMuc>> create(@Valid @RequestBody DanhMucRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Thêm danh mục thành công", danhMucService.create(req)));
    }

    @PutMapping("/{maDanhMuc}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<DanhMuc>> update(
            @PathVariable String maDanhMuc,
            @Valid @RequestBody DanhMucRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật danh mục thành công",
                danhMucService.update(maDanhMuc, req)));
    }

    @DeleteMapping("/{maDanhMuc}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maDanhMuc) {
        danhMucService.delete(maDanhMuc);
        return ResponseEntity.ok(ApiResponse.ok("Xóa danh mục thành công", null));
    }
}
