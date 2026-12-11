"""Pure validation helpers shared by the agent and automated tests."""
from pathlib import Path
from collections.abc import Iterable

def resolve_workspace_path(workspace: Path, relative_path: str) -> Path:
    root = workspace.expanduser().resolve()
    candidate = (root / relative_path).resolve()
    if candidate != root and root not in candidate.parents:
        raise ValueError("Path must remain inside the PC-Control-Workspace.")
    return candidate

def validate_screen_point(x: int, y: int, width: int, height: int) -> None:
    if not (0 <= x < width and 0 <= y < height):
        raise ValueError("Coordinates are outside the display.")

def validate_click(button: str, clicks: int) -> None:
    if button not in {"left", "right", "middle"}:
        raise ValueError("button must be left, right, or middle.")
    if clicks not in {1, 2}:
        raise ValueError("clicks must be 1 or 2.")

def validate_scroll_amount(amount: int) -> None:
    if not -20 <= amount <= 20 or amount == 0:
        raise ValueError("amount must be between -20 and 20, excluding 0.")

def validate_text(text: str, limit: int = 2000) -> None:
    if len(text) > limit:
        raise ValueError(f"Text is limited to {limit} characters.")

def validate_keys(keys: list[str], allowed: Iterable[str]) -> list[str]:
    if not keys or len(keys) > 4:
        raise ValueError("Provide 1 to 4 keys.")
    normalized = [key.lower() for key in keys]
    allowed_set = set(allowed)
    if any(key not in allowed_set for key in normalized):
        raise ValueError("One or more keys are not in the allowed key list.")
    return normalized
