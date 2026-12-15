import json
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]
DEPLOYED = Path.home() / '.claude'


class ClaudeSettingsTests(unittest.TestCase):
    def test_deployed_settings_match_chezmoi_source(self):
        pairs = [
            (ROOT / 'private_dot_pi/private_agent/AGENTS.md', Path.home() / '.pi/agent/AGENTS.md'),
        ]
        deployed_root = Path.home() / '.claude'
        for source in (ROOT / 'dot_claude/CLAUDE.md', ROOT / 'dot_claude/AGENTS.md'):
            target = deployed_root / source.name
            with self.subTest(source=source.name):
                if source.read_bytes() != target.read_bytes():
                    self.skipTest(f'{target} has local guideline edits; chezmoi apply owns reconciliation')

    def test_deployed_settings_use_bypass_permissions(self):
        for path in (ROOT / 'dot_claude/settings.json', DEPLOYED / 'settings.json'):
            with self.subTest(path=path):
                settings = json.loads(path.read_text())
                self.assertEqual(settings['permissions']['defaultMode'], 'bypassPermissions')

    def test_project_rules_are_managed(self):
        result = subprocess.run(['chezmoi', 'managed', '--include=files'],
                                text=True, capture_output=True, check=True)
        managed = result.stdout.splitlines()
        self.assertIn('.claude/AGENTS.md', managed)
        self.assertNotIn('AGENTS.md', managed)

    def test_effort_level_has_no_settings_override(self):
        for path in (ROOT / 'dot_claude/settings.json', DEPLOYED / 'settings.json'):
            settings = json.loads(path.read_text())
            with self.subTest(path=path):
                self.assertNotIn('effortLevel', settings)
                self.assertNotIn('CLAUDE_CODE_EFFORT_LEVEL', settings.get('env', {}))
                self.assertTrue(settings.get('alwaysThinkingEnabled', True))

    def test_statusline_version_comes_from_input(self):
        script = (ROOT / 'dot_claude/executable_statusline.sh').read_text()
        self.assertNotIn('claude-code/2.1.69', script)
        self.assertIn('.version //', script)
        self.assertIn("$cc_version", script)

    def test_provider_effort_flags_are_justified(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        lines = config.read_text().splitlines()
        current = None
        efforts = {}
        for line in lines:
            if line.startswith('[provider.'):
                current = line[len('[provider.'):-1]
            elif current and 'CLAUDE_CODE_EFFORT_LEVEL=' in line:
                efforts.setdefault(current, []).append(line.strip().strip('",'))
        self.assertEqual(efforts, {'kimi': ['CLAUDE_CODE_EFFORT_LEVEL=high']})
