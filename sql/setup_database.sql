-- 미국 주식 데이터 크롤링 및 분석 시스템
-- 데이터베이스 초기 설정 스크립트

-- 데이터베이스 생성
CREATE DATABASE IF NOT EXISTS us_stock;
USE us_stock;

-- 기업 정보 테이블 생성
CREATE TABLE IF NOT EXISTS nasdaq_company(
    symbol VARCHAR(255) PRIMARY KEY,        -- 심볼 이름 (기본키)
    company_name VARCHAR(255) NOT NULL,     -- 기업 이름
    country VARCHAR(255) DEFAULT 'USA',     -- 기업 국가
    ipo_year INT,                          -- IPO 년도
    sector VARCHAR(255),                    -- 섹터
    industry VARCHAR(255),                  -- 산업군
    last_crawel_date_stock DATETIME,       -- 마지막 크롤링한 날짜
    is_delete VARCHAR(5) DEFAULT NULL,     -- 삭제 여부
    open DECIMAL(18,2),                    -- 시작가
    high DECIMAL(18,2),                    -- 장중 최고가
    low DECIMAL(18,2),                     -- 장중 최저가
    close DECIMAL(18,2),                   -- 종가
    adj_close DECIMAL(18,2),               -- 수정 종가
    volume BIGINT,                         -- 거래량
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- 주식 데이터 테이블 생성
CREATE TABLE IF NOT EXISTS stock(
    id BIGINT AUTO_INCREMENT PRIMARY KEY,   -- 자동 증가 ID
    date DATETIME NOT NULL,                -- 주가 입력 날짜
    symbol VARCHAR(255) NOT NULL,          -- 심볼 이름
    open DECIMAL(18,2),                    -- 시작가
    high DECIMAL(18,2),                    -- 장중 최고가
    low DECIMAL(18,2),                     -- 장중 최저가
    close DECIMAL(18,2),                   -- 종가
    adj_close DECIMAL(18,2),               -- 수정 종가
    volume BIGINT,                         -- 거래량
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_stock_date_symbol (date, symbol),
    INDEX idx_stock_symbol_date (symbol, date),
    INDEX idx_stock_date (date),
    INDEX idx_stock_symbol (symbol),
    FOREIGN KEY (symbol) REFERENCES nasdaq_company(symbol) ON DELETE CASCADE
);

-- 분석 결과 저장 테이블
CREATE TABLE IF NOT EXISTS analysis_results(
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    analysis_type VARCHAR(100) NOT NULL,   -- 분석 유형 (52주, 일일, 상승률 등)
    analysis_date DATE NOT NULL,           -- 분석 날짜
    symbol VARCHAR(255),                   -- 심볼
    result_data JSON,                      -- 분석 결과 데이터 (JSON 형태)
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_analysis_type_date (analysis_type, analysis_date),
    INDEX idx_analysis_symbol (symbol)
);

-- 기본 기업 데이터 삽입
INSERT INTO nasdaq_company (symbol, company_name, ipo_year, sector, industry) VALUES 
('TSLA', 'Tesla Inc. Common Stock', 2010, 'Capital Goods', 'Automotive'),
('MSFT', 'Microsoft Corporation Common Stock', 1986, 'Technology', 'Software'),
('AMZN', 'Amazon.com Inc. Common Stock', 1997, 'Consumer Services', 'E-commerce'),
('AAPL', 'Apple Inc. Common Stock', 1980, 'Technology', 'Consumer Electronics'),
('INTC', 'Intel Corporation Common Stock', 1999, 'Technology', 'Semiconductors'),
('NVDA', 'NVIDIA Corporation Common Stock', 1999, 'Technology', 'Semiconductors'),
('AMD', 'Advanced Micro Devices Inc. Common Stock', 1999, 'Technology', 'Semiconductors'),
('META', 'Meta Platforms, Inc.', 2012, 'Technology', 'Social Media'),
('GOOGL', 'Alphabet Inc. Class A Common Stock', 2004, 'Technology', 'Internet Services'),
('NFLX', 'Netflix Inc. Common Stock', 2002, 'Consumer Services', 'Entertainment'),
('CRM', 'Salesforce Inc. Common Stock', 2004, 'Technology', 'Software'),
('ORCL', 'Oracle Corporation Common Stock', 1986, 'Technology', 'Software'),
('ADBE', 'Adobe Inc. Common Stock', 1986, 'Technology', 'Software'),
('PYPL', 'PayPal Holdings Inc. Common Stock', 2015, 'Technology', 'Financial Services'),
('UBER', 'Uber Technologies Inc. Common Stock', 2019, 'Technology', 'Transportation'),
('SPOT', 'Spotify Technology S.A. Common Stock', 2018, 'Consumer Services', 'Entertainment'),
('ZM', 'Zoom Video Communications Inc. Common Stock', 2019, 'Technology', 'Software'),
('SHOP', 'Shopify Inc. Class A Common Stock', 2015, 'Technology', 'E-commerce'),
('SQ', 'Square Inc. Class A Common Stock', 2015, 'Technology', 'Financial Services'),
('TWTR', 'Twitter Inc. Common Stock', 2013, 'Technology', 'Social Media');

-- 뷰 생성 (자주 사용하는 쿼리를 뷰로 생성)
CREATE OR REPLACE VIEW v_stock_summary AS
SELECT 
    s.symbol,
    nc.company_name,
    s.date,
    s.open,
    s.high,
    s.low,
    s.close,
    s.volume,
    ROUND(((s.close - s.open) / s.open * 100), 2) AS daily_change_percent,
    ROUND(((s.high - s.low) / s.low * 100), 2) AS daily_volatility_percent
FROM stock s
JOIN nasdaq_company nc ON s.symbol = nc.symbol
WHERE s.date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY);

