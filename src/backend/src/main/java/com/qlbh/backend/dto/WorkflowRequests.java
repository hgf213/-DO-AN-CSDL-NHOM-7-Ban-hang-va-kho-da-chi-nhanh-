package com.qlbh.backend.dto;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

public final class WorkflowRequests {

    private WorkflowRequests() {
    }

    @Data
    @NoArgsConstructor
    public static class ReceiptItem {
        private String maSP;
        private Integer soLuongDuKien;
        private BigDecimal donGiaNhap;
    }

    @Data
    @NoArgsConstructor
    public static class CreateReceipt {
        private String maPN;
        private String maKho;
        private String maNCC;
        private List<ReceiptItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class ReceivedItem {
        private String maSP;
        private Integer soLuongThucNhan;
        private Integer soLuongHangBanDuoc;
        private Integer soLuongHangHong;
        private Integer soLuongChoKiemTra;
    }

    @Data
    @NoArgsConstructor
    public static class ConfirmReceipt {
        private List<ReceivedItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class InvoiceItem {
        private String maSP;
        private Integer soLuong;
        private String maKM;
    }

    @Data
    @NoArgsConstructor
    public static class CreateInvoice {
        private String maHD;
        private String maChiNhanh;
        private String maKH;
        private String phuongThucThanhToan;
        private List<InvoiceItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class TransferItem {
        private String maSP;
        private Integer soLuongXuat;
    }

    @Data
    @NoArgsConstructor
    public static class CreateTransfer {
        private String maPC;
        private String khoGui;
        private String khoNhan;
        private List<TransferItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class TransferReceivedItem {
        private String maSP;
        private Integer soLuongNhan;
    }

    @Data
    @NoArgsConstructor
    public static class TransferExportItem {
        private String maSP;
        private Integer soLuongThucXuat;
    }

    @Data
    @NoArgsConstructor
    public static class ConfirmTransferExport {
        private List<TransferExportItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class ConfirmTransferReceipt {
        private List<TransferReceivedItem> chiTiet;
        private Boolean ketThucNhan;
    }

    @Data
    @NoArgsConstructor
    public static class DiscrepancyResolutionRequest {
        private String noiDung;
    }

    @Data
    @NoArgsConstructor
    public static class RejectionRequest {
        private String lyDo;
    }

    @Data
    @NoArgsConstructor
    public static class ReturnItem {
        private String maSP;
        private Integer soLuongTra;
        private String lyDoTra;
        private String tinhTrangHang;
        private String cachXuLy;
        private String maSPDoi;
        private Integer soLuongDoi;
    }

    @Data
    @NoArgsConstructor
    public static class CreateReturn {
        private String maPTH;
        private String maHD;
        private List<ReturnItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class StocktakeItem {
        private String maSP;
        private String trangThaiHang;
        private Integer soLuongThucTe;
        private String nguyenNhan;
    }

    @Data
    @NoArgsConstructor
    public static class CreateStocktake {
        private String maPKK;
        private String maKho;
        private List<StocktakePlanItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class StocktakePlanItem {
        private String maSP;
        private String trangThaiHang;
    }

    @Data
    @NoArgsConstructor
    public static class RecordStocktake {
        private List<StocktakeItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class WarehouseRequest {
        private String maKho;
        private String tenKho;
        private String loaiKho;
        private String maChiNhanh;
        private String diaChiKho;
        private String trangThai;
    }

    @Data
    @NoArgsConstructor
    public static class PriceHistoryRequest {
        private String maSP;
        private LocalDateTime ngayBatDauApDung;
        private BigDecimal giaMoi;
    }

    @Data
    @NoArgsConstructor
    public static class PromotionItem {
        private String maSP;
        private BigDecimal mucGiam;
    }

    @Data
    @NoArgsConstructor
    public static class PromotionRequest {
        private String maKM;
        private String tenKM;
        private LocalDateTime ngayBatDau;
        private LocalDateTime ngayKetThuc;
        private String hinhThucGiamGia;
        private List<PromotionItem> chiTiet;
    }

    @Data
    @NoArgsConstructor
    public static class DamagedGoodsRequest {
        private String maHH;
        private String maKho;
        private String maSP;
        private String trangThaiHangGoc;
        private Integer soLuong;
        private String lyDo;
    }
}
