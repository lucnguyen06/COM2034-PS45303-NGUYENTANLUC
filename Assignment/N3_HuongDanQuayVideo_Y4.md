# Hướng dẫn thực hiện Video Y4 (N3) & Đóng gói nộp bài LMS

**Môn học:** COM2034 — Quản trị Cơ sở dữ liệu với SQL Server  
**Sinh viên:** Nguyễn Tấn Lực · **MSSV:** PS45303 · **Tài khoản đăng nhập:** `LucNTPS45303`  
**CSDL thực hành:** `QLNHATRO_LucNTPS45303` trên `.\SQLEXPRESS`

---

## Phần 1: Chuẩn bị tên máy tính (Bắt buộc theo trang 8 đề bài)

Đề bài yêu cầu: *"Sinh viên thay đổi tên máy tính là tên đăng nhập của mình và thực hiện quay video trên máy tính đó."*

1. Mở **PowerShell (Run as Administrator)** và kiểm tra tên máy hiện tại:
   ```powershell
   hostname
   ```
2. Đổi tên máy tính sang `LucNTPS45303` và khởi động lại máy:
   ```powershell
   Rename-Computer -NewName "LucNTPS45303" -Restart
   ```
3. Sau khi máy khởi động lại, kiểm tra chắc chắn `hostname` hiển thị `LucNTPS45303`, và dịch vụ `SQL Server (SQLEXPRESS)` đang chạy (`Running`).
4. Nếu bạn vừa đổi tên máy tính mà SQL Server báo tên instance cũ khi kiểm tra `@@SERVERNAME`, mở SSMS bằng **Windows Authentication** vào `.\SQLEXPRESS` và chạy lệnh kiểm tra `SELECT @@SERVERNAME;` (hoặc cập nhật nếu cần).

---

## Phần 2: Kịch bản quay Video thao tác Y4 trên SSMS (~3–5 phút)

Mở phần mềm quay màn hình (OBS Studio, Camtasia hoặc Xbox Game Bar), bắt đầu ghi hình toàn màn hình và thực hiện lần lượt các bước sau:

### Bước 1: Mở kiểm tra tên máy & mở SSMS
- Mở CMD/PowerShell gõ `hostname` (hiển thị `LucNTPS45303`) để giảng viên thấy rõ tên máy tính.
- Mở **SQL Server Management Studio (SSMS)**, kết nối tới `.\SQLEXPRESS` bằng **Windows Authentication**.
- Mở rộng **Databases** → chỉ vào `QLNHATRO_LucNTPS45303` (cho thấy đã có sẵn 4 bảng, View, Stored Procedures, Functions).

### Bước 2: Chạy lại / trình bày script tạo và phân quyền người dùng (`Y4_1_TaoNguoiDung_PhanQuyen.sql`)
- Mở tệp `Assignment\Y4_1_TaoNguoiDung_PhanQuyen.sql` trong SSMS và nhấn **F5 (Execute)** để chứng minh tạo 2 tài khoản:
  - `Admin_LucNTPS45303` (mật khẩu: `Admin@LucNT45303!`)
  - `User_LucNTPS45303` (mật khẩu: `User@LucNT45303!`)
- Trong **Object Explorer**, mở rộng:
  - **Security → Logins**: cho thấy `Admin_LucNTPS45303` và `User_LucNTPS45303`.
  - **Databases → QLNHATRO_LucNTPS45303 → Security → Users**: bấm chuột phải vào từng user chọn **Properties** để show:
    - `Admin_LucNTPS45303` thuộc role `db_owner` duy nhất trong `QLNHATRO_LucNTPS45303` (tab *Membership*), không có server role `sysadmin`.
    - `User_LucNTPS45303` được cấp quyền `SELECT/INSERT/UPDATE/DELETE/REFERENCES` trên 4 bảng, `SELECT` trên `vw_Top10NhaTro` & `fn_DemDanhGia`, `EXECUTE` trên 7 SP & `fn_MaNguoiDung` (tab *Securables*).

### Bước 3: Kết nối bằng tài khoản Thứ nhất (`Admin_LucNTPS45303`) & Sao lưu CSDL
- Trên SSMS, bấm **Connect → Database Engine**:
  - Server name: `.\SQLEXPRESS`
  - Authentication: **SQL Server Authentication**
  - Login: `Admin_LucNTPS45303`
  - Password: `Admin@LucNT45303!`
