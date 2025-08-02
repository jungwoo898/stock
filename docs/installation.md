# 📦 설치 가이드

## 시스템 요구사항

### 필수 소프트웨어
- **Python 3.8 이상**
- **MySQL 8.0 이상**
- **Git** (저장소 클론용)

### 권장 사양
- **RAM**: 8GB 이상
- **저장공간**: 10GB 이상 (주식 데이터 누적)
- **네트워크**: 안정적인 인터넷 연결

## 1단계: 저장소 클론

```bash
git clone https://github.com/your-username/us-stock-crawler.git
cd us-stock-crawler
```

## 2단계: Python 환경 설정

### 가상환경 생성 (권장)
```bash
# Windows
python -m venv venv
venv\Scripts\activate

# macOS/Linux
python3 -m venv venv
source venv/bin/activate
```

### 패키지 설치
```bash
pip install -r requirements.txt
```

## 3단계: MySQL 설치 및 설정

### MySQL 설치
- **Windows**: [MySQL Installer](https://dev.mysql.com/downloads/installer/) 다운로드
- **macOS**: `brew install mysql`
- **Ubuntu**: `sudo apt-get install mysql-server`

### MySQL 서버 시작
```bash
# Windows
net start mysql

# macOS
brew services start mysql

# Ubuntu
sudo systemctl start mysql
```

### 데이터베이스 설정
```bash
mysql -u root -p < sql/setup_database.sql
```

## 4단계: 환경 변수 설정

### .env 파일 생성
프로젝트 루트에 `.env` 파일을 생성하고 다음 내용을 추가:

```env
# 데이터베이스 설정
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=us_stock

# 크롤링 설정
CRAWLING_DELAY=1
BATCH_SIZE=100
```

### 데이터베이스 연결 테스트
```bash
python -c "
from config.database_config import DATABASE_CONFIG
import pymysql
try:
    conn = pymysql.connect(**DATABASE_CONFIG)
    print('✅ 데이터베이스 연결 성공')
    conn.close()
except Exception as e:
    print(f'❌ 데이터베이스 연결 실패: {e}')
"
```

## 5단계: 로그 디렉토리 생성

```bash
mkdir logs
```

## 6단계: 실행 권한 설정 (Linux/macOS)

```bash
chmod +x src/stock_crawler.py
chmod +x src/stock_analyzer.py
```

## 설치 확인

### 1. 데이터베이스 연결 확인
```bash
python -c "
from src.stock_crawler import StockCrawler
crawler = StockCrawler()
print('✅ 크롤러 초기화 성공')
crawler.close()
"
```

### 2. 분석 도구 확인
```bash
python -c "
from src.stock_analyzer import StockAnalyzer
analyzer = StockAnalyzer()
print('✅ 분석 도구 초기화 성공')
analyzer.close()
"
```

## 문제 해결

### 일반적인 문제들

#### 1. MySQL 연결 오류
```bash
# MySQL 서비스 상태 확인
# Windows
sc query mysql

# macOS
brew services list | grep mysql

# Ubuntu
sudo systemctl status mysql
```

#### 2. Python 패키지 설치 오류
```bash
# pip 업그레이드
python -m pip install --upgrade pip

# 가상환경 재생성
rm -rf venv
python -m venv venv
source venv/bin/activate  # 또는 venv\Scripts\activate
pip install -r requirements.txt
```

#### 3. 권한 문제 (Linux/macOS)
```bash
# MySQL 사용자 권한 확인
mysql -u root -p -e "SHOW GRANTS FOR 'root'@'localhost';"

# 필요한 권한 부여
mysql -u root -p -e "GRANT ALL PRIVILEGES ON us_stock.* TO 'root'@'localhost';"
```

#### 4. 포트 충돌
```bash
# MySQL 포트 확인
netstat -an | grep 3306

# 다른 포트 사용 시 config/database_config.py 수정
```

## 다음 단계

설치가 완료되면 다음 문서를 참조하세요:
- [사용법 가이드](usage.md)
- [API 문서](api.md)
- [문제 해결](troubleshooting.md)

## 지원

설치 중 문제가 발생하면 다음을 확인하세요:
1. [Issues](https://github.com/your-username/us-stock-crawler/issues) 페이지
2. [Wiki](https://github.com/your-username/us-stock-crawler/wiki)
3. 이메일: your-email@example.com 