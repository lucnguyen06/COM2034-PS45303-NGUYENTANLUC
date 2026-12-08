/*==============================================================================
  COM2034 - Quản trị Cơ sở dữ liệu với SQL Server
  Assignment - Kiểm thử toàn bộ dữ liệu mẫu (Y2) và chức năng (Y3)
  Sinh viên : Nguyễn Tấn Lực
  MSSV      : PS45303
  Tài khoản : LucNTPS45303
  CSDL      : QLNHATRO_LucNTPS45303
==============================================================================*/

USE [QLNHATRO_LucNTPS45303];
GO

SET NOCOUNT ON;

/*------------------------------------------------------------------------------
  Y2: Kiểm tra số lượng bản ghi dữ liệu mẫu
------------------------------------------------------------------------------*/
PRINT N'=== Y2: KIỂM TRA SỐ LƯỢNG BẢN GHI DỮ LIỆU MẪU ===';
SELECT N'LOAINHA'   AS Bang, COUNT(*) AS SoBanGhi FROM dbo.LOAINHA
UNION ALL
SELECT N'NGUOIDUNG' AS Bang, COUNT(*) AS SoBanGhi FROM dbo.NGUOIDUNG
UNION ALL
SELECT N'NHATRO'    AS Bang, COUNT(*) AS SoBanGhi FROM dbo.NHATRO
UNION ALL
SELECT N'DANHGIA'   AS Bang, COUNT(*) AS SoBanGhi FROM dbo.DANHGIA;
GO

/*------------------------------------------------------------------------------
  Y3.1: Kiểm thử 3 SP thêm dữ liệu (mỗi SP 2 lời gọi: thành công & báo lỗi)
  Chạy trong TRANSACTION và ROLLBACK để giữ nguyên bộ dữ liệu mẫu ban đầu
------------------------------------------------------------------------------*/
PRINT N'=== Y3.1: KIỂM THỬ 3 STORED PROCEDURE THÊM DỮ LIỆU ===';
BEGIN TRANSACTION;

DECLARE @KQ_ND_OK  int, @KQ_ND_ERR int,
        @KQ_NT_OK  int, @KQ_NT_ERR int,
        @KQ_DG_OK  int, @KQ_DG_ERR int,
        @MaNDMoi   int, @MaNhaTroMoi int;

-- 1. usp_ThemNguoiDung: 1 hợp lệ, 1 thiếu thông tin NOT NULL
EXEC @KQ_ND_OK = dbo.usp_ThemNguoiDung
    @HoTen     = N'Nguyễn Bảo Ngọc',
    @GioiTinh  = N'F',
    @DienThoai = '0912345699',
    @SoNha     = N'14',
    @Duong     = N'Duy Tân',
    @Phuong    = N'Dịch Vọng Hậu',
    @Quan      = N'Cầu Giấy',
    @Email     = 'ngoc.nb@gmail.com';
IF @KQ_ND_OK <> 0 RAISERROR(N'Lỗi kiểm thử: usp_ThemNguoiDung hợp lệ thất bại.', 16, 1);

EXEC @KQ_ND_ERR = dbo.usp_ThemNguoiDung
    @HoTen = N'Nguyễn Thiếu Thông Tin',
    @Email = 'thieu@gmail.com';
IF @KQ_ND_ERR <> 1 RAISERROR(N'Lỗi kiểm thử: usp_ThemNguoiDung thiếu tham số không trả mã lỗi 1.', 16, 1);

SELECT @MaNDMoi = MaND FROM dbo.NGUOIDUNG WHERE Email = 'ngoc.nb@gmail.com';

-- 2. usp_ThemNhaTro: 1 hợp lệ, 1 thiếu thông tin NOT NULL
EXEC @KQ_NT_OK = dbo.usp_ThemNhaTro
    @MaLoai   = 1,
    @DienTich = 25.50,
    @Gia      = 2600000,
    @SoNha    = N'14',
    @Duong    = N'Duy Tân',
    @Phuong   = N'Dịch Vọng Hậu',
    @Quan     = N'Cầu Giấy',
    @MoTa     = N'Phòng mới xây, có chỗ để xe và vệ sinh riêng.',
    @NgayDang = '20261120',
    @MaLienHe = @MaNDMoi;
