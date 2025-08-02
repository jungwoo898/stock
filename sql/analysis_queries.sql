-- 미국 주식 데이터 분석 쿼리 모음
-- 다양한 주식 분석을 위한 SQL 쿼리들

USE us_stock;

-- ========================================
-- 1. 52주 최고/최저가 분석
-- ========================================
SELECT
    symbol,
    CAST(MIN(close) as decimal(18,2)) AS w52_min,
    CAST(MAX(close) AS decimal(18,2)) AS w52_max,
    CAST(MAX(close) - MIN(close) AS DECIMAL(18,2)) AS 'w52_diff_price($)',
    CAST((MAX(close) - MIN(close)) / MIN(close) * 100 AS DECIMAL(18,2)) AS 'w52_diff_ratio(%)'
FROM stock
WHERE date >= DATE_ADD('2023-10-04', INTERVAL -52 week) 
  AND date <= '2023-10-04'
GROUP BY symbol
ORDER BY 'w52_diff_ratio(%)' DESC;

-- ========================================
-- 2. 일일 주가 변동 분석
-- ========================================
SELECT
    date,
    symbol,
    CAST(open AS DECIMAL(18,2)) AS open,
    CAST(close AS DECIMAL(18,2)) AS close,
    CAST((close - open) AS DECIMAL(18,2)) AS 'diff_price($)',
    CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS 'diff_ratio(%)',
    CAST(low AS DECIMAL(18,2)) AS low,
    CAST(high AS DECIMAL(18,2)) AS high,
    CAST((high - low) AS DECIMAL(18,2)) AS 'diff_high_price($)',
    CAST(((high - low) / low * 100) AS DECIMAL(18,2)) AS 'diff_high_ratio(%)'
FROM stock
WHERE DATE = '2023-10-04'
ORDER BY 'diff_ratio(%)' DESC;

-- ========================================
-- 3. 10% 이상 상승한 종목 조회
-- ========================================
SELECT
    date, symbol, 
    CAST(open AS DECIMAL(18,2)) AS open,
    CAST(close AS DECIMAL(18,2)) AS close, 
    CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS 'diff_ratio(%)'
FROM stock
WHERE date = '2022-02-24' 
  AND CAST(((close - open) / open * 100) AS DECIMAL(18,2)) >= 10
ORDER BY CAST(((close-open) / open * 100) AS DECIMAL(18,2)) DESC;

-- ========================================
-- 4. 전일 대비 등락 분석 (Self Join)
-- ========================================
SELECT
    a.symbol,  
    a.date as current_date, 
    b.date as previous_date,
    CAST(a.close AS DECIMAL(18,2)) AS current_close,
    CAST(b.close AS DECIMAL(18,2)) AS previous_close,
    CAST(a.close - b.close AS DECIMAL(18,2)) AS 'day_diff($)',
    CAST(((a.close - b.close) / b.close * 100) AS DECIMAL(18,2)) AS 'day_diff_ratio(%)'
FROM stock AS A
INNER JOIN stock AS B ON a.symbol = b.symbol 
    AND a.date = DATE_ADD(b.date, INTERVAL 1 DAY)
WHERE a.date = '2023-10-04'
ORDER BY 'day_diff_ratio(%)' DESC;

-- ========================================
-- 5. 연속 상승 종목 분석
-- ========================================
WITH daily_changes AS (
    SELECT 
        symbol,
        date,
        CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS daily_change
    FROM stock
    WHERE date >= DATE_SUB(CURDATE(), INTERVAL 10 DAY)
),
consecutive_rises AS (
    SELECT 
        symbol,
        COUNT(*) as consecutive_days
    FROM daily_changes
    WHERE daily_change >= 5  -- 5% 이상 상승
    GROUP BY symbol
    HAVING consecutive_days >= 3  -- 3일 이상 연속 상승
)
SELECT 
    cr.symbol,
    cr.consecutive_days,
    nc.company_name,
    nc.sector
FROM consecutive_rises cr
JOIN nasdaq_company nc ON cr.symbol = nc.symbol
ORDER BY cr.consecutive_days DESC;

-- ========================================
-- 6. 섹터별 성과 분석
-- ========================================
SELECT
    nc.sector,
    COUNT(DISTINCT s.symbol) as company_count,
    AVG(CAST(((s.close - s.open) / s.open * 100) AS DECIMAL(18,2))) AS avg_daily_change,
    SUM(s.volume) as total_volume,
    AVG(s.close) as avg_close_price
FROM stock s
JOIN nasdaq_company nc ON s.symbol = nc.symbol
WHERE s.date = '2023-10-04'
  AND nc.sector IS NOT NULL
GROUP BY nc.sector
ORDER BY avg_daily_change DESC;

-- ========================================
-- 7. 거래량 상위 종목 분석
-- ========================================
SELECT
    symbol,
    CAST(volume AS BIGINT) AS volume,
    CAST(close AS DECIMAL(18,2)) AS close,
    CAST((close * volume) AS DECIMAL(18,2)) AS 'trading_value($)',
    nc.company_name
