# -*- coding: utf-8 -*-
"""
주식 분석 도구
수집된 주식 데이터를 분석하는 다양한 기능 제공
"""

import logging
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Tuple

import pandas as pd
import pymysql

from config.database_config import DATABASE_CONFIG, LOGGING_CONFIG

# 로깅 설정
logging.basicConfig(
    level=getattr(logging, LOGGING_CONFIG['level']),
    format=LOGGING_CONFIG['format']
)
logger = logging.getLogger(__name__)


class StockAnalyzer:
    """주식 분석 클래스"""
    
    def __init__(self):
        """분석기 초기화"""
        self.connection = None
        self.connect_database()
    
    def connect_database(self):
        """데이터베이스 연결"""
        try:
            self.connection = pymysql.connect(**DATABASE_CONFIG)
            logger.info("데이터베이스 연결 성공")
        except Exception as e:
            logger.error(f"데이터베이스 연결 실패: {e}")
            raise
    
    def get_52week_analysis(self, end_date: str = None) -> pd.DataFrame:
        """
        52주 최고/최저가 분석
        
        Args:
            end_date: 분석 종료 날짜 (기본값: 오늘)
            
        Returns:
            pd.DataFrame: 52주 분석 결과
        """
        if end_date is None:
            end_date = datetime.today().strftime('%Y-%m-%d')
        
        start_date = (datetime.strptime(end_date, '%Y-%m-%d') - timedelta(weeks=52)).strftime('%Y-%m-%d')
        
        query = """
        SELECT
            symbol,
            CAST(MIN(close) as decimal(18,2)) AS w52_min,
            CAST(MAX(close) AS decimal(18,2)) AS w52_max,
            CAST(MAX(close) - MIN(close) AS DECIMAL(18,2)) AS 'w52_diff_price($)',
            CAST((MAX(close) - MIN(close)) / MIN(close) * 100 AS DECIMAL(18,2)) AS 'w52_diff_ratio(%)'
        FROM stock
        WHERE date >= %s AND date <= %s
        GROUP BY symbol
        ORDER BY 'w52_diff_ratio(%)' DESC
        """
        
        try:
            df = pd.read_sql(query, self.connection, params=(start_date, end_date))
            logger.info(f"52주 분석 완료: {len(df)}개 종목")
            return df
        except Exception as e:
            logger.error(f"52주 분석 실패: {e}")
            return pd.DataFrame()
    
    def get_daily_analysis(self, date: str = None) -> pd.DataFrame:
        """
        일일 주가 분석
        
        Args:
            date: 분석 날짜 (기본값: 오늘)
            
        Returns:
            pd.DataFrame: 일일 분석 결과
        """
        if date is None:
            date = datetime.today().strftime('%Y-%m-%d')
        
        query = """
        SELECT
            date, symbol,
            CAST(open AS DECIMAL(18,2)) AS open,
            CAST(close AS DECIMAL(18,2)) AS close,
            CAST((close - open) AS DECIMAL(18,2)) AS 'diff_price($)',
            CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS 'diff_ratio(%)',
            CAST(low AS DECIMAL(18,2)) AS low,
            CAST(high AS DECIMAL(18,2)) AS high,
            CAST((high - low) AS DECIMAL(18,2)) AS 'diff_high_price($)',
            CAST(((high - low) / low * 100) AS DECIMAL(18,2)) AS 'diff_high_ratio(%)'
        FROM stock
        WHERE DATE = %s
        ORDER BY 'diff_ratio(%)' DESC
        """
        
        try:
            df = pd.read_sql(query, self.connection, params=(date,))
            logger.info(f"일일 분석 완료: {len(df)}개 종목")
            return df
        except Exception as e:
            logger.error(f"일일 분석 실패: {e}")
            return pd.DataFrame()
    
    def get_top_gainers(self, date: str = None, min_gain: float = 10.0) -> pd.DataFrame:
        """
        상승률 상위 종목 조회
        
        Args:
            date: 분석 날짜 (기본값: 오늘)
            min_gain: 최소 상승률 (기본값: 10%)
            
        Returns:
            pd.DataFrame: 상승률 상위 종목
        """
        if date is None:
            date = datetime.today().strftime('%Y-%m-%d')
        
        query = """
        SELECT
            date, symbol, 
            CAST(open AS DECIMAL(18,2)) AS open,
            CAST(close AS DECIMAL(18,2)) AS close, 
            CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS 'diff_ratio(%)'
        FROM stock
        WHERE date = %s 
          AND CAST(((close - open) / open * 100) AS DECIMAL(18,2)) >= %s
        ORDER BY CAST(((close-open) / open * 100) AS DECIMAL(18,2)) DESC
        """
        
        try:
            df = pd.read_sql(query, self.connection, params=(date, min_gain))
            logger.info(f"상승률 상위 종목 조회 완료: {len(df)}개 종목")
            return df
        except Exception as e:
            logger.error(f"상승률 상위 종목 조회 실패: {e}")
            return pd.DataFrame()
    
    def get_consecutive_risers(self, days: int = 3, min_gain: float = 5.0) -> pd.DataFrame:
        """
        연속 상승 종목 조회
        
        Args:
            days: 연속 상승 일수 (기본값: 3일)
            min_gain: 최소 상승률 (기본값: 5%)
            
        Returns:
            pd.DataFrame: 연속 상승 종목
        """
        # 복잡한 연속 상승 분석을 위한 쿼리
        query = f"""
        WITH daily_changes AS (
            SELECT 
                symbol,
                date,
                CAST(((close - open) / open * 100) AS DECIMAL(18,2)) AS daily_change
            FROM stock
            WHERE date >= DATE_SUB(CURDATE(), INTERVAL {days + 7} DAY)
        ),
        consecutive_rises AS (
            SELECT 
                symbol,
                COUNT(*) as consecutive_days
            FROM daily_changes
            WHERE daily_change >= {min_gain}
            GROUP BY symbol
            HAVING consecutive_days >= {days}
        )
        SELECT 
            cr.symbol,
            cr.consecutive_days,
            nc.company_name
        FROM consecutive_rises cr
        JOIN nasdaq_company nc ON cr.symbol = nc.symbol
        ORDER BY cr.consecutive_days DESC
        """
        
        try:
            df = pd.read_sql(query, self.connection)
            logger.info(f"연속 상승 종목 조회 완료: {len(df)}개 종목")
            return df
        except Exception as e:
            logger.error(f"연속 상승 종목 조회 실패: {e}")
            return pd.DataFrame()
    
    def get_volume_analysis(self, date: str = None) -> pd.DataFrame:
        """
        거래량 분석
        
        Args:
            date: 분석 날짜 (기본값: 오늘)
            
        Returns:
            pd.DataFrame: 거래량 분석 결과
        """
        if date is None:
            date = datetime.today().strftime('%Y-%m-%d')
        
        query = """
        SELECT
            symbol,
            CAST(volume AS BIGINT) AS volume,
            CAST(close AS DECIMAL(18,2)) AS close,
            CAST((close * volume) AS DECIMAL(18,2)) AS 'trading_value($)'
        FROM stock
        WHERE date = %s
        ORDER BY volume DESC
        LIMIT 20
        """
        
        try:
            df = pd.read_sql(query, self.connection, params=(date,))
            logger.info(f"거래량 분석 완료: {len(df)}개 종목")
            return df
        except Exception as e:
            logger.error(f"거래량 분석 실패: {e}")
            return pd.DataFrame()
    
    def export_analysis_report(self, output_file: str = None):
        """
        종합 분석 리포트 생성
        
        Args:
            output_file: 출력 파일명 (기본값: analysis_report_YYYYMMDD.csv)
        """
        if output_file is None:
            output_file = f"data/analysis_report_{datetime.today().strftime('%Y%m%d')}.csv"
        
        try:
            # 52주 분석
            df_52week = self.get_52week_analysis()
            
            # 일일 분석
            df_daily = self.get_daily_analysis()
            
            # 상승률 상위 종목
            df_gainers = self.get_top_gainers()
            
            # 거래량 분석
            df_volume = self.get_volume_analysis()
            
            # 결과를 하나의 Excel 파일로 저장
            with pd.ExcelWriter(output_file.replace('.csv', '.xlsx')) as writer:
                df_52week.to_excel(writer, sheet_name='52주_분석', index=False)
                df_daily.to_excel(writer, sheet_name='일일_분석', index=False)
                df_gainers.to_excel(writer, sheet_name='상승률_상위', index=False)
                df_volume.to_excel(writer, sheet_name='거래량_분석', index=False)
            
            logger.info(f"분석 리포트 생성 완료: {output_file}")
            
        except Exception as e:
            logger.error(f"분석 리포트 생성 실패: {e}")
    
    def close(self):
        """데이터베이스 연결 종료"""
        if self.connection:
            self.connection.close()
            logger.info("데이터베이스 연결 종료")


def main():
    """메인 실행 함수"""
    analyzer = None
    try:
        analyzer = StockAnalyzer()
        
        # 다양한 분석 실행
        print("=== 52주 분석 ===")
        df_52week = analyzer.get_52week_analysis()
        print(df_52week.head())
        
        print("\n=== 일일 분석 ===")
        df_daily = analyzer.get_daily_analysis()
        print(df_daily.head())
        
        print("\n=== 상승률 상위 종목 ===")
        df_gainers = analyzer.get_top_gainers()
        print(df_gainers.head())
        
        # 분석 리포트 생성
        analyzer.export_analysis_report()
        
    except Exception as e:
        logger.error(f"분석 중 오류 발생: {e}")
    finally:
        if analyzer:
            analyzer.close()


if __name__ == '__main__':
    main() 