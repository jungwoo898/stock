# -*- coding: utf-8 -*-
"""
미국 주식 데이터 크롤러
Yahoo Finance API를 활용하여 주식 데이터를 수집하고 MySQL에 저장
"""

import logging
import time
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Tuple

import pandas as pd
import pymysql
import yfinance as yf

from config.database_config import DATABASE_CONFIG, CRAWLING_CONFIG, LOGGING_CONFIG

# 로깅 설정
logging.basicConfig(
    level=getattr(logging, LOGGING_CONFIG['level']),
    format=LOGGING_CONFIG['format'],
    handlers=[
        logging.FileHandler(LOGGING_CONFIG['file']),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)


class StockCrawler:
    """주식 데이터 크롤러 클래스"""
    
    def __init__(self):
        """크롤러 초기화"""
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
    
    def get_stock_data(self, symbol: str, start_date: str, end_date: str) -> Dict:
        """
        주식 데이터를 가져오는 함수
        
        Args:
            symbol: 주식 심볼
            start_date: 시작 날짜 (YYYY-MM-DD)
            end_date: 종료 날짜 (YYYY-MM-DD)
            
        Returns:
            Dict: 처리 결과
        """
        cursor = self.connection.cursor()
        
        try:
            # 중복 데이터 삭제
            cursor.execute(
                "DELETE FROM us_stock.stock WHERE date >= %s AND date <= %s AND symbol = %s",
                (start_date, end_date, symbol)
            )
            self.connection.commit()
            
            # Yahoo Finance에서 데이터 가져오기
            stock_price = yf.download(symbol, start=start_date, end=end_date)
            
            if stock_price.empty:
                logger.warning(f"{symbol}: 데이터가 없습니다")
                return {'status': 'no_data', 'symbol': symbol}
            
            logger.info(f"{symbol}: {len(stock_price)}개 데이터 수집")
            
            # 데이터 처리 및 저장
            for index, row in stock_price.iterrows():
                date = index.strftime("%Y-%m-%d")
                
                open_price = float(row["Open"])
                high_price = float(row["High"])
                low_price = float(row["Low"])
                close_price = float(row["Close"])
                adj_close = float(row["Adj Close"])
                volume = float(row["Volume"])
                
                # stock 테이블에 데이터 저장
                cursor.execute("""
                    INSERT INTO us_stock.stock 
                    (date, symbol, open, high, low, close, adj_close, volume) 
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                """, (date, symbol, open_price, high_price, low_price, close_price, adj_close, volume))
            
            self.connection.commit()
            
            # nasdaq_company 테이블 업데이트
            last_row = stock_price.iloc[-1]
            cursor.execute("""
                UPDATE us_stock.nasdaq_company 
                SET open = %s, high = %s, low = %s, close = %s, 
                    adj_close = %s, volume = %s, last_crawel_date_stock = %s 
                WHERE symbol = %s
            """, (
                float(last_row["Open"]), float(last_row["High"]), 
                float(last_row["Low"]), float(last_row["Close"]),
                float(last_row["Adj Close"]), float(last_row["Volume"]), 
                date, symbol
            ))
            self.connection.commit()
            
            logger.info(f"{symbol}: 데이터 저장 완료")
            return {'status': 'success', 'symbol': symbol, 'count': len(stock_price)}
            
        except Exception as e:
            logger.error(f"{symbol}: 데이터 처리 중 오류 발생 - {e}")
            self.connection.rollback()
            return {'status': 'error', 'symbol': symbol, 'error': str(e)}
        
        finally:
            cursor.close()
    
    def get_company_list(self) -> List[Tuple]:
        """
        크롤링할 기업 목록을 가져오는 함수
        
        Returns:
            List[Tuple]: 기업 정보 리스트
        """
        cursor = self.connection.cursor()
        
        try:
            cursor.execute("""
                SELECT symbol, company_name, ipo_year, last_crawel_date_stock 
                FROM us_stock.nasdaq_company 
                WHERE is_delete IS NULL
            """)
            results = cursor.fetchall()
            logger.info(f"크롤링 대상 기업 수: {len(results)}")
            return results
            
        except Exception as e:
            logger.error(f"기업 목록 조회 실패: {e}")
            return []
        
        finally:
            cursor.close()
    
    def process_companies(self):
        """모든 기업의 주식 데이터를 처리하는 메인 함수"""
        companies = self.get_company_list()
        today = datetime.today() + timedelta(days=1)
        
        success_count = 0
        error_count = 0
        
        for company in companies:
            symbol = company[0]
            company_name = company[1]
            ipo_year = company[2] or CRAWLING_CONFIG['default_start_year']
            last_crawl_date = company[3]
            
            # 특수 문자가 포함된 심볼 제외
            if any(char in symbol for char in ['.', '/', ',']):
                logger.warning(f"{symbol}: 특수 문자가 포함되어 건너뜀")
                continue
            
            # 시작 날짜 결정
            if last_crawl_date is None:
                start_date = f"{ipo_year}-01-01"
            else:
                start_date = last_crawl_date.strftime("%Y-%m-%d")
            
            end_date = today.strftime("%Y-%m-%d")
            
            logger.info(f"처리 중: {symbol} ({company_name})")
            
            # 주식 데이터 가져오기
            result = self.get_stock_data(symbol, start_date, end_date)
            
            if result['status'] == 'success':
                success_count += 1
            else:
                error_count += 1
            
            # 요청 간 지연
            time.sleep(CRAWLING_CONFIG['delay_between_requests'])
        
        logger.info(f"크롤링 완료 - 성공: {success_count}, 실패: {error_count}")
    
    def close(self):
        """데이터베이스 연결 종료"""
        if self.connection:
            self.connection.close()
            logger.info("데이터베이스 연결 종료")


def main():
    """메인 실행 함수"""
    crawler = None
    try:
        crawler = StockCrawler()
        crawler.process_companies()
        logger.info("주식 데이터 크롤링이 완료되었습니다.")
    except Exception as e:
        logger.error(f"크롤링 중 오류 발생: {e}")
    finally:
        if crawler:
            crawler.close()


if __name__ == '__main__':
    main() 