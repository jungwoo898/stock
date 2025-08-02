# 📖 사용법 가이드

## 빠른 시작

### 1. 데이터 수집 시작
```bash
python src/stock_crawler.py
```

### 2. 주식 분석 실행
```bash
python src/stock_analyzer.py
```

### 3. 분석 리포트 생성
```bash
python -c "
from src.stock_analyzer import StockAnalyzer
analyzer = StockAnalyzer()
analyzer.export_analysis_report()
"
```

## 상세 사용법

### 데이터 수집 (Stock Crawler)

#### 기본 실행
```python
from src.stock_crawler import StockCrawler

# 크롤러 초기화
crawler = StockCrawler()

# 모든 기업 데이터 수집
crawler.process_companies()

# 연결 종료
crawler.close()
```

#### 특정 기업 데이터 수집
```python
# 특정 기업의 주식 데이터 가져오기
result = crawler.get_stock_data(
    symbol='AAPL',
    start_date='2023-01-01',
    end_date='2023-12-31'
)
print(result)
```

#### 기업 목록 조회
```python
# 크롤링 대상 기업 목록 가져오기
companies = crawler.get_company_list()
for company in companies:
    print(f"심볼: {company[0]}, 기업명: {company[1]}")
```

### 주식 분석 (Stock Analyzer)

#### 52주 분석
```python
from src.stock_analyzer import StockAnalyzer

analyzer = StockAnalyzer()

# 52주 최고/최저가 분석
df_52week = analyzer.get_52week_analysis()
print(df_52week.head())

# 특정 날짜 기준 52주 분석
df_52week = analyzer.get_52week_analysis(end_date='2023-10-04')
```

#### 일일 분석
```python
# 오늘 날짜 기준 일일 분석
df_daily = analyzer.get_daily_analysis()

# 특정 날짜 기준 일일 분석
df_daily = analyzer.get_daily_analysis(date='2023-10-04')
```

#### 상승률 상위 종목
```python
# 10% 이상 상승한 종목
df_gainers = analyzer.get_top_gainers(min_gain=10.0)

# 5% 이상 상승한 종목
df_gainers = analyzer.get_top_gainers(min_gain=5.0)
```

#### 연속 상승 종목
```python
# 3일 연속 5% 이상 상승한 종목
df_consecutive = analyzer.get_consecutive_risers(days=3, min_gain=5.0)
```

#### 거래량 분석
```python
# 거래량 상위 20개 종목
df_volume = analyzer.get_volume_analysis()
```

#### 종합 분석 리포트
```python
# Excel 파일로 분석 리포트 생성
analyzer.export_analysis_report('data/my_analysis_report.xlsx')
```

## 데이터베이스 쿼리 실행

### SQL 스크립트 실행
```bash
# 데이터베이스 설정
mysql -u root -p < sql/setup_database.sql

# 분석 쿼리 실행
mysql -u root -p us_stock < sql/analysis_queries.sql
```

### 개별 쿼리 실행
```bash
mysql -u root -p us_stock -e "
SELECT symbol, company_name, sector 
FROM nasdaq_company 
WHERE is_delete IS NULL;
"
```

## 고급 사용법

### 커스텀 분석 함수 작성
```python
from src.stock_analyzer import StockAnalyzer
import pandas as pd

class CustomAnalyzer(StockAnalyzer):
    def get_custom_analysis(self, symbol: str, days: int = 30):
        """커스텀 분석 함수"""
        query = """
        SELECT 
            date, close, volume,
            ROUND(((close - LAG(close) OVER (ORDER BY date)) / LAG(close) OVER (ORDER BY date) * 100), 2) as daily_return
        FROM stock 
        WHERE symbol = %s 
          AND date >= DATE_SUB(CURDATE(), INTERVAL %s DAY)
        ORDER BY date DESC
        """
        
        df = pd.read_sql(query, self.connection, params=(symbol, days))
        return df

# 사용 예시
analyzer = CustomAnalyzer()
custom_data = analyzer.get_custom_analysis('AAPL', 60)
print(custom_data)
```

