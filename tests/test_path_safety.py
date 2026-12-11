"""Small static tests for workspace path boundary logic."""
from pathlib import Path

def is_within(root: Path, relative: str) -> bool:
    candidate = (root / relative).resolve()
    root = root.resolve()
    return candidate == root or root in candidate.parents

def test_normal_path():
    root = Path("/tmp/bridge-workspace")
    assert is_within(root, "notes/todo.txt")

def test_parent_traversal_rejected():
    root = Path("/tmp/bridge-workspace")
    assert not is_within(root, "../outside.txt")
