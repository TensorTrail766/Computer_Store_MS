from pathlib import Path

from flask import Flask

from config import Config
from .repositories.connection import init_db


def create_app():
    root = Path(__file__).resolve().parent.parent

    app = Flask(
        __name__,
        template_folder=str(root / "presentation" / "templates"),
        static_folder=str(root / "presentation" / "static")
    )

    app.config.from_object(Config)

    init_db(app)

    return app