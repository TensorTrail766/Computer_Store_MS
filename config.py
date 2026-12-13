
import os

from datetime import timedelta
from dotenv import load_dotenv

load_dotenv()


class Config:

    # Application security
    SECRET_KEY = os.environ["SECRET_KEY"]

    DEBUG = os.getenv("FLASK_DEBUG", "0") == "1"

    # Oracle database
    DB_USER = os.environ["DB_USER"]
    DB_PASSWORD = os.environ["DB_PASSWORD"]
    DB_DSN = os.environ["DB_DSN"]

    # Connection pool
    DB_POOL_MIN = int(os.getenv("DB_POOL_MIN", "1"))
    DB_POOL_MAX = int(os.getenv("DB_POOL_MAX", "5"))
    DB_POOL_INCREMENT = int(
        os.getenv("DB_POOL_INCREMENT", "1")
    )

    # Session security
    SESSION_COOKIE_HTTPONLY = True
    SESSION_COOKIE_SAMESITE = "Lax"

    SESSION_COOKIE_SECURE = (
        os.getenv("SESSION_COOKIE_SECURE", "0") == "1"
    )

    PERMANENT_SESSION_LIFETIME = timedelta(minutes=30)

    SESSION_REFRESH_EACH_REQUEST = True

    # Authentication protection
    LOGIN_MAX_ATTEMPTS = 5
    LOGIN_ATTEMPT_WINDOW = 900
    LOGIN_LOCK_DURATION = 900

    # CSRF protection
    WTF_CSRF_ENABLED = True