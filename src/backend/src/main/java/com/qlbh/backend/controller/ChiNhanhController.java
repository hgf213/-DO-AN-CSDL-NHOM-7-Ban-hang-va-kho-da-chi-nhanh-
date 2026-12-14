package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.ChiNhanhRequest;
import com.qlbh.backend.entity.ChiNhanh;
import com.qlbh.backend.service.ChiNhanhService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/chi-nhanh")
@RequiredArgsConstructor
public class ChiNhanhController {

    private final ChiNhanhService chiNhanhService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<List<ChiNhanh>>> getAll() {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách chi nhánh thành công", chiNhanhService.getAll()));
    }

    @GetMapping("/{maChiNhanh}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<ChiNhanh>> getById(@PathVariable String maChiNhanh) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy thông tin chi nhánh thành công", chiNhanhService.getById(maChiNhanh)));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<ChiNhanh>> create(@Valid @RequestBody ChiNhanhRequest req) {
        ChiNhanh created = chiNhanhService.create(req);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Thêm chi nhánh thành công", created));
    }

    @PutMapping("/{maChiNhanh}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<ChiNhanh>> update(
            @PathVariable String maChiNhanh,
            @Valid @RequestBody ChiNhanhRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật chi nhánh thành công", chiNhanhService.update(maChiNhanh, req)));
    }

    @DeleteMapping("/{maChiNhanh}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maChiNhanh) {
        chiNhanhService.disable(maChiNhanh);
        return ResponseEntity.ok(ApiResponse.ok("Vô hiệu hóa chi nhánh thành công", null));
    }
}
