-- 52주간의 주식 최저가와 최고가 조회
SELECT
	symbol,CAST(MIN(close) as decimal(18,2)) AS w52_min,
    CAST(MAX(close) AS decimal(18,2)) AS w52_max,
    CAST(MAX(close) - MIN(close) AS DECIMAL(18,2)) AS 'w52_diff_price($)',
    CAST((MAX(close) - MIN(close)) / MIN(close) * 100 AS DECIMAL(18,2)) AS 'w52_diff_ratio(%)'

FROM stock
WHERE date >= DATE_ADD('2023-10-04', INTERVAL -52 week) AND date <= '2023-10-04'
GROUP BY symbol;

-- 1일간의 시작가와 종가를 비교한 정보 조회
SELECT
	date,
    symbol,
    CAST(open AS DECIMAL(18,2)) AS open,
    CAST(close AS DECIMAL(18,2)) AS close,
    CAST((open - close) AS DECIMAL(18,2)) AS 'diff_price($)',
    CAST(((close - open) / open * 100) AS DECIMAL(18,2))
    AS 'diff_ratio(%)',
    '' AS '-----',
    CAST(low AS DECIMAL(18,2)) AS low,
    CAST(high AS DECIMAL(18,2)) AS high,
    CAST((high - low) AS DECIMAL(18,2)) AS 'diff_high_price($)',
    CAST(((high - low) / low * 100) AS DECIMAL(18,2)) AS 'diff_high_ratio(%)'
FROM stock
WHERE DATE = '2023-10-04';


-- 10 % 이상 가격이 오른 종목 조회
SELECT
	date, symbol, CAST(open AS DECIMAL(18,2)) AS open,
    CAST(close AS DECIMAL(18,2)) AS close, CAST(((high - low) / low * 100) AS DECIMAL(18,2)) AS 'diff_high_ratio(%)'
FROM stock
WHERE
    date = '2022-02-24' AND CAST(((close - open) / open * 100) AS DECIMAL (18,2)) >= 10
ORDER BY CAST(((close-open) / open * 100) AS DECIMAL(18,2)) DESC;
    
-- 전일 대비 : stock 이럴 때 하나의 테이블을 두 번사용하는 self join이 필요한 것!
SELECT
a.symbol,  a.date as a_date, CAST(a.close AS DECIMAL(18,2)) AS close
FROM stock AS A
	INNER JOIN stock AS B ON a.symbol = b.symbol AND
							a.date = date_add(b.date, INTERVAL -1 DAY)
WHERE a.date = '2023-10-04';

/* 주가가 연속적으로 상승한 종목 분석 */
-- 1. 특정 기간 동안 종목별 등락을 저장하는 테이블 생성
-- 2. 10% 상승한 종목들의 정보를 저장하는 테이블 생성
-- 3. symbol 열을 기준으로 전일 데이터 전일 대비 상승한 종목 데이터를 저장하는 테이블 생성
-- 4. 주가가 한 번도 하락하지 않은 임시 데이터를 저장하는 테이블 생성
-- 5. nasdaq_company 테이블과 임시 테이블을 조인해 최종 정보 출력

-- 임시 테이블 생성 방법: CREATE TEMPORARY TABLE 테이블명
-- 임시 테이블 삭제 방법: DROP TEMPORARY TABLE 테이블명

