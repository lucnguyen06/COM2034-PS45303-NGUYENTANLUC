/*==============================================================================
  COM2034 - Quản trị Cơ sở dữ liệu với SQL Server
  Assignment - Yêu cầu Y3: Stored Procedures, Functions và View
  Sinh viên : Nguyễn Tấn Lực
  MSSV      : PS45303
  Tài khoản : LucNTPS45303
  CSDL      : QLNHATRO_LucNTPS45303
==============================================================================*/

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/*==============================================================================
  Y3.1.1 - SP chèn dữ liệu vào bảng NGUOIDUNG
==============================================================================*/
IF OBJECT_ID(N'dbo.usp_ThemNguoiDung', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_ThemNguoiDung;
GO

CREATE PROCEDURE dbo.usp_ThemNguoiDung
    @HoTen     nvarchar(max) = NULL,
    @GioiTinh  nvarchar(max) = NULL,
    @DienThoai varchar(max)  = NULL,
    @SoNha     nvarchar(max) = NULL,
    @Duong     nvarchar(max) = NULL,
    @Phuong    nvarchar(max) = NULL,
    @Quan      nvarchar(max) = NULL,
    @Email     varchar(max)  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra tất cả cột NOT NULL bắt buộc phải được truyền giá trị hợp lệ
    IF NULLIF(LTRIM(RTRIM(@HoTen)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@GioiTinh)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@DienThoai)), '') IS NULL
        OR NULLIF(LTRIM(RTRIM(@SoNha)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@Duong)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@Phuong)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@Quan)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@Email)), '') IS NULL
    BEGIN
        PRINT N'Lỗi [NGUOIDUNG]: Vui lòng nhập đầy đủ thông tin bắt buộc (HoTen, GioiTinh, DienThoai, SoNha, Duong, Phuong, Quan, Email).';
        RETURN 1;
    END;

    -- Kiểm tra độ dài và ràng buộc CHECK trước khi chèn
    IF DATALENGTH(@HoTen) > 120
    BEGIN
        PRINT N'Lỗi [NGUOIDUNG]: Họ tên không được vượt quá 60 ký tự.';
        RETURN 2;
    END;

    IF DATALENGTH(@GioiTinh) <> 2
        OR @GioiTinh COLLATE Latin1_General_BIN2 NOT IN (N'M', N'F')
    BEGIN
        PRINT N'Lỗi [NGUOIDUNG]: Giới tính chỉ chấp nhận M (Nam) hoặc F (Nữ).';
        RETURN 2;
    END;

    IF DATALENGTH(@DienThoai) NOT BETWEEN 10 AND 15
        OR DATALENGTH(@DienThoai) <> LEN(@DienThoai)
        OR @DienThoai COLLATE Latin1_General_BIN2 LIKE '%[^0-9]%'
    BEGIN
        PRINT N'Lỗi [NGUOIDUNG]: Số điện thoại phải gồm từ 10 đến 15 chữ số.';
        RETURN 2;
    END;

    IF DATALENGTH(@SoNha) > 30
        OR DATALENGTH(@Duong) > 160
        OR DATALENGTH(@Phuong) > 100
        OR DATALENGTH(@Quan) > 80
    BEGIN
        PRINT N'Lỗi [NGUOIDUNG]: Độ dài địa chỉ vượt quá giới hạn (SoNha <= 15, Duong <= 80, Phuong <= 50, Quan <= 40).';
        RETURN 2;
    END;

    IF DATALENGTH(@Email) > 120
        OR @Email NOT LIKE '%_@_%._%'
        OR @Email LIKE '% %'
        OR @Email LIKE '%@%@%'
    BEGIN
        PRINT N'Lỗi [NGUOIDUNG]: Định dạng hoặc độ dài Email (<= 120 ký tự) không hợp lệ.';
        RETURN 2;
    END;

    IF EXISTS (SELECT 1 FROM dbo.NGUOIDUNG WHERE Email = @Email)
    BEGIN
        PRINT N'Lỗi [NGUOIDUNG]: Email đã tồn tại trong hệ thống.';
        RETURN 3;
    END;

    BEGIN TRY
        INSERT INTO dbo.NGUOIDUNG (HoTen, GioiTinh, DienThoai, SoNha, Duong, Phuong, Quan, Email)
        VALUES (@HoTen, @GioiTinh, @DienThoai, @SoNha, @Duong, @Phuong, @Quan, @Email);

        DECLARE @MaNDMoi int = CONVERT(int, SCOPE_IDENTITY());
        PRINT N'Thêm người dùng thành công (MaND = ' + CONVERT(nvarchar(20), @MaNDMoi) + N').';
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            PRINT N'Lỗi [NGUOIDUNG]: Email đã tồn tại.';
        ELSE
            PRINT ERROR_MESSAGE();
        RETURN 3;
    END CATCH;
