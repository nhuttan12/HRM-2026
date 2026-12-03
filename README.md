# HRM 2026 — Hướng dẫn chức năng

Tài liệu giới thiệu các màn hình hiện có của hệ thống quản lý tuyển dụng và nhân sự. Ảnh được chụp từ môi trường phát triển với dữ liệu kiểm thử; giao diện và các thao tác có thể khác tùy quyền của tài khoản.

## Mục lục

- [Truy cập và tài khoản](#truy-cập-và-tài-khoản)
- [Hồ sơ ứng viên](#hồ-sơ-ứng-viên)
- [Đề xuất và đợt tuyển dụng](#đề-xuất-và-đợt-tuyển-dụng)
- [Theo dõi tuyển dụng](#theo-dõi-tuyển-dụng)
- [Đàm phán và onboard](#đàm-phán-và-onboard)
- [Phân quyền](#phân-quyền)
- [Chạy ứng dụng](#chạy-ứng-dụng)

## Truy cập và tài khoản

### Đăng nhập

Truy cập `http://localhost:4200/login`, nhập tên đăng nhập và mật khẩu rồi chọn **Đăng nhập**. Sau khi đăng nhập, menu điều hướng mở các chức năng tương ứng với quyền được cấp.

![Màn hình đăng nhập](FrontEnd/docs/screenshots/login.png)

### Đăng ký tài khoản nội bộ

Tại màn hình đăng nhập chọn **Đăng ký tài khoản**. Nhập tên đăng nhập, mật khẩu tối thiểu 12 ký tự và xác nhận mật khẩu. Tài khoản mới chưa có vai trò; liên hệ quản trị viên để được cấp quyền.

![Màn hình đăng ký](FrontEnd/docs/screenshots/register.png)

### Điều hướng và đăng xuất

Mở biểu tượng menu để truy cập **Ứng viên**, **Đợt tuyển dụng**, **Theo dõi tuyển dụng** hoặc **Phân quyền**. Nút **Đăng xuất** nằm ở cuối menu, phía trên khu vực thông tin người dùng.

![Thanh điều hướng và nút đăng xuất](FrontEnd/docs/screenshots/sidebar.png)

## Hồ sơ ứng viên

Truy cập **Ứng viên** để tìm theo tên, mã hoặc email; xem danh sách có phân trang, thêm hồ sơ và chọn hồ sơ để xóa. Việc xóa có thể bị từ chối nếu ứng viên đã có lịch sử tuyển dụng.

![Danh sách hồ sơ ứng viên](FrontEnd/docs/screenshots/candidates.png)

### Thêm ứng viên

Chọn **Thêm**, nhập các trường bắt buộc gồm mã, họ tên, email, số điện thoại, vị trí, ngày ứng tuyển và trình độ học vấn; sau đó lưu.

![Biểu mẫu thêm ứng viên](FrontEnd/docs/screenshots/candidate-add.png)

### Xem chi tiết

Nhấp đúp vào một ứng viên để xem các mục **Tổng quan**, **Thông tin cá nhân**, **Kỹ năng**, **Chứng chỉ**, **Kinh nghiệm** và **Học vấn**. Màn hình chi tiết hiện chỉ hỗ trợ xem.

![Chi tiết hồ sơ ứng viên](FrontEnd/docs/screenshots/candidate-detail.png)

## Đề xuất và đợt tuyển dụng

Truy cập **Đợt tuyển dụng** để xem danh sách đợt tuyển dụng. Chọn **Mở đợt tuyển dụng** để tạo trực tiếp hoặc mở từ một đề xuất chờ duyệt. Khi mở từ đề xuất, chọn một đề xuất và nhập mã đợt; đề xuất được duyệt sau khi tạo thành công. Nhấp đúp một dòng để xem thông tin.

![Danh sách đợt tuyển dụng](FrontEnd/docs/screenshots/recruitment-batches.png)

Chọn tab **Đề xuất tuyển dụng** để xem các đề xuất và tạo đề xuất mới. Nhập vị trí, số lượng, ngày bắt đầu, ngày kết thúc và các thông tin được yêu cầu trong biểu mẫu.

![Danh sách đề xuất tuyển dụng](FrontEnd/docs/screenshots/proposals.png)

**Giới hạn hiện tại:** nút xóa trên màn hình đợt tuyển dụng chưa thực hiện xóa dữ liệu.

## Theo dõi tuyển dụng

Chọn **Theo dõi tuyển dụng**, sau đó nhấp đúp vào một đợt đang mở để vào bảng theo dõi.

![Danh sách đợt đang mở](FrontEnd/docs/screenshots/tracking-batches.png)

Bảng chia ứng viên theo các giai đoạn **Mới**, **Sàng lọc**, **Phỏng vấn**, **Đề nghị** và **Đã tuyển**. Dùng nút thêm ở cột Mới để tìm và thêm ứng viên; kéo thẻ giữa các cột để chuyển giai đoạn. Chọn **Hồ sơ** để xem hồ sơ hoặc **Chi tiết** để xem thông tin trong đợt.

![Bảng theo dõi tuyển dụng](FrontEnd/docs/screenshots/tracking-board.png)

### Vòng phỏng vấn

Trong chi tiết ứng viên, chọn **Vòng phỏng vấn**. Chọn biểu tượng sửa ở từng vòng để cập nhật người phỏng vấn, thời gian và tình trạng, sau đó xác nhận.

![Vòng phỏng vấn](FrontEnd/docs/screenshots/interviews.png)

## Đàm phán và onboard

Trong chi tiết ứng viên của đợt, chọn **Đàm phán ứng viên**. Ứng viên cần đậu tất cả vòng và ở cột **Đã tuyển** trước khi gửi email xác nhận. Chọn **Gửi email xác nhận** để xem trước người nhận, tiêu đề và nội dung; chỉ thao tác xác nhận trong cửa sổ xem trước mới thực hiện gửi.

![Trạng thái đàm phán ứng viên](FrontEnd/docs/screenshots/negotiation.png)

![Xem trước email xác nhận](FrontEnd/docs/screenshots/email-preview.png)

Email chứa liên kết cá nhân có hiệu lực 14 ngày và chỉ sử dụng một lần. Ứng viên chọn đồng ý hoặc từ chối; việc chỉ mở liên kết không ghi nhận phản hồi. Màn hình đàm phán tự kiểm tra trạng thái khi đang mở. Người phụ trách cũng có thể chọn **Ghi nhận phản hồi thủ công** khi đã nhận phản hồi bên ngoài hệ thống. Khi ứng viên đồng ý, người có quyền tạo nhân viên có thể chọn **Onboard thành nhân viên**.

![Trang phản hồi ứng viên khi thiếu liên kết hợp lệ](FrontEnd/docs/screenshots/offer-response.png)

*Ảnh trên minh họa trường hợp truy cập không có liên kết hợp lệ; khi mở liên kết cá nhân còn hiệu lực, ứng viên có thể lựa chọn phản hồi.*

**Cấu hình email:** backend sử dụng SMTP có STARTTLS. Mẫu cấu hình Gmail, thông tin xác thực và URL frontend HTTPS công khai được mô tả trong [hướng dẫn backend](BackEnd/README.md#candidate-negotiation-and-onboarding) và [mẫu biến môi trường](BackEnd/.env.example). Gmail và địa chỉ công khai phải được cấu hình trước khi gửi thật. Nếu không xác nhận được việc gửi, kiểm tra hộp thư trước khi thử lại.

## Phân quyền

Chỉ quản trị viên truy cập màn hình **Phân quyền**. Chọn vai trò và bật/tắt các hành động được phép; thay đổi được lưu ngay. Vai trò Admin luôn có toàn quyền và không thể sửa quyền qua màn hình này. Các quyền gồm xem, thêm, sửa/xóa hồ sơ ứng viên; xem và tạo đợt tuyển dụng; cập nhật theo dõi tuyển dụng; tạo nhân viên khi onboard.

![Màn hình phân quyền theo hành động](FrontEnd/docs/screenshots/permissions.png)

## Chạy ứng dụng

1. Chuẩn bị SQL Server, áp dụng các script và migration theo [hướng dẫn backend](BackEnd/README.md). Cấu hình chuỗi kết nối, khóa đăng nhập và các giá trị môi trường cần thiết; không đưa bí mật vào Git.
2. Chạy backend tại `BackEnd` bằng `dotnet run --launch-profile https`; cấu hình phát triển mặc định dùng `https://localhost:7206`.
3. Chạy `npm install` nếu cần, sau đó chạy `npm start` tại `FrontEnd`. Mở `http://localhost:4200`.

Xem thêm [hướng dẫn frontend](FrontEnd/README.md), [hướng dẫn backend](BackEnd/README.md) và thư mục [SQL scripts](Script/).
