package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.DamagedGoodsRequest;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.service.HangHuyService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/hang-huy")
@RequiredArgsConstructor
public class HangHuyController {

    private final HangHuyService service;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String trangThai) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu phiếu hủy thành công",
                service.search(maKho, trangThai)));
    }

    @GetMapping("/{maHH}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maHH) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy phiếu hủy thành công", service.getById(maHH)));
    }

    @PostMapping
    @PreAuthorize("hasRole('VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(
            @Valid @RequestBody DamagedGoodsRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Lập phiếu hủy thành công", service.create(req)));
    }

    @PostMapping("/{maHH}/phe-duyet")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01') or hasRole('VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> approve(@PathVariable String maHH) {
        return ResponseEntity.ok(ApiResponse.ok("Phê duyệt hủy hàng thành công", service.approve(maHH)));
    }

    @PostMapping("/{maHH}/tu-choi")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reject(
            @PathVariable String maHH, @Valid @RequestBody RejectionRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Từ chối phiếu hủy thành công", service.reject(maHH, req)));
    }

    @PostMapping("/{maHH}/huy")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01') or hasRole('VT02') or hasRole('VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancel(@PathVariable String maHH) {
        return ResponseEntity.ok(ApiResponse.ok("Hủy phiếu hủy thành công", service.cancel(maHH)));
    }
}
