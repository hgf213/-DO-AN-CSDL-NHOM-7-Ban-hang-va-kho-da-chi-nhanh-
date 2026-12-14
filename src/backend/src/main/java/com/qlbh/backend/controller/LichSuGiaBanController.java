package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.PriceHistoryRequest;
import com.qlbh.backend.service.LichSuGiaBanService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/lich-su-gia-ban")
@RequiredArgsConstructor
public class LichSuGiaBanController {

    private final LichSuGiaBanService service;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String maSP,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu lịch sử giá bán thành công",
                service.search(maSP, tuNgay, denNgay)));
    }

    @GetMapping("/san-pham/{maSP}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> getByProduct(@PathVariable String maSP) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy lịch sử giá sản phẩm thành công",
                service.getByProduct(maSP)));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(
            @Valid @RequestBody PriceHistoryRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Thêm mức giá mới thành công", service.create(req)));
    }
}
