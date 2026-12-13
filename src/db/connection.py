from contextlib import contextmanager

import oracledb
from flask import current_app


def init_db(app):
    pool = oracledb.create_pool(
        user=app.config["DB_USER"],
        password=app.config["DB_PASSWORD"],
        dsn=app.config["DB_DSN"],
        min=app.config["DB_POOL_MIN"],
        max=app.config["DB_POOL_MAX"],
        increment=app.config["DB_POOL_INCREMENT"]
    )

    app.extensions["oracle_pool"] = pool


@contextmanager
def get_connection():
    pool = current_app.extensions["oracle_pool"]

    with pool.acquire() as connection:
        try:
            yield connection
        finally:
            connection.rollback()


@contextmanager
def transaction():
    with get_connection() as connection:
        yield connection
        connection.commit()