from pathlib import Path

from flask import Flask

from config import Config
from .repositories.connection import init_db
from application.handlers.error_handler import (
    register_error_handlers
)

def create_app():
    root = Path(__file__).resolve().parent.parent

    app = Flask(
        __name__,
        template_folder=str(root / "presentation" / "templates"),
        static_folder=str(root / "presentation" / "static")
    )

    app.config.from_object(Config)

    init_db(app)
    register_error_handlers(app)
    return app