/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y3_3_1_XoaNhaTroTheoDislike.sql (Y3.3.1 — Xóa nhà trọ theo DISLIKE)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Tạo SP dbo.usp_XoaNhaTroTheoDislike(@SoDislike) xóa toàn bộ nhà trọ có
      số lượng DISLIKE lớn hơn hẳn tham số @SoDislike.
    - Đảm bảo toàn vẹn tham chiếu trên mô hình 8 bảng bằng giao dịch nguyên tử
      (hỗ trợ SAVE TRANSACTION khi lồng giao dịch), khóa UPDLOCK/XLOCK và xóa
      lần lượt 4 bảng con (DANHGIA, HINHANH_NHATRO, NHATRO_TIENICH,
      LICHHEN_XEMPHONG) trước khi xóa bảng cha NHATRO.
================================================================================
*/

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

    -- 1. Kiểm tra tham số đầu vào không âm
    IF @SoDislike IS NULL OR @SoDislike < 0
    BEGIN
        PRINT N'Lỗi [Xóa theo DISLIKE]: Vui lòng nhập số lượng DISLIKE không âm (>= 0).';
        RETURN 1;
    END;

    DECLARE @TuMoGiaoDich   bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @DanhSachXoa    TABLE (MaNhaTro int PRIMARY KEY);
    DECLARE @SoDanhGiaDaXoa int = 0;
    DECLARE @SoHinhAnhDaXoa int = 0;
    DECLARE @SoTienIchDaXoa int = 0;
    DECLARE @SoLichHenDaXoa int = 0;
    DECLARE @SoNhaTroDaXoa  int = 0;

    -- 2. Giao dịch nguyên tử xóa các bảng con trước khi xóa bảng cha NHATRO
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
            ROLLBACK TRANSACTION SaveXoaTheoDislike;

        DECLARE @ThongBaoLoi nvarchar(2048) = ERROR_MESSAGE();
        RAISERROR(N'%s', 16, 1, @ThongBaoLoi);
        RETURN 2;
    END CATCH;
END;
GO

-- ============================================================================
-- PHẦN KIỂM THỬ Y3.3.1 (ROLLBACK ĐỂ GIỮ NGUYÊN DỮ LIỆU MẪU)
-- ============================================================================
SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.3.1: usp_XoaNhaTroTheoDislike (@SoDislike = 2 & case âm) ===';

-- Case âm: truyền số âm (-1) phải trả về mã lỗi 1
DECLARE @KQ_Loi int;
EXEC @KQ_Loi = dbo.usp_XoaNhaTroTheoDislike @SoDislike = -1;
IF @KQ_Loi <> 1
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoDislike với -1 phải trả mã 1.', 16, 1);

-- Case hợp lệ: @SoDislike = 2 xóa tin #3 (3 DISLIKE > 2) và giữ lại tin #5 (2 DISLIKE)
BEGIN TRANSACTION;

EXEC dbo.usp_XoaNhaTroTheoDislike @SoDislike = 2;

IF EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 3)
    OR EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro = 3)
    OR EXISTS (SELECT 1 FROM dbo.HINHANH_NHATRO WHERE MaNhaTro = 3)
    OR EXISTS (SELECT 1 FROM dbo.NHATRO_TIENICH WHERE MaNhaTro = 3)
    OR EXISTS (SELECT 1 FROM dbo.LICHHEN_XEMPHONG WHERE MaNhaTro = 3)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 5)
    OR NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = 1)
    RAISERROR(N'Lỗi kiểm thử: usp_XoaNhaTroTheoDislike xử lý không chính xác.', 16, 1);

ROLLBACK TRANSACTION;
GO
