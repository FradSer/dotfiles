Feature: T3 Code settings sync through the repository
  Scenario: Export keeps portable settings and hides credentials
    Given live T3 Code settings with a machine label and an inline credential
    When the settings are exported to the repository
    Then the snapshot omits the machine label
    And the credential is replaced by a placeholder
    And the Claude agent instance and model preferences are kept
    And the client settings and keybindings are exported

  Scenario: Import merges into the live settings of another machine
    Given a snapshot and live settings with their own machine label and local-only keys
    When the settings are imported
    Then the snapshot values replace the live ones key by key
    And the live machine label and local-only keys are preserved
    And the keybindings are replaced by the snapshot

  Scenario: Import refuses to run without live settings
    Given no live T3 Code settings
    When the settings are imported
    Then the command fails without creating the file
