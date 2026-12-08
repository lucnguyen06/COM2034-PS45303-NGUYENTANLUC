/*==============================================================================
  COM2034 - Quản trị Cơ sở dữ liệu với SQL Server
  Assignment - Yêu cầu Y4.1: Tạo 2 người dùng CSDL và phân quyền theo vai trò
  Sinh viên : Nguyễn Tấn Lực
  MSSV      : PS45303
  Tài khoản : LucNTPS45303
  CSDL      : QLNHATRO_LucNTPS45303
==============================================================================*/

USE master;
GO

SET NOCOUNT ON;

/*------------------------------------------------------------------------------
  1. Tạo / cập nhật 2 SQL Server Login trên Instance (Mixed Mode Authentication)
     - Admin_LucNTPS45303: Quản trị CSDL QLNHATRO_LucNTPS45303
     - User_LucNTPS45303 : Người dùng thông thường thao tác dữ liệu & thực thi SP/FN
------------------------------------------------------------------------------*/
IF SUSER_ID(N'Admin_LucNTPS45303') IS NULL
BEGIN
    CREATE LOGIN [Admin_LucNTPS45303]
        WITH PASSWORD         = N'Admin@LucNT45303!',
             DEFAULT_DATABASE = [QLNHATRO_LucNTPS45303],
             CHECK_EXPIRATION = OFF,
             CHECK_POLICY     = ON;
END
ELSE
BEGIN
    ALTER LOGIN [Admin_LucNTPS45303]
        WITH PASSWORD         = N'Admin@LucNT45303!',
             DEFAULT_DATABASE = [QLNHATRO_LucNTPS45303],
             CHECK_EXPIRATION = OFF,
             CHECK_POLICY     = ON;
    ALTER LOGIN [Admin_LucNTPS45303] ENABLE;
END;

IF SUSER_ID(N'User_LucNTPS45303') IS NULL
BEGIN
    CREATE LOGIN [User_LucNTPS45303]
        WITH PASSWORD         = N'User@LucNT45303!',
             DEFAULT_DATABASE = [QLNHATRO_LucNTPS45303],
             CHECK_EXPIRATION = OFF,
             CHECK_POLICY     = ON;
END
ELSE
BEGIN
    ALTER LOGIN [User_LucNTPS45303]
        WITH PASSWORD         = N'User@LucNT45303!',
             DEFAULT_DATABASE = [QLNHATRO_LucNTPS45303],
             CHECK_EXPIRATION = OFF,
             CHECK_POLICY     = ON;
    ALTER LOGIN [User_LucNTPS45303] ENABLE;
END;
GO

/*------------------------------------------------------------------------------
  2. Tạo Database User và phân quyền trong CSDL QLNHATRO_LucNTPS45303
------------------------------------------------------------------------------*/
USE [QLNHATRO_LucNTPS45303];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- 2.1 Tạo hoặc ánh xạ lại Database User cho Admin_LucNTPS45303
    IF USER_ID(N'Admin_LucNTPS45303') IS NULL
        CREATE USER [Admin_LucNTPS45303] FOR LOGIN [Admin_LucNTPS45303];
    ELSE
        ALTER USER [Admin_LucNTPS45303] WITH LOGIN = [Admin_LucNTPS45303];

    -- 2.2 Tạo hoặc ánh xạ lại Database User cho User_LucNTPS45303
    IF USER_ID(N'User_LucNTPS45303') IS NULL
        CREATE USER [User_LucNTPS45303] FOR LOGIN [User_LucNTPS45303];
    ELSE
        ALTER USER [User_LucNTPS45303] WITH LOGIN = [User_LucNTPS45303];

    -- 2.3 Phân quyền Quản trị CSDL (chỉ có toàn quyền trên QLNHATRO_LucNTPS45303)
    IF ISNULL(IS_ROLEMEMBER(N'db_owner', N'Admin_LucNTPS45303'), 0) = 0
        ALTER ROLE [db_owner] ADD MEMBER [Admin_LucNTPS45303];

    -- 2.4 Phân quyền Người dùng thông thường (toàn quyền thao tác bảng + View + SP + Function)
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.LOAINHA   TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.NGUOIDUNG TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.NHATRO    TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.DANHGIA   TO [User_LucNTPS45303];

    GRANT SELECT ON OBJECT::dbo.vw_Top10NhaTro TO [User_LucNTPS45303];

    GRANT EXECUTE ON OBJECT::dbo.usp_ThemNguoiDung        TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_ThemNhaTro           TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_ThemDanhGia          TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_TimNhaTro            TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_XemDanhGia           TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_XoaNhaTroTheoDislike TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_XoaNhaTroTheoNgay    TO [User_LucNTPS45303];

    GRANT EXECUTE ON OBJECT::dbo.fn_MaNguoiDung TO [User_LucNTPS45303]; -- Hàm vô hướng dùng EXECUTE
    GRANT SELECT  ON OBJECT::dbo.fn_DemDanhGia  TO [User_LucNTPS45303]; -- Hàm bảng nội tuyến dùng SELECT

    COMMIT TRANSACTION;
    PRINT N'Tạo login, user và phân quyền trên QLNHATRO_LucNTPS45303 thành công.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/*------------------------------------------------------------------------------
  3. Kiểm chứng ma trận quyền của Admin_LucNTPS45303 và User_LucNTPS45303
