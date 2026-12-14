package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.PromotionRequest;
import com.qlbh.backend.service.KhuyenMaiService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/khuyen-mai")
@RequiredArgsConstructor
public class KhuyenMaiController {

    private final KhuyenMaiService service;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String keyword) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu khuyến mãi thành công", service.search(keyword)));
    }

    @GetMapping("/{maKM}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maKM) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy thông tin khuyến mãi thành công", service.getById(maKM)));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(
            @Valid @RequestBody PromotionRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Tạo khuyến mãi thành công", service.create(req)));
    }

    @PutMapping("/{maKM}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> update(
            @PathVariable String maKM, @Valid @RequestBody PromotionRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật khuyến mãi thành công",
                service.update(maKM, req)));
    }

    @DeleteMapping("/{maKM}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maKM) {
        service.delete(maKM);
        return ResponseEntity.ok(ApiResponse.ok("Xóa khuyến mãi thành công", null));
    }
}
