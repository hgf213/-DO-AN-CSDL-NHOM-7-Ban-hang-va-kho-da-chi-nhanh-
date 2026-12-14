package com.qlbh.backend.service;

import com.qlbh.backend.dto.KhachHangRequest;
import com.qlbh.backend.entity.KhachHang;
import com.qlbh.backend.repository.KhachHangRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class KhachHangService {

    private final KhachHangRepository khachHangRepository;

    public List<KhachHang> search(String keyword) {
        return khachHangRepository.search(normalize(keyword));
    }

    public KhachHang getById(String maKH) {
        return khachHangRepository.findById(maKH)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy khách hàng: " + maKH));
    }

    @Transactional
    public KhachHang create(KhachHangRequest req) {
        String maKH = req.getMaKH().trim();
        if (khachHangRepository.existsById(maKH)) {
            throw new IllegalArgumentException("Mã khách hàng đã tồn tại: " + maKH);
        }
        return khachHangRepository.save(KhachHang.builder()
                .maKH(maKH)
                .hoTen(req.getHoTen().trim())
                .soDienThoai(normalize(req.getSoDienThoai()))
                .email(normalize(req.getEmail()))
                .diaChi(normalize(req.getDiaChi()))
                .build());
    }

    @Transactional
    public KhachHang update(String maKH, KhachHangRequest req) {
        KhachHang current = getById(maKH);
        current.setHoTen(req.getHoTen().trim());
        current.setSoDienThoai(normalize(req.getSoDienThoai()));
        current.setEmail(normalize(req.getEmail()));
        current.setDiaChi(normalize(req.getDiaChi()));
        return khachHangRepository.save(current);
    }

    @Transactional
    public void delete(String maKH) {
        khachHangRepository.delete(getById(maKH));
    }

    private String normalize(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