END;
GO

/*==============================================================================
  Y3.1.2 - SP chèn dữ liệu vào bảng NHATRO
==============================================================================*/
IF OBJECT_ID(N'dbo.usp_ThemNhaTro', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_ThemNhaTro;
GO

CREATE PROCEDURE dbo.usp_ThemNhaTro
    @MaLoai   int            = NULL,
    @DienTich decimal(12, 4) = NULL,
    @Gia      int            = NULL,
    @SoNha    nvarchar(max)  = NULL,
    @Duong    nvarchar(max)  = NULL,
    @Phuong   nvarchar(max)  = NULL,
    @Quan     nvarchar(max)  = NULL,
    @MoTa     nvarchar(max)  = NULL,
    @NgayDang date           = NULL,
    @MaLienHe int            = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra tất cả cột NOT NULL
    IF @MaLoai IS NULL
        OR @DienTich IS NULL
        OR @Gia IS NULL
        OR NULLIF(LTRIM(RTRIM(@SoNha)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@Duong)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@Phuong)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@Quan)), N'') IS NULL
        OR NULLIF(LTRIM(RTRIM(@MoTa)), N'') IS NULL
        OR @NgayDang IS NULL
        OR @MaLienHe IS NULL
    BEGIN
        PRINT N'Lỗi [NHATRO]: Vui lòng nhập đầy đủ thông tin bắt buộc (MaLoai, DienTich, Gia, SoNha, Duong, Phuong, Quan, MoTa, NgayDang, MaLienHe).';
        RETURN 1;
    END;

    IF @MaLoai NOT BETWEEN 1 AND 255 OR @MaLienHe <= 0
    BEGIN
        PRINT N'Lỗi [NHATRO]: MaLoai (1..255) hoặc MaLienHe (> 0) không hợp lệ.';
        RETURN 2;
    END;

    IF @DienTich NOT BETWEEN 0.01 AND 9999.99 OR @DienTich <> ROUND(@DienTich, 2)
    BEGIN
        PRINT N'Lỗi [NHATRO]: Diện tích phải nằm trong khoảng 0.01 đến 9999.99 m2 (tối đa 2 số thập phân).';
        RETURN 2;
    END;

    IF @Gia <= 0
    BEGIN
        PRINT N'Lỗi [NHATRO]: Giá phòng phải lớn hơn 0.';
        RETURN 2;
    END;

    IF DATALENGTH(@SoNha) > 30
        OR DATALENGTH(@Duong) > 160
        OR DATALENGTH(@Phuong) > 100
        OR DATALENGTH(@Quan) > 80
        OR DATALENGTH(@MoTa) > 1000
    BEGIN
        PRINT N'Lỗi [NHATRO]: Độ dài địa chỉ hoặc mô tả vượt quá giới hạn cho phép.';
        RETURN 2;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.LOAINHA WHERE MaLoai = @MaLoai)
    BEGIN
        PRINT N'Lỗi [NHATRO]: Mã loại nhà không tồn tại trong bảng LOAINHA.';
        RETURN 3;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NGUOIDUNG WHERE MaND = @MaLienHe)
    BEGIN
        PRINT N'Lỗi [NHATRO]: Mã người liên hệ không tồn tại trong bảng NGUOIDUNG.';
        RETURN 3;
    END;

    BEGIN TRY
        INSERT INTO dbo.NHATRO (MaLoai, DienTich, Gia, SoNha, Duong, Phuong, Quan, MoTa, NgayDang, MaLienHe)
        VALUES (
            CONVERT(tinyint, @MaLoai),
            CONVERT(decimal(6, 2), @DienTich),
            @Gia,
            @SoNha,
            @Duong,
            @Phuong,
            @Quan,
            @MoTa,
            @NgayDang,
            @MaLienHe
        );

        DECLARE @MaNhaTroMoi int = CONVERT(int, SCOPE_IDENTITY());
        PRINT N'Thêm thông tin nhà trọ thành công (MaNhaTro = ' + CONVERT(nvarchar(20), @MaNhaTroMoi) + N').';
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 547
            PRINT N'Lỗi [NHATRO]: Loại nhà hoặc người liên hệ không tồn tại.';
        ELSE
            PRINT ERROR_MESSAGE();
        RETURN 3;
    END CATCH;
