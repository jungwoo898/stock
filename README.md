# 📈 미국 주식 데이터 크롤링 및 분석 시스템

## 프로젝트 소개

이 프로젝트는 Yahoo Finance API를 활용하여 미국 주식 데이터를 자동으로 수집하고, MySQL 데이터베이스에 저장하여 주식 분석을 위한 종합적인 시스템입니다.

### 주요 기능

- 🔄 **자동 데이터 수집**: yfinance 라이브러리를 통한 실시간 주식 데이터 크롤링
- 💾 **데이터베이스 관리**: MySQL을 통한 체계적인 주식 데이터 저장
- 📊 **주식 분석**: 52주 최고/최저가, 일일 변동률, 연속 상승 종목 분석
- 🎯 **다양한 분석 쿼리**: SQL을 통한 고급 주식 분석 기능

## 🛠️ 기술 스택

- **Python 3.x**
- **MySQL 8.0**
- **yfinance** (Yahoo Finance API)
- **pandas** (데이터 처리)
- **pymysql** (MySQL 연결)

## 📁 프로젝트 구조

```
20250305/
├── README.md                    # 프로젝트 문서
├── requirements.txt             # Python 패키지 의존성
├── config/                     # 설정 파일
│   └── database_config.py      # 데이터베이스 설정
├── src/                        # 소스 코드
│   ├── __init__.py
│   ├── stock_crawler.py        # 주식 데이터 크롤러
│   ├── database_manager.py     # 데이터베이스 관리
│   └── stock_analyzer.py       # 주식 분석 도구
├── sql/                        # SQL 스크립트
│   ├── setup_database.sql      # 데이터베이스 초기 설정
│   └── analysis_queries.sql    # 분석용 쿼리
├── data/                       # 데이터 파일
│   └── sample_data.csv         # 샘플 데이터
└── docs/                       # 문서
    ├── installation.md         # 설치 가이드
    └── usage.md               # 사용법 가이드
```

## 🚀 설치 방법

### 1. 저장소 클론
```bash
git clone https://github.com/your-username/us-stock-crawler.git
cd us-stock-crawler
```

### 2. Python 패키지 설치
```bash
pip install -r requirements.txt
```

### 3. MySQL 설정
```bash
# MySQL 서버 실행 후
mysql -u root -p < sql/setup_database.sql
```

### 4. 환경 설정
```bash
# config/database_config.py 파일에서 데이터베이스 연결 정보 수정
```

## 📖 사용법

### 1. 데이터 수집 실행
```bash
python src/stock_crawler.py
```

### 2. 주식 분석 실행
```bash
python src/stock_analyzer.py
```

### 3. 데이터베이스 쿼리 실행
```bash
mysql -u root -p us_stock < sql/analysis_queries.sql
```

## 📊 주요 분석 기능

### 52주 최고/최저가 분석
```sql
SELECT
    symbol,
    CAST(MIN(close) as decimal(18,2)) AS w52_min,
    CAST(MAX(close) AS decimal(18,2)) AS w52_max,
    CAST(MAX(close) - MIN(close) AS DECIMAL(18,2)) AS 'w52_diff_price($)',
    CAST((MAX(close) - MIN(close)) / MIN(close) * 100 AS DECIMAL(18,2)) AS 'w52_diff_ratio(%)'
FROM stock
WHERE date >= DATE_ADD('2023-10-04', INTERVAL -52 week) 
GROUP BY symbol;
```

### 일일 변동률 분석
```sql
SELECT
    date, symbol,
    CAST(open AS DECIMAL(18,2)) AS open,
    CAST(close AS DECIMAL(18,2)) AS close,
    CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS 'diff_ratio(%)'
FROM stock
WHERE DATE = '2023-10-04';
```

### 10% 이상 상승 종목 조회
```sql
SELECT date, symbol, 
       CAST(open AS DECIMAL(18,2)) AS open,
       CAST(close AS DECIMAL(18,2)) AS close, 
       CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS 'diff_ratio(%)'
FROM stock
WHERE date = '2022-02-24' 
  AND CAST(((close - open) / open * 100) AS DECIMAL(18,2)) >= 10
ORDER BY CAST(((close-open) / open * 100) AS DECIMAL(18,2)) DESC;
```

## 🔧 설정

### 데이터베이스 연결 설정
`config/database_config.py` 파일에서 다음 정보를 수정하세요:

```python
hostName = 'localhost'
userName = 'root'
password = 'your_password'
dbName = 'us_stock'
```

### 크롤링할 기업 설정
`sql/setup_database.sql` 파일에서 원하는 기업의 심볼을 추가하세요:

```sql
INSERT INTO nasdaq_company (symbol, company_name, ipo_year, sector, industry) 
VALUES ('TSLA', 'Tesla Inc. Common Stock', 2010, 'Capital Goods', 'K2');
```

## 📈 지원하는 기업

현재 시스템에서 지원하는 주요 기업들:
- **TSLA** - Tesla Inc.
- **MSFT** - Microsoft Corporation
- **AMZN** - Amazon.com Inc.
- **AAPL** - Apple Inc.
- **INTC** - Intel Corporation
- **NVDA** - NVIDIA Corporation
- **AMD** - Advanced Micro Devices Inc.
- **META** - Meta Platforms, Inc.

## 🤝 기여하기

1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Commit your Changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the Branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 라이선스

이 프로젝트는 MIT 라이선스 하에 배포됩니다. 자세한 내용은 `LICENSE` 파일을 참조하세요.

## 📞 문의

프로젝트에 대한 문의사항이 있으시면 이슈를 등록해 주세요.

---

**⚠️ 주의사항**: 이 프로젝트는 교육 및 개인적인 분석 목적으로 제작되었습니다. 실제 투자 결정에는 전문적인 조언을 구하시기 바랍니다. 