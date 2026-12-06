Feature: Claude settings have one authoritative source
  Scenario: Deployed settings stay in sync with chezmoi
    Given the deployed Claude settings are the current configuration
    When the managed source is compared with the deployed files
    Then settings, global rules, and agent rules match the deployed versions

  Scenario: Bypass permissions is the default mode
    Given Claude permission settings in the managed source and deployed configuration
    When settings are loaded
    Then both use bypassPermissions so no startup permission flag is required

  Scenario: Effort level has a single effective source
    Given the runtime effort level comes from the settings environment
    When settings and provider definitions are loaded
    Then no settings-level effortLevel overrides the environment
    And providers do not repeat the global effort level
    And the deliberate per-provider exception remains

  Scenario: Claude project rules are managed
    Given the project rules under ~/.claude/AGENTS.md
    When chezmoi applies the repository
    Then that rule file is managed and deployed
    And the repository-only root AGENTS.md stays out of the home directory
