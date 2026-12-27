---
name: home-assistant
description: Control home lights and AC via ha-light and ha-ac, with Tuya and Midea outage recovery. Use for lights, AC, temperature.
---

### Commands

`ha-light` controls the lights and `ha-ac` the air conditioner; run either without arguments for usage. Lights support
color temperature only, and new scenes must exist in Tuya/Smart Life before Home Assistant can activate them. Service
calls (turn_on, set_temperature) return an empty body, so an empty response is not a failure.

### Recovery

Lights unavailable but working from the phone app: the Tuya cloud token expired (`tuya setup_error` in the config
entries API). In the HA web UI integrations dashboard, Reconfigure the Tuya entry and have the user scan the QR code
with the Smart Life or Tuya Smart app. Re-authenticate before expecting new Tuya devices to appear.

AC unavailable: the LAN IP likely changed. Run `ha-ac-recover-ip` on the service host; `ha-ac-toggle` calls it itself.
After re-pairing, the climate entity embeds a new Midea device ID: update `homeAssistant.airConditionerEntityId`.

Web UI password lost: write a new bcrypt hash (bcrypt Python package via nix-shell) into the auth provider storage file
under HA's config directory, restart the `docker-homeassistant` service, and update the password store.

Image updates drop the `midea-local` pip package from the container unless the pip volume is mounted.
