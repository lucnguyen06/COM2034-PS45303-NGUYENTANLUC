# Implementation Plan: COM2034 Assignment v2 (`QLNHATRO_LucNTPS45303`)

**Spec**: `.specify/specs/002-qlnhatro-assignment-v2/spec.md`  
**Target Directory**: `Assignment_Moi/`  
**Target Instance**: `.\SQLEXPRESS`

## Architecture & File Mapping

| File / Artifact | Requirement | Purpose |
|---|---|---|
| `Assignment_Moi/00_ChayToanBo_KiemThu.sql` | Master | SQLCMD `:r` runner executing `01`..`Y4_1` + final object/row verification |
| `Assignment_Moi/01_ThietKe_DuLieu.sql` | Y1, Y2 | Drops & creates `QLNHATRO_LucNTPS45303`, 8 tables, 9 FKs, 12 indexes, deterministic seed data (`4,12,12,22,12,30,18,12`) |
| `Assignment_Moi/Y3_1_ThemThongTin.sql` | Y3.1 | 3 insert SPs + 9 transactional test calls |
| `Assignment_Moi/Y3_2a_TimKiemNhaTro.sql` | Y3.2a | `usp_TimNhaTro` with 11 optional filters, 8 formatted columns, `TRY...CATCH`, 4 tests |
| `Assignment_Moi/Y3_2b_HamMaNguoiDung.sql` | Y3.2b | Scalar UDF `fn_MaNguoiDung` matching all 11 `NGUOIDUNG` columns + match/miss tests |
| `Assignment_Moi/Y3_2c_HamDemLikeDislike.sql` | Y3.2c | Inline TVF `fn_DemDanhGia` + tests for `#1`, `#3`, `#12` |
| `Assignment_Moi/Y3_2d_ViewTop10NhaTro.sql` | Y3.2d | View `vw_Top10NhaTro` + verification query |
| `Assignment_Moi/Y3_2e_XemDanhGiaNhaTro.sql` | Y3.2e | `usp_XemDanhGia` with `TRY...CATCH`, zero-review notice, 4 tests |
| `Assignment_Moi/Y3_3_1_XoaNhaTroTheoDislike.sql` | Y3.3.1 | Atomic delete SP (`DANHGIA`, `HINHANH_NHATRO`, `NHATRO_TIENICH`, `LICHHEN_XEMPHONG`, `NHATRO`) + rollback tests |
| `Assignment_Moi/Y3_3_2_XoaNhaTroTheoNgay.sql` | Y3.3.2 | Atomic date-range delete SP across 4 child tables + parent + rollback tests |
| `Assignment_Moi/Y3_4_MoRong_NghiepVu.sql` | Bonus Y1/Y3 | 2 business triggers, 3 workflow SPs, 2 analytics views + transactional tests |
| `Assignment_Moi/Y4_1_TaoNguoiDung_PhanQuyen.sql` | Y4.1 | Creates `Admin_LucNTPS45303` & `User_LucNTPS45303`, grants permissions on 8 tables, 3 views, 2 functions, 10 SPs + verification |
| `Assignment_Moi/Y4_2_SaoLuuCSDL.sql` | Y4.2 | Verifies `Admin_LucNTPS45303` login & executes `BACKUP DATABASE ... WITH CHECKSUM` |
| `Assignment_Moi/ERD_QLNHATRO.drawio` | Y1 | 2-page draw.io diagram (8-table Crow's Foot + 8-entity Chen) |
| `Assignment_Moi/N1_CSDL/*` | N1 | Exported `.mdf`, `_log.ldf` (via detach/copy/re-attach), and `_Backup.bak` |
| `Assignment_Moi/N2_BaoCao_COM2034_LucNTPS45303.docx` | N2 | Upgraded Grade-A+ Word report with cover, TOC, 1NF–3NF, 2 ERDs, GUI+T-SQL Y4, live test tables, rubric checklist |
| `Assignment_Moi/N3_HuongDanQuayVideo_Y4.md` | N3 | Updated Y4 video walkthrough & LMS packaging guide |
| `Assignment_Moi/DongGoi_NopBai_LMS.ps1` | N3 | Automated PowerShell LMS zip packager + validator (`< 50 MB`, excludes `.pdf`) |

## Key Technical Decisions
- **Encoding & Formatting**: All `.sql` files saved as UTF-8 with BOM (`EF BB BF`) and CRLF, formatted with Vietnamese block headers and section comments.
- **Trigger & Seed Consistency**: All seed records in `01_ThietKe_DuLieu.sql` satisfy both bonus triggers (`DANHGIA` has no self-reviews; `LICHHEN_XEMPHONG` has no self-bookings and no pending/confirmed bookings on `'DA_THUE'` listings).
- **Atomic Cascading Deletes**: `Y3_3_1` and `Y3_3_2` delete from all 4 child tables before deleting from `NHATRO`, using `@@TRANCOUNT` savepoints and `XLOCK`/`UPDLOCK, HOLDLOCK`.
- **Clean Isolation**: Existing `Assignment/`, `Lab2/`–`Lab6/`, and `QLNHATRO` remain untouched.