- Chứng minh phạm vi quyền:
  - Mở `Databases → QLNHATRO_LucNTPS45303 → Tables` → `SELECT TOP 10 * FROM dbo.NHATRO;` chạy thành công.
  - Thử truy cập CSDL khác (nếu có, ví dụ `QLNHATRO` hoặc `msdb`) để thấy tài khoản không thể mở CSDL khác.
- Mở file `Assignment\Y4_2_SaoLuuCSDL.sql` trong tab truy vấn **đang kết nối bằng `Admin_LucNTPS45303`** và nhấn **F5 (Execute)** (hoặc chuột phải vào `QLNHATRO_LucNTPS45303` → **Tasks → Back Up...**).
- Cho thấy thông báo sao lưu thành công và file `QLNHATRO_LucNTPS45303_Backup.bak` đã được tạo trong thư mục `Backup` của SQL Server.

### Bước 4: Kết nối bằng tài khoản Thứ hai (`User_LucNTPS45303`) & Kiểm chứng quyền
- Kết nối thêm một phiên SSMS mới với:
  - Login: `User_LucNTPS45303`
  - Password: `User@LucNT45303!`
- Mở Query mới trên CSDL `QLNHATRO_LucNTPS45303` và chạy thử:
  ```sql
  -- 1. Thao tác bảng và thực thi SP / Function / View (Thành công)
  EXEC dbo.usp_TimNhaTro @Quan = N'Cầu Giấy';
  SELECT * FROM dbo.fn_DemDanhGia(1);
  SELECT * FROM dbo.vw_Top10NhaTro;

  -- 2. Thử lệnh quản trị không được cấp quyền (Bị từ chối)
  CREATE TABLE dbo.TestKhongCoQuyen (Id int);
  ```
- Dừng quay video và lưu thành file `.mp4` (ví dụ: `N3_Video_Y4_LucNTPS45303.mp4`, dung lượng khuyến nghị < 25 MB để tổng gói zip < 50 MB).

---

## Phần 3: Đóng gói nộp bài lên LMS

1. Tạo một thư mục tạm (ví dụ `COM2034_LucNTPS45303_Assignment`) và sao chép các sản phẩm sau vào đúng cấu trúc:
   - **N1 (CSDL & Scripts):**
     - `01_ThietKe_DuLieu.sql`
     - `Y3_1_ThemThongTin.sql`
     - `Y3_2a_TimKiemNhaTro.sql`
     - `Y3_2b_HamMaNguoiDung.sql`
     - `Y3_2c_HamDemLikeDislike.sql`
     - `Y3_2d_ViewTop10NhaTro.sql`
     - `Y3_2e_XemDanhGiaNhaTro.sql`
     - `Y3_3_1_XoaNhaTroTheoDislike.sql`
     - `Y3_3_2_XoaNhaTroTheoNgay.sql`
     - `Y4_1_TaoNguoiDung_PhanQuyen.sql`
     - `Y4_2_SaoLuuCSDL.sql`
     - `ERD_QLNHATRO.drawio`
     - Thư mục `N1_CSDL\` chứa `QLNHATRO_LucNTPS45303.mdf`, `QLNHATRO_LucNTPS45303_log.ldf` (và `QLNHATRO_LucNTPS45303_Backup.bak`)
   - **N2 (Báo cáo Word gốc):**
     - `N2_BaoCao_COM2034_LucNTPS45303.docx`
   - **N3 (Video Y4):**
     - File video `.mp4` bạn vừa quay ở Phần 2.
2. **Kiểm tra bắt buộc trước khi nén:**
   - **KHÔNG** đưa file đề bài `COM2034_Assignment.pdf` vào file nén.
   - **KHÔNG** đặt mật khẩu file nén `.zip` hoặc file `.docx`.
   - Kiểm tra tổng dung lượng file `.zip` nhỏ hơn giới hạn LMS (**< 50 MB**).
3. Nén thành file `.zip` đặt tên theo định dạng:
   - **`COM2034_LucNTPS45303_Assignment.zip`** (hoặc `LucNTPS45303_Assignment.zip` nếu giảng viên lớp bạn yêu cầu mẫu ở trang 1 — hãy đối chiếu thông báo của giảng viên trên LMS).
