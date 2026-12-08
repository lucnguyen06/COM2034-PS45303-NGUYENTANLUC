# QLNHATRO_LucNTPS45303 Constitution

## Core Principles

### I. Rubric & Specification Fidelity (Grade A Target)
Every deliverable must satisfy all functional, architectural, security, and packaging requirements of `Assignment/COM2034_Assignment.pdf` (Y1–Y4, N1–N3) at Grade A level (70%–100%). Database name must be `QLNHATRO_LucNTPS45303`.

### II. Schema Alignment with ERD
Database tables, columns, data types, keys, and constraints must match `Assignment/ERD_QLNHATRO.drawio`: `dbo.LOAINHA`, `dbo.NGUOIDUNG`, `dbo.NHATRO`, and `dbo.DANHGIA`. Existing database `QLNHATRO` and `Lab5/` scripts remain untouched.

### III. Idempotency & SQL Server Tooling Compatibility
All `.sql` scripts must be re-runnable without side effects or errors (`IF DB_ID(...) IS NULL`, `IF OBJECT_ID(...) IS NOT NULL DROP ...`), clearly formatted with comments, and saved as UTF-8 with BOM so SQL Server Management Studio (SSMS) and `sqlcmd -f 65001` preserve Vietnamese Unicode characters.

### IV. Defensive Validation, Transactions & Query Optimization
- Stored Procedures must validate NOT NULL required inputs, domain/CHECK bounds, and foreign key / uniqueness constraints, returning clear Vietnamese feedback.
- Deletion Stored Procedures must execute inside explicit atomic transactions (`BEGIN TRANSACTION` / savepoints + `TRY...CATCH`) so child reviews (`DANHGIA`) and parent rentals (`NHATRO`) succeed or roll back together.
- Queries must use SARGable predicates backed by targeted non-clustered indexes.

### V. Least-Privilege Security & Live Verification
- SQL Server logins and database users (`Admin_LucNTPS45303`, `User_LucNTPS45303`) must enforce database-scoped isolation and least privilege.
- All scripts, negative permission checks, backups, and exports must be executed and verified live against `.\SQLEXPRESS` before finalizing.

## Deliverable Packaging Rules
- Product N1: `.sql` scripts (`01`–`05`), `ERD_QLNHATRO.drawio`, and clean `.mdf` / `.ldf` (+ `.bak`) files in `Assignment/N1_CSDL/`.
- Product N2: Native Word `.docx` report (`Assignment/N2_BaoCao_COM2034_LucNTPS45303.docx`), never exported from another format.
- Product N3: Step-by-step Y4 video recording guide (`Assignment/N3_HuongDanQuayVideo_Y4.md`).
- Never include `COM2034_Assignment.pdf` in the LMS submission archive.

**Version**: 1.0.0 | **Ratified**: 2026-12-08 | **Last Amended**: 2026-12-08
