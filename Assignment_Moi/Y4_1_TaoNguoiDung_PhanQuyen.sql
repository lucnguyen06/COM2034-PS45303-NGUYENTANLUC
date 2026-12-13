/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y4_1_TaoNguoiDung_PhanQuyen.sql (Y4.1 — Tạo tài khoản & Phân quyền)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Tạo 2 Server Login trên master và ánh xạ sang 2 Database User trong
      QLNHATRO_LucNTPS45303:
      1. Admin_LucNTPS45303 (Pass: Admin@LucNT45303!): Vai trò db_owner duy nhất
         trên CSDL QLNHATRO_LucNTPS45303, không có quyền cấp Server (sysadmin = 0)
         và không được phép mở các CSDL khác.
      2. User_LucNTPS45303  (Pass: User@LucNT45303!): Tài khoản ứng dụng được cấp
         quyền DML trên cả 8 bảng, SELECT trên 3 View + Inline TVF fn_DemDanhGia,
         EXECUTE trên toàn bộ 10 Stored Procedure + Scalar UDF fn_MaNguoiDung.
    - Cuối script tự kiểm chứng quyền bằng IS_ROLEMEMBER, IS_SRVROLEMEMBER và
      EXECUTE AS USER + HAS_PERMS_BY_NAME.
================================================================================
*/

USE master;
GO

SET NOCOUNT ON;

-- ============================================================================
-- PHẦN 1: TẠO HOẶC ĐỒNG BỘ HAI TÀI KHOẢN ĐĂNG NHẬP SERVER (LOGINS)
-- ============================================================================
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

USE [QLNHATRO_LucNTPS45303];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- ============================================================================
-- PHẦN 2: TẠO DATABASE USERS VÀ PHÂN QUYỀN CHI TIẾT TRÊN CẢ 8 BẢNG / 15 OBJECT
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    IF USER_ID(N'Admin_LucNTPS45303') IS NULL
        CREATE USER [Admin_LucNTPS45303] FOR LOGIN [Admin_LucNTPS45303];
    ELSE
        ALTER USER [Admin_LucNTPS45303] WITH LOGIN = [Admin_LucNTPS45303];

    IF USER_ID(N'User_LucNTPS45303') IS NULL
        CREATE USER [User_LucNTPS45303] FOR LOGIN [User_LucNTPS45303];
    ELSE
        ALTER USER [User_LucNTPS45303] WITH LOGIN = [User_LucNTPS45303];

    -- 2.1. Người dùng thứ nhất: Quản trị duy nhất trên CSDL QLNHATRO_LucNTPS45303
    IF ISNULL(IS_ROLEMEMBER(N'db_owner', N'Admin_LucNTPS45303'), 0) = 0
        ALTER ROLE [db_owner] ADD MEMBER [Admin_LucNTPS45303];

    -- 2.2. Người dùng thứ hai: Toàn quyền thao tác trên 8 bảng
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.LOAINHA          TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.NGUOIDUNG        TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.NHATRO           TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.DANHGIA          TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.TIENICH          TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.NHATRO_TIENICH   TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.HINHANH_NHATRO   TO [User_LucNTPS45303];
    GRANT SELECT, INSERT, UPDATE, DELETE, REFERENCES ON OBJECT::dbo.LICHHEN_XEMPHONG TO [User_LucNTPS45303];

    -- 2.3. Quyền truy vấn trên 3 View
    GRANT SELECT ON OBJECT::dbo.vw_Top10NhaTro          TO [User_LucNTPS45303];
    GRANT SELECT ON OBJECT::dbo.vw_ThongKeNhaTroTheoQuan TO [User_LucNTPS45303];
    GRANT SELECT ON OBJECT::dbo.vw_ChiTietNhaTroDayDu   TO [User_LucNTPS45303];

    -- 2.4. Quyền thực thi toàn bộ 10 Stored Procedure (7 SP cốt lõi + 3 SP mở rộng)
    GRANT EXECUTE ON OBJECT::dbo.usp_ThemNguoiDung          TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_ThemNhaTro             TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_ThemDanhGia            TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_TimNhaTro              TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_XemDanhGia             TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_XoaNhaTroTheoDislike   TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_XoaNhaTroTheoNgay      TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_DatLichXemPhong        TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_CapNhatTrangThaiNhaTro TO [User_LucNTPS45303];
    GRANT EXECUTE ON OBJECT::dbo.usp_ThemHinhAnhNhaTro      TO [User_LucNTPS45303];

    -- 2.5. Quyền gọi Hàm: Scalar UDF nhận EXECUTE, Inline TVF nhận SELECT
    GRANT EXECUTE ON OBJECT::dbo.fn_MaNguoiDung TO [User_LucNTPS45303];
    GRANT SELECT  ON OBJECT::dbo.fn_DemDanhGia  TO [User_LucNTPS45303];

    COMMIT TRANSACTION;
    PRINT N'Tạo login, user và phân quyền trên QLNHATRO_LucNTPS45303 (8 bảng) thành công.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- ============================================================================
