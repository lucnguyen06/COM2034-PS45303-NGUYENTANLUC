# Technical Plan: COM2035 Bảo vệ — Test 4 (`COM2035_PS45303_NguyenTanLuc`)

## 1. Architecture & Deliverables
- `bv/COM2035_PS45303_Test4.sql` — Toàn bộ lời giải T-SQL thuần (không chú thích `--`/`/* */`, không `PRINT`), lưu định dạng UTF-8 BOM để mở trên SSMS không lỗi font tiếng Việt.
- `bv/GiaiThich_COM2035_PS45303_Test4.md` — Toàn bộ giải thích, chú thích từng bài, ghi chú kỹ thuật và hướng dẫn mở Database Diagram trên SSMS.
- `bv/EER_COM2035_PS45303_NguyenTanLuc.drawio` — Sơ đồ EER/ERD định dạng Draw.io (Crow's Foot 1 — 0..*) mô tả trực quan 2 bảng `the_thu_vien` và `phieu_muon_sach`.
- `bv/EER_COM2035_PS45303_NguyenTanLuc.png` — Hình ảnh sơ đồ EER độ phân giải cao để xem nhanh hoặc chèn báo cáo.

## 2. Key Technical Decisions
1. **Unicode tiếng Việt trên SQL Server (`SQL_Latin1_General_CP1_CI_AS`):**
   - Đề dùng cách ghi `Varchar(50)` (phong cách MySQL EER), nhưng SQL Server với collation `SQL_Latin1_General_CP1_CI_AS` sẽ làm mất dấu tiếng Việt nếu dùng `VARCHAR`. Vì vậy sử dụng `NVARCHAR(50)` cho `Ho_ten`, `Dia_chi` và tiền tố `N'...'` trong `INSERT INTO`, kèm chú thích giải thích ngay trong script.
2. **Định dạng ngày an toàn (`SET DATEFORMAT ymd`):**
   - Đặt `SET DATEFORMAT ymd;` trước khi nạp dữ liệu và chạy `UPDATE` để mọi chuỗi `'YYYY-MM-DD'` (`'2021-07-06'`, `'2023-06-03'`) luôn được phân tích đúng năm-tháng-ngày bất kể ngôn ngữ phiên làm việc.
3. **Không đặt `CHECK (SL_muon <= 5)` ở cấp bảng:**
   - Trong SQL Server, `CHECK` chạy trước `AFTER INSERT` trigger. Để Trigger `trg_KiemTraSLMuon` ở Bài 2.3 trực tiếp thực thi quy tắc `SL_muon <= 5` và có thể kiểm chứng bằng câu lệnh `INSERT`, ràng buộc `SL_muon <= 5` được giao hoàn toàn cho Trigger.
4. **View `BanDocChuaTra` có thể `UPDATE`:**
   - Định nghĩa `SELECT So_phieu, Ngay_muon, Ngay_tra, SL_muon, mathe FROM dbo.phieu_muon_sach WHERE Ngay_tra IS NULL;` **không** gắn `WITH CHECK OPTION`. Nhờ đó `UPDATE dbo.BanDocChuaTra SET Ngay_tra = '2023-06-03' WHERE mathe = 'The02' AND Ngay_tra IS NULL;` thực thi thành công (1 row affected) và tự động loại `The02` khỏi danh sách chưa trả.
5. **Kiểm thử Trigger không làm gián đoạn script tổng:**
   - Trong khối test Bài 2.3, câu `INSERT` vi phạm (`SL_muon = 6`) được bọc trong `BEGIN TRY ... END TRY BEGIN CATCH ... END CATCH` để in rõ thông điệp lỗi từ Trigger mà vẫn tiếp tục chạy câu `INSERT` hợp lệ (`SL_muon = 4`) và Bài 2.4.

## 3. Verification Strategy
- Thực thi trực tiếp `bv/COM2035_PS45303_Test4.sql` bằng `SQLCMD.EXE -S ".\SQLEXPRESS" -E -C -f 65001` hai lần liên tiếp để xác minh tính idempotent và kiểm chứng mọi kết quả đầu ra.
- Xác nhận định dạng UTF-8 BOM của file `.sql` và kiểm tra trực quan hình ảnh `bv/EER_COM2035_PS45303_NguyenTanLuc.png` bằng `read_file`.
