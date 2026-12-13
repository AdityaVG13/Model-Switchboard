"""Identity rules for OpenAI-compatible model discovery."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

AGENT_DIR = Path(__file__).resolve().parents[1]
if str(AGENT_DIR) not in sys.path:
    sys.path.insert(0, str(AGENT_DIR))

from model_switchboard_agent import ANY_MODEL_ID, openai_model_id_matches  # noqa: E402


class OpenAIModelIdMatchesTests(unittest.TestCase):
    def test_matches_only_the_expected_identity_or_an_explicit_alternative(self) -> None:
        path = "/weights/demo.gguf"
        cases = (
            ("demo.gguf", [path], None, True),
            (path, [path], None, True),
            (path, ["demo.gguf"], None, True),
            ("other.gguf", [path], None, False),
            ("demo.gguf", ["demo-chat"], "demo-chat", True),
            ("demo.gguf", ["other-chat"], "demo-chat", False),
            (None, ["demo-chat"], None, False),
            ("", ["demo-chat"], None, False),
            ("", [], None, False),
            (ANY_MODEL_ID, ["demo-chat"], None, True),
            (ANY_MODEL_ID, [], None, False),
        )
        for expected, served, alias, matches in cases:
            with self.subTest(expected=expected, served=served, alias=alias):
                aliases = (alias,) if alias is not None else ()
                self.assertEqual(openai_model_id_matches(expected, served, *aliases), matches)


if __name__ == "__main__":
    unittest.main()
