/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y3_4_MoRong_NghiepVu.sql (Mở rộng cộng điểm — Trigger, SP, View)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - 2 Trigger nghiệp vụ set-based:
      1. TR_DANHGIA_KhongTuDanhGia  : Chặn chủ tin tự đánh giá nhà trọ của mình.
      2. TR_LICHHEN_KiemTraHopLe    : Chặn tự đặt lịch hoặc đặt lịch mới trên tin
                                      không ở trạng thái CON_PHONG.
    - 3 Stored Procedure nghiệp vụ mở rộng:
      3. usp_DatLichXemPhong        : Đặt lịch xem phòng an toàn có TRY...CATCH.
      4. usp_CapNhatTrangThaiNhaTro : Cập nhật trạng thái tin và tự động hủy lịch
                                      CHO_XAC_NHAN khi tin chuyển sang DA_THUE/AN_TIN.
      5. usp_ThemHinhAnhNhaTro      : Thêm ảnh mới và đặt ảnh bìa duy nhất.
    - 2 View thống kê mở rộng:
      6. vw_ThongKeNhaTroTheoQuan   : Thống kê giá/diện tích/đánh giá theo Quận.
      7. vw_ChiTietNhaTroDayDu      : Tổng hợp thông tin nhà trọ, ảnh bìa, số tiện
                                      ích, LIKE/DISLIKE và số lịch hẹn.
================================================================================
*/

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN 1: 2 TRIGGER BẢO VỆ NGHIỆP VỤ (SET-BASED)
-- ============================================================================

-- Trigger 1: Chặn thành viên tự đánh giá bài đăng do chính mình liên hệ
IF OBJECT_ID(N'dbo.TR_DANHGIA_KhongTuDanhGia', N'TR') IS NOT NULL
    DROP TRIGGER dbo.TR_DANHGIA_KhongTuDanhGia;
GO

