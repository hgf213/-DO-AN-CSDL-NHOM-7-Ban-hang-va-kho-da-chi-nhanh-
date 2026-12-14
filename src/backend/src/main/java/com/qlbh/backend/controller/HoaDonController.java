package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.CreateInvoice;
import com.qlbh.backend.service.HoaDonService;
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
@RequestMapping("/api/hoa-don")
@RequiredArgsConstructor
public class HoaDonController {

    private final HoaDonService hoaDonService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String maHD,
            @RequestParam(required = false) String maChiNhanh,
            @RequestParam(required = false) String maKH,
            @RequestParam(required = false) String trangThai,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu hóa đơn thành công",
                hoaDonService.search(maHD, maChiNhanh, maKH, trangThai, tuNgay, denNgay)));
    }

    @GetMapping("/{maHD}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maHD) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy hóa đơn thành công", hoaDonService.getById(maHD)));
    }

    @PostMapping
    @PreAuthorize("hasRole('VT03')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(@Valid @RequestBody CreateInvoice req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Tạo hóa đơn thành công", hoaDonService.create(req)));
    }

}
