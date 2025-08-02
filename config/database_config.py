# -*- coding: utf-8 -*-
"""
데이터베이스 연결 설정 파일
"""

import os
from dotenv import load_dotenv

# .env 파일에서 환경변수 로드
load_dotenv()

# MySQL 데이터베이스 연결 정보
hostName = os.getenv('DB_HOST', 'localhost')
userName = os.getenv('DB_USER', 'root')
password = os.getenv('DB_PASSWORD', '1234')
dbName = os.getenv('DB_NAME', 'us_stock')

# 데이터베이스 연결 설정
DATABASE_CONFIG = {
    'host': hostName,
    'user': userName,
    'password': password,
    'db': dbName,
    'charset': 'utf8',
    'autocommit': True
}

# 크롤링 설정
CRAWLING_CONFIG = {
    'default_start_year': '1970',
    'date_format': '%Y-%m-%d',
    'batch_size': 100,  # 한 번에 처리할 종목 수
    'delay_between_requests': 1,  # 요청 간 지연 시간(초)
}

# 로깅 설정
LOGGING_CONFIG = {
    'level': 'INFO',
    'format': '%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    'file': 'logs/stock_crawler.log'
} 