### 배치 처리
```python
from src.stock_crawler import StockCrawler
import time

crawler = StockCrawler()

# 배치 크기 설정
BATCH_SIZE = 10
companies = crawler.get_company_list()

for i in range(0, len(companies), BATCH_SIZE):
    batch = companies[i:i+BATCH_SIZE]
    print(f"배치 {i//BATCH_SIZE + 1} 처리 중...")
    
    for company in batch:
        symbol = company[0]
        # 개별 처리 로직
        result = crawler.get_stock_data(symbol, '2023-01-01', '2023-12-31')
        print(f"{symbol}: {result['status']}")
    
    # 배치 간 지연
    time.sleep(5)

crawler.close()
```

### 로깅 설정
```python
import logging

# 로그 레벨 설정
logging.basicConfig(
    level=logging.DEBUG,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('logs/debug.log'),
        logging.StreamHandler()
    ]
)
```

## 스케줄링

### Windows Task Scheduler
```batch
# stock_crawler.bat
@echo off
cd /d C:\path\to\us-stock-crawler
python src\stock_crawler.py
```

### Linux/macOS Cron
```bash
# crontab -e
# 매일 오후 6시에 실행
0 18 * * * cd /path/to/us-stock-crawler && python src/stock_crawler.py

# 매주 일요일 오전 9시에 분석 리포트 생성
0 9 * * 0 cd /path/to/us-stock-crawler && python -c "from src.stock_analyzer import StockAnalyzer; StockAnalyzer().export_analysis_report()"
```

## 모니터링

### 로그 확인
```bash
# 실시간 로그 모니터링
tail -f logs/stock_crawler.log

# 오류 로그만 확인
grep "ERROR" logs/stock_crawler.log
```

### 데이터베이스 상태 확인
```sql
-- 테이블 크기 확인
SELECT 
    table_name,
    ROUND(((data_length + index_length) / 1024 / 1024), 2) AS 'Size (MB)'
FROM information_schema.tables 
WHERE table_schema = 'us_stock';

-- 최근 데이터 확인
SELECT 
    symbol, 
    MAX(date) as last_update,
    COUNT(*) as record_count
FROM stock 
GROUP BY symbol 
ORDER BY last_update DESC;
```

## 성능 최적화

### 데이터베이스 인덱스 최적화
```sql
-- 자주 사용하는 컬럼에 인덱스 추가
CREATE INDEX idx_stock_date_symbol ON stock(date, symbol);
CREATE INDEX idx_stock_symbol_date ON stock(symbol, date);

-- 인덱스 사용 현황 확인
EXPLAIN SELECT * FROM stock WHERE symbol = 'AAPL' AND date >= '2023-01-01';
```

### 메모리 사용량 최적화
```python
# 배치 크기 조정
CRAWLING_CONFIG = {
    'batch_size': 50,  # 메모리 사용량에 따라 조정
    'delay_between_requests': 2,  # API 호출 간격 조정
}
```

## 문제 해결

### 일반적인 오류

#### 1. 데이터베이스 연결 오류
```python
# 연결 재시도 로직
import time
from pymysql import OperationalError

def connect_with_retry(max_retries=3):
    for attempt in range(max_retries):
        try:
            return pymysql.connect(**DATABASE_CONFIG)
        except OperationalError as e:
            if attempt == max_retries - 1:
                raise
            time.sleep(2 ** attempt)  # 지수 백오프
```

#### 2. API 호출 제한
```python
# 요청 간 지연 시간 증가
CRAWLING_CONFIG['delay_between_requests'] = 5  # 5초로 증가
```

#### 3. 메모리 부족
```python
# 배치 크기 감소
CRAWLING_CONFIG['batch_size'] = 10
```

## 다음 단계

더 자세한 정보는 다음 문서를 참조하세요:
- [API 문서](api.md)
- [설정 가이드](configuration.md)
- [문제 해결](troubleshooting.md) 