END;
GO

/*==============================================================================
  Y3.1.3 - SP chèn dữ liệu vào bảng DANHGIA
==============================================================================*/
IF OBJECT_ID(N'dbo.usp_ThemDanhGia', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_ThemDanhGia;
GO

CREATE PROCEDURE dbo.usp_ThemDanhGia
    @MaNhaTro  int           = NULL,
    @MaND      int           = NULL,
    @TrangThai varchar(max)  = NULL,
    @NoiDung   nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra các cột NOT NULL (NoiDung cho phép NULL)
    IF @MaNhaTro IS NULL
        OR @MaND IS NULL
        OR NULLIF(LTRIM(RTRIM(@TrangThai)), '') IS NULL
    BEGIN
        PRINT N'Lỗi [DANHGIA]: Vui lòng nhập đầy đủ thông tin bắt buộc (MaNhaTro, MaND, TrangThai).';
        RETURN 1;
    END;

    IF @MaNhaTro <= 0 OR @MaND <= 0
    BEGIN
        PRINT N'Lỗi [DANHGIA]: Mã nhà trọ và mã người đánh giá phải lớn hơn 0.';
        RETURN 2;
    END;

    IF DATALENGTH(@TrangThai) <> LEN(@TrangThai)
        OR @TrangThai COLLATE Latin1_General_BIN2 NOT IN ('LIKE', 'DISLIKE')
    BEGIN
        PRINT N'Lỗi [DANHGIA]: Trạng thái chỉ chấp nhận LIKE hoặc DISLIKE (chữ hoa, không khoảng trắng).';
        RETURN 2;
    END;

    IF @NoiDung IS NOT NULL
        AND (DATALENGTH(@NoiDung) > 1000 OR NULLIF(LTRIM(RTRIM(@NoiDung)), N'') IS NULL)
    BEGIN
        PRINT N'Lỗi [DANHGIA]: Nội dung đánh giá nếu nhập phải có nội dung và không vượt quá 500 ký tự.';
        RETURN 2;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = @MaNhaTro)
    BEGIN
        PRINT N'Lỗi [DANHGIA]: Nhà trọ không tồn tại trong bảng NHATRO.';
        RETURN 3;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NGUOIDUNG WHERE MaND = @MaND)
    BEGIN
        PRINT N'Lỗi [DANHGIA]: Người đánh giá không tồn tại trong bảng NGUOIDUNG.';
        RETURN 3;
    END;

    IF EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro = @MaNhaTro AND MaND = @MaND)
    BEGIN
        PRINT N'Lỗi [DANHGIA]: Người dùng này đã đánh giá nhà trọ này trước đó.';
        RETURN 3;
    END;

    BEGIN TRY
        INSERT INTO dbo.DANHGIA (MaNhaTro, MaND, TrangThai, NoiDung)
        VALUES (@MaNhaTro, @MaND, @TrangThai, @NoiDung);

        PRINT N'Thêm đánh giá thành công (MaNhaTro = ' + CONVERT(nvarchar(20), @MaNhaTro)
            + N', MaND = ' + CONVERT(nvarchar(20), @MaND)
            + N', TrangThai = ' + CONVERT(nvarchar(10), @TrangThai) + N').';
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            PRINT N'Lỗi [DANHGIA]: Người dùng đã đánh giá nhà trọ này.';
        ELSE IF ERROR_NUMBER() = 547
            PRINT N'Lỗi [DANHGIA]: Nhà trọ hoặc người đánh giá không tồn tại.';
        ELSE
            PRINT ERROR_MESSAGE();
        RETURN 3;
    END CATCH;
