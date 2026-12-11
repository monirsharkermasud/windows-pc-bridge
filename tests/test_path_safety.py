from pathlib import Path
import pytest

from agent.safety import (
    resolve_workspace_path, validate_screen_point, validate_click,
    validate_scroll_amount, validate_text, validate_keys,
)

def test_workspace_allows_nested_path(tmp_path):
    assert resolve_workspace_path(tmp_path, "notes/todo.txt") == (tmp_path / "notes/todo.txt").resolve()

@pytest.mark.parametrize("relative", ["../outside.txt", "../../Windows/System32", "/etc/passwd"])
def test_workspace_rejects_escape(tmp_path, relative):
    with pytest.raises(ValueError):
        resolve_workspace_path(tmp_path, relative)

def test_workspace_rejects_symlink_escape(tmp_path):
    outside = tmp_path.parent / "outside-target"
    outside.mkdir(exist_ok=True)
    link = tmp_path / "escape"
    try:
        link.symlink_to(outside, target_is_directory=True)
    except (OSError, NotImplementedError):
        pytest.skip("Symlink creation is not permitted in this environment")
    with pytest.raises(ValueError):
        resolve_workspace_path(tmp_path, "escape/file.txt")

def test_screen_point_bounds():
    validate_screen_point(0, 0, 1920, 1080)
    validate_screen_point(1919, 1079, 1920, 1080)
    with pytest.raises(ValueError):
        validate_screen_point(1920, 10, 1920, 1080)

def test_click_allowlist():
    validate_click("left", 2)
    with pytest.raises(ValueError):
        validate_click("middle; malicious", 1)
    with pytest.raises(ValueError):
        validate_click("left", 3)

@pytest.mark.parametrize("amount", [-20, -1, 1, 20])
def test_scroll_range_accepts_valid_values(amount):
    validate_scroll_amount(amount)

@pytest.mark.parametrize("amount", [0, -21, 21])
def test_scroll_range_rejects_invalid_values(amount):
    with pytest.raises(ValueError):
        validate_scroll_amount(amount)

def test_text_length_limit():
    validate_text("hello")
    with pytest.raises(ValueError):
        validate_text("x" * 2001)

def test_key_allowlist_and_hotkey():
    allowed = {"ctrl", "s", "enter"}
    assert validate_keys(["CTRL", "s"], allowed) == ["ctrl", "s"]
    with pytest.raises(ValueError):
        validate_keys(["ctrl", "f13"], allowed)
    with pytest.raises(ValueError):
        validate_keys(["a"] * 5, allowed)
