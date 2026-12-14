package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.WarehouseRequest;
import com.qlbh.backend.service.KhoService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/kho")
@RequiredArgsConstructor
public class KhoController {

    private final KhoService khoService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String trangThai) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu kho thành công", khoService.search(trangThai)));
    }

    @GetMapping("/{maKho}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maKho) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy thông tin kho thành công", khoService.getById(maKho)));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(
            @Valid @RequestBody WarehouseRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Tạo kho thành công", khoService.create(req)));
    }

    @PutMapping("/{maKho}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> update(
            @PathVariable String maKho, @Valid @RequestBody WarehouseRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật kho thành công", khoService.update(maKho, req)));
    }

    @DeleteMapping("/{maKho}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maKho) {
        khoService.delete(maKho);
        return ResponseEntity.ok(ApiResponse.ok("Xóa kho thành công", null));
    }
}
