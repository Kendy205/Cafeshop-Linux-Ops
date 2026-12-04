# CafeShop Production Deployment Guide (Ubuntu VPS + Docker + Nginx)

## 1. Server Hardening & Prerequisites
- OS: Ubuntu 22.04 / 24.04 LTS (AWS EC2)
- Non-root user (`ubuntu`) with SSH Key authentication (`PermitRootLogin no`, `PasswordAuthentication no`).
- Firewall (`ufw`) allowing only SSH (`22`), HTTP (`80`), and HTTPS (`443`):
  ```bash
  sudo ufw allow OpenSSH
  sudo ufw allow 'Nginx Full'
  sudo ufw enable
  sudo ufw status verbose
  ```

## 2. Install Docker, Nginx, Certbot & Git
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y git nginx certbot python3-certbot-nginx curl
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
newgrp docker
```

## 3. Deploy Application Containers
```bash
git clone https://github.com/Kendy205/CafeShop.git ~/CafeShop
cd ~/CafeShop
cp .env.example .env
# Edit .env with production secrets (MySQL password, JWT_KEY, domain, Cloudinary, VNPay)
nano .env
docker compose up -d --build
docker compose ps
```
All internal ports (`3306` MySQL, `6379` Redis, `8080` Backend, `5173` Frontend) are bound exclusively to `127.0.0.1` so they are unreachable directly from the public internet.

## 4. Configure Nginx Reverse Proxy & Let's Encrypt SSL
```bash
sudo cp ~/cafeshop-linux-ops/nginx/cafeshop.conf /etc/nginx/sites-available/cafeshop
sudo ln -s /etc/nginx/sites-available/cafeshop /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl reload nginx
sudo certbot --nginx -d buithanhtung.tech -d www.buithanhtung.tech
```

## 5. Enable Automated Health Checks & MySQL Backups (Cron)
```bash
chmod +x ~/cafeshop-linux-ops/scripts/*.sh
sudo mkdir -p /var/backups/cafeshop
sudo chown $USER:$USER /var/backups/cafeshop
```
Add to `crontab -e`:
```cron
*/5 * * * * /home/ubuntu/cafeshop-linux-ops/scripts/health_check.sh >> /home/ubuntu/health_check.log 2>&1
0 2 * * * /home/ubuntu/cafeshop-linux-ops/scripts/backup_mysql.sh >> /home/ubuntu/backup_mysql.log 2>&1
```

## 6. Start Monitoring Stack (Uptime Kuma + cAdvisor)
```bash
docker compose -f ~/cafeshop-linux-ops/monitoring/docker-compose.mon.yml up -d
```
Access Uptime Kuma safely from your local machine via SSH Tunnel:
```bash
ssh -i "key.pem" -L 3001:127.0.0.1:3001 -L 8081:127.0.0.1:8081 ubuntu@<VPS_IP> -N
```
Then open `http://localhost:3001` (Uptime Kuma) and `http://localhost:8081` (cAdvisor).
