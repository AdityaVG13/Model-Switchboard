# Raycast integration

Use Raycast Script Commands to check readiness, open the app, or run local controller actions from the keyboard.

## What to point Raycast at

Add `Integrations/Raycast/Script Commands` as a Script Commands folder in Raycast. Keep it in the checkout: the scripts resolve `Scripts/model-switchboardctl` relative to that folder. Run **Reload Script Directories** if Raycast does not list them.

## Available commands

- `Model Switchboard Status`
- `Open Model Switchboard`
- `Open Profiles Folder`
- `Stop All Local Models`
- `Quick Bench All Models`

## Environment overrides

These scripts default to `http://127.0.0.1:8877`.

Optional environment variables:

- `MODEL_SWITCHBOARD_URL`: override the controller URL in the environment Raycast gives the scripts.