END;
GO

/*==============================================================================
  Y3.2a - SP tìm kiếm thông tin các phòng trọ theo bộ lọc tùy chọn
==============================================================================*/
IF OBJECT_ID(N'dbo.usp_TimNhaTro', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_TimNhaTro;
GO

CREATE PROCEDURE dbo.usp_TimNhaTro
    @Quan        nvarchar(40)   = NULL,
    @DienTichTu  decimal(6, 2)  = NULL,
    @DienTichDen decimal(6, 2)  = NULL,
    @NgayTu      date           = NULL,
    @NgayDen     date           = NULL,
    @GiaTu       int            = NULL,
    @GiaDen      int            = NULL,
    @MaLoai      tinyint        = NULL,
    @TenLoai     nvarchar(50)   = NULL
AS
BEGIN
    SET NOCOUNT ON;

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
    WHERE (@Quan        IS NULL OR nt.Quan     = @Quan)
      AND (@MaLoai      IS NULL OR nt.MaLoai   = @MaLoai)
      AND (@TenLoai     IS NULL OR ln.TenLoai  = @TenLoai)
      AND (@DienTichTu  IS NULL OR nt.DienTich >= @DienTichTu)
      AND (@DienTichDen IS NULL OR nt.DienTich <= @DienTichDen)
      AND (@NgayTu      IS NULL OR nt.NgayDang >= @NgayTu)
      AND (@NgayDen     IS NULL OR nt.NgayDang <= @NgayDen)
      AND (@GiaTu       IS NULL OR nt.Gia      >= @GiaTu)
      AND (@GiaDen      IS NULL OR nt.Gia      <= @GiaDen)
    ORDER BY nt.NgayDang DESC, nt.MaNhaTro ASC
    OPTION (RECOMPILE);
END;
GO

/*==============================================================================
  Y3.2b - Hàm trả về mã người dùng thỏa mãn giá trị các cột của NGUOIDUNG
==============================================================================*/
IF OBJECT_ID(N'dbo.fn_MaNguoiDung', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_MaNguoiDung;
GO

CREATE FUNCTION dbo.fn_MaNguoiDung
(
    @MaND      int          = NULL,
    @HoTen     nvarchar(60) = NULL,
    @GioiTinh  nchar(1)     = NULL,
    @DienThoai varchar(15)  = NULL,
    @SoNha     nvarchar(15) = NULL,
    @Duong     nvarchar(80) = NULL,
    @Phuong    nvarchar(50) = NULL,
    @Quan      nvarchar(40) = NULL,
    @Email     varchar(120) = NULL
)
RETURNS int
AS
BEGIN
    IF @MaND IS NULL AND @HoTen IS NULL AND @GioiTinh IS NULL
        AND @DienThoai IS NULL AND @SoNha IS NULL AND @Duong IS NULL
        AND @Phuong IS NULL AND @Quan IS NULL AND @Email IS NULL
        RETURN NULL;

    DECLARE @KetQua int;

    SELECT TOP (1) @KetQua = MaND
    FROM dbo.NGUOIDUNG
    WHERE (@MaND      IS NULL OR MaND      = @MaND)
      AND (@HoTen     IS NULL OR HoTen     = @HoTen)
      AND (@GioiTinh  IS NULL OR GioiTinh  = @GioiTinh)
      AND (@DienThoai IS NULL OR DienThoai = @DienThoai)
      AND (@SoNha     IS NULL OR SoNha     = @SoNha)
      AND (@Duong     IS NULL OR Duong     = @Duong)
      AND (@Phuong    IS NULL OR Phuong    = @Phuong)
      AND (@Quan      IS NULL OR Quan      = @Quan)
      AND (@Email     IS NULL OR Email     = @Email)
    ORDER BY MaND ASC;

    RETURN @KetQua;
END;
GO

/*==============================================================================
  Y3.2c - Hàm trả về tổng số LIKE và DISLIKE của một nhà trọ (Inline TVF)
==============================================================================*/
IF OBJECT_ID(N'dbo.fn_DemDanhGia', N'IF') IS NOT NULL
    DROP FUNCTION dbo.fn_DemDanhGia;
GO

CREATE FUNCTION dbo.fn_DemDanhGia (@MaNhaTro int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        @MaNhaTro AS MaNhaTro,
        COUNT(CASE WHEN TrangThai = 'LIKE'    THEN 1 END) AS TongLike,
        COUNT(CASE WHEN TrangThai = 'DISLIKE' THEN 1 END) AS TongDislike
    FROM dbo.DANHGIA
    WHERE MaNhaTro = @MaNhaTro
);
GO

/*==============================================================================
  Y3.2d - View lưu thông tin TOP 10 nhà trọ có số lượt LIKE nhiều nhất
==============================================================================*/
IF OBJECT_ID(N'dbo.vw_Top10NhaTro', N'V') IS NOT NULL
    DROP VIEW dbo.vw_Top10NhaTro;
GO

CREATE VIEW dbo.vw_Top10NhaTro
AS
SELECT TOP (10)
    nt.MaNhaTro,
    nt.DienTich,
    nt.Gia,
    nt.MoTa,
    nt.NgayDang,
    nd.HoTen AS TenNguoiLienHe,
    nt.SoNha + N' ' + nt.Duong + N', ' + nt.Phuong + N', ' + nt.Quan AS DiaChi,
    nd.SoNha + N' ' + nd.Duong + N', ' + nd.Phuong + N', ' + nd.Quan AS DiaChiLienHe,
    nd.DienThoai,
    nd.Email,
    ISNULL(lk.TongLike, 0) AS TongLike
FROM dbo.NHATRO AS nt
INNER JOIN dbo.NGUOIDUNG AS nd ON nd.MaND = nt.MaLienHe
LEFT JOIN (
    SELECT MaNhaTro, COUNT_BIG(*) AS TongLike
    FROM dbo.DANHGIA
    WHERE TrangThai = 'LIKE'
    GROUP BY MaNhaTro
) AS lk ON lk.MaNhaTro = nt.MaNhaTro
ORDER BY ISNULL(lk.TongLike, 0) DESC, nt.NgayDang DESC, nt.MaNhaTro ASC;
GO

/*==============================================================================
  Y3.2e - SP xem chi tiết đánh giá của một nhà trọ theo mã nhà trọ
==============================================================================*/
IF OBJECT_ID(N'dbo.usp_XemDanhGia', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_XemDanhGia;
GO

CREATE PROCEDURE dbo.usp_XemDanhGia
    @MaNhaTro int = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @MaNhaTro IS NULL OR @MaNhaTro <= 0
    BEGIN
        PRINT N'Lỗi [Xem đánh giá]: Vui lòng nhập mã nhà trọ hợp lệ (> 0).';
        RETURN 1;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = @MaNhaTro)
    BEGIN
        PRINT N'Thông báo [Xem đánh giá]: Mã nhà trọ không tồn tại trong hệ thống.';
        RETURN 2;
    END;

    SELECT
        dg.MaNhaTro,
        nd.HoTen     AS TenNguoiDanhGia,
        dg.TrangThai,
        dg.NoiDung
    FROM dbo.DANHGIA AS dg
    INNER JOIN dbo.NGUOIDUNG AS nd ON nd.MaND = dg.MaND
    WHERE dg.MaNhaTro = @MaNhaTro
    ORDER BY dg.MaND ASC;

    RETURN 0;
END;
GO

/*==============================================================================
  Y3.3.1 - SP xóa nhà trọ và đánh giá nếu tổng DISLIKE lớn hơn tham số truyền vào
==============================================================================*/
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

/*==============================================================================
  Y3.3.2 - SP xóa nhà trọ và đánh giá theo khoảng thời gian đăng tin
==============================================================================*/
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