-- PHẦN 3: TỰ KIỂM CHỨNG MA TRẬN PHÂN QUYỀN
-- ============================================================================
DECLARE @AdminLaDbOwner   int = ISNULL(IS_ROLEMEMBER(N'db_owner', N'Admin_LucNTPS45303'), 0),
        @AdminLaSysAdmin  int = ISNULL(IS_SRVROLEMEMBER(N'sysadmin', N'Admin_LucNTPS45303'), 0);

DECLARE @CanSelect      int,
        @CanSelectExt   int,
        @CanInsert      int,
        @CanUpdate      int,
        @CanDelete      int,
        @CanViewTop10   int,
        @CanViewThongKe int,
        @CanExecSP      int,
        @CanExecSPExt   int,
        @CanScalarFN    int,
        @CanInlineTVF   int,
        @CanBackup      int,
        @CanCreateTable int;

EXECUTE AS USER = N'User_LucNTPS45303';
SELECT
    @CanSelect      = HAS_PERMS_BY_NAME(N'dbo.NHATRO',                  N'OBJECT',   N'SELECT'),
    @CanSelectExt   = HAS_PERMS_BY_NAME(N'dbo.TIENICH',                 N'OBJECT',   N'SELECT'),
    @CanInsert      = HAS_PERMS_BY_NAME(N'dbo.NHATRO',                  N'OBJECT',   N'INSERT'),
    @CanUpdate      = HAS_PERMS_BY_NAME(N'dbo.NHATRO',                  N'OBJECT',   N'UPDATE'),
    @CanDelete      = HAS_PERMS_BY_NAME(N'dbo.NHATRO',                  N'OBJECT',   N'DELETE'),
    @CanViewTop10   = HAS_PERMS_BY_NAME(N'dbo.vw_Top10NhaTro',          N'OBJECT',   N'SELECT'),
    @CanViewThongKe = HAS_PERMS_BY_NAME(N'dbo.vw_ThongKeNhaTroTheoQuan',N'OBJECT',   N'SELECT'),
    @CanExecSP      = HAS_PERMS_BY_NAME(N'dbo.usp_TimNhaTro',           N'OBJECT',   N'EXECUTE'),
    @CanExecSPExt   = HAS_PERMS_BY_NAME(N'dbo.usp_DatLichXemPhong',     N'OBJECT',   N'EXECUTE'),
    @CanScalarFN    = HAS_PERMS_BY_NAME(N'dbo.fn_MaNguoiDung',          N'OBJECT',   N'EXECUTE'),
    @CanInlineTVF   = HAS_PERMS_BY_NAME(N'dbo.fn_DemDanhGia',           N'OBJECT',   N'SELECT'),
    @CanBackup      = HAS_PERMS_BY_NAME(DB_NAME(),                      N'DATABASE', N'BACKUP DATABASE'),
    @CanCreateTable = HAS_PERMS_BY_NAME(DB_NAME(),                      N'DATABASE', N'CREATE TABLE');
REVERT;

SELECT
    @AdminLaDbOwner  AS Admin_DbOwner_QLNHATRO,
    @AdminLaSysAdmin AS Admin_SysAdmin_Server,
    @CanSelect       AS User_SelectBangChinh,
    @CanSelectExt    AS User_SelectBangMoRong,
    @CanInsert       AS User_InsertBang,
    @CanUpdate       AS User_UpdateBang,
    @CanDelete       AS User_DeleteBang,
    @CanViewTop10    AS User_SelectViewTop10,
    @CanViewThongKe  AS User_SelectViewThongKe,
    @CanExecSP       AS User_ExecSP,
    @CanExecSPExt    AS User_ExecSPMoRong,
    @CanScalarFN     AS User_ExecScalarFN,
    @CanInlineTVF    AS User_SelectTVF,
    @CanBackup       AS User_BackupDB,
    @CanCreateTable  AS User_CreateTable;

IF @AdminLaDbOwner <> 1 OR @AdminLaSysAdmin <> 0
    RAISERROR(N'Lỗi phân quyền: Vai trò của Admin_LucNTPS45303 không đúng phạm vi CSDL.', 16, 1);

IF ISNULL(@CanSelect, 0) <> 1 OR ISNULL(@CanSelectExt, 0) <> 1
    OR ISNULL(@CanInsert, 0) <> 1 OR ISNULL(@CanUpdate, 0) <> 1 OR ISNULL(@CanDelete, 0) <> 1
    OR ISNULL(@CanViewTop10, 0) <> 1 OR ISNULL(@CanViewThongKe, 0) <> 1
    OR ISNULL(@CanExecSP, 0) <> 1 OR ISNULL(@CanExecSPExt, 0) <> 1
    OR ISNULL(@CanScalarFN, 0) <> 1 OR ISNULL(@CanInlineTVF, 0) <> 1
    OR ISNULL(@CanBackup, 1) <> 0 OR ISNULL(@CanCreateTable, 1) <> 0
    RAISERROR(N'Lỗi phân quyền: Quyền của User_LucNTPS45303 không khớp cấu hình yêu cầu.', 16, 1);
GO
