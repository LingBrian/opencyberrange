"""Publish a complete private candidate without replacing an existing path."""
import os
from pathlib import Path
import tempfile


def write_candidate(target: Path, text: str):
    fd, name = tempfile.mkstemp(prefix='.ocr-candidate-', dir=target.parent)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as output:
            output.write(text)
            output.flush()
            os.fsync(output.fileno())
        # Same-directory hard link is atomic and fails if the destination exists.
        # Do not fall back to rename, which can overwrite an operator's file.
        os.link(name, target)
    finally:
        os.unlink(name)