FROM stock s
JOIN nasdaq_company nc ON s.symbol = nc.symbol
WHERE date = '2023-10-04'
ORDER BY volume DESC
LIMIT 20;

-- ========================================
-- 8. 변동성 분석 (ATR - Average True Range)
-- ========================================
SELECT
    symbol,
    date,
    CAST(high AS DECIMAL(18,2)) AS high,
    CAST(low AS DECIMAL(18,2)) AS low,
    CAST(close AS DECIMAL(18,2)) AS close,
    CAST((high - low) AS DECIMAL(18,2)) AS true_range,
    CAST(((high - low) / low * 100) AS DECIMAL(18,2)) AS volatility_percent
FROM stock
WHERE date = '2023-10-04'
ORDER BY volatility_percent DESC
LIMIT 15;

-- ========================================
-- 9. 이동평균 분석
-- ========================================
SELECT
    symbol,
    date,
    CAST(close AS DECIMAL(18,2)) AS close,
    CAST(AVG(close) OVER (
        PARTITION BY symbol 
        ORDER BY date 
        ROWS BETWEEN 4 PRECEDING AND CURRENT ROW
    ) AS DECIMAL(18,2)) AS ma5,
    CAST(AVG(close) OVER (
        PARTITION BY symbol 
        ORDER BY date 
        ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
    ) AS DECIMAL(18,2)) AS ma20
FROM stock
WHERE date = '2023-10-04'
ORDER BY symbol;

-- ========================================
-- 10. 상대강도지수(RSI) 계산
-- ========================================
WITH price_changes AS (
    SELECT
        symbol,
        date,
        close,
        LAG(close) OVER (PARTITION BY symbol ORDER BY date) as prev_close,
        CASE 
            WHEN close > LAG(close) OVER (PARTITION BY symbol ORDER BY date) 
            THEN close - LAG(close) OVER (PARTITION BY symbol ORDER BY date)
            ELSE 0 
        END as gain,
        CASE 
            WHEN close < LAG(close) OVER (PARTITION BY symbol ORDER BY date) 
            THEN LAG(close) OVER (PARTITION BY symbol ORDER BY date) - close
            ELSE 0 
        END as loss
    FROM stock
    WHERE date >= DATE_SUB('2023-10-04', INTERVAL 14 DAY)
      AND date <= '2023-10-04'
),
rsi_calc AS (
    SELECT
        symbol,
        date,
        close,
        AVG(gain) OVER (PARTITION BY symbol ORDER BY date ROWS BETWEEN 13 PRECEDING AND CURRENT ROW) as avg_gain,
        AVG(loss) OVER (PARTITION BY symbol ORDER BY date ROWS BETWEEN 13 PRECEDING AND CURRENT ROW) as avg_loss
    FROM price_changes
)
SELECT
    symbol,
    date,
    CAST(close AS DECIMAL(18,2)) AS close,
    CAST(avg_gain AS DECIMAL(18,2)) AS avg_gain,
    CAST(avg_loss AS DECIMAL(18,2)) AS avg_loss,
    CAST(
        CASE 
            WHEN avg_loss = 0 THEN 100
            ELSE 100 - (100 / (1 + (avg_gain / avg_loss)))
        END AS DECIMAL(18,2)
    ) AS rsi
FROM rsi_calc
WHERE date = '2023-10-04'
ORDER BY rsi DESC;

-- ========================================
-- 11. 월별 성과 분석
-- ========================================
SELECT
    symbol,
    YEAR(date) as year,
    MONTH(date) as month,
    COUNT(*) as trading_days,
    CAST(MIN(close) AS DECIMAL(18,2)) AS monthly_min,
    CAST(MAX(close) AS DECIMAL(18,2)) AS monthly_max,
    CAST(AVG(close) AS DECIMAL(18,2)) AS monthly_avg,
    CAST(SUM(volume) AS BIGINT) AS monthly_volume
FROM stock
WHERE date >= '2023-01-01' AND date <= '2023-12-31'
GROUP BY symbol, YEAR(date), MONTH(date)
ORDER BY symbol, year, month;

-- ========================================
-- 12. 기업별 요약 통계
-- ========================================
SELECT
    nc.symbol,
    nc.company_name,
    nc.sector,
    COUNT(s.date) as total_trading_days,
    CAST(MIN(s.close) AS DECIMAL(18,2)) AS all_time_min,
    CAST(MAX(s.close) AS DECIMAL(18,2)) AS all_time_max,
    CAST(AVG(s.close) AS DECIMAL(18,2)) AS avg_close,
    CAST(AVG(s.volume) AS BIGINT) AS avg_volume,
    MAX(s.date) as last_trading_date
FROM nasdaq_company nc
LEFT JOIN stock s ON nc.symbol = s.symbol
WHERE nc.is_delete IS NULL
GROUP BY nc.symbol, nc.company_name, nc.sector
ORDER BY avg_close DESC; 