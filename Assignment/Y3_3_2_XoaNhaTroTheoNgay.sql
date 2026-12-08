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

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
    BEGIN
        PRINT N'Lỗi [Xóa theo ngày]: Vui lòng nhập khoảng thời gian hợp lệ (@TuNgay <= @DenNgay).';
        RETURN 1;
    END;

    DECLARE @TuMoGiaoDich bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @DanhSachXoa TABLE (MaNhaTro int PRIMARY KEY);
    DECLARE @SoDanhGiaDaXoa int = 0;
    DECLARE @SoNhaTroDaXoa  int = 0;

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

        DELETE nt
        FROM dbo.NHATRO AS nt
        INNER JOIN @DanhSachXoa AS ds ON ds.MaNhaTro = nt.MaNhaTro;
        SET @SoNhaTroDaXoa = @@ROWCOUNT;

        IF @TuMoGiaoDich = 1
            COMMIT TRANSACTION;

        PRINT N'Đã xóa ' + CONVERT(nvarchar(20), @SoNhaTroDaXoa) + N' nhà trọ và '
            + CONVERT(nvarchar(20), @SoDanhGiaDaXoa) + N' đánh giá liên quan.';

        SELECT @SoNhaTroDaXoa AS SoNhaTroDaXoa, @SoDanhGiaDaXoa AS SoDanhGiaDaXoa;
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

SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.3.2: usp_XoaNhaTroTheoNgay (2026-10-15 đến 2026-10-20) ===';

BEGIN TRANSACTION;

EXEC dbo.usp_XoaNhaTroTheoNgay @TuNgay = '20261015', @DenNgay = '20261020';

IF EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro IN (8, 9, 10))
    OR EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro IN (8, 9, 10))
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 7)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 11)
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoNgay xử lý không chính xác.', 16, 1);

ROLLBACK TRANSACTION;
GO
