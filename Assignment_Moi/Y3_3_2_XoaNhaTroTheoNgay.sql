/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y3_3_2_XoaNhaTroTheoNgay.sql (Y3.3.2 — Xóa nhà trọ theo khoảng ngày)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Tạo SP dbo.usp_XoaNhaTroTheoNgay(@TuNgay, @DenNgay) xóa toàn bộ nhà trọ
      được đăng trong khoảng thời gian [TuNgay, DenNgay].
    - Giao dịch nguyên tử an toàn (hỗ trợ savepoint khi lồng giao dịch), khóa
      XLOCK, HOLDLOCK và xóa đồng bộ cả 4 bảng con trước khi xóa NHATRO.
================================================================================
*/

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_XoaNhaTroTheoNgay', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_XoaNhaTroTheoNgay;
GO

CREATE PROCEDURE dbo.usp_XoaNhaTroTheoNgay
    @TuNgay  date = NULL,
    @DenNgay date = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Kiểm tra khoảng thời gian hợp lệ
    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
    BEGIN
        PRINT N'Lỗi [Xóa theo ngày]: Vui lòng nhập khoảng thời gian hợp lệ (@TuNgay <= @DenNgay).';
        RETURN 1;
    END;

    DECLARE @TuMoGiaoDich   bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @DanhSachXoa    TABLE (MaNhaTro int PRIMARY KEY);
    DECLARE @SoDanhGiaDaXoa int = 0;
    DECLARE @SoHinhAnhDaXoa int = 0;
    DECLARE @SoTienIchDaXoa int = 0;
    DECLARE @SoLichHenDaXoa int = 0;
    DECLARE @SoNhaTroDaXoa  int = 0;

    -- 2. Giao dịch nguyên tử xóa dữ liệu con trước khi xóa NHATRO
    BEGIN TRY
        IF @TuMoGiaoDich = 1
            BEGIN TRANSACTION;
        ELSE
            SAVE TRANSACTION SaveXoaTheoNgay;

        INSERT INTO @DanhSachXoa (MaNhaTro)
        SELECT MaNhaTro
        FROM dbo.NHATRO WITH (XLOCK, HOLDLOCK)
        WHERE NgayDang BETWEEN @TuNgay AND @DenNgay;

        DELETE dg
        FROM dbo.DANHGIA AS dg
        INNER JOIN @DanhSachXoa AS ds ON ds.MaNhaTro = dg.MaNhaTro;
        SET @SoDanhGiaDaXoa = @@ROWCOUNT;

        DELETE ha
        FROM dbo.HINHANH_NHATRO AS ha
        INNER JOIN @DanhSachXoa AS ds ON ds.MaNhaTro = ha.MaNhaTro;
        SET @SoHinhAnhDaXoa = @@ROWCOUNT;

        DELETE ti
        FROM dbo.NHATRO_TIENICH AS ti
        INNER JOIN @DanhSachXoa AS ds ON ds.MaNhaTro = ti.MaNhaTro;
        SET @SoTienIchDaXoa = @@ROWCOUNT;

        DELETE lh
        FROM dbo.LICHHEN_XEMPHONG AS lh
        INNER JOIN @DanhSachXoa AS ds ON ds.MaNhaTro = lh.MaNhaTro;
        SET @SoLichHenDaXoa = @@ROWCOUNT;

        DELETE nt
        FROM dbo.NHATRO AS nt
        INNER JOIN @DanhSachXoa AS ds ON ds.MaNhaTro = nt.MaNhaTro;
        SET @SoNhaTroDaXoa = @@ROWCOUNT;

        IF @TuMoGiaoDich = 1
            COMMIT TRANSACTION;

        PRINT N'Đã xóa ' + CONVERT(nvarchar(20), @SoNhaTroDaXoa) + N' nhà trọ cùng '
            + CONVERT(nvarchar(20), @SoDanhGiaDaXoa) + N' đánh giá, '
            + CONVERT(nvarchar(20), @SoHinhAnhDaXoa) + N' hình ảnh, '
            + CONVERT(nvarchar(20), @SoTienIchDaXoa) + N' tiện ích và '
            + CONVERT(nvarchar(20), @SoLichHenDaXoa) + N' lịch hẹn.';

        SELECT
            @SoNhaTroDaXoa  AS SoNhaTroDaXoa,
            @SoDanhGiaDaXoa AS SoDanhGiaDaXoa,
            @SoHinhAnhDaXoa AS SoHinhAnhDaXoa,
            @SoTienIchDaXoa AS SoTienIchDaXoa,
            @SoLichHenDaXoa AS SoLichHenDaXoa;

        RETURN 0;
    END TRY
    BEGIN CATCH
        IF @TuMoGiaoDich = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        ELSE IF @TuMoGiaoDich = 0 AND XACT_STATE() = 1
            ROLLBACK TRANSACTION SaveXoaTheoNgay;

        DECLARE @ThongBaoLoi nvarchar(2048) = ERROR_MESSAGE();
        RAISERROR(N'%s', 16, 1, @ThongBaoLoi);
        RETURN 2;
    END CATCH;
END;
GO

-- ============================================================================
-- PHẦN KIỂM THỬ Y3.3.2 (ROLLBACK ĐỂ GIỮ NGUYÊN DỮ LIỆU MẪU)
-- ============================================================================
SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.3.2: usp_XoaNhaTroTheoNgay (2026-10-15..2026-10-20 & case âm) ===';

-- Case âm: khoảng ngày đảo ngược -> trả về mã lỗi 1
DECLARE @KQ_NgayLoi int;
EXEC @KQ_NgayLoi = dbo.usp_XoaNhaTroTheoNgay @TuNgay = '20261101', @DenNgay = '20261001';
IF @KQ_NgayLoi <> 1
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoNgay với khoảng ngày ngược phải trả mã 1.', 16, 1);

-- Case hợp lệ: xóa các tin #8, #9, #10 và toàn bộ dữ liệu phụ thuộc, giữ nguyên #7 và #11
BEGIN TRANSACTION;

EXEC dbo.usp_XoaNhaTroTheoNgay @TuNgay = '20261015', @DenNgay = '20261020';

IF EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro IN (8, 9, 10))
    OR EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro IN (8, 9, 10))
    OR EXISTS (SELECT 1 FROM dbo.HINHANH_NHATRO WHERE MaNhaTro IN (8, 9, 10))
    OR EXISTS (SELECT 1 FROM dbo.NHATRO_TIENICH WHERE MaNhaTro IN (8, 9, 10))
    OR EXISTS (SELECT 1 FROM dbo.LICHHEN_XEMPHONG WHERE MaNhaTro IN (8, 9, 10))
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 7)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 11)
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoNgay xử lý không chính xác.', 16, 1);

ROLLBACK TRANSACTION;
GO
