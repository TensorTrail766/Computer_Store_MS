
from pathlib import Path

from flask import Flask

from .config import Config
from .db import init_db


def create_app():
    root = Path(__file__).resolve().parent.parent

    app = Flask(
        __name__,
        template_folder="templates",
        static_folder=str(root / "static")
    )

    app.config.from_object(Config)

    init_db(app)

    return app