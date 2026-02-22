"""Portcullis: deterministic port assignment from directory paths."""

import hashlib
import os

__version__ = "1.0.0"


def get_port(directory=None, min=3000, max=9999):
    """Return a deterministic port number for the given directory path."""
    if directory is None:
        directory = os.getcwd()
    hex4 = hashlib.sha1(directory.encode()).hexdigest()[:4]
    return (int(hex4, 16) % (max - min + 1)) + min


def get_port_with_override(directory=None, min=3000, max=9999):
    """Return a port, respecting a .port file override if present.

    .port file rules:
      - "off"        -> returns None (disable)
      - valid int    -> returns that int (pinned)
      - otherwise    -> falls through to hash-based assignment
    """
    if directory is None:
        directory = os.getcwd()
    port_file = os.path.join(directory, ".port")
    if os.path.isfile(port_file):
        content = open(port_file).read().strip()
        if content.lower() == "off":
            return None
        try:
            return int(content)
        except ValueError:
            pass
    return get_port(directory, min, max)
