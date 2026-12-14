package com.qlbh.backend.service;

import com.qlbh.backend.dto.NhaCungCapRequest;
import com.qlbh.backend.entity.NhaCungCap;
import com.qlbh.backend.repository.NhaCungCapRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class NhaCungCapService {

    private final NhaCungCapRepository nhaCungCapRepository;
    private final WorkflowSupport support;

    public List<NhaCungCap> search(String keyword) {
        return nhaCungCapRepository.search(normalize(keyword));
    }

    public NhaCungCap getById(String maNCC) {
        return nhaCungCapRepository.findById(maNCC)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy nhà cung cấp: " + maNCC));
    }

    @Transactional
    public NhaCungCap create(NhaCungCapRequest req) {
        support.requireAnyRole("VT01");
        String maNCC = req.getMaNCC().trim();
        if (nhaCungCapRepository.existsById(maNCC)) {
            throw new IllegalArgumentException("Mã nhà cung cấp đã tồn tại: " + maNCC);
        }
        return nhaCungCapRepository.save(NhaCungCap.builder()
                .maNCC(maNCC)
                .tenNCC(req.getTenNCC().trim())
                .soDienThoai(normalize(req.getSoDienThoai()))
                .diaChi(normalize(req.getDiaChi()))
                .trangThai(status(req.getTrangThai(), "Đang hoạt động"))
                .build());
    }

    @Transactional
    public NhaCungCap update(String maNCC, NhaCungCapRequest req) {
        support.requireAnyRole("VT01");
        NhaCungCap current = getById(maNCC);
        current.setTenNCC(req.getTenNCC().trim());
        current.setSoDienThoai(normalize(req.getSoDienThoai()));
        current.setDiaChi(normalize(req.getDiaChi()));
        current.setTrangThai(status(req.getTrangThai(), current.getTrangThai()));
        return nhaCungCapRepository.save(current);
    }

    @Transactional
    public void deactivate(String maNCC) {
        support.requireAnyRole("VT01");
        NhaCungCap current = getById(maNCC);
        current.setTrangThai("Ngừng hoạt động");
        nhaCungCapRepository.save(current);
    }

    @Transactional
    public void delete(String maNCC) {
        support.requireAnyRole("VT01");
        nhaCungCapRepository.delete(getById(maNCC));
    }

    private String normalize(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }

    private String status(String requestedStatus, String defaultStatus) {
        String value = requestedStatus == null || requestedStatus.isBlank()
                ? defaultStatus : requestedStatus.trim();
        if (!List.of("Đang hoạt động", "Ngừng hoạt động").contains(value)) {
            throw new IllegalArgumentException("Trạng thái nhà cung cấp không hợp lệ");
        }
        return value;
    }
}
