---
name: home-assistant
description: Control home lights and air conditioning; fix Tuya or Midea outages.
---

### Commands

`ha-light` and `ha-ac` print usage without arguments. Lights have color temperature only. A service call returning an
empty body worked. New scenes must exist in the Tuya or Smart Life app first.

### Recovery

When lights are unavailable but the phone app works, the Tuya token expired: reconfigure the Tuya entry in Home
Assistant and have the user scan the code. When the air conditioner is unavailable, its address changed: run
`ha-ac-recover-ip` on the service host. After pairing again, update `homeAssistant.airConditionerEntityId`.

For a lost web password, put a new bcrypt hash in the auth provider file, restart `docker-homeassistant` and update the
password store. An image update drops `midea-local` unless its pip volume is mounted.
