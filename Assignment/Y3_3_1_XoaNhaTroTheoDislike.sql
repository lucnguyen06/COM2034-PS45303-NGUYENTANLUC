USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_XoaNhaTroTheoDislike', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_XoaNhaTroTheoDislike;
GO

CREATE PROCEDURE dbo.usp_XoaNhaTroTheoDislike
    @SoDislike int = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @SoDislike IS NULL OR @SoDislike < 0
    BEGIN
        PRINT N'Lỗi [Xóa theo DISLIKE]: Vui lòng nhập số lượng DISLIKE không âm (>= 0).';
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
            SAVE TRANSACTION SaveXoaTheoDislike;

        INSERT INTO @DanhSachXoa (MaNhaTro)
        SELECT nt.MaNhaTro
        FROM dbo.NHATRO AS nt WITH (XLOCK)
        INNER JOIN (
            SELECT MaNhaTro
            FROM dbo.DANHGIA WITH (UPDLOCK, HOLDLOCK)
            WHERE TrangThai = 'DISLIKE'
            GROUP BY MaNhaTro
            HAVING COUNT(*) > @SoDislike
        ) AS d ON d.MaNhaTro = nt.MaNhaTro;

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
            ROLLBACK TRANSACTION SaveXoaTheoDislike;

        DECLARE @ThongBaoLoi nvarchar(2048) = ERROR_MESSAGE();
        RAISERROR(N'%s', 16, 1, @ThongBaoLoi);
        RETURN 2;
    END CATCH;
END;
GO

SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.3.1: usp_XoaNhaTroTheoDislike (@SoDislike = 2) ===';

BEGIN TRANSACTION;

EXEC dbo.usp_XoaNhaTroTheoDislike @SoDislike = 2;

IF EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 3)
    OR EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro = 3)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 5)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 1)
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoDislike xử lý không chính xác.', 16, 1);

ROLLBACK TRANSACTION;
GO
