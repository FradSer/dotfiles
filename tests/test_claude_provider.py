import importlib.util
import contextlib
import io
import shlex
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import unittest.mock

ROOT = Path(__file__).resolve().parents[1]
TOOL = ROOT / 'dot_config/zsh/executable_claude-provider.py'
spec = importlib.util.spec_from_file_location('provider', TOOL)
provider = importlib.util.module_from_spec(spec)
spec.loader.exec_module(provider)


class ProviderTests(unittest.TestCase):
    def test_expansion_is_data(self):
        with unittest.mock.patch.dict(os.environ, {'PROVIDER_TEST_HOST': 'example.invalid'}):
            self.assertEqual(provider.expand('${PROVIDER_TEST_HOST}/$(echo unsafe)/`id`'),
                             'example.invalid/$(echo unsafe)/`id`')

    def test_editor_preserves_comments_and_private_mode(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'providers.toml'
            text = '# Keep this comment\n[provider."quoted-name"]\nurl = "https://example.invalid"\ntoken_var = "TOKEN"\n'
            path.write_text(text)
            output = io.StringIO()
            with unittest.mock.patch.dict(os.environ, {'VISUAL': 'true'}), contextlib.redirect_stdout(output):
                provider.edit(path)
            self.assertIn('Only the target file changed', output.getvalue())
            self.assertIn('chezmoi add ' + shlex.quote(str(path)), output.getvalue())
            self.assertEqual(path.read_text(), text)
            self.assertEqual(path.stat().st_mode & 0o777, 0o600)

    def test_inline_key_edit_rejected_and_display_redacted(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'providers.toml'
            original = '[provider.test]\nkey = "private-value"\n'
            path.write_text(original)
            with unittest.mock.patch.dict(os.environ, {'VISUAL': 'true'}):
                with self.assertRaisesRegex(ValueError, 'token_var'):
                    provider.edit(path)
            self.assertEqual(path.read_text(), original)
            result = subprocess.run(['python3', str(TOOL), 'show', str(path), 'test'],
                                    capture_output=True, text=True, check=True)
            self.assertNotIn('private-value', result.stdout + result.stderr)
            self.assertIn('token_var', result.stdout)
            self.assertEqual(list(Path(directory).iterdir()), [path])

    def test_invalid_edit_leaves_original_unchanged(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'providers.toml'
            original = '[provider.test]\nurl = "https://example.invalid"\n'
            path.write_text(original)

            def corrupt_editor(args, **kwargs):
                Path(args[-1]).write_text('invalid = "')

            with unittest.mock.patch('subprocess.run', side_effect=corrupt_editor):
                with self.assertRaises(ValueError):
                    provider.edit(path)
            self.assertEqual(path.read_text(), original)

    def test_semantically_invalid_edits_preserve_original(self):
        changes = ['url = "https://${HOST}:bad"',
                   'url = "https://user:password@${HOST}"',
                   'url = "ftp://example.invalid"', 'url = "https://host:bad"',
                   'url = "https://user:password@host"',
                   'url = "https://host"\nextra_flags = "ANTHROPIC_AUTH_TOKEN=bad"',
                   'url = "https://host"\nextra_flags = "CLAUDE_CODE_EFFORT_LEVEL=\'"']
        for change in changes:
            with self.subTest(change=change), tempfile.TemporaryDirectory() as directory:
                path = Path(directory) / 'providers.toml'
                original = '# original\n[provider.test]\nurl = "https://example.invalid"\n'
                path.write_text(original)
                def editor(args, **kwargs):
                    Path(args[-1]).write_text('[provider.test]\ntoken_var = "TOKEN"\n' + change + '\n')
                with unittest.mock.patch('subprocess.run', side_effect=editor):
                    with self.assertRaises(ValueError):
                        provider.edit(path)
                self.assertEqual(path.read_text(), original)
                self.assertEqual(list(Path(directory).iterdir()), [path])

    def test_edit_requires_token_variable_name_not_secret(self):
        for field in ('', 'token_var = ""\n'):
            with self.subTest(field=field), tempfile.TemporaryDirectory() as directory:
                path = Path(directory) / 'providers.toml'
                original = '[provider.test]\nurl = "https://host"\ntoken_var = "TOKEN"\n'
                path.write_text(original)
                def editor(args, **kwargs):
                    Path(args[-1]).write_text('[provider.test]\nurl = "https://host"\n' + field)
                with unittest.mock.patch('subprocess.run', side_effect=editor):
                    with self.assertRaisesRegex(ValueError, 'token_var'):
                        provider.edit(path)
                self.assertEqual(path.read_text(), original)

    def test_assignment_expansion_preserves_values(self):
        for flags in ('CLAUDE_CODE_EFFORT_LEVEL=$EFFORT', ['CLAUDE_CODE_EFFORT_LEVEL=$EFFORT']):
            fields = dict(url='https://host', token_var='TOKEN', extra_flags=flags)
            with unittest.mock.patch.dict(os.environ, {'TOKEN': 'secret', 'EFFORT': 'high "effort" $(no)'}, clear=True):
                self.assertEqual(provider.environment(fields)['CLAUDE_CODE_EFFORT_LEVEL'], 'high "effort" $(no)')

    def test_unknown_model_window_flag_is_allowed(self):
        fields = dict(url='https://host', token_var='TOKEN',
                      extra_flags=['CLAUDE_CODE_DISABLE_UNKNOWN_MODEL_WINDOW_ENFORCEMENT=1'])
        with unittest.mock.patch.dict(os.environ, {'TOKEN': 'secret'}, clear=True):
            self.assertEqual(
                provider.environment(fields)['CLAUDE_CODE_DISABLE_UNKNOWN_MODEL_WINDOW_ENFORCEMENT'],
                '1')

    def test_providers_never_set_auto_compact_window(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        self.assertNotIn('CLAUDE_CODE_AUTO_COMPACT_WINDOW', config.read_text())
        for name, fields in provider.load(config).items():
            with self.subTest(provider=name):
                for flag in provider.assignments(fields):
                    self.assertNotIn('CLAUDE_CODE_AUTO_COMPACT_WINDOW', flag)
        fields = dict(url='https://host', token_var='TOKEN',
                      extra_flags=['CLAUDE_CODE_AUTO_COMPACT_WINDOW=1048576'])
        with self.assertRaisesRegex(ValueError, 'supported Claude tuning variables'):
            provider.assignments(fields)

    def test_provider_flags_have_one_value_each(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        for name, fields in provider.load(config).items():
            names = [flag.partition('=')[0] for flag in provider.assignments(fields)]
            with self.subTest(provider=name):
                self.assertEqual(len(names), len(set(names)), names)

    def test_static_url_templates_do_not_need_environment(self):
        for url in ('${ENDPOINT}/v1', '${SCHEME}://${HOST}:${PORT}/v1', 'https://${HOST}/v1'):
            with unittest.mock.patch.dict(os.environ, {}, clear=True):
                provider.validate_static({'url': url, 'token_var': 'TOKEN'})
                with self.assertRaises(ValueError):
                    provider.validate_selected({'url': url, 'token_var': 'TOKEN'})

    def test_edit_templates_without_environment(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'providers.toml'
            original = '[provider.test]\nurl = "${ENDPOINT}"\ntoken_var = "TOKEN"\nextra_flags = "CLAUDE_CODE_EFFORT_LEVEL=$EFFORT"\n'
            path.write_text(original)
            with unittest.mock.patch.dict(os.environ, {'VISUAL': 'true'}, clear=True):
                provider.edit(path)
            self.assertEqual(path.read_text(), original)

    def test_invalid_token_reference_fails_closed(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'providers.toml'
            path.write_text('[provider.test]\ntoken_var = "BAD[$(echo unsafe)]"\n')
            with self.assertRaises(ValueError):
                provider.load(path)

    def test_missing_tomllib_has_concise_requirement(self):
        result = subprocess.run(['python3', '-c',
                                 'import runpy,sys; sys.modules["tomllib"] = None; runpy.run_path(sys.argv[1])',
                                 str(TOOL)], capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Python 3.11', result.stderr)
        self.assertNotIn('Traceback', result.stderr)

    def test_completion_uses_explicit_provider_option(self):
        text = (ROOT / 'dot_config/zsh/completions/_claude').read_text()
        self.assertIn('--provider[', text)
        self.assertIn('for name in "${provider_names[@]}"', text)

    def test_completion_offers_provider_shorthands(self):
        text = (ROOT / 'dot_config/zsh/completions/_claude').read_text()
        self.assertIn('_claude_providers_load', text)
        self.assertIn('"--${name}[', text)
        self.assertIn('provider_names', text)
        self.assertLess(text.index('provider_names=('), text.index('--provider[Use a configured provider]'),
                        'provider names must be loaded before options are built')

    def test_completion_has_no_global_mutation(self):
        for filename in ('_claude', '_claude-provider', '_cpf'):
            text = (ROOT / 'dot_config/zsh/completions' / filename).read_text()
            self.assertNotIn('typeset -ga', text)
            self.assertNotIn('_CLAUDE_PROVIDER_NAMES+=', text)

    def test_goal_evaluator_model_is_separate_from_main_models(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        fields = provider.load(config)['hy4-dev']
        with unittest.mock.patch.dict(os.environ, {'MAGPIE_API_KEY': 'secret'}, clear=True):
            child = provider.environment(fields)
        self.assertEqual(child['ANTHROPIC_SMALL_FAST_MODEL'], 'antigravity/gemini-3.5-flash-lite')
        self.assertEqual(child['ANTHROPIC_DEFAULT_HAIKU_MODEL'], 'hunyuan-eval/hy4-dev[1m]')
        self.assertEqual(child['ANTHROPIC_DEFAULT_SONNET_MODEL'], 'hunyuan-eval/hy4-dev[1m]')
        self.assertEqual(child['ANTHROPIC_DEFAULT_OPUS_MODEL'], 'hunyuan-eval/hy4-dev[1m]')
        self.assertEqual(child['ANTHROPIC_DEFAULT_FABLE_MODEL'], 'hunyuan-eval/hy4-dev[1m]')

    def test_writing_provider_avoids_antigravity_system_prompt_refusal(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        fields = provider.load(config)['magpie-writing']
        with unittest.mock.patch.dict(os.environ, {'MAGPIE_API_KEY': 'secret'}, clear=True):
            child = provider.environment(fields)
        self.assertEqual(child['ANTHROPIC_DEFAULT_OPUS_MODEL'], 'codex/gpt-6.1-sol')
        self.assertEqual(child['ANTHROPIC_DEFAULT_FABLE_MODEL'], 'codex/gpt-6.1-sol')
        self.assertEqual(child['ANTHROPIC_DEFAULT_SONNET_MODEL'], 'codex/gpt-6.1-terra')
        self.assertEqual(child['ANTHROPIC_DEFAULT_HAIKU_MODEL'], 'codex/gpt-6.1-terra')
        self.assertEqual(child['ANTHROPIC_SMALL_FAST_MODEL'], 'antigravity/gemini-3.5-flash-lite')

    def test_retired_proxy_models_use_live_gateway_models(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        providers = provider.load(config)
        expected = {
            'cliproxyapi-glm': ('http://10.10.0.195:3425', 'bailian/ZHIPU/GLM-5.3-Flash[1m]',
                                'bailian/ZHIPU/GLM-5.3[1m]'),
            'cliproxyapi-glm-fast': ('http://10.10.0.195:3425', 'bailian/ZHIPU/GLM-5.3-Flash[1m]',
                                     'bailian/ZHIPU/GLM-5.3-Flash[1m]'),
            'cliproxyapi-minimax': ('http://10.10.0.195:3425', 'bailian/MiniMax/MiniMax-M3.1-Flash[1m]',
                                    'bailian/MiniMax/MiniMax-M3.1-Flash[1m]'),
            'cliproxyapi-muse-spark': ('http://10.10.0.195:3425', 'bailian/qwen3.8-flash[1m]',
                                       'bailian/qwen3.8-flash[1m]'),
        }
        for name, (url, haiku, opus) in expected.items():
            with self.subTest(provider=name):
                fields = providers[name]
                self.assertEqual(fields['url'], url)
                self.assertEqual(fields['token_var'], 'MAGPIE_API_KEY')
                self.assertEqual(fields['haiku_model'], haiku)
                self.assertEqual(fields['opus_model'], opus)
        for fields in providers.values():
            models = [fields.get(key, '') for key in ('haiku_model', 'sonnet_model',
                                                      'opus_model', 'fable_model', 'small_fast_model')]
            for model in models:
                self.assertNotIn(model, ('minimax-m3', 'muse-spark-1.3-contributor'))

    def test_every_provider_disables_nonessential_traffic(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        for name, fields in provider.load(config).items():
            with self.subTest(provider=name):
                self.assertIn('CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1',
                              provider.assignments(fields))

    def test_magpie_gateway_providers_cover_distinct_capabilities(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        providers = provider.load(config)
        small = 'antigravity/gemini-3.5-flash-lite'
        expected = {
            'magpie-fast': {key: 'bailian/qwen-plus[1m]' for key in
                            ('haiku_model', 'sonnet_model', 'opus_model', 'fable_model')},
            'magpie-vision': {key: 'bailian/xiaomi/mimo-v2.6-pro-ultraspeed[1m]' for key in
                              ('haiku_model', 'sonnet_model', 'opus_model', 'fable_model')},

            'magpie-codex': {'haiku_model': 'codex/gpt-6-luna[1m]',
                             'sonnet_model': 'codex/gpt-6.1-terra[1m]',
                             'opus_model': 'codex/gpt-6.1-sol[1m]',
                             'fable_model': 'codex/gpt-6.1-sol[1m]'},
        }
        for name, models in expected.items():
            with self.subTest(provider=name):
                fields = providers[name]
                self.assertEqual(fields['url'], 'http://10.10.0.195:3425')
                self.assertEqual(fields['token_var'], 'MAGPIE_API_KEY')
                self.assertEqual(fields['small_fast_model'], small)
                for key, value in models.items():
                    self.assertEqual(fields[key], value)
                self.assertIn('CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1',
                              provider.assignments(fields))
        gateway_models = {fields.get(key) for fields in providers.values()
                          for key in ('haiku_model', 'sonnet_model', 'opus_model', 'fable_model')
                          if fields.get('url') == 'http://10.10.0.195:3425' and fields.get(key)}
        self.assertGreaterEqual(len(gateway_models), 9)
        for model in gateway_models:
            self.assertFalse(model.startswith(('antigravity/claude-', 'antigravity/gemini-')), model)

    def test_tier_provider_maps_four_gateway_groups(self):
        config = ROOT / 'dot_config/zsh/private_dot_claude-providers.toml'
        fields = provider.load(config)['magpie']
        with unittest.mock.patch.dict(os.environ, {'MAGPIE_API_KEY': 'secret'}, clear=True):
            child = provider.environment(fields)
        self.assertEqual(child['ANTHROPIC_BASE_URL'], 'http://10.10.0.195:3425')
        self.assertEqual(child['ANTHROPIC_DEFAULT_HAIKU_MODEL'], 'group/lite')
        self.assertEqual(child['ANTHROPIC_DEFAULT_SONNET_MODEL'], 'group/flash')
        self.assertEqual(child['ANTHROPIC_DEFAULT_OPUS_MODEL'], 'group/pro')
        self.assertEqual(child['ANTHROPIC_DEFAULT_FABLE_MODEL'], 'group/ultra')
        self.assertEqual(child['ANTHROPIC_SMALL_FAST_MODEL'], 'group/lite')
        self.assertIn('CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1',
                      provider.assignments(fields))

    def test_four_gateway_tiers_have_disjoint_members(self):
        # Members mirror the gateway's peer pace groups; auto groups are expanded.
        auto = {
            'group/auto-deepseek-v4-1-flash': [
                'opencode-zen-free/deepseek-v4.1-flash-free',
                'workbuddy-ai/deepseek-v4.1-flash-sg',
                'bailian/deepseek-v4.1-flash'],
            'group/auto-glm-5-3-flash': [
                'opencode-zen-free/glm-5.3-flash-free',
                'workbuddy-ai/glm-5.3-flash',
                'qoder/gfmodel',
                'nvidia/z-ai/glm-5.3-flash',
                'bailian/ZHIPU/GLM-5.3-Flash'],
            'group/auto-minimax-m3-1-flash': [
                'workbuddy-ai/minimax-m3.1-flash',
                'nvidia/minimaxai/minimax-m3.1-flash',
                'bailian/MiniMax/MiniMax-M3.1-Flash'],
            'group/auto-kimi-k3-1-pro': [
                'opencode-zen-free/kimi-k3.1-pro',
                'workbuddy-ai/kimi-k3.1-pro',
                'qoder/kmodel_latest',
                'opencode-zen/kimi-k3.1-pro',
                'bailian/kimi/kimi-k3.1-pro'],
        }
        tiers = {
            'lite': ['antigravity/gemini-3.5-flash-lite', 'qoder/efficient',
                     'qoder/fast', 'codex/gpt-6-luna'],
            'flash': ['antigravity/gemini-3.8-flash', 'qoder/ultimate',
                      'codex/gpt-6.1-terra'] + [
                          model for models in list(auto.values())[:3] for model in models],
            'pro': ['antigravity/gemini-4-argon', 'qoder/cmodel', 'codex/gpt-6.1-sol',
                    'bailian/ZHIPU/GLM-5.3', 'bailian/qwen3.8-max'],
            'ultra': ['antigravity/claude-opus-5-5', 'qoder/smodel',
                      'codex/gpt-6-astra'] + auto['group/auto-kimi-k3-1-pro'],
        }
        direct = {
            'lite': ['antigravity/gemini-3.5-flash-lite', 'qoder/efficient',
                     'qoder/fast', 'codex/gpt-6-luna'],
            'flash': ['antigravity/gemini-3.8-flash', 'qoder/ultimate',
                      'codex/gpt-6.1-terra'],
            'pro': ['antigravity/gemini-4-argon', 'qoder/cmodel', 'codex/gpt-6.1-sol',
                    'bailian/ZHIPU/GLM-5.3', 'bailian/qwen3.8-max'],
            'ultra': ['antigravity/claude-opus-5-5', 'qoder/smodel',
                      'codex/gpt-6-astra', 'group/auto-kimi-k3-1-pro'],
        }
        seen = {}
        for tier, models in tiers.items():
            for model in models:
                self.assertNotIn(model, seen, f'{model} is in {seen.get(model)} and {tier}')
                seen[model] = tier
            # antigravity and ChatGPT contribute exactly one; bailian is the exception.
            names = direct[tier]
            for prefix in ('antigravity/', 'codex/'):
                self.assertEqual(sum(model.startswith(prefix) for model in names), 1,
                                 f'{tier} has more than one {prefix} model')
            providers = ['antigravity', 'qoder', 'codex']
            ranks = [next((i for i, prefix in enumerate(providers)
                           if model.startswith(prefix)), len(providers)) for model in names]
            self.assertEqual(ranks, sorted(ranks), f'{tier} members are not antigravity → Qoder → ChatGPT')
        # Qoder's usage rate climbs with each tier: free/0.3, 0.8, 2, 4 (Cantus), 8 (Sonus).
        qoder_rate = {'qoder/efficient': 0, 'qoder/fast': 0.8, 'qoder/ultimate': 2,
                      'qoder/cmodel': 4, 'qoder/smodel': 8}
        per_tier = {tier: [qoder_rate[model] for model in models
                           if model in qoder_rate] for tier, models in tiers.items()}
        self.assertEqual(per_tier['lite'], [0, 0.8])
        self.assertEqual(per_tier['flash'], [2])
        self.assertEqual(per_tier['pro'], [4])
        self.assertEqual(per_tier['ultra'], [8])

    def test_inherited_small_model_override_is_cleared(self):
        fields = dict(url='https://host', token_var='TOKEN')
        with unittest.mock.patch.dict(os.environ, {
                'TOKEN': 'secret', 'ANTHROPIC_SMALL_FAST_MODEL': 'stale-model'}, clear=True):
            with self.assertRaises(KeyError):
                provider.environment(fields)['ANTHROPIC_SMALL_FAST_MODEL']


if __name__ == '__main__':
    unittest.main()
