-- 쥬삭 분석을 위한 대아토배아수 샹송
CREATE DATABASE us_stock;
use us_stock;
CREATE TABLE nasdaq_company(
    symbol VARCHAR(255),                -- 심벌이름
    company_name VARCHAR(255),          -- 기업이름
    country VARCHAR (255),              -- 기업국가
    ipo_year INT,                       -- IPO 년도
    sector VARCHAR(255),
    industry VARCHAR(255),              -- 산업군
    last_crawel_date_stock DATETIME,    -- 마지막 크롤링한 날짜
    is_delete VARCHAR(5),
    open DECIMAL(18,2),                 -- 시작가
    high DECIMAL(18,2),                 -- 장중 최고가
    low DECIMAL(18,2),                  -- 장중 최저가
    close DECIMAL(18,2),                -- 종가
    adj_close DECIMAL(18,2),            -- 시간외 종가
    volume BIGINT
);

CREATE TABLE stock(
    date DATETIME,              -- 주가 입력 날짜
    symbol VARCHAR(255),        -- 심벌이름  #DECIMAL 18자리 숫자 그런데 소수점은 2개로 끊고
    open DECIMAL(18,2),         -- 시작가   # 파랑색으로 변하면 변수명 사용을 지양해라
    high DECIMAL(18,2),         -- 장중 최고가
    low DECIMAL(18,2),          -- 장중 최저가
    close DECIMAL(18,2),        -- 종가
    adj_close DECIMAL(18,2),    -- 시간외 종가
    volume BIGINT  
);

-- 기본 키를 symbol 열로 설정
ALTER TABLE nasdaq_company ADD primary key(symbol);

CREATE INDEX ix_stock_1 ON stock(date, symbol);
CREATE INDEX ix_stock_2 on stock(symbol, date);
# NASDAQ : 상장 폐지되는 기업이 수시로 발생 주기적으로 업데이트 필요

insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('TSLA', 'Tesla Inc. Common Stock', 2010, 'Capital Goods', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('MSFT', 'Microsoft Corporation Common Stock', 1986, 'Technology', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('AMZN', 'Amazon.com Inc. Common Stock', 1997, 'Consumer Services', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('AAPL', 'Apple Inc. Common Stock', 1980, 'Technology', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('INTC', 'Intel Corporation Common Stock', 1999, 'Technology', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('NVDA', 'NVIDIA Corporation Common Stock', 1999, 'Technology', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('AMD', 'Advanced Micro Devices Inc. Common Stock', 1999, 'Technology', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('META', 'Meta Platforms, Inc.', 2012, 'Technology', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('AMPG', 'AMPG, Inc.', 2012, '', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('CAR', 'CAR, Inc.', 2012, '', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('UAN', 'UAN, Inc.', 2012, '', 'K2');
insert into nasdaq_company (symbol, company_name, ipo_year, sector, industry) values ('BHR', 'BHR, Inc.', 2012, '', 'K2');
