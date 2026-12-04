# CafeShop Linux Operations & Infrastructure (`cafeshop-linux-ops`)

Dự án thực hành **System Administration, Linux Operations & Docker Production Deployment** cho hệ thống thực tế [CafeShop](https://github.com/Kendy205/CafeShop) đang vận hành tại **https://buithanhtung.tech**.

## Kiến trúc hệ thống

```text
Internet
   │  HTTPS (443) / HTTP (80 -> 301)
   ▼
Firewall (UFW: chỉ mở 22, 80, 443)
   │
   ▼
Nginx Reverse Proxy + Let's Encrypt SSL (Host Ubuntu)
   ├── "/"              ──► cafeshop_frontend (127.0.0.1:5173)
   └── "/api/", "/hubs/"──► cafeshop_backend  (127.0.0.1:8080)
                                 │
                        [cafeshop_network (Bridge)]
                           ├── cafeshop_mysql (3306 - nội bộ)
                           └── cafeshop_redis (6379 - nội bộ)
```

## Cấu trúc thư mục

```text
cafeshop-linux-ops/
├── nginx/
│   └── cafeshop.conf            # Cấu hình Reverse Proxy (/api/, /hubs/, /) + SSL
├── scripts/
│   ├── health_check.sh          # Kiểm tra Disk, RAM, Container, HTTPS + cảnh báo Telegram
│   ├── backup_mysql.sh          # Tự động backup MySQL (.sql.gz) + xoay vòng 7 ngày
│   └── scan_error_logs.sh       # Lọc lỗi HTTP 5xx từ Nginx và Exception từ Backend
├── monitoring/
│   └── docker-compose.mon.yml   # Uptime Kuma + cAdvisor giám sát uptime & tài nguyên
├── docs/
│   ├── DEPLOYMENT.md            # Hướng dẫn triển khai & bảo mật VPS từ A–Z
│   └── RUNBOOK.md               # Kịch bản diễn tập & xử lý sự cố (Troubleshooting)
└── README.md
```

## Các tính năng vận hành đã triển khai
- **Server Hardening:** Non-root user (`ubuntu`), xác thực SSH Key, UFW chỉ mở `22/80/443`, toàn bộ port DB/Cache/App bind nội bộ `127.0.0.1`.
- **Reverse Proxy & SSL:** Nginx định tuyến REST API, SignalR WebSocket (`/hubs/`) và SPA Frontend; tự động gia hạn SSL qua Certbot.
- **Automation (Bash + Cron):** Tự động kiểm tra sức khỏe server mỗi 5 phút (`health_check.sh`), tự động dump và nén MySQL hàng ngày lúc 02:00 (`backup_mysql.sh`), và quét log lỗi (`scan_error_logs.sh`).
- **Monitoring & Troubleshooting:** Theo dõi HTTP/SSL uptime qua Uptime Kuma, tài nguyên container qua cAdvisor (truy cập qua SSH Tunnel), kèm tài liệu diễn tập 3 sự cố thực tế trong [docs/RUNBOOK.md](docs/RUNBOOK.md).

## Kết quả triển khai thực tế

### 1. Giám sát Uptime & SSL (`https://buithanhtung.tech`)
![Uptime Kuma Dashboard](docs/images/uptime-kuma.png)

### 2. Giám sát CPU & RAM Container qua cAdvisor
![cAdvisor Resource Monitoring](docs/images/cadvisor.png)

### 3. Trạng thái Container & Cấu hình Firewall (`UFW`) trên VPS
![Docker Containers & UFW Firewall](docs/images/docker-ufw.jpg)
