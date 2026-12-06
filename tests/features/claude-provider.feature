Feature: Safe Claude provider handling
  Scenario: Native Claude remains transparent
    Given inherited native authentication and a missing or malformed provider file
    When Claude is called with native options or with arguments after --
    Then native authentication is preserved and arguments remain verbatim
  Scenario: Bare Claude defaults to Magpie with bypass
    Given a configured magpie provider and a mock Claude child
    When Claude is called with no arguments
    Then the child receives the magpie provider environment and one bypass flag
  Scenario: Another provider replaces the default and keeps bypass
    Given configured magpie and non-magpie providers
    When Claude is called with --NAME or --provider NAME
    Then the named provider replaces magpie and the child receives one bypass flag
    And an explicit bypass flag is not duplicated
    And a leading explicit bypass flag is also accepted
  Scenario: Explicit provider selection
    When Claude is called with --provider NAME
    Then only the named provider is applied
    And missing, unknown, or repeated selections fail closed
    And inherited Vertex, Bedrock and Foundry routing is cleared in the child only
  Scenario: Provider shorthand
    When Claude is called with --NAME or --yolo --NAME
    Then the named provider is selected with the same isolation as --provider NAME
    And native options and arguments after the first native argument remain verbatim
  Scenario: Provider execution is isolated
    Given a provider with token_var and extra environment flags
    When Claude exits with status 37 with redirected output
    Then the wrapper returns 37 without terminal escapes or parent environment mutation
  Scenario: Auto-compact window is unset
    Given no provider sets CLAUDE_CODE_AUTO_COMPACT_WINDOW
    When any provider is selected
    Then the child receives no auto-compact window from provider configuration
    And an assignment for that variable is rejected
  Scenario: Provider flags have one value each
    Given a provider lists extra environment flags
    When the provider is loaded
    Then no variable is assigned twice in the same provider
  Scenario: Selected providers validate routing and isolate credentials
    Given a provider references ANTHROPIC_API_KEY as its token variable
    When that provider is selected
    Then the inherited token is resolved before native credentials are cleared
    And empty or invalid HTTP URLs are rejected before invoking Claude
    And extra flags cannot override authentication or endpoint variables
  Scenario: Provider data is never shell code
    Given TOML strings containing command substitutions
    When providers are loaded
    Then only environment variable references expand and substitutions remain data
  Scenario: Inline credentials fail closed
    Given a provider containing a legacy key field
    When it is selected or an edited document contains an inline key
    Then the operation fails with token_var guidance without exposing the key
  Scenario: Editor-based management preserves comments and validates changes
    Given a provider document with comments
    When an editor changes the document
    Then valid changes are saved atomically with private permissions
    And invalid changes do not replace the original document
    And success explains that only the target changed and gives the exact chezmoi add command
  Scenario: Python lacks the standard TOML parser
    Given Python cannot import tomllib
    When provider management starts
    Then a concise Python 3.11 requirement is printed without a traceback
  Scenario: Completion is read-only
    When completion is invoked repeatedly
    Then the global provider cache is unchanged
  Scenario: Completion respects the wrapper prefix
    When completion follows only leading --yolo or --provider NAME arguments
    Then wrapper options and provider value completion remain available
    And provider value completion lists configured names without changing the global cache
    But wrapper options are not offered after a native argument or --
  Scenario: Completion offers provider shorthands after claude --
    Given every configured provider can be selected as claude --NAME
    When tab completion runs on a leading -- argument
    Then all configured --NAME shorthands are offered alongside --provider
    And shorthands are not offered after a native argument or --
  Scenario: Wrapper options form only a leading prefix
    When native option values contain --yolo or --provider
    Then all arguments from the first native argument remain verbatim
    And leading wrapper option permutations still select the provider and permission mode
    And --yolo-only calls require the Python helper while loading the default provider
  Scenario: Expanded assignments and exported credentials remain literal
    Given extra flag values expand to spaces and shell syntax
    And an exported credential variable is named token, provider, url, or value
    When the provider is selected
    Then the child receives the exact values and the parent is unchanged
  Scenario: Editor validation checks semantics without secrets
    When an editor saves invalid URLs, missing token variable names, or unsupported tuning assignments
    Then the original document remains unchanged
    But valid environment-dependent templates can be saved without their environment
  Scenario: Goal evaluator uses a responsive small model
    Given the hy4-dev provider pins all four main models to hunyuan-eval/hy4-dev[1m]
    When that provider is selected
    Then the child receives ANTHROPIC_SMALL_FAST_MODEL=antigravity/gemini-3.5-flash-lite
    And the main model variables still resolve to the pinned hy4-dev model
    And inherited small-model overrides are cleared for other providers
  Scenario: Writing provider avoids models that reject the Claude Code system prompt
    Given Antigravity Claude models reject the Claude Code system prompt regardless of quota
    When that provider is selected
    Then the child receives opus and fable models from codex/gpt-6.1-sol
    And the child receives sonnet and haiku models from codex/gpt-6.1-terra
    And the child receives ANTHROPIC_SMALL_FAST_MODEL=antigravity/gemini-3.5-flash-lite
    And no gateway provider pins a main model to an Antigravity Claude model
  Scenario: Retired proxy models are served by the magpie gateway
    Given the deprecated GLM and MiniMax aliases point at 8317
    When the provider file is loaded
    Then cliproxyapi-glm and cliproxyapi-glm-fast resolve to bailian GLM 5.3 models on 3425
    And cliproxyapi-minimax resolves to bailian MiniMax M3.1 Flash on 3425
    And cliproxyapi-muse-spark resolves to the retired model's live replacement
    And no provider references minimax-m3 or muse-spark-1.3-contributor directly
  Scenario: Every provider disables nonessential traffic
    Given providers route through third-party gateways and billable accounts
    When the provider file is loaded
    Then every provider sets CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
  Scenario: Magpie gateway providers cover distinct capabilities
    Given the gateway serves speed, vision and reasoning models with spare quota
    When the provider file is loaded
    Then magpie-fast pins all four main models to bailian/qwen-plus
    And magpie-vision pins all four main models to bailian/xiaomi/mimo-v2.6-pro-ultraspeed
    And magpie-codex pins opus and fable to codex/gpt-6.1-sol and sonnet to codex/gpt-6.1-terra
    And every magpie gateway provider keeps the same small fast model
    And no gateway provider pins a main model to an Antigravity Gemini model
  Scenario: Tier provider maps the four gateway groups onto Claude model tiers
    Given the gateway serves group/lite, group/flash, group/pro and group/ultra
    When the magpie provider is selected
    Then haiku maps to group/lite, sonnet to group/flash, opus to group/pro and fable to group/ultra
    And the child receives ANTHROPIC_SMALL_FAST_MODEL=group/lite
  Scenario: Four gateway tiers share no model
    Given lite, flash, pro and ultra are peer pace groups
    When their members are expanded through nested auto groups
    Then no model appears in more than one tier
    And each tier lists antigravity, then Qoder, then ChatGPT models
    And antigravity and ChatGPT each contribute exactly one model per tier
    And Qoder follows its usage rate: lite prefers Efficient then Fast, flash Ultimate, pro Cantus, ultra Sonus
    But bailian may contribute several models to a tier
    And smart-split stays a separate automatic routing layer
  Scenario: Same-model sources are pooled across providers
    Given Kimi K3.1 Pro and GLM 5.3 Flash each have several sources
    When their auto groups are built
    Then auto/kimi-k3.1-pro routes smart across OpenCode Zen Free, WorkBuddy, Qoder, OpenCode Zen and Bailian
    And auto/glm-5.3-flash covers OpenCode Zen Free, WorkBuddy, Qoder, NVIDIA and Bailian
    And the free suffix is ignored when ordering OpenCode Zen Free first
    And ultra reaches the Kimi pool through the group, keeping pro disjoint
