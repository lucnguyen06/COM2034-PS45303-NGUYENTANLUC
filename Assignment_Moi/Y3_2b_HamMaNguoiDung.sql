/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y3_2b_HamMaNguoiDung.sql (Y3.2b — Hàm vô hướng tìm mã người dùng)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Tạo Scalar UDF dbo.fn_MaNguoiDung nhận toàn bộ 11 tham số tương ứng
      với tất cả các cột của bảng dbo.NGUOIDUNG (bao gồm 2 cột mở rộng
      @NgayDangKy và @TrangThaiTK).
    - Kiểm thử cả trường hợp tìm thấy (MaND = 1) và không tìm thấy (NULL).
================================================================================
*/

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.fn_MaNguoiDung', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_MaNguoiDung;
GO

CREATE FUNCTION dbo.fn_MaNguoiDung
(
    @MaND        int          = NULL,
    @HoTen       nvarchar(60) = NULL,
    @GioiTinh    nchar(1)     = NULL,
    @DienThoai   varchar(15)  = NULL,
    @SoNha       nvarchar(15) = NULL,
    @Duong       nvarchar(80) = NULL,
    @Phuong      nvarchar(50) = NULL,
    @Quan        nvarchar(40) = NULL,
    @Email       varchar(120) = NULL,
    @NgayDangKy  date         = NULL,
    @TrangThaiTK varchar(10)  = NULL
)
RETURNS int
AS
BEGIN
    -- Tránh quét toàn bảng nếu người gọi truyền toàn bộ giá trị NULL
    IF @MaND IS NULL AND @HoTen IS NULL AND @GioiTinh IS NULL
        AND @DienThoai IS NULL AND @SoNha IS NULL AND @Duong IS NULL
        AND @Phuong IS NULL AND @Quan IS NULL AND @Email IS NULL
        AND @NgayDangKy IS NULL AND @TrangThaiTK IS NULL
        RETURN NULL;

    DECLARE @KetQua int;

    SELECT TOP (1) @KetQua = MaND
    FROM dbo.NGUOIDUNG
    WHERE (@MaND        IS NULL OR MaND        = @MaND)
      AND (@HoTen       IS NULL OR HoTen       = @HoTen)
      AND (@GioiTinh    IS NULL OR GioiTinh    = @GioiTinh)
      AND (@DienThoai   IS NULL OR DienThoai   = @DienThoai)
      AND (@SoNha       IS NULL OR SoNha       = @SoNha)
      AND (@Duong       IS NULL OR Duong       = @Duong)
      AND (@Phuong      IS NULL OR Phuong      = @Phuong)
      AND (@Quan        IS NULL OR Quan        = @Quan)
      AND (@Email       IS NULL OR Email       = @Email)
      AND (@NgayDangKy  IS NULL OR NgayDangKy  = @NgayDangKy)
      AND (@TrangThaiTK IS NULL OR TrangThaiTK = @TrangThaiTK)
    ORDER BY MaND ASC;

    RETURN @KetQua;
END;
GO

-- ============================================================================
-- PHẦN KIỂM THỬ Y3.2b (CASE TÌM THẤY & CASE KHÔNG TỒN TẠI)
-- ============================================================================
SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2b: fn_MaNguoiDung ===';

DECLARE @MaTimThay int, @MaKhongTonTai int;

SET @MaTimThay = dbo.fn_MaNguoiDung(
    NULL,
    N'Nguyễn Văn Thắng',
    N'M',
    '0912345601',
    N'12',
    N'Trần Duy Hưng',
    N'Trung Hòa',
    N'Cầu Giấy',
    'thang.nv@gmail.com',
    '20260801',
    'ACTIVE'
);

SET @MaKhongTonTai = dbo.fn_MaNguoiDung(
    NULL,
    N'Người Dùng Không Tồn Tại',
    NULL, NULL, NULL, NULL, NULL, NULL,
    'khongtontai@gmail.com',
    NULL, NULL
);

SELECT @MaTimThay AS MaNguoiDungTimThay, @MaKhongTonTai AS MaNguoiDungKhongTonTai;

IF ISNULL(@MaTimThay, -1) <> 1 OR @MaKhongTonTai IS NOT NULL
    RAISERROR(N'Lỗi kiểm thử: fn_MaNguoiDung trả về kết quả không khớp kỳ vọng.', 16, 1);
GO