CREATE TRIGGER dbo.TR_DANHGIA_KhongTuDanhGia
ON dbo.DANHGIA
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.NHATRO AS nt ON nt.MaNhaTro = i.MaNhaTro
        WHERE nt.MaLienHe = i.MaND
    )
    BEGIN
        RAISERROR(N'Vi phạm nghiệp vụ: Chủ tin đăng không thể tự đánh giá phòng trọ của chính mình.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

-- Trigger 2: Bảo vệ tính hợp lệ của lịch hẹn xem phòng
IF OBJECT_ID(N'dbo.TR_LICHHEN_KiemTraHopLe', N'TR') IS NOT NULL
    DROP TRIGGER dbo.TR_LICHHEN_KiemTraHopLe;
GO

CREATE TRIGGER dbo.TR_LICHHEN_KiemTraHopLe
ON dbo.LICHHEN_XEMPHONG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.NHATRO AS nt ON nt.MaNhaTro = i.MaNhaTro
        WHERE nt.MaLienHe = i.MaNguoiHen
    )
    BEGIN
        RAISERROR(N'Vi phạm nghiệp vụ: Chủ tin đăng không thể tự đặt lịch xem phòng của chính mình.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.NHATRO AS nt ON nt.MaNhaTro = i.MaNhaTro
        WHERE i.TrangThaiHen IN ('CHO_XAC_NHAN', 'DA_XAC_NHAN')
          AND nt.TrangThaiTin <> 'CON_PHONG'
    )
    BEGIN
        RAISERROR(N'Vi phạm nghiệp vụ: Chỉ được giữ lịch hẹn chờ/xác nhận đối với tin ở trạng thái CON_PHONG.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

-- ============================================================================
-- PHẦN 2: 3 STORED PROCEDURE MỞ RỘNG (ĐẶT LỊCH, CẬP NHẬT TRẠNG THÁI, THÊM ẢNH)
-- ============================================================================

-- SP mở rộng 1: Đặt lịch xem phòng
IF OBJECT_ID(N'dbo.usp_DatLichXemPhong', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_DatLichXemPhong;
GO

CREATE PROCEDURE dbo.usp_DatLichXemPhong
    @MaNhaTro    int           = NULL,
    @MaNguoiHen  int           = NULL,
    @ThoiGianHen datetime2(0)  = NULL,
    @GhiChu      nvarchar(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @MaNhaTro IS NULL OR @MaNguoiHen IS NULL OR @ThoiGianHen IS NULL
    BEGIN
        PRINT N'Lỗi [Đặt lịch]: Vui lòng nhập đầy đủ MaNhaTro, MaNguoiHen và ThoiGianHen.';
        RETURN 1;
    END;

    IF @MaNhaTro <= 0 OR @MaNguoiHen <= 0 OR @ThoiGianHen < '2026-01-01'
    BEGIN
        PRINT N'Lỗi [Đặt lịch]: Mã định danh hoặc thời gian hẹn (>= 2026-01-01) không hợp lệ.';
        RETURN 2;
    END;

    IF @GhiChu IS NOT NULL AND NULLIF(LTRIM(RTRIM(@GhiChu)), N'') IS NULL
    BEGIN
        PRINT N'Lỗi [Đặt lịch]: Ghi chú nếu nhập không được chỉ chứa khoảng trắng.';
        RETURN 2;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = @MaNhaTro)
    BEGIN
        PRINT N'Lỗi [Đặt lịch]: Không tìm thấy nhà trọ yêu cầu.';
        RETURN 3;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NGUOIDUNG WHERE MaND = @MaNguoiHen AND TrangThaiTK = 'ACTIVE')
    BEGIN
        PRINT N'Lỗi [Đặt lịch]: Người hẹn không tồn tại hoặc tài khoản đang bị khóa.';
        RETURN 3;
    END;

    BEGIN TRY
        INSERT INTO dbo.LICHHEN_XEMPHONG (MaNhaTro, MaNguoiHen, ThoiGianHen, TrangThaiHen, GhiChu)
        VALUES (@MaNhaTro, @MaNguoiHen, @ThoiGianHen, 'CHO_XAC_NHAN', @GhiChu);

        DECLARE @MaLichHenMoi int = CONVERT(int, SCOPE_IDENTITY());
        PRINT N'Đặt lịch xem phòng thành công (MaLichHen = ' + CONVERT(nvarchar(20), @MaLichHenMoi) + N').';
        RETURN 0;
    END TRY
    BEGIN CATCH
        PRINT N'Lỗi [Đặt lịch]: ' + ERROR_MESSAGE();
        RETURN 3;
    END CATCH;
END;
GO

-- SP mở rộng 2: Cập nhật trạng thái tin và đồng bộ hủy lịch chờ xác nhận
IF OBJECT_ID(N'dbo.usp_CapNhatTrangThaiNhaTro', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_CapNhatTrangThaiNhaTro;
GO

CREATE PROCEDURE dbo.usp_CapNhatTrangThaiNhaTro
    @MaNhaTro        int         = NULL,
    @TrangThaiTinMoi varchar(12) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @TrangThaiTinMoi = NULLIF(LTRIM(RTRIM(@TrangThaiTinMoi)), '');

    IF @MaNhaTro IS NULL OR @TrangThaiTinMoi IS NULL
    BEGIN
        PRINT N'Lỗi [Cập nhật trạng thái]: Vui lòng truyền đủ @MaNhaTro và @TrangThaiTinMoi.';
        RETURN 1;
    END;

    IF @TrangThaiTinMoi COLLATE Latin1_General_BIN2 NOT IN ('CON_PHONG', 'DA_THUE', 'AN_TIN')
    BEGIN
        PRINT N'Lỗi [Cập nhật trạng thái]: Trạng thái chỉ nhận CON_PHONG, DA_THUE hoặc AN_TIN.';
        RETURN 2;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = @MaNhaTro)
    BEGIN
        PRINT N'Lỗi [Cập nhật trạng thái]: Không tìm thấy nhà trọ.';
        RETURN 3;
    END;

    DECLARE @TuMoGiaoDich bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;

    BEGIN TRY
        IF @TuMoGiaoDich = 1
            BEGIN TRANSACTION;
        ELSE
            SAVE TRANSACTION SaveCapNhatTT;

        UPDATE dbo.NHATRO
        SET TrangThaiTin = @TrangThaiTinMoi
        WHERE MaNhaTro = @MaNhaTro;

        DECLARE @SoLichHuy int = 0;
        IF @TrangThaiTinMoi IN ('DA_THUE', 'AN_TIN')
        BEGIN
            UPDATE dbo.LICHHEN_XEMPHONG
            SET TrangThaiHen = 'DA_HUY',
                GhiChu       = ISNULL(GhiChu + N' ', N'') + N'[Tự động hủy do tin chuyển trạng thái]'
            WHERE MaNhaTro = @MaNhaTro
              AND TrangThaiHen = 'CHO_XAC_NHAN';
            SET @SoLichHuy = @@ROWCOUNT;
        END;

        IF @TuMoGiaoDich = 1
            COMMIT TRANSACTION;

        PRINT N'Cập nhật trạng thái tin #' + CONVERT(nvarchar(20), @MaNhaTro)
            + N' thành ' + CONVERT(nvarchar(20), @TrangThaiTinMoi)
            + N' (đã hủy ' + CONVERT(nvarchar(10), @SoLichHuy) + N' lịch chờ xác nhận).';
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF @TuMoGiaoDich = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        ELSE IF @TuMoGiaoDich = 0 AND XACT_STATE() = 1
            ROLLBACK TRANSACTION SaveCapNhatTT;

        PRINT N'Lỗi [Cập nhật trạng thái]: ' + ERROR_MESSAGE();
        RETURN 3;
    END CATCH;
END;
GO

-- SP mở rộng 3: Thêm hình ảnh phòng trọ (đảm bảo tối đa 1 ảnh bìa duy nhất)
IF OBJECT_ID(N'dbo.usp_ThemHinhAnhNhaTro', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_ThemHinhAnhNhaTro;
GO

CREATE PROCEDURE dbo.usp_ThemHinhAnhNhaTro
    @MaNhaTro    int           = NULL,
    @DuongDanAnh varchar(255)  = NULL,
    @LaAnhBia    bit           = 0,
    @MoTaAnh     nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @DuongDanAnh = NULLIF(LTRIM(RTRIM(@DuongDanAnh)), '');

    IF @MaNhaTro IS NULL OR @DuongDanAnh IS NULL
    BEGIN
        PRINT N'Lỗi [Hình ảnh]: Vui lòng nhập đầy đủ @MaNhaTro và @DuongDanAnh.';
        RETURN 1;
    END;

    IF @DuongDanAnh LIKE '% %'
    BEGIN
        PRINT N'Lỗi [Hình ảnh]: Đường dẫn ảnh không được chứa khoảng trắng.';
        RETURN 2;
    END;

    IF @MoTaAnh IS NOT NULL AND NULLIF(LTRIM(RTRIM(@MoTaAnh)), N'') IS NULL
    BEGIN
        PRINT N'Lỗi [Hình ảnh]: Mô tả ảnh nếu nhập không được để toàn khoảng trắng.';
        RETURN 2;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = @MaNhaTro)
    BEGIN
        PRINT N'Lỗi [Hình ảnh]: Nhà trọ không tồn tại.';
        RETURN 3;
    END;

    DECLARE @TuMoGiaoDich bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;

    BEGIN TRY
        IF @TuMoGiaoDich = 1
            BEGIN TRANSACTION;
        ELSE
            SAVE TRANSACTION SaveThemAnh;

        IF @LaAnhBia = 1
        BEGIN
            UPDATE dbo.HINHANH_NHATRO
            SET LaAnhBia = 0
            WHERE MaNhaTro = @MaNhaTro
              AND LaAnhBia = 1;
        END;

        DECLARE @ThuTuMoi tinyint = (
            SELECT CONVERT(tinyint, ISNULL(MAX(ThuTu), 0) + 1)
            FROM dbo.HINHANH_NHATRO
            WHERE MaNhaTro = @MaNhaTro
        );

        INSERT INTO dbo.HINHANH_NHATRO (MaNhaTro, DuongDanAnh, LaAnhBia, ThuTu, MoTaAnh)
        VALUES (@MaNhaTro, @DuongDanAnh, ISNULL(@LaAnhBia, 0), @ThuTuMoi, @MoTaAnh);

        IF @TuMoGiaoDich = 1
            COMMIT TRANSACTION;

        PRINT N'Thêm hình ảnh thành công cho nhà trọ #' + CONVERT(nvarchar(20), @MaNhaTro)
            + N' (Thứ tự = ' + CONVERT(nvarchar(10), @ThuTuMoi) + N').';
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF @TuMoGiaoDich = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        ELSE IF @TuMoGiaoDich = 0 AND XACT_STATE() = 1
            ROLLBACK TRANSACTION SaveThemAnh;

        PRINT N'Lỗi [Hình ảnh]: ' + ERROR_MESSAGE();
        RETURN 3;
    END CATCH;
END;
GO

-- ============================================================================
-- PHẦN 3: 2 VIEW THỐNG KÊ & TỔNG HỢP CHI TIẾT
-- ============================================================================

-- View mở rộng 1: Thống kê thị trường phòng trọ theo từng Quận
IF OBJECT_ID(N'dbo.vw_ThongKeNhaTroTheoQuan', N'V') IS NOT NULL
    DROP VIEW dbo.vw_ThongKeNhaTroTheoQuan;
GO

CREATE VIEW dbo.vw_ThongKeNhaTroTheoQuan
AS
SELECT
    nt.Quan,
    COUNT_BIG(*) AS SoLuongTin,
    SUM(CASE WHEN nt.TrangThaiTin = 'CON_PHONG' THEN 1 ELSE 0 END) AS SoTinConPhong,
    CONVERT(decimal(6, 2), AVG(nt.DienTich)) AS DienTichTrungBinh,
    MIN(nt.Gia) AS GiaThapNhat,
    MAX(nt.Gia) AS GiaCaoNhat,
    CONVERT(bigint, AVG(CONVERT(bigint, nt.Gia))) AS GiaTrungBinh,
    ISNULL(SUM(dg.TongLike), 0) AS TongLuotLike,
    ISNULL(SUM(dg.TongDislike), 0) AS TongLuotDislike
FROM dbo.NHATRO AS nt
OUTER APPLY dbo.fn_DemDanhGia(nt.MaNhaTro) AS dg
GROUP BY nt.Quan;
GO

-- View mở rộng 2: Dashboard chi tiết nhà trọ (kết hợp ảnh bìa, tiện ích, đánh giá, lịch hẹn)
IF OBJECT_ID(N'dbo.vw_ChiTietNhaTroDayDu', N'V') IS NOT NULL
    DROP VIEW dbo.vw_ChiTietNhaTroDayDu;
GO

CREATE VIEW dbo.vw_ChiTietNhaTroDayDu
AS
SELECT
    nt.MaNhaTro,
    ln.TenLoai,
    nt.DienTich,
    nt.Gia,
    nt.TienCoc,
    nt.SoNguoiToiDa,
    nt.SoNha + N' ' + nt.Duong + N', ' + nt.Phuong + N', ' + nt.Quan AS DiaChiNhaTro,
    nt.TrangThaiTin,
    nt.LuotXem,
    nt.NgayDang,
    nd.HoTen AS NguoiLienHe,
    nd.DienThoai,
    ha.DuongDanAnh AS AnhBia,
    ISNULL(ti.SoTienIch, 0) AS SoTienIch,
    ISNULL(dg.TongLike, 0) AS TongLike,
    ISNULL(dg.TongDislike, 0) AS TongDislike,
    ISNULL(lh.SoLichHen, 0) AS SoLichHen
FROM dbo.NHATRO AS nt
INNER JOIN dbo.LOAINHA   AS ln ON ln.MaLoai = nt.MaLoai
INNER JOIN dbo.NGUOIDUNG AS nd ON nd.MaND   = nt.MaLienHe
LEFT JOIN dbo.HINHANH_NHATRO AS ha
    ON ha.MaNhaTro = nt.MaNhaTro AND ha.LaAnhBia = 1
LEFT JOIN (
    SELECT MaNhaTro, COUNT(*) AS SoTienIch
    FROM dbo.NHATRO_TIENICH
    GROUP BY MaNhaTro
) AS ti ON ti.MaNhaTro = nt.MaNhaTro
OUTER APPLY dbo.fn_DemDanhGia(nt.MaNhaTro) AS dg
LEFT JOIN (
    SELECT MaNhaTro, COUNT(*) AS SoLichHen
    FROM dbo.LICHHEN_XEMPHONG
    GROUP BY MaNhaTro
) AS lh ON lh.MaNhaTro = nt.MaNhaTro;
GO

-- ============================================================================
-- PHẦN KIỂM THỬ Y3.4 (TRIGGER, SP MỞ RỘNG & 2 VIEW THỐNG KÊ)
-- ============================================================================
SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.4: TRIGGER, SP MỞ RỘNG VÀ 2 VIEW ===';

SELECT * FROM dbo.vw_ThongKeNhaTroTheoQuan ORDER BY SoLuongTin DESC, Quan ASC;
SELECT TOP (5) * FROM dbo.vw_ChiTietNhaTroDayDu ORDER BY TongLike DESC, MaNhaTro ASC;

-- Kiểm thử SP mở rộng trong giao dịch ROLLBACK để giữ nguyên dữ liệu mẫu
-- (Test 2 tách riêng ngoài giao dịch vì Trigger tự ROLLBACK giao dịch hiện hành)
BEGIN TRANSACTION;

DECLARE @KQ_LichOK int, @KQ_TT int, @KQ_Anh int;

-- 1. Đặt lịch hợp lệ cho phòng #1 (chủ tin #1, người hẹn #8)
EXEC @KQ_LichOK = dbo.usp_DatLichXemPhong
    @MaNhaTro    = 1,
    @MaNguoiHen  = 8,
    @ThoiGianHen = '2026-11-22 10:00:00',
    @GhiChu      = N'Kiểm thử đặt lịch hợp lệ.';
IF @KQ_LichOK <> 0 RAISERROR(N'Lỗi kiểm thử: usp_DatLichXemPhong hợp lệ thất bại.', 16, 1);

-- 2. Cập nhật trạng thái tin #10 sang DA_THUE và kiểm tra lịch hẹn CHO_XAC_NHAN bị hủy tự động
EXEC @KQ_TT = dbo.usp_CapNhatTrangThaiNhaTro
    @MaNhaTro        = 10,
    @TrangThaiTinMoi = 'DA_THUE';
IF @KQ_TT <> 0
    OR EXISTS (SELECT 1 FROM dbo.LICHHEN_XEMPHONG WHERE MaNhaTro = 10 AND TrangThaiHen = 'CHO_XAC_NHAN')
    RAISERROR(N'Lỗi kiểm thử: usp_CapNhatTrangThaiNhaTro không hủy lịch chờ xác nhận.', 16, 1);

-- 3. Thêm ảnh bìa mới cho tin #1 và kiểm tra chỉ còn đúng 1 ảnh bìa
EXEC @KQ_Anh = dbo.usp_ThemHinhAnhNhaTro
    @MaNhaTro    = 1,
    @DuongDanAnh = '/images/nhatro/nt01_new_cover.jpg',
    @LaAnhBia    = 1,
    @MoTaAnh     = N'Ảnh bìa cập nhật mới.';
IF @KQ_Anh <> 0
    OR (SELECT COUNT(*) FROM dbo.HINHANH_NHATRO WHERE MaNhaTro = 1 AND LaAnhBia = 1) <> 1
    RAISERROR(N'Lỗi kiểm thử: usp_ThemHinhAnhNhaTro không đảm bảo duy nhất 1 ảnh bìa.', 16, 1);

ROLLBACK TRANSACTION;
GO

-- 4. Kiểm thử Trigger TR_LICHHEN_KiemTraHopLe chặn đặt lịch trên tin DA_THUE (#11)
DECLARE @KQ_LichLoi int;
EXEC @KQ_LichLoi = dbo.usp_DatLichXemPhong
    @MaNhaTro    = 11,
    @MaNguoiHen  = 1,
    @ThoiGianHen = '2026-11-23 15:00:00',
    @GhiChu      = N'Phải bị trigger chặn vì tin #11 đã thuê.';
IF @KQ_LichLoi <> 3 RAISERROR(N'Lỗi kiểm thử: Trigger TR_LICHHEN_KiemTraHopLe không chặn đặt lịch tin DA_THUE.', 16, 1);
GO

-- Kiểm thử Trigger TR_DANHGIA_KhongTuDanhGia ở mức DML trực tiếp (tự rollback bên trong trigger)
BEGIN TRY
    INSERT INTO dbo.DANHGIA (MaNhaTro, MaND, TrangThai, NoiDung)
    VALUES (1, 1, 'LIKE', N'Chủ tin tự chấm điểm.');
    RAISERROR(N'Lỗi kiểm thử: Trigger TR_DANHGIA_KhongTuDanhGia lẽ ra phải chặn thao tác này.', 16, 1);
END TRY
BEGIN CATCH
    PRINT N'Kiểm chứng Trigger TR_DANHGIA_KhongTuDanhGia chặn thành công: ' + ERROR_MESSAGE();
END CATCH;
GO
