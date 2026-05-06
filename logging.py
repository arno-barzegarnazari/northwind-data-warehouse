"""
logging.py
----------
Logger factory for the DS206 pipeline project.
Each pipeline instance passes its execution_id so every log line is tagged.
"""

import logging
import sys
from pathlib import Path

LOG_FILE = Path(__file__).parent / "logs" / "logs_dimensional_data_pipeline.txt"


def get_logger(name: str, execution_id: str) -> logging.Logger:
    """
    Return a named logger that writes to both the log file and stdout.

    Parameters
    ----------
    name : str
        Logger name, e.g. 'DimensionalDataFlow'.
    execution_id : str
        UUID of the current pipeline run (from utils.generate_execution_id).

    Returns
    -------
    logging.Logger
    """
    LOG_FILE.parent.mkdir(parents=True, exist_ok=True)

    logger = logging.getLogger(f"{name}.{execution_id}")
    logger.setLevel(logging.DEBUG)

    if not logger.handlers:
        fmt = logging.Formatter(
            fmt=(
                "%(asctime)s | execution_id=%(execution_id)s | "
                "%(levelname)-8s | %(name)s | %(message)s"
            ),
            datefmt="%Y-%m-%d %H:%M:%S",
        )

        # File handler
        fh = logging.FileHandler(LOG_FILE, encoding="utf-8")
        fh.setLevel(logging.DEBUG)
        fh.setFormatter(fmt)
        logger.addHandler(fh)

        # Console handler
        ch = logging.StreamHandler(sys.stdout)
        ch.setLevel(logging.INFO)
        ch.setFormatter(fmt)
        logger.addHandler(ch)

    # Bind execution_id to every log record emitted by this logger
    logger = logging.LoggerAdapter(logger, {"execution_id": execution_id})
    return logger
