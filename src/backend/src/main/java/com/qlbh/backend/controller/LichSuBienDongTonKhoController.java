package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.service.LichSuBienDongTonKhoService;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/lich-su-bien-dong-ton-kho")
@RequiredArgsConstructor
@PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
public class LichSuBienDongTonKhoController {

    private final LichSuBienDongTonKhoService service;

    @GetMapping
    public ApiResponse<List<Map<String, Object>>> search(
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String maSP,
            @RequestParam(required = false) String loaiNghiepVu,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String nguoiThucHien,
            @RequestParam(defaultValue = "0") int offset,
            @RequestParam(defaultValue = "100") int limit) {
        return ApiResponse.ok("Tra cứu lịch sử biến động tồn kho thành công",
                service.search(maKho, maSP, loaiNghiepVu, tuNgay, denNgay,
                        nguoiThucHien, offset, limit));
    }
}
