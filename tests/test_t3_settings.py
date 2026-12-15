import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / 't3/t3-settings.zsh'


def live_settings(label, **overrides):
    settings = {
        'environmentName': label,
        'providerModelPreferences': {
            'claudeAgent': {'modelOrder': ['group/lite', 'group/pro'], 'hiddenModels': ['claude-opus-5']},
        },
        'providerInstances': {
            'claudeAgent': {
                'driver': 'claudeAgent',
                'enabled': True,
                'environment': [
                    {'name': 'ANTHROPIC_AUTH_TOKEN', 'sensitive': True, 'value': '', 'valueRedacted': True},
                    {'name': 'ANTHROPIC_DEFAULT_SONNET_MODEL', 'sensitive': True, 'value': '', 'valueRedacted': True},
                ],
            },
        },
        'textGenerators': {'custom': {'apiKey': 'fake-inline-credential', 'baseUrl': 'http://10.0.0.1:8317', 'enabled': True}},
        'threadGroupsEnabled': True,
    }
    settings.update(overrides)
    return settings


class T3SettingsTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        root = Path(self.temp.name)
        self.live = root / 'userdata'
        self.snapshot = root / 't3'
        self.live.mkdir()
        self.env = {**os.environ, 'T3_USERDATA': str(self.live), 'T3_SNAPSHOT': str(self.snapshot)}

    def write_live(self, settings, client=None, keybindings=None):
        if client is None:
            client = {'fontSizeInterface': 13, 'language': '中文'}
        if keybindings is None:
            keybindings = [{'key': 'mod+k', 'command': 'open'}]
        (self.live / 'settings.json').write_text(json.dumps(settings))
        (self.live / 'client-settings.json').write_text(json.dumps(client))
        (self.live / 'keybindings.json').write_text(json.dumps(keybindings))

    def run_script(self, action):
        return subprocess.run(['zsh', str(SCRIPT), action], env=self.env, text=True, capture_output=True)

    def test_export_drops_machine_label_and_redacts_credentials(self):
        self.write_live(live_settings('MacBook Pro'))
        result = self.run_script('export')
        self.assertEqual(result.returncode, 0, result.stderr)
        settings = json.loads((self.snapshot / 'settings.json').read_text())
        self.assertNotIn('environmentName', settings)
        self.assertEqual(settings['textGenerators']['custom']['apiKey'], '******')
        self.assertEqual(settings['textGenerators']['custom']['baseUrl'], 'http://10.0.0.1:8317')
        self.assertEqual(settings['providerModelPreferences']['claudeAgent']['modelOrder'], ['group/lite', 'group/pro'])
        claude = settings['providerInstances']['claudeAgent']
        self.assertEqual([entry['name'] for entry in claude['environment']],
                         ['ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_DEFAULT_SONNET_MODEL'])
        self.assertEqual(json.loads((self.snapshot / 'client-settings.json').read_text())['fontSizeInterface'], 13)
        self.assertEqual(json.loads((self.snapshot / 'keybindings.json').read_text()), [{'key': 'mod+k', 'command': 'open'}])

    def test_import_merges_and_keeps_local_keys(self):
        self.write_live(live_settings('MacBook Pro - Work', localOnly='keep', threadGroupsEnabled=True))
        self.snapshot.mkdir()
        snapshot = live_settings('MacBook Pro')
        del snapshot['environmentName']
        snapshot['threadGroupsEnabled'] = False
        snapshot['providerInstances']['claudeAgent']['config'] = {'customModels': [{'slug': 'group/lite', 'name': 'Lite'}]}
        (self.snapshot / 'settings.json').write_text(json.dumps(snapshot))
        (self.snapshot / 'client-settings.json').write_text(json.dumps({'fontSizeInterface': 15}))
        (self.snapshot / 'keybindings.json').write_text(json.dumps([{'key': 'mod+p', 'command': 'palette'}]))

        result = self.run_script('import')
        self.assertEqual(result.returncode, 0, result.stderr)
        settings = json.loads((self.live / 'settings.json').read_text())
        self.assertEqual(settings['environmentName'], 'MacBook Pro - Work')
        self.assertEqual(settings['localOnly'], 'keep')
        self.assertFalse(settings['threadGroupsEnabled'])
        claude = settings['providerInstances']['claudeAgent']
        self.assertEqual(claude['config']['customModels'][0]['slug'], 'group/lite')
        self.assertEqual(claude['driver'], 'claudeAgent')
        client = json.loads((self.live / 'client-settings.json').read_text())
        self.assertEqual(client['fontSizeInterface'], 15)
        self.assertEqual(client['language'], '中文')
        self.assertEqual(json.loads((self.live / 'keybindings.json').read_text()), [{'key': 'mod+p', 'command': 'palette'}])

    def test_import_requires_live_settings(self):
        self.snapshot.mkdir()
        (self.snapshot / 'settings.json').write_text(json.dumps({'threadGroupsEnabled': True}))
        result = self.run_script('import')
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.live / 'settings.json').exists())

    def test_unknown_action_fails(self):
        result = self.run_script('sync')
        self.assertNotEqual(result.returncode, 0)


if __name__ == '__main__':
    unittest.main()
