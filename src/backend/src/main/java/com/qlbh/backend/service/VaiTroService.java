package com.qlbh.backend.service;

import com.qlbh.backend.dto.VaiTroRequest;
import com.qlbh.backend.entity.VaiTro;
import com.qlbh.backend.repository.VaiTroRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class VaiTroService {
    private final VaiTroRepository vaiTroRepository;

    public List<VaiTro> getAll() {
        return vaiTroRepository.findAll();
    }

    public VaiTro create(VaiTroRequest req) {
        if (vaiTroRepository.existsById(req.getMaVaiTro())) {
            throw new IllegalArgumentException("Mã vai trò đã tồn tại: " + req.getMaVaiTro());
        }
        return vaiTroRepository.save(VaiTro.builder()
                .maVaiTro(req.getMaVaiTro().trim())
                .tenVaiTro(req.getTenVaiTro().trim())
                .build());
    }

    public VaiTro update(String maVaiTro, VaiTroRequest req) {
        VaiTro vaiTro = vaiTroRepository.findById(maVaiTro)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy vai trò: " + maVaiTro));
        vaiTro.setTenVaiTro(req.getTenVaiTro().trim());
        return vaiTroRepository.save(vaiTro);
    }

    public void delete(String maVaiTro) {
        if (!vaiTroRepository.existsById(maVaiTro)) {
            throw new NoSuchElementException("Không tìm thấy vai trò: " + maVaiTro);
        }
        vaiTroRepository.deleteById(maVaiTro);
    }
}