-- 52주 최고/최저가 뷰
CREATE OR REPLACE VIEW v_52week_analysis AS
SELECT
    symbol,
    MIN(close) AS w52_min,
    MAX(close) AS w52_max,
    MAX(close) - MIN(close) AS w52_diff_price,
    ROUND(((MAX(close) - MIN(close)) / MIN(close) * 100), 2) AS w52_diff_ratio
FROM stock
WHERE date >= DATE_SUB(CURDATE(), INTERVAL 52 WEEK)
GROUP BY symbol;

-- 일일 상승률 상위 뷰
CREATE OR REPLACE VIEW v_daily_top_gainers AS
SELECT
    date,
    symbol,
    open,
    close,
    ROUND(((close - open) / open * 100), 2) AS daily_change_percent
FROM stock
WHERE date = CURDATE()
  AND ((close - open) / open * 100) >= 5
ORDER BY ((close - open) / open * 100) DESC;

-- 프로시저 생성 (자동 데이터 정리)
DELIMITER //
CREATE PROCEDURE CleanOldData(IN days_to_keep INT)
BEGIN
    DECLARE cutoff_date DATE;
    SET cutoff_date = DATE_SUB(CURDATE(), INTERVAL days_to_keep DAY);
    
    DELETE FROM stock WHERE date < cutoff_date;
    DELETE FROM analysis_results WHERE analysis_date < cutoff_date;
    
    SELECT CONCAT('Deleted data older than ', days_to_keep, ' days') AS result;
END //
DELIMITER ;

-- 이벤트 생성 (매일 자동 실행)
CREATE EVENT IF NOT EXISTS daily_cleanup
ON SCHEDULE EVERY 1 DAY
STARTS CURRENT_TIMESTAMP
DO
    CALL CleanOldData(365);  -- 1년 이상 된 데이터 삭제

-- 권한 설정
GRANT SELECT, INSERT, UPDATE, DELETE ON us_stock.* TO 'root'@'localhost';
FLUSH PRIVILEGES; 