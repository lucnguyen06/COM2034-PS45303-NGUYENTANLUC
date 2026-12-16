# Feature Specification: COM2035 Bảo vệ — Test 4 (`COM2035_PS45303_NguyenTanLuc`)

**Source Document:** `bv/BayTT_COM2035_Test 4.docx`  
**Student:** Nguyễn Tấn Lực · **MSSV:** `PS45303`  
**DBMS Target:** Microsoft SQL Server (`.\SQLEXPRESS`)

## 1. Requirements

### Bài 1: Tạo CSDL, Tạo Bảng, Model EER & Nhập Dữ Liệu Mẫu
1. **Tạo CSDL:** Tên `COM2035_PS45303_NguyenTanLuc` (theo mẫu `COM2035_MaSV_TSV` (Tên Sinh Viên, đề ghi nhầm `_TV`)).
2. **Tạo 2 bảng và quan hệ 1–N (cho Model EER / Database Diagram):**
   - `dbo.the_thu_vien` (Thẻ thư viện):
     - `Mathe VARCHAR(5) NOT NULL` — `PRIMARY KEY` (ràng buộc `UQ, NN` + in đậm gạch chân trong đề).
     - `Ho_ten NVARCHAR(50) NOT NULL` — Họ tên bạn đọc (`NN`; dùng `NVARCHAR(50)` trên SQL Server collation `SQL_Latin1_General_CP1_CI_AS` để lưu đúng Unicode tiếng Việt).
     - `Dia_chi NVARCHAR(50) NULL` — Địa chỉ bạn đọc.
   - `dbo.phieu_muon_sach` (Phiếu mượn sách):
     - `So_phieu INT NOT NULL` — `PRIMARY KEY` (không dùng `IDENTITY` vì dữ liệu mẫu và câu kiểm thử truyền tường minh giá trị `So_phieu`).
     - `Ngay_muon DATETIME NOT NULL` — Ngày mượn sách.
     - `Ngay_tra DATETIME NULL` — Ngày trả sách.
     - `SL_muon INT NOT NULL` — Số lượng sách mượn (không đặt `CHECK (SL_muon <= 5)` ở cấp bảng để Trigger Bài 2.3 chịu trách nhiệm kiểm tra và có thể kiểm thử trực tiếp).
     - `mathe VARCHAR(5) NOT NULL` — `FOREIGN KEY` tham chiếu `dbo.the_thu_vien(Mathe)`.
3. **Nhập dữ liệu mẫu (`INSERT INTO`):**
   - `the_thu_vien`: 7 bản ghi (`The01`..`The07`), giữ đúng giá trị `NULL` ở `Dia_chi` của `The04`, `The06`, `The07`.
   - `phieu_muon_sach`: 6 bản ghi (`So_phieu` `1`..`6`), giữ đúng giá trị `NULL` ở `Ngay_tra` của phiếu `3` (`The01`) và phiếu `4` (`The02`).

### Bài 2: Stored Procedure, Function, Trigger, View
1. **Stored Procedure (`dbo.sp_HienThiBanDocTheoSLMuon`):**
   - Tham số đầu vào: `@SL_muon INT`.
   - Hiển thị thông tin bạn đọc có số sách mượn lớn hơn tham số truyền vào (`pm.SL_muon > @SL_muon`), gồm đúng 3 cột: `Mathe`, `Ho_ten`, `SL_muon`.
   - Kèm câu lệnh `EXEC` kiểm thử.
2. **Scalar Function (`dbo.fn_TongSLSachMuon`):**
   - Tham số đầu vào: `@Mathe VARCHAR(5)`.
   - Trả về `INT`: tổng số lượng sách mượn của bạn đọc đó (`ISNULL(SUM(SL_muon), 0)` để bạn đọc chưa mượn sách trả về `0` thay vì `NULL`).
   - Truy vấn hiển thị **tất cả** 7 bạn đọc gồm `Mathe`, `Ho_ten`, `TongSL_SachMuon` sử dụng hàm `dbo.fn_TongSLSachMuon(Mathe)`.
3. **Trigger (`dbo.trg_KiemTraSLMuon`):**
   - Trigger `AFTER INSERT` trên `dbo.phieu_muon_sach`, yêu cầu phiếu mượn mới thêm phải có `SL_muon <= 5`.
   - Thiết kế set-based (`IF EXISTS (SELECT 1 FROM inserted WHERE SL_muon > 5)`) để xử lý đúng cả `INSERT` 1 dòng và nhiều dòng, phát thông báo lỗi (`RAISERROR`) và `ROLLBACK TRANSACTION`.
   - Kèm truy vấn `INSERT INTO` kiểm thử cả 2 kịch bản: vi phạm (`SL_muon = 6` -> bị Trigger chặn) và hợp lệ (`SL_muon = 4` -> thêm thành công).
4. **View (`dbo.BanDocChuaTra`) & UPDATE qua View:**
   - Gồm tất cả các cột của `dbo.phieu_muon_sach` (`So_phieu, Ngay_muon, Ngay_tra, SL_muon, mathe`) với điều kiện `WHERE Ngay_tra IS NULL` (không dùng `WITH CHECK OPTION` để lệnh `UPDATE Ngay_tra` qua View thực thi thành công).
   - Câu lệnh cập nhật `Ngay_tra = '2023-06-03'` cho mã thẻ `'The02'` (`Ngay_tra IS NULL`) thông qua View `dbo.BanDocChuaTra`.

## 2. Acceptance Criteria
- Script `bv/COM2035_PS45303_Test4.sql` được lưu UTF-8 BOM, chạy thành công không lỗi phát sinh ngoài ý muốn trên `.\SQLEXPRESS` và hỗ trợ chạy lặp lại (idempotent).
- `the_thu_vien` có đủ 7 dòng với tiếng Việt nguyên vẹn dấu; `phieu_muon_sach` có đủ 6 dòng ban đầu với ngày tháng chuẩn `YYYY-MM-DD`.
- `EXEC dbo.sp_HienThiBanDocTheoSLMuon @SL_muon = 2` trả về đúng 2 dòng (`The03` SL 3 và `The03` SL 4); với `@SL_muon = 1` trả về 4 dòng.
- Truy vấn hàm `dbo.fn_TongSLSachMuon` trả về đủ 7 bạn đọc với tổng chính xác: `The01=3, The02=1, The03=7, The04=0, The05=2, The06=0, The07=0`.
- Trigger chặn bản ghi có `SL_muon = 6` (rollback, không tồn tại trong bảng) và cho phép bản ghi có `SL_muon = 4` (tồn tại trong bảng).
- `UPDATE dbo.BanDocChuaTra SET Ngay_tra = '2023-06-03' WHERE mathe = 'The02' AND Ngay_tra IS NULL` cập nhật thành công 1 dòng trong `phieu_muon_sach` (`So_phieu = 4`) và dòng này không còn xuất hiện trong `BanDocChuaTra`.
- Sơ đồ EER/ERD (`bv/EER_COM2035_PS45303_NguyenTanLuc.drawio` và `bv/EER_COM2035_PS45303_NguyenTanLuc.png`) thể hiện đầy đủ 2 bảng, kiểu dữ liệu, PK/FK, và quan hệ `1 — 0..*`.
