# Implementation Plan: COM2034 Assignment (`QLNHATRO_LucNTPS45303`)

**Spec**: `.specify/specs/001-qlnhatro-assignment/spec.md`  
**Target Instance**: `.\SQLEXPRESS` (SQL Server 2025 Express 17.0.1000.7, Mixed Mode Auth)

## Architecture & File Mapping

| File / Artifact | Requirement | Purpose |
|---|---|---|
| `Assignment/ERD_QLNHATRO.drawio` | Y1 | Updated diagram title referencing `QLNHATRO_LucNTPS45303` |
| `Assignment/01_ThietKe_DuLieu.sql` | Y1, Y2 | Creates `QLNHATRO_LucNTPS45303`, 4 tables, PK/FK/UQ/CHECK/DF constraints, 6 indexes, and deterministic seed data (4, 12, 12, 22 rows) |
| `Assignment/Y3_1_ThemThongTin.sql` | Y3.1 | 3 insert SPs (`usp_ThemNguoiDung`, `usp_ThemNhaTro`, `usp_ThemDanhGia`) + 6 transactional test calls |
| `Assignment/Y3_2a_TimKiemNhaTro.sql` | Y3.2a | Search SP (`usp_TimNhaTro`) with Vietnamese formatting + 2 test calls |
| `Assignment/Y3_2b_HamMaNguoiDung.sql` | Y3.2b | Scalar UDF (`fn_MaNguoiDung`) + lookup assertion |
| `Assignment/Y3_2c_HamDemLikeDislike.sql` | Y3.2c | Inline TVF (`fn_DemDanhGia`) + assertions for #1 and #12 |
| `Assignment/Y3_2d_ViewTop10NhaTro.sql` | Y3.2d | View (`vw_Top10NhaTro`) + 10-row verification query |
| `Assignment/Y3_2e_XemDanhGiaNhaTro.sql` | Y3.2e | Review details SP (`usp_XemDanhGia`) + test call for #1 |
| `Assignment/Y3_3_1_XoaNhaTroTheoDislike.sql` | Y3.3.1 | Transactional delete SP (`usp_XoaNhaTroTheoDislike`) + rollback test |
| `Assignment/Y3_3_2_XoaNhaTroTheoNgay.sql` | Y3.3.2 | Transactional delete SP (`usp_XoaNhaTroTheoNgay`) + rollback test |
| `Assignment/Y4_1_TaoNguoiDung_PhanQuyen.sql` | Y4.1 | Creates `Admin_LucNTPS45303` and `User_LucNTPS45303` logins/users, assigns database-scoped permissions, and validates with `HAS_PERMS_BY_NAME` |
| `Assignment/Y4_2_SaoLuuCSDL.sql` | Y4.2 | Verifies `ORIGINAL_LOGIN() = 'Admin_LucNTPS45303'` and executes `BACKUP DATABASE` with `CHECKSUM` |
| `Assignment/N1_CSDL/*` | N1 | Copied `.mdf`, `_log.ldf` (via brief detach/copy/re-attach), and `.bak` |
| `Assignment/N2_BaoCao_COM2034_LucNTPS45303.docx` | N2 | Native Word report generated via Python (`python-docx` + `Pillow`) with embedded ERD diagram and verified execution tables |
| `Assignment/N3_HuongDanQuayVideo_Y4.md` | N3 | Step-by-step PC rename, SSMS Y4 demo, and LMS zip packaging guide |

## Key Technical Decisions
- **Encoding**: All `.sql` files written with UTF-8 BOM (`0xEF 0xBB 0xBF`) so both SSMS and `sqlcmd -f 65001` preserve Vietnamese text.
- **SARGable Search**: `usp_TimNhaTro` uses `(@Param IS NULL OR Col = @Param)` with `OPTION (RECOMPILE)` and composite index `IX_NHATRO_Quan_Loai_Ngay`.
- **Transaction Safety**: Delete SPs detect `@@TRANCOUNT` (`BEGIN TRANSACTION` or `SAVE TRANSACTION`), acquire `UPDLOCK`/`XLOCK`, delete child `DANHGIA` rows before parent `NHATRO` rows, and roll back cleanly on failure.
- **Function Grants**: Scalar UDF receives `GRANT EXECUTE`; inline TVF receives `GRANT SELECT`.
- **Isolation**: `QLNHATRO` database and `Lab5/` scripts remain untouched.
