package com.qlbh.backend;

import com.qlbh.backend.repository.DanhMucRepository;
import com.qlbh.backend.repository.KhachHangRepository;
import com.qlbh.backend.repository.NhaCungCapRepository;
import com.qlbh.backend.repository.SanPhamRepository;
import org.junit.jupiter.api.Assertions;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest
class BackendApplicationTests {

	@Autowired
	private SanPhamRepository sanPhamRepository;

	@Autowired
	private DanhMucRepository danhMucRepository;

	@Autowired
	private NhaCungCapRepository nhaCungCapRepository;

	@Autowired
	private KhachHangRepository khachHangRepository;

	@Test
	void contextLoads() {
	}

	@Test
	void searchRepositoriesExecuteWithOptionalFilters() {
		Assertions.assertTrue(sanPhamRepository.search("khong-co-san-pham", "DM_KHONG_CO", "khong-co").isEmpty());
		Assertions.assertTrue(danhMucRepository.search("khong-co-danh-muc").isEmpty());
		Assertions.assertTrue(nhaCungCapRepository.search("khong-co-nha-cung-cap").isEmpty());
		Assertions.assertTrue(khachHangRepository.search("khong-co-khach-hang").isEmpty());
	}

}
