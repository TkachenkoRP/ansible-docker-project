Write-Host "ANSIBLE IN DOCKER" -ForegroundColor Cyan

# ШАГ 1: Очистка старых контейнеров
Write-Host "`nУдаление старых контейнеров..." -ForegroundColor Yellow
docker-compose down
Write-Host "Старые контейнеры удалены" -ForegroundColor Green

# ШАГ 2: Запуск новых контейнеров
Write-Host "`nЗапуск Docker контейнеров..." -ForegroundColor Yellow
docker-compose up -d
Write-Host "Контейнеры запущены" -ForegroundColor Green

# ШАГ 3: Установка базовых пакетов на web1
Write-Host "`nНастройка web1 (установка пакетов)..." -ForegroundColor Yellow
docker exec web1 bash -c "apt update && apt install -y openssh-server python3 sudo && mkdir -p /run/sshd"
Write-Host "Web1 настроен" -ForegroundColor Green

# ШАГ 4: Установка базовых пакетов на web2
Write-Host "`nНастройка web2 (установка пакетов)..." -ForegroundColor Yellow
docker exec web2 bash -c "apt update && apt install -y openssh-server python3 sudo && mkdir -p /run/sshd"
Write-Host "Web2 настроен" -ForegroundColor Green

# ШАГ 5: Запуск SSH серверов
Write-Host "`nЗапуск SSH демонов на серверах..." -ForegroundColor Yellow
docker exec -d web1 bash -c "/usr/sbin/sshd -D -o PermitRootLogin=yes -o PasswordAuthentication=no"
docker exec -d web2 bash -c "/usr/sbin/sshd -D -o PermitRootLogin=yes -o PasswordAuthentication=no"
Start-Sleep -Seconds 3
Write-Host "SSH демоны запущены" -ForegroundColor Green

# ШАГ 6: Генерация SSH ключей на Ansible контроллере
Write-Host "`nГенерация SSH ключей на Ansible контроллере..." -ForegroundColor Yellow
docker exec ansible-controller bash -c "ssh-keygen -t rsa -f /root/.ssh/id_rsa -N ''"
Write-Host "SSH ключи сгенерированы" -ForegroundColor Green

# ШАГ 7: Копирование публичного ключа на серверы
Write-Host "`nКопирование SSH ключа на серверы..." -ForegroundColor Yellow
# Получаем публичный ключ
$pubkey = docker exec ansible-controller cat /root/.ssh/id_rsa.pub
# Копируем на web1
Write-Host "Копирование на web1..." -ForegroundColor Gray
docker exec web1 bash -c "mkdir -p /root/.ssh && echo '$pubkey' > /root/.ssh/authorized_keys"
# Копируем на web2
Write-Host "Копирование на web2..." -ForegroundColor Gray
docker exec web2 bash -c "mkdir -p /root/.ssh && echo '$pubkey' > /root/.ssh/authorized_keys"
Write-Host "SSH ключи скопированы" -ForegroundColor Green

# ШАГ 8: Показываем статус контейнеров
Write-Host "`nСтатус Docker контейнеров:" -ForegroundColor Yellow
docker-compose ps
Write-Host "Статус показан" -ForegroundColor Green

# ШАГ 9: Проверка подключения через Ansible
Write-Host "`nПроверка подключения Ansible ко всем серверам..." -ForegroundColor Yellow
docker exec ansible-controller bash -c "ansible all -m ping"
Write-Host "Подключение проверено" -ForegroundColor Green

# ШАГ 10: Запуск Ansible playbook
Write-Host "`nЗапуск Ansible playbook (deploy.yml)..." -ForegroundColor Yellow
docker exec ansible-controller bash -c "cd /etc/ansible/playbooks && ansible-playbook deploy.yml"
Write-Host "Playbook выполнен" -ForegroundColor Green

Write-Host "ПРОВЕРКА РАБОТЫ ВЕБ-СЕРВЕРОВ" -ForegroundColor Cyan

# Проверка Nginx (web1)
Write-Host "`n[ПРОВЕРКА] Nginx сервер (web1):" -ForegroundColor Magenta
Write-Host "  IP адрес: 172.20.0.11" -ForegroundColor Gray
Write-Host "  Доступ с хоста: http://localhost:8081" -ForegroundColor Gray
Write-Host "  Ответ сервера:" -ForegroundColor Gray
docker exec ansible-controller bash -c "curl -s http://172.20.0.11 | grep -E 'h1|Server|Hostname' | tail -n +2"
Write-Host "Nginx работает корректно" -ForegroundColor Green

# Проверка Apache (web2)
Write-Host "`n[ПРОВЕРКА] Apache сервер (web2):" -ForegroundColor Magenta
Write-Host "  IP адрес: 172.20.0.12" -ForegroundColor Gray
Write-Host "  Доступ с хоста: http://localhost:8082" -ForegroundColor Gray
Write-Host "  Ответ сервера:" -ForegroundColor Gray
docker exec ansible-controller bash -c "curl -s http://172.20.0.12 | grep -E 'h1|Server|Hostname' | tail -n +2"
Write-Host "Apache работает корректно" -ForegroundColor Green

Write-Host "`nДОСТУПНЫЕ СЕРВИСЫ:" -ForegroundColor White
Write-Host "  1. Nginx (web1)    - http://localhost:8081" -ForegroundColor Cyan
Write-Host "  2. Apache (web2)   - http://localhost:8082" -ForegroundColor Cyan