------------------------------------------------------------------------------*/
DECLARE @AdminLaDbOwner   int = ISNULL(IS_ROLEMEMBER(N'db_owner', N'Admin_LucNTPS45303'), 0),
        @AdminLaSysAdmin  int = ISNULL(IS_SRVROLEMEMBER(N'sysadmin', N'Admin_LucNTPS45303'), 0);

DECLARE @CanSelect   int,
        @CanInsert   int,
        @CanUpdate   int,
        @CanDelete   int,
        @CanView     int,
        @CanExecSP   int,
        @CanScalarFN int,
        @CanInlineTVF int,
        @CanBackup   int;

EXECUTE AS USER = N'User_LucNTPS45303';
SELECT
    @CanSelect    = HAS_PERMS_BY_NAME(N'dbo.NHATRO',            N'OBJECT',   N'SELECT'),
    @CanInsert    = HAS_PERMS_BY_NAME(N'dbo.NHATRO',            N'OBJECT',   N'INSERT'),
    @CanUpdate    = HAS_PERMS_BY_NAME(N'dbo.NHATRO',            N'OBJECT',   N'UPDATE'),
    @CanDelete    = HAS_PERMS_BY_NAME(N'dbo.NHATRO',            N'OBJECT',   N'DELETE'),
    @CanView      = HAS_PERMS_BY_NAME(N'dbo.vw_Top10NhaTro',    N'OBJECT',   N'SELECT'),
    @CanExecSP    = HAS_PERMS_BY_NAME(N'dbo.usp_TimNhaTro',     N'OBJECT',   N'EXECUTE'),
    @CanScalarFN  = HAS_PERMS_BY_NAME(N'dbo.fn_MaNguoiDung',    N'OBJECT',   N'EXECUTE'),
    @CanInlineTVF = HAS_PERMS_BY_NAME(N'dbo.fn_DemDanhGia',     N'OBJECT',   N'SELECT'),
    @CanBackup    = HAS_PERMS_BY_NAME(DB_NAME(),                N'DATABASE', N'BACKUP DATABASE');
REVERT;

SELECT
    @AdminLaDbOwner  AS Admin_DbOwner_QLNHATRO,
    @AdminLaSysAdmin AS Admin_SysAdmin_Server,
    @CanSelect       AS User_SelectBang,
    @CanInsert       AS User_InsertBang,
    @CanUpdate       AS User_UpdateBang,
    @CanDelete       AS User_DeleteBang,
    @CanView         AS User_SelectView,
    @CanExecSP       AS User_ExecSP,
    @CanScalarFN     AS User_ExecScalarFN,
    @CanInlineTVF    AS User_SelectTVF,
    @CanBackup       AS User_BackupDB;

IF @AdminLaDbOwner <> 1 OR @AdminLaSysAdmin <> 0
    RAISERROR(N'Lỗi phân quyền: Vai trò của Admin_LucNTPS45303 không đúng phạm vi CSDL.', 16, 1);

IF ISNULL(@CanSelect, 0) <> 1 OR ISNULL(@CanInsert, 0) <> 1
    OR ISNULL(@CanUpdate, 0) <> 1 OR ISNULL(@CanDelete, 0) <> 1
    OR ISNULL(@CanView, 0) <> 1 OR ISNULL(@CanExecSP, 0) <> 1
    OR ISNULL(@CanScalarFN, 0) <> 1 OR ISNULL(@CanInlineTVF, 0) <> 1
    OR ISNULL(@CanBackup, 1) <> 0
    RAISERROR(N'Lỗi phân quyền: Quyền của User_LucNTPS45303 không khớp cấu hình yêu cầu.', 16, 1);
GO
