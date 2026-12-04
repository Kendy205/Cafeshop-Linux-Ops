# CafeShop Incident Troubleshooting Runbook

Tài liệu ghi nhận quy trình chẩn đoán và xử lý các sự cố vận hành thực tế trên VPS Ubuntu (`buithanhtung.tech`).

---

## Sự cố 1: Website trả về lỗi `502 Bad Gateway`

### Triệu chứng
- Truy cập `https://buithanhtung.tech/api/...` hoặc trang chủ gặp lỗi `502 Bad Gateway` từ Nginx.

### Mô phỏng sự cố (Lab)
```bash
docker stop cafeshop_backend
curl -I https://buithanhtung.tech/api/products
```

### Quy trình kiểm tra & xử lý
1. Kiểm tra log lỗi Nginx:
   ```bash
   sudo tail -n 30 /var/log/nginx/error.log
   ```
   *(Thấy lỗi `connect() failed (111: Connection refused) while connecting to upstream, upstream: "http://127.0.0.1:8080..."`).*
2. Kiểm tra trạng thái các container:
   ```bash
   docker ps -a
   ```
3. Xem log nguyên nhân container backend bị dừng:
   ```bash
   docker logs --tail 50 cafeshop_backend
   ```
4. Khởi động lại service và kiểm tra cổng lắng nghe:
   ```bash
   cd ~/CafeShop && docker compose up -d backend
   ss -tulpn | grep 8080
   ```

---

## Sự cố 2: Backend không kết nối được MySQL (`Access denied` / `Connection refused`)

### Triệu chứng
- API trả về `500 Internal Server Error`, `cafeshop_backend` restart liên tục hoặc báo lỗi kết nối DB.

### Mô phỏng sự cố (Lab)
- Tạm đổi sai `MYSQL_PASSWORD` trong `~/CafeShop/.env` và `docker compose up -d backend`.

### Quy trình kiểm tra & xử lý
1. Kiểm tra log ứng dụng backend:
   ```bash
   docker logs --tail 50 cafeshop_backend
   ```
2. Kiểm tra DNS nội bộ trong Docker bridge network (`cafeshop_network`):
   ```bash
   docker exec -it cafeshop_backend getent hosts mysql_db
   ```
3. Kiểm tra trạng thái healthcheck của MySQL:
   ```bash
   docker inspect --format='{{.State.Health.Status}}' cafeshop_mysql
   ```
4. Đối chiếu biến môi trường trong `~/CafeShop/.env` với cấu hình đang chạy trong container, khôi phục mật khẩu đúng và restart:
   ```bash
   cd ~/CafeShop && docker compose up -d backend
   ```

---

## Sự cố 3: Cảnh báo đầy ổ đĩa (`/var/log` hoặc Docker images cũ)

### Triệu chứng
- Script `health_check.sh` cảnh báo `[WARNING] Disk usage high: >= 80%`.

### Quy trình kiểm tra & xử lý
1. Kiểm tra dung lượng các phân vùng và thư mục lớn:
   ```bash
   df -h
   sudo du -sh /var/log/* /var/backups/cafeshop/*
   ```
2. Kiểm tra dung lượng Docker đang chiếm (images cũ, build cache, containers dừng):
   ```bash
   docker system df
   ```
3. Dọn dẹp các image và build cache không còn sử dụng (không xóa volume dữ liệu `db_data` đang chạy):
   ```bash
   docker image prune -f
   docker builder prune -f
   ```
4. Xác minh lại cronjob `backup_mysql.sh` vẫn đang xóa tự động các file `.sql.gz` cũ hơn 7 ngày.
