/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y3_2a_TimKiemNhaTro.sql (Y3.2a — SP tìm kiếm nhà trọ chuẩn Việt Nam)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Tìm kiếm phòng trọ theo Quận, phạm vi diện tích, phạm vi ngày đăng,
      khoảng giá, loại hình (MaLoai/TenLoai), kèm bộ lọc mở rộng theo tiện ích
      (@MaTienIch) và trạng thái tin (@TrangThaiTin).
    - Trả về đúng 8 cột định dạng chuẩn Việt Nam theo yêu cầu đề bài trang 5.
    - Bổ sung chuẩn hóa chuỗi trắng -> NULL, kiểm tra khoảng tìm kiếm, TRY...CATCH
      và OPTION (RECOMPILE) tối ưu kế hoạch thực thi.
================================================================================
*/

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_TimNhaTro', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_TimNhaTro;
GO

CREATE PROCEDURE dbo.usp_TimNhaTro
    @Quan         nvarchar(40)  = NULL,
    @DienTichTu   decimal(6, 2) = NULL,
    @DienTichDen  decimal(6, 2) = NULL,
    @NgayTu       date          = NULL,
    @NgayDen      date          = NULL,
    @GiaTu        int           = NULL,
    @GiaDen       int           = NULL,
    @MaLoai       tinyint       = NULL,
    @TenLoai      nvarchar(50)  = NULL,
    @MaTienIch    tinyint       = NULL,
    @TrangThaiTin varchar(12)   = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Chuẩn hóa chuỗi rỗng/khoảng trắng thành NULL để lọc tùy chọn chính xác
    SET @Quan         = NULLIF(LTRIM(RTRIM(@Quan)), N'');
    SET @TenLoai      = NULLIF(LTRIM(RTRIM(@TenLoai)), N'');
    SET @TrangThaiTin = NULLIF(LTRIM(RTRIM(@TrangThaiTin)), '');

    -- 2. Kiểm tra tính hợp lệ của các tham số khoảng và trạng thái
    IF @DienTichTu > @DienTichDen
        OR @NgayTu > @NgayDen
        OR @GiaTu > @GiaDen
        OR @DienTichTu < 0
        OR @DienTichDen < 0
        OR @GiaTu < 0
        OR @GiaDen < 0
    BEGIN
        PRINT N'Lỗi [Tìm kiếm]: Khoảng diện tích, ngày đăng hoặc khoảng giá không hợp lệ.';
        RETURN 1;
    END;

    IF @TrangThaiTin IS NOT NULL
        AND @TrangThaiTin COLLATE Latin1_General_BIN2 NOT IN ('CON_PHONG', 'DA_THUE', 'AN_TIN')
    BEGIN
        PRINT N'Lỗi [Tìm kiếm]: Trạng thái tin chỉ chấp nhận CON_PHONG, DA_THUE hoặc AN_TIN.';
        RETURN 1;
    END;

    -- 3. Truy vấn tìm kiếm SARGable kết hợp định dạng chuẩn Việt Nam cho 8 cột kết quả
    BEGIN TRY
        SELECT
            N'Cho thuê phòng trọ tại ' + nt.SoNha + N' ' + nt.Duong + N', ' + nt.Phuong + N', ' + nt.Quan AS DiaChiNhaTro,
            REPLACE(REPLACE(REPLACE(
                LEFT(f.DienTichGoc, LEN(f.DienTichGoc) - CASE
                    WHEN RIGHT(f.DienTichGoc, 3) = '.00' THEN 3
                    WHEN RIGHT(f.DienTichGoc, 1) = '0'   THEN 1
                    ELSE 0
                END),
                ',', '#'), '.', ','), '#', '.') + N' m2' AS DienTich,
            REPLACE(REPLACE(CONVERT(varchar(30), CONVERT(money, nt.Gia), 1), '.00', ''), ',', '.') AS Gia,
            nt.MoTa,
            CONVERT(varchar(10), nt.NgayDang, 105) AS NgayDang,
            CASE nd.GioiTinh WHEN N'M' THEN N'A. ' ELSE N'C. ' END + nd.HoTen AS NguoiLienHe,
            nd.DienThoai,
            nd.SoNha + N' ' + nd.Duong + N', ' + nd.Phuong + N', ' + nd.Quan AS DiaChiLienHe
        FROM dbo.NHATRO AS nt
        INNER JOIN dbo.LOAINHA   AS ln ON ln.MaLoai = nt.MaLoai
        INNER JOIN dbo.NGUOIDUNG AS nd ON nd.MaND   = nt.MaLienHe
        CROSS APPLY (
            SELECT CONVERT(varchar(30), CONVERT(money, nt.DienTich), 1) AS DienTichGoc
        ) AS f
        WHERE (@Quan         IS NULL OR nt.Quan         = @Quan)
          AND (@MaLoai       IS NULL OR nt.MaLoai       = @MaLoai)
          AND (@TenLoai      IS NULL OR ln.TenLoai      = @TenLoai)
          AND (@DienTichTu   IS NULL OR nt.DienTich     >= @DienTichTu)
          AND (@DienTichDen  IS NULL OR nt.DienTich     <= @DienTichDen)
          AND (@NgayTu       IS NULL OR nt.NgayDang     >= @NgayTu)
          AND (@NgayDen      IS NULL OR nt.NgayDang     <= @NgayDen)
          AND (@GiaTu        IS NULL OR nt.Gia          >= @GiaTu)
          AND (@GiaDen       IS NULL OR nt.Gia          <= @GiaDen)
          AND (@TrangThaiTin IS NULL OR nt.TrangThaiTin = @TrangThaiTin)
          AND (
              @MaTienIch IS NULL
              OR EXISTS (
                  SELECT 1
                  FROM dbo.NHATRO_TIENICH AS nti
                  WHERE nti.MaNhaTro  = nt.MaNhaTro
                    AND nti.MaTienIch = @MaTienIch
              )
          )
        ORDER BY nt.NgayDang DESC, nt.MaNhaTro ASC
        OPTION (RECOMPILE);

        RETURN 0;
    END TRY
    BEGIN CATCH
        PRINT N'Lỗi [Tìm kiếm]: ' + ERROR_MESSAGE();
        RETURN 2;
    END CATCH;
END;
GO

-- ============================================================================
-- PHẦN KIỂM THỬ Y3.2a (2 LỜI GỌI ĐỀ BÀI + LỜI GỌI MỞ RỘNG + CASE ÂM)
-- ============================================================================
SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2a: usp_TimNhaTro ===';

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

EXEC dbo.usp_TimNhaTro
    @MaTienIch    = 4,
    @TrangThaiTin = 'CON_PHONG';

DECLARE @KQ_TimLoi int;
EXEC @KQ_TimLoi = dbo.usp_TimNhaTro @GiaTu = 5000000, @GiaDen = 2000000;
IF @KQ_TimLoi <> 1
    RAISERROR(N'Lỗi kiểm thử: usp_TimNhaTro phải trả mã 1 khi khoảng giá không hợp lệ.', 16, 1);
GO
