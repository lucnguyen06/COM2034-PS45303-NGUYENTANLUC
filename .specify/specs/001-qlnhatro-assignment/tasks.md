# Tasks: COM2034 Assignment (`QLNHATRO_LucNTPS45303`)

- [x] T001 Initialize GitHub Spec Kit and author `constitution.md`, `spec.md`, `plan.md`, `tasks.md`
- [x] T002 Sync title in `Assignment/ERD_QLNHATRO.drawio` to `QLNHATRO_LucNTPS45303`
- [x] T003 Author `Assignment/01_ThietKe_DuLieu.sql` (schema, constraints, 6 indexes, 4/12/12/22 seed rows, UTF-8 BOM)
- [x] T004 Author split Y3 scripts (`Y3_1_ThemThongTin.sql`, `Y3_2a`–`Y3_2e`, `Y3_3_1`–`Y3_3_2`, each with `IF OBJECT_ID` guard + embedded tests, UTF-8 BOM)
- [x] T005 Verify all 8 split Y3 scripts on `.\SQLEXPRESS` and confirm base counts `(4, 12, 12, 22)` stay intact
- [x] T006 Author `Assignment/Y4_1_TaoNguoiDung_PhanQuyen.sql` and `Assignment/Y4_2_SaoLuuCSDL.sql` (Y4 security & backup, UTF-8 BOM)
- [x] T007 Execute all 11 split scripts (`01_ThietKe_DuLieu.sql` + `Y3_*` + `Y4_*`) on `.\SQLEXPRESS`, test Admin & User login boundaries, and confirm idempotency
- [x] T008 Export clean `.mdf`, `_log.ldf`, and `.bak` into `Assignment/N1_CSDL/` and confirm DB stays `ONLINE` / `MULTI_USER`
- [x] T009 Generate native `.docx` report `Assignment/N2_BaoCao_COM2034_LucNTPS45303.docx` with embedded ERD PNG and verify OOXML integrity
- [x] T010 Author `Assignment/N3_HuongDanQuayVideo_Y4.md` and run final workspace & Spec Kit verification
