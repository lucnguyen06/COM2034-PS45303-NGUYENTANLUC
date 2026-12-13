/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y4_2_SaoLuuCSDL.sql (Y4.2 — Sao lưu CSDL bằng tài khoản Admin)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Yêu cầu kết nối bằng tài khoản quản trị CSDL Admin_LucNTPS45303.
    - Kiểm tra danh tính ORIGINAL_LOGIN(), USER_NAME() và vai trò db_owner.
    - Tự động lấy thư mục sao lưu mặc định của instance và thực thi lệnh
      BACKUP DATABASE ... WITH FORMAT, INIT, CHECKSUM ra tệp
      QLNHATRO_LucNTPS45303_Backup.bak.
================================================================================
*/

USE [QLNHATRO_LucNTPS45303];
GO

SET NOCOUNT ON;

DECLARE @LoginHienTai sysname        = ORIGINAL_LOGIN();
DECLARE @UserHienTai  sysname        = USER_NAME();
DECLARE @ThuMucBackup nvarchar(4000) = CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultBackupPath'));
DECLARE @BakPath      nvarchar(4000);

-- 1. Bắt buộc chạy đúng bằng tài khoản thứ nhất Admin_LucNTPS45303
IF @LoginHienTai <> N'Admin_LucNTPS45303'
    OR @UserHienTai <> N'Admin_LucNTPS45303'
    OR ISNULL(IS_ROLEMEMBER(N'db_owner'), 0) <> 1
BEGIN
    RAISERROR(
        N'Lỗi kết nối: Login hiện tại là [%s], User là [%s]. Vui lòng kết nối bằng tài khoản Admin_LucNTPS45303.',
        16, 1, @LoginHienTai, @UserHienTai
    );
    RETURN;
END;

IF NULLIF(@ThuMucBackup, N'') IS NULL
BEGIN
    RAISERROR(N'Không xác định được thư mục sao lưu mặc định của SQL Server.', 16, 1);
    RETURN;
END;

SET @BakPath = @ThuMucBackup
    + CASE WHEN RIGHT(@ThuMucBackup, 1) IN (N'\', N'/') THEN N'' ELSE N'\' END
    + N'QLNHATRO_LucNTPS45303_Backup.bak';

SELECT
    @LoginHienTai AS LoginHienTai,
    @UserHienTai  AS UserCSDL,
    DB_NAME()     AS CoSoDuLieu,
    @BakPath      AS TepSaoLuu;

-- 2. Thực hiện sao lưu đầy đủ có kiểm tổng CHECKSUM
BEGIN TRY
    BACKUP DATABASE [QLNHATRO_LucNTPS45303]
        TO DISK = @BakPath
        WITH FORMAT,
             INIT,
             NAME = N'QLNHATRO_LucNTPS45303 Full Backup (8 Tables)',
             CHECKSUM,
             STATS = 10;

    PRINT N'Sao lưu CSDL QLNHATRO_LucNTPS45303 thành công bởi tài khoản Admin_LucNTPS45303.';
END TRY
BEGIN CATCH
    PRINT N'Lỗi sao lưu CSDL: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO
