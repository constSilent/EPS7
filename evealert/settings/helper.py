"""Utilities for resolving resource paths."""

from pathlib import Path


# Resolve paths relative to this file's location
PACKAGE_ROOT = Path(__file__).resolve().parent.parent
# The project root sits two directories above the package
PROJECT_ROOT = PACKAGE_ROOT.parent.parent


def get_resource_path(relative_path: str) -> str:
    """Return the absolute path for a resource inside the project.

    For items inside ``img/`` the lookup prefers a top-level directory placed
    next to the project root but falls back to the package's own copy.  The
    first existing candidate is returned as an absolute path.  This keeps
    bundled resources working while still allowing external overrides (e.g. in
    portable installations).
    """

    rel_path = Path(relative_path)

    candidates = []
    if rel_path.parts and rel_path.parts[0] == "img":
        candidates.append(PROJECT_ROOT / rel_path)
    candidates.append(PACKAGE_ROOT / rel_path)

    for path in candidates:
        if path.exists():
            return str(path.resolve())

    # Fall back to the last candidate even if it does not yet exist so callers
    # receive a sensible absolute path where resources should reside.
    return str(candidates[-1].resolve())


# Absolute path to the application icon
ICON = get_resource_path("img/eve.ico")

