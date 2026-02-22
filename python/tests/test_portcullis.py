import os
import tempfile

from portcullis import get_port, get_port_with_override

VECTORS = [
    ("", 9865),
    ("/", 5905),
    ("/tmp", 3897),
    ("/home/user/project", 6709),
    ("/home/user/api", 5852),
    ("/home/user/web", 5471),
    ("/app", 6125),
    ("/workspace/frontend", 9080),
    ("/workspace/backend", 3097),
]


class TestGetPort:
    def test_known_vectors(self):
        for directory, expected in VECTORS:
            assert get_port(directory) == expected, f"Failed for {directory!r}"

    def test_custom_range(self):
        assert get_port("/tmp", min=4000, max=4999) == 4897

    def test_defaults_to_cwd(self):
        cwd = os.getcwd()
        assert get_port() == get_port(cwd)


class TestGetPortWithOverride:
    def test_off(self, tmp_path):
        (tmp_path / ".port").write_text("off")
        assert get_port_with_override(str(tmp_path)) is None

    def test_pinned(self, tmp_path):
        (tmp_path / ".port").write_text("8080")
        assert get_port_with_override(str(tmp_path)) == 8080

    def test_invalid_falls_through(self, tmp_path):
        (tmp_path / ".port").write_text("not-a-number")
        assert get_port_with_override(str(tmp_path)) == get_port(str(tmp_path))

    def test_no_file_falls_through(self, tmp_path):
        assert get_port_with_override(str(tmp_path)) == get_port(str(tmp_path))
