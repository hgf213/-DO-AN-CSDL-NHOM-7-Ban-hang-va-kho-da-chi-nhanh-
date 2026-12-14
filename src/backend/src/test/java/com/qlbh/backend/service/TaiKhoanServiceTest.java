package com.qlbh.backend.service;

import com.qlbh.backend.dto.LoginRequest;
import com.qlbh.backend.entity.NhanVien;
import com.qlbh.backend.entity.TaiKhoan;
import com.qlbh.backend.entity.VaiTro;
import com.qlbh.backend.repository.NhanVienRepository;
import com.qlbh.backend.repository.TaiKhoanRepository;
import com.qlbh.backend.repository.VaiTroRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.LocalDateTime;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class TaiKhoanServiceTest {

    private final TaiKhoanRepository accounts = mock(TaiKhoanRepository.class);
    private final PasswordEncoder passwordEncoder = mock(PasswordEncoder.class);
    private TaiKhoanService service;

    @BeforeEach
    void setUp() {
        service = new TaiKhoanService(
                accounts,
                mock(NhanVienRepository.class),
                mock(VaiTroRepository.class),
                passwordEncoder,
                mock(WorkflowSupport.class));
    }

    @Test
    void fourthIncorrectPasswordDoesNotLockAccount() {
        TaiKhoan account = account("Đang hoạt động", 3, 0, null, "$2a$hash");
        when(accounts.findById("user")).thenReturn(Optional.of(account));
        when(passwordEncoder.matches("wrong", "$2a$hash")).thenReturn(false);

        assertThrows(IllegalArgumentException.class, () -> service.login(login("wrong")));

        assertEquals("Đang hoạt động", account.getTrangThaiHoatDong());
        assertEquals(4, account.getSoLanDangNhapSai());
        verify(accounts).save(account);
    }

    @Test
    void fifthIncorrectPasswordLocksAndPersistsAccount() {
        TaiKhoan account = account("Đang hoạt động", 4, 0, null, "$2a$hash");
        when(accounts.findById("user")).thenReturn(Optional.of(account));
        when(passwordEncoder.matches("wrong", "$2a$hash")).thenReturn(false);

        assertThrows(IllegalArgumentException.class, () -> service.login(login("wrong")));

        assertEquals("Bị khóa", account.getTrangThaiHoatDong());
        assertEquals(5, account.getSoLanDangNhapSai());
        verify(accounts).save(account);
    }

    @Test
    void accountUnlocksAfter24HoursAndSuccessfulLoginResetsCounters() {
        TaiKhoan account = account(
                "Bị khóa", 5, 4, LocalDateTime.now().minusHours(25), "$2a$hash");
        when(accounts.findById("user")).thenReturn(Optional.of(account));
        when(passwordEncoder.matches("correct", "$2a$hash")).thenReturn(true);

        service.login(login("correct"));

        assertEquals("Đang hoạt động", account.getTrangThaiHoatDong());
        assertEquals(0, account.getSoLanDangNhapSai());
        assertEquals(0, account.getSoLanSaiSauMoKhoa());
        assertNull(account.getThoiDiemKhoa());
        verify(accounts).save(account);
    }

    @Test
    void thirdIncorrectPasswordAfterUnlockLocksAccountAgain() {
        TaiKhoan account = account(
                "Đang hoạt động", 2, 2, LocalDateTime.now().minusHours(25), "$2a$hash");
        when(accounts.findById("user")).thenReturn(Optional.of(account));
        when(passwordEncoder.matches("wrong", "$2a$hash")).thenReturn(false);

        assertThrows(IllegalArgumentException.class, () -> service.login(login("wrong")));

        assertEquals("Bị khóa", account.getTrangThaiHoatDong());
        assertEquals(3, account.getSoLanDangNhapSai());
        assertEquals(3, account.getSoLanSaiSauMoKhoa());
        verify(accounts).save(account);
    }

    @Test
    void administratorUnlockResetsFailureCountersAndLockTime() {
        TaiKhoan account = account(
                "Bị khóa", 5, 2, LocalDateTime.now(), "$2a$hash");
        when(accounts.findById("user")).thenReturn(Optional.of(account));
        when(accounts.save(account)).thenReturn(account);
        var request = new com.qlbh.backend.dto.TaiKhoanRequest();
        request.setTrangThaiHoatDong("Đang hoạt động");

        service.update("user", request);

        assertEquals("Đang hoạt động", account.getTrangThaiHoatDong());
        assertEquals(0, account.getSoLanDangNhapSai());
        assertEquals(0, account.getSoLanSaiSauMoKhoa());
        assertNull(account.getThoiDiemKhoa());
    }

    @Test
    void plaintextPasswordIsNotAcceptedAsStoredHash() {
        TaiKhoan account = account("Đang hoạt động", 0, 0, null, "plain-password");
        when(accounts.findById("user")).thenReturn(Optional.of(account));

        assertThrows(IllegalArgumentException.class, () -> service.login(login("plain-password")));

        verify(passwordEncoder, never()).matches(any(), any());
        assertEquals(1, account.getSoLanDangNhapSai());
    }

    private TaiKhoan account(
            String status, int failed, int failedAfterUnlock, LocalDateTime lockedAt, String hash) {
        NhanVien employee = NhanVien.builder()
                .maNV("NV01")
                .hoTen("Test")
                .vaiTro(VaiTro.builder().maVaiTro("VT01").tenVaiTro("Admin").build())
                .build();
        return TaiKhoan.builder()
                .tenDangNhap("user")
                .matKhau(hash)
                .nhanVien(employee)
                .trangThaiHoatDong(status)
                .soLanDangNhapSai(failed)
                .soLanSaiSauMoKhoa(failedAfterUnlock)
                .thoiDiemKhoa(lockedAt)
                .build();
    }

    private LoginRequest login(String password) {
        LoginRequest request = new LoginRequest();
        request.setTenDangNhap("user");
        request.setMatKhau(password);
        return request;
    }
}