IF @KQ_NT_OK <> 0 RAISERROR(N'Lỗi kiểm thử: usp_ThemNhaTro hợp lệ thất bại.', 16, 1);

EXEC @KQ_NT_ERR = dbo.usp_ThemNhaTro
    @MaLoai   = 1,
    @MaLienHe = @MaNDMoi;
IF @KQ_NT_ERR <> 1 RAISERROR(N'Lỗi kiểm thử: usp_ThemNhaTro thiếu tham số không trả mã lỗi 1.', 16, 1);

SELECT @MaNhaTroMoi = MAX(MaNhaTro) FROM dbo.NHATRO WHERE MaLienHe = @MaNDMoi;

-- 3. usp_ThemDanhGia: 1 hợp lệ, 1 thiếu thông tin NOT NULL
EXEC @KQ_DG_OK = dbo.usp_ThemDanhGia
    @MaNhaTro  = @MaNhaTroMoi,
    @MaND      = 2,
    @TrangThai = 'LIKE',
    @NoiDung   = N'Nhà sạch sẽ, an ninh tốt, dễ tìm.';
IF @KQ_DG_OK <> 0 RAISERROR(N'Lỗi kiểm thử: usp_ThemDanhGia hợp lệ thất bại.', 16, 1);

EXEC @KQ_DG_ERR = dbo.usp_ThemDanhGia
    @MaNhaTro = @MaNhaTroMoi,
    @MaND     = 2;
IF @KQ_DG_ERR <> 1 RAISERROR(N'Lỗi kiểm thử: usp_ThemDanhGia thiếu TrangThai không trả mã lỗi 1.', 16, 1);

SELECT ThuTu, StoredProcedure, TinhHuong, MaTraVe
FROM (VALUES
    (1, N'dbo.usp_ThemNguoiDung', N'Chèn hợp lệ',                  @KQ_ND_OK),
    (2, N'dbo.usp_ThemNguoiDung', N'Thiếu cột NOT NULL (báo lỗi)', @KQ_ND_ERR),
    (3, N'dbo.usp_ThemNhaTro',    N'Chèn hợp lệ',                  @KQ_NT_OK),
    (4, N'dbo.usp_ThemNhaTro',    N'Thiếu cột NOT NULL (báo lỗi)', @KQ_NT_ERR),
    (5, N'dbo.usp_ThemDanhGia',   N'Chèn hợp lệ',                  @KQ_DG_OK),
    (6, N'dbo.usp_ThemDanhGia',   N'Thiếu cột NOT NULL (báo lỗi)', @KQ_DG_ERR)
) AS KQ (ThuTu, StoredProcedure, TinhHuong, MaTraVe)
ORDER BY ThuTu;

ROLLBACK TRANSACTION;
GO

/*------------------------------------------------------------------------------
  Y3.2a: Kiểm thử SP tìm kiếm phòng trọ (2 lời gọi)
------------------------------------------------------------------------------*/
PRINT N'=== Y3.2a: KIỂM THỬ usp_TimNhaTro (2 LỜI GỌI) ===';
EXEC dbo.usp_TimNhaTro
    @Quan        = N'Cầu Giấy',
    @DienTichTu  = 20.00,
    @DienTichDen = 35.00,
    @NgayTu      = '20261001',
    @NgayDen     = '20261130',
    @GiaTu       = 1500000,
    @GiaDen      = 3500000,
    @MaLoai      = 1;

EXEC dbo.usp_TimNhaTro
    @Quan    = N'Thanh Xuân',
    @TenLoai = N'Căn hộ chung cư';
GO

