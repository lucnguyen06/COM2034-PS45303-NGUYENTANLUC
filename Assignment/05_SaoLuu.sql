/*==============================================================================
  COM2034 - Quản trị Cơ sở dữ liệu với SQL Server
  Assignment - Yêu cầu Y4.2: Kết nối bằng tài khoản quản trị & sao lưu CSDL
  Sinh viên : Nguyễn Tấn Lực
  MSSV      : PS45303
  Tài khoản : LucNTPS45303
  CSDL      : QLNHATRO_LucNTPS45303
  Lưu ý     : Mở kết nối tới SQL Server bằng login [Admin_LucNTPS45303] trước khi chạy.
==============================================================================*/

USE [QLNHATRO_LucNTPS45303];
GO

SET NOCOUNT ON;

DECLARE @LoginHienTai sysname        = ORIGINAL_LOGIN();
DECLARE @UserHienTai  sysname        = USER_NAME();
DECLARE @ThuMucBackup nvarchar(4000) = CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultBackupPath'));
DECLARE @BakPath      nvarchar(4000);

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

BACKUP DATABASE [QLNHATRO_LucNTPS45303]
    TO DISK = @BakPath
    WITH FORMAT,
         INIT,
         NAME = N'QLNHATRO_LucNTPS45303 Full Backup',
         CHECKSUM,
         STATS = 10;

PRINT N'Sao lưu CSDL QLNHATRO_LucNTPS45303 thành công bởi tài khoản Admin_LucNTPS45303.';
GO