/*------------------------------------------------------------------------------
  Y3.2b: Kiểm thử hàm trả về mã người dùng fn_MaNguoiDung
------------------------------------------------------------------------------*/
PRINT N'=== Y3.2b: KIỂM THỬ fn_MaNguoiDung ===';
DECLARE @MaTraVe int;
SET @MaTraVe = dbo.fn_MaNguoiDung(
    NULL,
    N'Nguyễn Văn Thắng',
    N'M',
    '0912345601',
    N'12',
    N'Trần Duy Hưng',
    N'Trung Hòa',
    N'Cầu Giấy',
    'thang.nv@gmail.com'
);
SELECT @MaTraVe AS MaNguoiDungTimThay;
IF ISNULL(@MaTraVe, -1) <> 1
    RAISERROR(N'Lỗi kiểm thử: fn_MaNguoiDung phải trả về 1.', 16, 1);
GO

/*------------------------------------------------------------------------------
  Y3.2c: Kiểm thử hàm đếm LIKE và DISLIKE fn_DemDanhGia
------------------------------------------------------------------------------*/
PRINT N'=== Y3.2c: KIỂM THỬ fn_DemDanhGia ===';
SELECT MaNhaTro, TongLike, TongDislike FROM dbo.fn_DemDanhGia(1)
UNION ALL
SELECT MaNhaTro, TongLike, TongDislike FROM dbo.fn_DemDanhGia(12);
GO

/*------------------------------------------------------------------------------
  Y3.2d: Kiểm thử View TOP 10 nhà trọ có nhiều LIKE nhất
------------------------------------------------------------------------------*/
PRINT N'=== Y3.2d: KIỂM THỬ vw_Top10NhaTro ===';
SELECT * FROM dbo.vw_Top10NhaTro;
GO

/*------------------------------------------------------------------------------
  Y3.2e: Kiểm thử SP xem chi tiết đánh giá của nhà trọ
------------------------------------------------------------------------------*/
PRINT N'=== Y3.2e: KIỂM THỬ usp_XemDanhGia ===';
EXEC dbo.usp_XemDanhGia @MaNhaTro = 1;
GO

/*------------------------------------------------------------------------------
  Y3.3.1: Kiểm thử SP xóa nhà trọ có số DISLIKE > @SoDislike (trong TRANSACTION)
------------------------------------------------------------------------------*/
PRINT N'=== Y3.3.1: KIỂM THỬ usp_XoaNhaTroTheoDislike (@SoDislike = 2) ===';
BEGIN TRANSACTION;
EXEC dbo.usp_XoaNhaTroTheoDislike @SoDislike = 2;

IF EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 3)
    OR EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro = 3)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 5)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 1)
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoDislike xử lý không chính xác.', 16, 1);
ROLLBACK TRANSACTION;
GO

/*------------------------------------------------------------------------------
  Y3.3.2: Kiểm thử SP xóa nhà trọ theo khoảng ngày đăng (trong TRANSACTION)
------------------------------------------------------------------------------*/
PRINT N'=== Y3.3.2: KIỂM THỬ usp_XoaNhaTroTheoNgay (2026-10-15 đến 2026-10-20) ===';
BEGIN TRANSACTION;
EXEC dbo.usp_XoaNhaTroTheoNgay @TuNgay = '20261015', @DenNgay = '20261020';

IF EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro IN (8, 9, 10))
    OR EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro IN (8, 9, 10))
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 7)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 11)
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoNgay xử lý không chính xác.', 16, 1);
ROLLBACK TRANSACTION;
GO

/*------------------------------------------------------------------------------
  Xác nhận dữ liệu mẫu được giữ nguyên sau kiểm thử
------------------------------------------------------------------------------*/
IF (SELECT COUNT(*) FROM dbo.LOAINHA) <> 4
    OR (SELECT COUNT(*) FROM dbo.NGUOIDUNG) <> 12
    OR (SELECT COUNT(*) FROM dbo.NHATRO) <> 12
    OR (SELECT COUNT(*) FROM dbo.DANHGIA) <> 22
    RAISERROR(N'Lỗi kiểm thử: Số lượng dữ liệu mẫu bị thay đổi sau rollback.', 16, 1);

PRINT N'HOÀN TẤT KIỂM THỬ Y2 & Y3 THÀNH CÔNG - TOÀN BỘ KHẲNG ĐỊNH ĐẠT.';
GO
